#import "SCArt.h"

const uint32_t SCInk = 0x2B2140, SCSky = 0xCFE6F2, SCGrass = 0x7FB069, SCEarth = 0xC98F5E,
               SCEarthDark = 0xB57B4D, SCEarthLight = 0xDBA878, SCTunnel = 0x5A3A3E,
               SCRoomColor = 0xF6E7C8, SCRoomEmpty = 0xC08758, SCMound = 0x8A5A44, SCFur = 0x6B5A8E,
               SCFurDark = 0x4F4170, SCQuietOnSky = 0x3F5163, SCQuietOnRoom = 0x6B4A3A,
               SCWhite = 0xFFFFFF;

UIColor *SCColor(uint32_t rgb) {
    return [UIColor colorWithRed:(rgb >> 16 & 255) / 255.0
                           green:(rgb >> 8 & 255) / 255.0
                            blue:(rgb & 255) / 255.0
                           alpha:1];
}

/// 24 points is where one pixel of these fonts is one art pixel. Letters they lack come from iOS.
UIFont *SCBoldFont(void) {
    return [UIFont fontWithName:@"Galmuri11-Bold" size:24] ?: [UIFont boldSystemFontOfSize:20];
}
UIFont *SCTextFont(void) {
    return [UIFont fontWithName:@"Galmuri11-Regular" size:24] ?: [UIFont systemFontOfSize:20];
}

void SCFill(uint32_t rgb, CGFloat x, CGFloat y, CGFloat width, CGFloat height) {
    [SCColor(rgb) setFill];
    UIRectFill(SCRect(x, y, width, height));
}

void SCFillBox(uint32_t rgb, CGFloat x, CGFloat y, CGFloat width, CGFloat height) {
    SCFill(rgb, x + 1, y, width - 2, height);
    SCFill(rgb, x, y + 1, width, height - 2);
}

void SCFillEarth(CGFloat width, CGFloat height) {
    SCFill(SCEarth, 0, 0, width, height);
    uint32_t random = 7;
    for (NSInteger i = 0; i < width * height / 2500; i++) {
        uint32_t next[3];
        for (NSInteger j = 0; j < 3; j++)
            next[j] = (random = random * 1103515245 + 12345) >> 16;
        SCFill(next[2] & 1 ? SCEarthDark : SCEarthLight, next[0] % (uint32_t)width & ~1u,
               next[1] % (uint32_t)height & ~1u, 3, 2);
    }
}

void SCFillGrass(CGFloat y, CGFloat width) {
    SCFill(SCGrass, 0, y, width, 6);
    for (NSInteger x = 0; x < width; x += 6)
        SCFill(SCGrass, x, y + 6, 3, 1 + x * 7 % 3 % 2);
}

@implementation SCLabel

+ (instancetype)labelWithFont:(UIFont *)font color:(uint32_t)rgb {
    SCLabel *label = [[self alloc] init];
    label.font = font;
    label.textColor = SCColor(rgb);
    return label;
}

- (void)drawTextInRect:(CGRect)rect {
    CGContextSetShouldAntialias(UIGraphicsGetCurrentContext(), NO);
    [super drawTextInRect:rect];
}

@end

@implementation SCKey {
    SCLabel *_label;
}

+ (instancetype)keyWithTitle:(NSString *)title target:(id)target action:(SEL)action {
    SCKey *key = [[self alloc] init];
    key.title = title;
    [key addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    return key;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self)
        return nil;
    self.opaque = NO;
    self.contentMode = UIViewContentModeRedraw;
    _label = [SCLabel labelWithFont:SCBoldFont() color:SCInk];
    _label.textAlignment = NSTextAlignmentCenter;
    [self addSubview:_label];
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGFloat width = self.bounds.size.width / 2, height = self.bounds.size.height / 2;
    if (!self.highlighted)
        SCFillBox(self.prominent ? SCFurDark : SCMound, 0, 1, width, height - 1);
    SCFillBox(self.prominent ? SCFur : SCRoomColor, 0, self.highlighted ? 1 : 0, width, height - 1);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize size = self.bounds.size;
    _label.frame = CGRectMake(0, self.highlighted ? 2 : 0, size.width, size.height - 2);
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [self setNeedsDisplay];
    [self setNeedsLayout];
}

- (void)setTitle:(NSString *)title {
    _title = [title copy];
    _label.text = title;
    self.accessibilityLabel = title;
}

- (void)setProminent:(BOOL)prominent {
    _prominent = prominent;
    _label.textColor = SCColor(prominent ? SCWhite : SCInk);
    [self setNeedsDisplay];
}

@end

@implementation SCMoleView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self)
        return nil;
    self.layer.magnificationFilter = kCAFilterNearest;
    self.pose = SCPoseWaiting;
    return self;
}

- (void)setPose:(SCPose)pose {
    _pose = pose;
    self.image =
        [UIImage imageNamed:@[ @"mole-up", @"mole-digging", @"mole-waiting", @"mole-rock" ][pose]];
}

@end
