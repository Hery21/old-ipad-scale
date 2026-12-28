#import <UIKit/UIKit.h>

#import "SCLog.h"
#import "SCMainViewController.h"
#import "SCProxyProtocol.h"

@interface SCAppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation SCAppDelegate

- (BOOL)application:(UIApplication *)application
    didFinishLaunchingWithOptions:(NSDictionary *)options {
    SCLog(@"version %@", [NSBundle mainBundle].infoDictionary[@"CFBundleVersion"]);
    [NSURLProtocol registerClass:[SCProxyProtocol class]];
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    UINavigationController *screens = [[UINavigationController alloc]
        initWithRootViewController:[[SCMainViewController alloc] init]];
    screens.navigationBarHidden = YES;
    self.window.rootViewController = screens;
    [self.window makeKeyAndVisible];
    return YES;
}

/// A few minutes to go on when the user looks at something else, without the background setting.
- (void)applicationDidEnterBackground:(UIApplication *)application {
    __block UIBackgroundTaskIdentifier task =
        [application beginBackgroundTaskWithExpirationHandler:^{
            [application endBackgroundTask:task];
            task = UIBackgroundTaskInvalid;
        }];
}

@end

int main(int argc, char *argv[]) {
    signal(SIGPIPE, SIG_IGN); // a closed connection is an error to handle, not a reason to die
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([SCAppDelegate class]));
    }
}
