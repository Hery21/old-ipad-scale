#import <UIKit/UIKit.h>

/// A screen other than the first: a low bar of sky with a way back and the title, and the ground
/// below it.
@interface SCScreen : UIViewController
/// Below the bar. Lay it out in `layoutBody`, which is called whenever its size changes.
@property (nonatomic, readonly) UIView *body;
- (void)layoutBody;
/// In the bar, right of the back key, in place of the title. Nil shows the title.
@property (nonatomic, strong) UIView *barView;
- (void)goBack;
@end
