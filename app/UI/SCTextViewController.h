#import "SCScreen.h"

/// Shows plain text: the log, the self-test's report.
@interface SCTextViewController : SCScreen
- (instancetype)initWithTitle:(NSString *)title text:(NSString *)text;
@end
