#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, SCRowStyle) {
    SCRowOpen,   // a room at the end of its tunnel
    SCRowClosed, // the tunnel is caved in
    SCRowDig,    // a dark hole, for things to start
};

extern const CGFloat SCRowHeight; // in art pixels

/// A room in the ground: a wide button with a name on the left and a detail on the right.
@interface SCRow : UIControl
@property (nonatomic) SCRowStyle style;
/// Draws the way from the shaft on the left.
@property (nonatomic) BOOL hasTunnel;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *detail;
@end
