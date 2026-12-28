#import "SCLoginViewController.h"

#import <CoreImage/CoreImage.h>

#import "SCArt.h"
#import "SCEngine.h"

static const CGFloat SignSize = 148, PlateHeight = 42, GroundHeight = 90; // art pixels

/// One image pixel per square, with the white edge that scanners want.
static UIImage *QRCode(NSString *text) {
    CIFilter *filter = [CIFilter filterWithName:@"CIQRCodeGenerator"];
    [filter setValue:[text dataUsingEncoding:NSUTF8StringEncoding] forKey:@"inputMessage"];
    CIImage *image = filter.outputImage;
    if (!image)
        return nil;
    CGImageRef pixels = [[CIContext contextWithOptions:nil] createCGImage:image
                                                                 fromRect:image.extent];
    UIImage *code = [UIImage imageWithCGImage:pixels];
    CGImageRelease(pixels);
    return code;
}

/// Sky, ground, and the post that holds the signs.
@interface SCSignView : UIView
@property (nonatomic) CGFloat signTop, plateTop, moleLeft;
@end

@implementation SCSignView
- (void)drawRect:(CGRect)rect {
    CGFloat width = self.bounds.size.width / 2, height = self.bounds.size.height / 2,
            ground = height - GroundHeight;
    CGFloat middle = floor(width / 2);
    SCFill(SCEarth, 0, ground, width, GroundHeight);
    SCFill(SCSky, 0, 0, width, ground);
    SCFillGrass(ground, width);
    SCFill(SCInk, middle - 4, self.signTop, 8, ground - self.signTop);
    SCFill(SCMound, middle - 2, self.signTop, 4, ground - self.signTop);
    SCFillBox(SCInk, middle - SignSize / 2, self.signTop, SignSize, SignSize);
    SCFillBox(SCWhite, middle - SignSize / 2 + 2, self.signTop + 2, SignSize - 4, SignSize - 4);
    SCFillBox(SCInk, middle - 150, self.plateTop, 300, PlateHeight);
    SCFillBox(SCRoomColor, middle - 148, self.plateTop + 2, 296, PlateHeight - 4);
    for (NSInteger i = 0; i < 9; i++)
        SCFill(SCMound, self.moleLeft - 7 + (8 - i) * 2 / 3, ground - 4 + i, 52 - (8 - i) * 4 / 3,
               1);
}
@end

@implementation SCLoginViewController {
    SCSignView *_sign;
    UIImageView *_code;
    SCMoleView *_mole;
    SCLabel *_help, *_or, *_waiting;
    UITextView *_link;
}

- (SCLabel *)label:(UIFont *)font color:(uint32_t)rgb text:(NSString *)text {
    SCLabel *label = [SCLabel labelWithFont:font color:rgb];
    label.textAlignment = NSTextAlignmentCenter;
    label.text = text;
    [_sign addSubview:label];
    return label;
}

- (void)viewDidLoad {
    self.title = @"Sign in";
    [super viewDidLoad];
    _sign = [[SCSignView alloc] init];
    _sign.contentMode = UIViewContentModeRedraw;
    [self.body addSubview:_sign];
    _help = [self label:SCBoldFont()
                  color:SCInk
                   text:@"Scan this with your phone and approve this iPad."];
    _or = [self label:SCTextFont() color:SCQuietOnRoom text:@"Or open this on another device:"];
    _waiting = [self label:SCBoldFont() color:SCInk text:@"Waiting at the entrance."];
    _code = [[UIImageView alloc] init];
    _code.layer.magnificationFilter = kCAFilterNearest;
    _mole = [[SCMoleView alloc] init];
    _link = [[UITextView alloc] init]; // not a label: it can be copied
    _link.editable = NO;
    _link.scrollEnabled = NO;
    _link.backgroundColor = nil;
    _link.textColor = SCColor(SCFurDark);
    _link.font = SCBoldFont();
    _link.textContainerInset = UIEdgeInsetsZero;
    for (UIView *view in @[ _code, _mole, _link ])
        [_sign addSubview:view];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(statusDidChange)
                                                 name:SCStatusDidChangeNotification
                                               object:nil];
    [self statusDidChange];
}

- (void)layoutBody {
    CGFloat width = self.body.bounds.size.width / 2, height = self.body.bounds.size.height / 2;
    CGFloat middle = floor(width / 2), ground = height - GroundHeight;
    _sign.frame = self.body.bounds;
    // Landscape has no room to spare: 338 high, and the signs need 248 above the ground.
    CGFloat top = MAX(floor((ground - 300) / 2), 4);
    _help.frame = SCRect(0, top, width, 16);
    _sign.signTop = top + 22;
    _sign.plateTop = _sign.signTop + SignSize + 10;
    _sign.moleLeft =
        width > height ? middle + 170 : middle + 99; // beside the lower sign, or below it
    [_sign setNeedsDisplay];
    _or.frame = SCRect(middle - 146, _sign.plateTop + 4, 292, 16);
    _link.frame = SCRect(middle - 146, _sign.plateTop + 21, 292, 18);
    _mole.frame = SCRect(_sign.moleLeft, ground - 39, 38, 38);
    _waiting.frame = SCRect(0, ground + 34, width, 16);
    [self layoutCode];
}

/// Whole screen pixels per square, or the code would be uneven.
- (void)layoutCode {
    CGFloat scale = [UIScreen mainScreen].scale, squares = _code.image.size.width;
    if (squares == 0)
        return;
    CGFloat side = floor((SignSize - 12) * 2 * scale / squares) * squares / scale;
    CGFloat middle = floor(self.body.bounds.size.width / 4) * 2,
            centerY = 2 * (_sign.signTop + SignSize / 2);
    _code.frame = CGRectMake(round((middle - side / 2) * scale) / scale,
                             round((centerY - side / 2) * scale) / scale, side, side);
}

- (void)statusDidChange {
    SCStatus *status = [SCEngine shared].status;
    BOOL waiting = status.state == SCStateNeedsLogin;
    if ((status.state == SCStateRunning || status.state == SCStateFailed) &&
        self.navigationController.topViewController == self)
        [self goBack];
    if (!waiting || [status.loginURL isEqualToString:_link.text])
        return;
    _link.text = status.loginURL;
    // Headscale's links are long.
    _link.font = status.loginURL.length < 44 ? SCBoldFont() : [UIFont systemFontOfSize:13];
    _link.textAlignment = NSTextAlignmentCenter;
    _code.image = QRCode(status.loginURL);
    [self layoutCode];
}

@end
