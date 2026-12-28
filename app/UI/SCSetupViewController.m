#import "SCSetupViewController.h"

#import "SCArt.h"
#import "SCBackground.h"
#import "SCDialog.h"
#import "SCInput.h"
#import "SCRow.h"
#import "SCSettings.h"

@implementation SCSetupViewController {
    SCRow *_server, *_hostname, *_background;
    SCLabel *_help, *_version;
    void (^_change)(void);
}

- (instancetype)initWithChange:(void (^)(void))change {
    self = [super init];
    if (!self)
        return nil;
    self.title = @"Setup";
    _change = [change copy];
    return self;
}

- (SCRow *)rowWithTitle:(NSString *)title action:(SEL)action {
    SCRow *row = [[SCRow alloc] init];
    row.title = title;
    [row addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [self.body addSubview:row];
    return row;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    _server = [self rowWithTitle:@"Server" action:@selector(askForServer)];
    _hostname = [self rowWithTitle:@"Name of this iPad" action:@selector(askForHostname)];
    _background = [self rowWithTitle:@"Run in the background" action:@selector(toggleBackground)];
    _help = [SCLabel labelWithFont:SCTextFont() color:SCInk];
    _help.numberOfLines = 0;
    _help.text = @"Running in the background keeps Safari connected while you use other apps. It "
                 @"costs battery.";
    _version = [SCLabel labelWithFont:SCTextFont() color:SCInk];
    _version.text =
        [@"Mole " stringByAppendingString:[NSBundle mainBundle]
                                              .infoDictionary[@"CFBundleShortVersionString"]];
    [self.body addSubview:_help];
    [self.body addSubview:_version];
    [self refresh];
}

- (void)layoutBody {
    CGFloat width = self.body.bounds.size.width / 2;
    CGFloat y = 16;
    for (SCRow *row in @[ _server, _hostname, _background ]) {
        row.frame = SCRect(0, y, width, 38);
        y += 46;
    }
    CGFloat height =
        ceil([_help sizeThatFits:CGSizeMake(2 * (width - 60), CGFLOAT_MAX)].height / 2);
    _help.frame = SCRect(30, y, width - 60, height);
    _version.frame = SCRect(30, y + height + 16, width - 60, 16);
}

- (void)refresh {
    BOOL usual = [SCSettings.server isEqualToString:SCTailscaleServer];
    _server.detail = usual ? @"Tailscale" : [NSURL URLWithString:SCSettings.server].host;
    _hostname.detail = SCSettings.hostname;
    _background.detail = SCSettings.runsInBackground ? @"On" : @"Off";
    _background.style = SCSettings.runsInBackground ? SCRowOpen : SCRowClosed;
}

- (void)toggleBackground {
    SCSettings.runsInBackground = !SCSettings.runsInBackground;
    SCUpdateBackground();
    [self refresh];
}

- (void)askForServer {
    BOOL usual = [SCSettings.server isEqualToString:SCTailscaleServer];
    SCAsk(@"Server", @"Leave it empty for Tailscale. For Headscale, type its https address.",
          usual ? nil : SCSettings.server, ^(NSString *text) {
              NSString *server = SCServerFromText(text);
              if (!server)
                  return SCTell(@"That address will not do",
                                @"It must be an https address with a trusted certificate.");
              if ([server isEqualToString:SCSettings.server])
                  return;
              SCSettings.server = server;
              [self refresh];
              self->_change();
          });
}

- (void)askForHostname {
    SCAsk(@"Name of this iPad", @"Your other devices see it. Small letters, digits and dashes.",
          SCSettings.hostname, ^(NSString *text) {
              NSString *hostname = SCHostnameFromText(text);
              if ([hostname isEqualToString:SCSettings.hostname])
                  return;
              SCSettings.hostname = hostname;
              [self refresh];
              self->_change();
          });
}

@end
