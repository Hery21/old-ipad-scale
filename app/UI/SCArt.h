#import <UIKit/UIKit.h>

#import "SCMood.h"

// The look, from docs/design.md. Everything sits on a grid of art pixels: 2 x 2 points, 4 x 4
// pixels of an iPad 3's screen.

static inline CGRect SCRect(CGFloat x, CGFloat y, CGFloat width, CGFloat height) {
    return CGRectMake(2 * x, 2 * y, 2 * width, 2 * height);
}

extern const uint32_t SCInk, SCSky, SCGrass, SCEarth, SCEarthDark, SCEarthLight, SCTunnel,
    SCRoomColor, SCRoomEmpty, SCMound, SCFur, SCFurDark, SCQuietOnSky, SCQuietOnRoom, SCWhite;

UIColor *SCColor(uint32_t rgb);
UIFont *SCBoldFont(void);
UIFont *SCTextFont(void);

/// In the current context, in art pixels.
void SCFill(uint32_t rgb, CGFloat x, CGFloat y, CGFloat width, CGFloat height);
/// The same with its four corner pixels left out.
void SCFillBox(uint32_t rgb, CGFloat x, CGFloat y, CGFloat width, CGFloat height);
/// Scattered stones in the ground, the same ones every time.
void SCFillEarth(CGFloat width, CGFloat height);
/// The surface at `y`: grass, 8 high with its uneven edge.
void SCFillGrass(CGFloat y, CGFloat width);

/// Text in the pixel font, without smoothing.
@interface SCLabel : UILabel
+ (instancetype)labelWithFont:(UIFont *)font color:(uint32_t)rgb;
@end

/// A button. 24 art pixels high; it moves down one when pressed.
@interface SCKey : UIControl
+ (instancetype)keyWithTitle:(NSString *)title target:(id)target action:(SEL)action;
@property (nonatomic, copy) NSString *title;
/// Purple, for the main one on a screen.
@property (nonatomic) BOOL prominent;
@end

/// The mole. 38 x 38 art pixels; it stands on the lower edge.
@interface SCMoleView : UIImageView
@property (nonatomic) SCPose pose;
@end
