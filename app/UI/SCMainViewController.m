#import "SCMainViewController.h"

#import "SCArt.h"
#import "SCBackground.h"
#import "SCBrowserViewController.h"
#import "SCDeviceViewController.h"
#import "SCDialog.h"
#import "SCEngine.h"
#import "SCGuideViewController.h"
#import "SCLog.h"
#import "SCLoginViewController.h"
#import "SCRow.h"
#import "SCSettings.h"
#import "SCSetupViewController.h"
#import "SCTextViewController.h"

// Art pixels.
static const CGFloat Surface = 82, HeaderHeight = 90, FooterHeight = 48, ShaftLeft = 30,
                     ShaftWidth = 21;

static NSString *const SeeFailure = @"See what failed", *const DigToAddress = @"Dig to an address",
                       *const ShowCode = @"Show the sign-in code",
                       *const ShowGuide = @"How to use Mole",
                       *const UseKey = @"Connect with an auth key";

/// The ground, with the shaft that every tunnel starts from.
@interface SCGroundView : UIView
@end

@implementation SCGroundView
- (void)drawRect:(CGRect)rect {
    CGFloat width = self.bounds.size.width / 2, height = self.bounds.size.height / 2;
    SCFillEarth(width, height);
    SCFill(SCInk, ShaftLeft, 0, ShaftWidth, height - FooterHeight + 6);
    SCFill(SCTunnel, ShaftLeft + 2, 0, ShaftWidth - 4, height - FooterHeight + 4);
}
@end

/// The sky, the grass and the molehill.
@interface SCHeaderView : UIView
@end

@implementation SCHeaderView
- (void)drawRect:(CGRect)rect {
    CGFloat width = self.bounds.size.width / 2;
    SCFill(SCSky, 0, 0, width, Surface);
    SCFillGrass(Surface, width);
    for (NSInteger i = 0; i < 9; i++)
        SCFill(SCMound, 14 + (8 - i) * 2 / 3, 78 + i, 52 - (8 - i) * 4 / 3, 1);
}
@end

@interface SCFooterView : UIView
@end

@implementation SCFooterView
- (void)drawRect:(CGRect)rect {
    CGFloat width = self.bounds.size.width / 2;
    SCFill(SCEarthDark, 0, 0, width, 2);
    SCFill(SCEarth, 0, 2, width, FooterHeight - 2);
}
@end

@implementation SCMainViewController {
    SCGroundView *_ground;
    UIScrollView *_scroll;
    SCHeaderView *_header;
    SCFooterView *_footer;
    SCMoleView *_mole;
    SCLabel *_title, *_detail;
    SCKey *_key;
    NSArray<SCKey *> *_footerKeys;
    NSMutableArray<SCRow *> *_rows;
    NSArray<SCPeer *> *_peers;    // those the rows show
    NSArray<NSString *> *_extras; // the titles of the rows after those
    SCDeed _deed;
    NSDate *_deedDate; // since when the key does that
    BOOL _testing;
    NSString *_report;
    SCState _shownState;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    _rows = [NSMutableArray array];
    _ground = [[SCGroundView alloc] init];
    _scroll = [[UIScrollView alloc] init];
    _scroll.alwaysBounceVertical = YES;
    _scroll.showsVerticalScrollIndicator = NO;
    _header = [[SCHeaderView alloc] init];
    _header.opaque = NO; // the ground shows through the grass
    _footer = [[SCFooterView alloc] init];
    for (UIView *view in @[ _ground, _scroll, _header, _footer ]) {
        view.contentMode = UIViewContentModeRedraw;
        [self.view addSubview:view];
    }
    _mole = [[SCMoleView alloc] initWithFrame:SCRect(21, 43, 38, 38)];
    _title = [SCLabel labelWithFont:SCBoldFont() color:SCInk];
    _detail = [SCLabel labelWithFont:SCTextFont() color:SCQuietOnSky];
    _detail.numberOfLines = 2;
    _key = [SCKey keyWithTitle:@"" target:self action:@selector(doDeed)];
    _key.prominent = YES;
    for (UIView *view in @[ _mole, _title, _detail, _key ])
        [_header addSubview:view];
    _footerKeys = @[
        [SCKey keyWithTitle:@"Guide" target:self action:@selector(showGuide)],
        [SCKey keyWithTitle:@"Setup" target:self action:@selector(showSetup)],
        [SCKey keyWithTitle:@"Log" target:self action:@selector(showLog)]
    ];
    for (SCKey *key in _footerKeys)
        [_footer addSubview:key];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(statusDidChange)
                                                 name:SCStatusDidChangeNotification
                                               object:nil];
    if (!SCSettings.selfTestPassed)
        [self runSelfTest];
    else if (SCSettings.connects)
        [self connect];
    [self refresh];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = self.view.bounds.size.width / 2, height = self.view.bounds.size.height / 2;
    _header.frame = SCRect(0, 0, width, HeaderHeight);
    _ground.frame = SCRect(0, Surface, width, height - Surface);
    _scroll.frame = SCRect(0, Surface, width, height - Surface - FooterHeight);
    _footer.frame = SCRect(0, height - FooterHeight, width, FooterHeight);
    _title.frame = SCRect(78, 24, width - 78 - 108, 16);
    _key.frame = SCRect(width - 100, 26, 84, 24);
    [_footerKeys enumerateObjectsUsingBlock:^(SCKey *key, NSUInteger i, BOOL *stop) {
        key.frame = SCRect(90 + 76 * i, 12, 68, 24);
    }];
    [self layoutDetail];
    [self layoutRows];
}

