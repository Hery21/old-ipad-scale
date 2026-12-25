#import "SCMainViewController.h"

#import "SCBackground.h"
#import "SCBrowserViewController.h"
#import "SCEngine.h"
#import "SCInput.h"
#import "SCLog.h"
#import "SCLoginViewController.h"
#import "SCSettings.h"
#import "SCTextViewController.h"

typedef NS_ENUM(NSInteger, SCSection) {
    SCSectionConnection,
    SCSectionDevices,
    SCSectionSettings,
    SCSectionHelp,
    SCSectionCount
};
typedef NS_ENUM(NSInteger, SCSetting) {
    SCSettingServer,
    SCSettingHostname,
    SCSettingBackground,
    SCSettingCount
};
typedef NS_ENUM(NSInteger, SCHelp) { SCHelpSafari, SCHelpSelfTest, SCHelpLog, SCHelpCount };

@implementation SCMainViewController {
    BOOL _testing;
    NSString *_report;
    SCState _shownState;
}

- (instancetype)init {
    return [super initWithStyle:UITableViewStyleGrouped];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = [NSBundle mainBundle].infoDictionary[@"CFBundleDisplayName"];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(statusDidChange)
                                                 name:SCStatusDidChangeNotification
                                               object:nil];
    if (!SCSettings.selfTestPassed)
        [self runSelfTest];
    else if (SCSettings.connects)
        [[SCEngine shared] connectWithAuthKey:nil];
}

- (void)statusDidChange {
    SCState state = [SCEngine shared].status.state;
    BOOL isNew = state != _shownState;
    _shownState = state;
    [self.tableView reloadData];
    SCUpdateBackground();
    if (isNew && state == SCStateNeedsLogin && self.navigationController.topViewController == self)
        [self showLogin];
}

- (void)runSelfTest {
    _testing = YES;
    [self.tableView reloadData];
    [[SCEngine shared] runSelfTest:^(NSString *report) {
        self->_testing = NO;
        self->_report = report;
        [self.tableView reloadData];
        if (!SCSettings.selfTestPassed)
            [self showReport];
    }];
}

- (void)show:(UIViewController *)screen {
    [self.navigationController pushViewController:screen animated:YES];
}

- (void)showLogin {
    [self show:[[SCLoginViewController alloc] init]];
}

- (void)showReport {
    [self show:[[SCTextViewController alloc] initWithTitle:@"Self-test" text:_report]];
}

#pragma mark - Table

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table {
    return SCSectionCount;
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    switch ((SCSection)section) {
    case SCSectionConnection:
        return [self actions].count + 1;
    case SCSectionDevices:
        return [SCEngine shared].status.peers.count + 1;
    case SCSectionSettings:
        return SCSettingCount;
    case SCSectionHelp:
        return SCHelpCount;
    case SCSectionCount:
        break;
    }
    return 0;
}

- (NSString *)tableView:(UITableView *)table titleForHeaderInSection:(NSInteger)section {
    return @[ @"Connection", @"Devices", @"Settings", @"Help" ][section];
}

- (NSString *)tableView:(UITableView *)table titleForFooterInSection:(NSInteger)section {
    if (section != SCSectionSettings)
        return nil;
    return @"Running in the background keeps Safari connected while you use other apps. It costs "
           @"battery.";
}

/// Buttons under the status: title and selector, in turn.
- (NSArray<NSArray<NSString *> *> *)actions {
    if (_testing)
        return @[];
    if (!SCSettings.selfTestPassed)
        return @[ @[ @"Run the self-test again", @"runSelfTest" ] ];
    switch ([SCEngine shared].status.state) {
    case SCStateStopped:
    case SCStateFailed:
        return @[ @[ @"Connect", @"connect" ], @[ @"Connect with an auth key…", @"askForKey" ] ];
    case SCStateNeedsLogin:
        return @[ @[ @"Show the sign-in code", @"showLogin" ], @[ @"Cancel", @"disconnect" ] ];
    case SCStateConnecting:
    case SCStateRunning:
        return @[ @[ @"Disconnect", @"disconnect" ] ];
    }
    return @[];
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = [table dequeueReusableCellWithIdentifier:@"row"]
                                ?: [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1
                                                          reuseIdentifier:@"row"];
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    cell.accessoryView = nil;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    cell.textLabel.textColor = [UIColor blackColor];
    cell.detailTextLabel.text = nil;
    switch ((SCSection)path.section) {
    case SCSectionConnection:
        [self fillConnection:cell row:path.row];
        break;
    case SCSectionDevices:
        [self fillDevice:cell row:path.row];
        break;
    case SCSectionSettings:
        [self fillSetting:cell row:path.row];
        break;
    case SCSectionHelp:
        cell.textLabel.text = @[ @"Use it in Safari", @"Self-test", @"Log" ][path.row];
        if (path.row == SCHelpSelfTest)
            cell.detailTextLabel.text = SCSettings.selfTestPassed ? @"passed" : @"not passed";
        break;
    case SCSectionCount:
        break;
    }
    return cell;
}

- (void)fillConnection:(UITableViewCell *)cell row:(NSInteger)row {
    cell.accessoryType = UITableViewCellAccessoryNone;
    if (row > 0) {
        cell.textLabel.text = [self actions][row - 1][0];
        cell.textLabel.textColor = self.view.tintColor;
        return;
    }
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    SCStatus *status = [SCEngine shared].status;
    NSArray *names = @[
        @"Not connected", @"Connecting…", @"Waiting for you to sign in", @"Connected",
        @"Could not connect"
    ];
    cell.textLabel.text = _testing                    ? @"Testing this iPad…"
                          : SCSettings.selfTestPassed ? names[status.state]
                                                      : @"The self-test failed";
    if (status.state == SCStateRunning)
        cell.detailTextLabel.text =
            [NSString stringWithFormat:@"%@   %@", status.name, status.address];
    else
        cell.detailTextLabel.text = status.message;
}

