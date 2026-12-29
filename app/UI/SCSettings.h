#import <Foundation/Foundation.h>

/// What the user chose, in the user defaults.
@interface SCSettings : NSObject
@property (class, nonatomic, copy) NSString *server;
@property (class, nonatomic, copy) NSString *hostname;
/// Ports on this iPad that lead to a computer's remote desktop, by its full name.
@property (class, nonatomic, copy) NSDictionary<NSString *, NSNumber *> *bridges;
/// Connect again when the app starts.
@property (class, nonatomic) BOOL connects;
/// Keep the proxy alive for Safari.
@property (class, nonatomic) BOOL runsInBackground;
/// The app version whose self-test passed on this iPad. No connection before that.
@property (class, nonatomic) BOOL selfTestPassed;
@end