- (void)layoutDetail {
    CGFloat width = _header.bounds.size.width / 2 - 78 - 108;
    if (width <= 0)
        return;
    CGFloat height =
        MIN(ceil([_detail sizeThatFits:CGSizeMake(2 * width, CGFLOAT_MAX)].height / 2), 36);
    _detail.frame = SCRect(78, 41, width, height);
}

- (void)layoutRows {
    CGFloat width = _scroll.bounds.size.width / 2;
    [_rows enumerateObjectsUsingBlock:^(SCRow *row, NSUInteger i, BOOL *stop) {
        row.frame = SCRect(0, 26 + SCRowHeight * i, width, 38);
    }];
    _scroll.contentSize = SCRect(0, 0, width, 26 + SCRowHeight * _rows.count).size;
}

#pragma mark - What is shown

- (void)statusDidChange {
    SCState state = [SCEngine shared].status.state;
    BOOL isNew = state != _shownState;
    _shownState = state;
    [self refresh];
    SCUpdateBackground();
    if (isNew && state == SCStateNeedsLogin && self.navigationController.topViewController == self)
        [self showLogin];
}

- (void)refresh {
    SCStatus *status = [SCEngine shared].status;
    SCTest test = _testing                    ? SCTestRunning
                  : SCSettings.selfTestPassed ? SCTestPassed
                                              : SCTestFailed;
    SCMood *mood = SCMoodFor(status, test);
    _mole.pose = mood.pose;
    _title.text = mood.title;
    _detail.text = mood.detail;
    if (mood.deed != _deed)
        _deedDate = [NSDate date];
    _deed = mood.deed;
    _key.title = mood.deedTitle;
    _key.hidden = mood.deed == SCDeedNone;
    [self layoutDetail];

    _peers = test == SCTestPassed && status.state == SCStateRunning ? status.peers : @[];
    NSUInteger count = 0;
    for (SCPeer *peer in _peers) {
        NSString *detail = peer.online ? peer.address : SCSeenText(peer.lastSeen, [NSDate date]);
        [self setRow:count++
               style:peer.online ? SCRowOpen : SCRowClosed
               title:peer.name
              detail:detail];
    }
    _extras = [self extrasFor:test state:status.state];
    for (NSString *title in _extras)
        [self setRow:count++ style:SCRowDig title:title detail:nil];
    while (_rows.count > count) {
        [_rows.lastObject removeFromSuperview];
        [_rows removeLastObject];
    }
    [self layoutRows];
}

