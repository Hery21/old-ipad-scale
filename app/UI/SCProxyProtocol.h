#import <Foundation/Foundation.h>

/// Once registered, sends this app's web requests for the tailnet through the engine's proxy. All
/// others go their usual way.
@interface SCProxyProtocol : NSURLProtocol
@end
