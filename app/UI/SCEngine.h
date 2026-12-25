#import <Foundation/Foundation.h>

#import "SCStatus.h"

/// Posted on the main thread.
extern NSString *const SCStatusDidChangeNotification;
/// Where the engine's proxy listens, on 127.0.0.1.
extern const NSInteger SCProxyPort;

/// The one node of this iPad. Use it from the main thread; `status` may be read from any.
@interface SCEngine : NSObject
+ (instancetype)shared;
@property (atomic, readonly) SCStatus *status;
/// The key is used once and never stored. Nil: sign in with a link, or as before.
- (void)connectWithAuthKey:(NSString *)authKey;
- (void)disconnect;
/// Calls back on the main thread. SCSettings remembers a pass.
- (void)runSelfTest:(void (^)(NSString *report))done;
@end
