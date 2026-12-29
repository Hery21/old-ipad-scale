#import "SCDeviceViewController.h"

#import "SCArt.h"
#import "SCBackground.h"
#import "SCBrowserViewController.h"
#import "SCDialog.h"
#import "SCEngine.h"
#import "SCInput.h"
#import "SCRow.h"
#import "SCSettings.h"

@implementation SCDeviceViewController {
    SCPeer *_peer;
    SCRow *_page, *_desktop, *_stop;
    SCLabel *_help;
}

- (instancetype)initWithPeer:(SCPeer *)peer {
    self = [super init];
    if (!self)
        return nil;
    _peer = peer;
    self.title = peer.name;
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
    _desktop = [self rowWithTitle:@"Remote desktop" action:@selector(didTapDesktop)];
    _page = [self rowWithTitle:@"Web page" action:@selector(openPage)];
    _page.detail = _peer.address;
    _stop = [self rowWithTitle:@"Turn remote desktop off" action:@selector(turnOff)];
    _stop.style = SCRowDig;
    _help = [SCLabel labelWithFont:SCTextFont() color:SCInk];
    _help.numberOfLines = 0;
    [self.body addSubview:_help];
    [self refresh];
}

- (void)layoutBody {
    CGFloat width = self.body.bounds.size.width / 2, y = 16;
    for (SCRow *row in @[ _desktop, _page, _stop ]) {
        if (row.hidden)
            continue;
        row.frame = SCRect(0, y, width, 38);
        y += 46;
    }
    CGFloat height =
        ceil([_help sizeThatFits:CGSizeMake(2 * (width - 60), CGFLOAT_MAX)].height / 2);
    _help.frame = SCRect(30, y + 4, width - 60, height);
}

- (NSString *)bridgeAddress {
    NSNumber *port = SCSettings.bridges[_peer.fullName];
    return port ? [NSString stringWithFormat:@"127.0.0.1:%@", port] : nil;
}

- (void)refresh {
    NSString *address = [self bridgeAddress];
    _desktop.detail = address ?: @"Off";
    _desktop.style = address ? SCRowOpen : SCRowClosed;
    _stop.hidden = !address;
    _help.text =
        address ? @"Use that address in Microsoft Remote Desktop, with the name and password that "
                  @"the computer asks "
                  @"for. Keep Mole open behind it."
                : @"Turn on Remote desktop to control this computer with Microsoft Remote Desktop.";
    [self layoutBody];
}

- (void)setPort:(NSNumber *)port {
    NSMutableDictionary *bridges = [SCSettings.bridges mutableCopy];
    bridges[_peer.fullName] = port;
    SCSettings.bridges = bridges;
    [[SCEngine shared] connectWithAuthKey:nil]; // the engine opens its ports at the start
    [self refresh];
}

- (void)didTapDesktop {
    BOOL isNew = ![self bridgeAddress];
    if (isNew) {
        SCSettings.runsInBackground = YES; // the other app will be in front
        [self setPort:@(SCFreeBridgePort(SCSettings.bridges))];
        SCUpdateBackground();
    }
    NSString *address = [self bridgeAddress];
    [UIPasteboard generalPasteboard].string = address;
    SCTell(@"The address is copied",
           [NSString
               stringWithFormat:
                   @"In Microsoft Remote Desktop, add a desktop and paste this as its "
                   @"name:\n\n%@\n\n%@",
                   address,
                   isNew ? @"Mole connects again now, and goes on in the background from here on."
                         : @"It stays the same, so you add it only once."]);
}

- (void)turnOff {
    [self setPort:nil];
}

- (void)openPage {
    [self.navigationController
        pushViewController:[[SCBrowserViewController alloc] initWithAddress:_peer.name]
                  animated:NO];
}

@end
