#import <Foundation/Foundation.h>

/// What the user chose, in the user defaults.
@interface SCSettings : NSObject
@property (class, nonatomic, copy) NSString *server;
@property (class, nonatomic, copy) NSString *hostname;
/// Connect again when the app starts.
@property (class, nonatomic) BOOL connects;
/// Keep the proxy alive for Safari.
@property (class, nonatomic) BOOL runsInBackground;
/// The app version whose self-test passed on this iPad. No connection before that.
@property (class, nonatomic) BOOL selfTestPassed;
@end