/// Reuses the rows, so that a touch survives an update.
- (void)setRow:(NSUInteger)index
         style:(SCRowStyle)style
         title:(NSString *)title
        detail:(NSString *)detail {
    if (index == _rows.count) {
        SCRow *row = [[SCRow alloc] init];
        row.hasTunnel = YES;
        [row addTarget:self
                      action:@selector(didTapRow:)
            forControlEvents:UIControlEventTouchUpInside];
        [_scroll addSubview:row];
        [_rows addObject:row];
    }
    SCRow *row = _rows[index];
    row.style = style;
    row.title = title;
    row.detail = detail;
}

/// The last rows: what else can be done now.
- (NSArray<NSString *> *)extrasFor:(SCTest)test state:(SCState)state {
    if (test == SCTestRunning)
        return @[];
    if (test == SCTestFailed)
        return @[ SeeFailure ];
    switch (state) {
    case SCStateRunning:
        return @[ DigToAddress ];
    case SCStateNeedsLogin:
        return @[ ShowCode, ShowGuide ];
    case SCStateConnecting:
        return @[ ShowGuide ];
    case SCStateStopped:
    case SCStateFailed:
        return @[ ShowGuide, UseKey ];
    }
    return @[];
}

#pragma mark - Actions

- (void)show:(UIViewController *)screen {
    [self.navigationController pushViewController:screen animated:NO];
}

- (void)didTapRow:(SCRow *)row {
    NSUInteger index = [_rows indexOfObjectIdenticalTo:row];
    if (index < _peers.count)
        return [self show:[[SCDeviceViewController alloc] initWithPeer:_peers[index]]];
    NSString *extra = _extras[index - _peers.count];
    if (extra == SeeFailure)
        [self showReport];
    else if (extra == DigToAddress)
        [self askForAddress];
    else if (extra == ShowCode)
        [self showLogin];
    else if (extra == ShowGuide)
        [self showGuide];
    else
        [self askForKey];
}

/// Connect turns into Stop under the finger, so a second tap must not count.
- (void)doDeed {
    if (-[_deedDate timeIntervalSinceNow] < 1)
        return;
    switch (_deed) {
    case SCDeedConnect:
        return [self connect];
    case SCDeedDisconnect:
        return [[SCEngine shared] disconnect];
    case SCDeedTest:
        return [self runSelfTest];
    case SCDeedNone:
        return;
    }
}

- (void)connect {
    [[SCEngine shared] connectWithAuthKey:nil];
}

- (void)runSelfTest {
    _testing = YES;
    [self refresh];
    [[SCEngine shared] runSelfTest:^(NSString *report) {
        self->_testing = NO;
        self->_report = report;
        [self refresh];
    }];
}

- (void)open:(NSString *)address {
    [self show:[[SCBrowserViewController alloc] initWithAddress:address]];
}

- (void)showLogin {
    [self show:[[SCLoginViewController alloc] init]];
}

- (void)showReport {
    [self show:[[SCTextViewController alloc] initWithTitle:@"Self-test"
                                                      text:_report ?: @"It has not run yet."]];
}

- (void)showLog {
    [self show:[[SCTextViewController alloc] initWithTitle:@"Log" text:SCLogText()]];
}

- (void)showSetup {
    __weak typeof(self) weakSelf = self;
    [self show:[[SCSetupViewController alloc] initWithChange:^{
              if (SCSettings.connects)
                  [weakSelf connect];
          }]];
}

- (void)askForAddress {
    SCAsk(@"Dig to an address",
          @"A device's name or address, with a port if it needs one, such as nas:8080.", nil,
          ^(NSString *address) {
              if (address.length > 0)
                  [self open:address];
          });
}

- (void)askForKey {
    SCAsk(@"Auth key", @"Made on the admin page of your server. It is used once and not stored.",
          nil, ^(NSString *key) {
              if (key.length > 0)
                  [[SCEngine shared] connectWithAuthKey:key];
          });
}

- (void)showGuide {
    [self show:[[SCGuideViewController alloc] init]];
}

@end
