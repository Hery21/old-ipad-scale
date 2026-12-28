#import "SCScreen.h"

@interface SCSetupViewController : SCScreen
/// `change` is called when the server or the name is new.
- (instancetype)initWithChange:(void (^)(void))change;
@end
