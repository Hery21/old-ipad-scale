#import <UIKit/UIKit.h>

/// Shows plain text: the log, the self-test's report.
@interface SCTextViewController : UIViewController
- (instancetype)initWithTitle:(NSString *)title text:(NSString *)text;
@end