- (void)fillDevice:(UITableViewCell *)cell row:(NSInteger)row {
    NSArray<SCPeer *> *peers = [SCEngine shared].status.peers;
    if (row == (NSInteger)peers.count) {
        cell.textLabel.text = @"Open an address…";
        return;
    }
    SCPeer *peer = peers[row];
    cell.textLabel.text = peer.name;
    cell.textLabel.textColor = peer.online ? [UIColor blackColor] : [UIColor grayColor];
    cell.detailTextLabel.text =
        peer.online ? peer.address : [peer.address stringByAppendingString:@"   offline"];
}

- (void)fillSetting:(UITableViewCell *)cell row:(NSInteger)row {
    cell.textLabel.text = @[ @"Server", @"Name of this iPad", @"Run in the background" ][row];
    if (row == SCSettingServer) {
        BOOL usual = [SCSettings.server isEqualToString:SCTailscaleServer];
        cell.detailTextLabel.text = usual ? @"Tailscale" : SCSettings.server;
    } else if (row == SCSettingHostname) {
        cell.detailTextLabel.text = SCSettings.hostname;
    } else {
        UISwitch *toggle = [[UISwitch alloc] init];
        toggle.on = SCSettings.runsInBackground;
        [toggle addTarget:self
                      action:@selector(didToggleBackground:)
            forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:YES];
    switch ((SCSection)path.section) {
    case SCSectionConnection:
        if (path.row > 0) {
            NSString *action = [self actions][path.row - 1][1];
            [[UIApplication sharedApplication] sendAction:NSSelectorFromString(action)
                                                       to:self
                                                     from:nil
                                                 forEvent:nil];
        }
        break;
    case SCSectionDevices: {
        NSArray<SCPeer *> *peers = [SCEngine shared].status.peers;
        NSString *address = path.row < (NSInteger)peers.count ? peers[path.row].name : @"";
        [self show:[[SCBrowserViewController alloc] initWithAddress:address]];
        break;
    }
    case SCSectionSettings:
        if (path.row == SCSettingServer)
            [self askForServer];
        if (path.row == SCSettingHostname)
            [self askForHostname];
        break;
    case SCSectionHelp:
        if (path.row == SCHelpSafari)
            [self showSafariHelp];
        if (path.row == SCHelpSelfTest)
            _report ? [self showReport] : [self runSelfTest];
        if (path.row == SCHelpLog)
            [self show:[[SCTextViewController alloc] initWithTitle:@"Log" text:SCLogText()]];
        break;
    case SCSectionCount:
        break;
    }
}

#pragma mark - Actions

- (void)connect {
    [[SCEngine shared] connectWithAuthKey:nil];
}

- (void)disconnect {
    [[SCEngine shared] disconnect];
}

- (void)didToggleBackground:(UISwitch *)toggle {
    SCSettings.runsInBackground = toggle.on;
    SCUpdateBackground();
}

- (void)askForKey {
    [self ask:@"Auth key"
         help:@"Made on the admin page of your server. It is used once and not stored."
         text:nil
         done:^(NSString *key) {
             [[SCEngine shared] connectWithAuthKey:key];
         }];
}

- (void)askForServer {
    BOOL usual = [SCSettings.server isEqualToString:SCTailscaleServer];
    [self ask:@"Server"
         help:@"Leave it empty for Tailscale. For Headscale, its https address."
         text:usual ? nil : SCSettings.server
         done:^(NSString *text) {
             NSString *server = SCServerFromText(text);
             if (!server)
                 return [self tell:@"That address cannot be used"
                              text:@"It must be an https address with a trusted certificate."];
             if ([server isEqualToString:SCSettings.server])
                 return;
             SCSettings.server = server;
             [self settingsDidChange];
         }];
}

- (void)askForHostname {
    [self ask:@"Name of this iPad"
         help:@"Other devices see it. Small letters, digits and dashes."
         text:SCSettings.hostname
         done:^(NSString *text) {
             SCSettings.hostname = SCHostnameFromText(text);
             [self settingsDidChange];
         }];
}

- (void)settingsDidChange {
    [self.tableView reloadData];
    if (SCSettings.connects)
        [self connect];
}

- (void)showSafariHelp {
    NSString *address =
        [NSString stringWithFormat:@"http://127.0.0.1:%ld/proxy.pac", (long)SCProxyPort];
    [UIPasteboard generalPasteboard].string = address;
    [self tell:@"Use it in Safari"
          text:[NSString
                   stringWithFormat:@"In Settings, Wi-Fi, tap the (i) of your network. Under HTTP "
                                    @"Proxy choose Auto and paste this "
                                    @"address, which is copied now:\n\n%@\n\nTurn on \"Run in the "
                                    @"background\" here as well. Only "
                                    @"your devices go through this app; all else stays as it was.",
                                    address]];
}

- (void)tell:(NSString *)title text:(NSString *)text {
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:title
                                            message:text
                                     preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK"
                                              style:UIAlertActionStyleDefault
                                            handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)ask:(NSString *)title
       help:(NSString *)help
       text:(NSString *)text
       done:(void (^)(NSString *))done {
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:title
                                            message:help
                                     preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.text = text;
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
        field.autocorrectionType = UITextAutocorrectionTypeNo;
        field.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];
    __weak UIAlertController *weakAlert = alert;
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel"
                                              style:UIAlertActionStyleCancel
                                            handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK"
                                              style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction *action) {
                                                done(weakAlert.textFields.firstObject.text);
                                            }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
