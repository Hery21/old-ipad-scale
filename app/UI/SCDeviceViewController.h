#import "SCScreen.h"
#import "SCStatus.h"

/// What can be done with one of the user's devices.
@interface SCDeviceViewController : SCScreen
- (instancetype)initWithPeer:(SCPeer *)peer;
@end
