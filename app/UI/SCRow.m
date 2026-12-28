#import "SCRow.h"

#import "SCArt.h"

const CGFloat SCRowHeight = 50;
static const CGFloat RoomHeight = 38, Margin = 16, ShaftEnd = 47;

@implementation SCRow {
    SCLabel *_title, *_detail;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self)
        return nil;
    self.opaque = NO;
    self.contentMode = UIViewContentModeRedraw;
    _title = [SCLabel labelWithFont:SCBoldFont() color:SCInk];
    _detail = [SCLabel labelWithFont:SCTextFont() color:SCQuietOnRoom];
    _detail.textAlignment = NSTextAlignmentRight;
    _detail.lineBreakMode = NSLineBreakByTruncatingMiddle;
    [self addSubview:_title];
    [self addSubview:_detail];
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    return self;
}

- (CGFloat)left {
    return self.hasTunnel ? 90 : Margin;
}

- (void)drawRect:(CGRect)rect {
    CGFloat left = [self left], width = self.bounds.size.width / 2 - left - Margin;
    BOOL closed = self.style == SCRowClosed;
    if (self.hasTunnel) {
        CGFloat end = closed ? 65 : left + 2;
        SCFill(SCInk, ShaftEnd + 2, 10, end - ShaftEnd - 2, 18);
        SCFill(SCTunnel, ShaftEnd, 12, end - ShaftEnd - (closed ? 2 : 0), 14);
    }
    if (closed && self.hasTunnel) {
        const CGFloat stones[][2] = {{66, 14}, {70, 20}, {75, 12}, {80, 18}, {84, 23}};
        for (size_t i = 0; i < sizeof stones / sizeof *stones; i++)
            SCFill(SCMound, stones[i][0], stones[i][1], 4, 3);
    }
    uint32_t fill = closed ? SCRoomEmpty : self.style == SCRowDig ? SCTunnel : SCRoomColor;
    if (self.highlighted)
        fill = closed ? SCEarthLight : self.style == SCRowDig ? SCMound : SCWhite;
    SCFillBox(closed ? SCMound : SCInk, left, 0, width, RoomHeight);
    SCFillBox(fill, left + 2, 2, width - 4, RoomHeight - 4);
}

/// The name gets what it needs, up to two thirds. The detail gets the rest.
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat left = [self left] + 14, room = self.bounds.size.width / 2 - left - Margin - 14;
    CGFloat longest = self.detail.length > 0 ? room * 2 / 3 : room;
    CGFloat title = MIN(ceil([_title sizeThatFits:CGSizeZero].width / 2) + 1, longest);
    _title.frame = SCRect(left, 11, title, 16);
    _detail.frame = SCRect(left + title + 8, 11, MAX(room - title - 8, 0), 16);
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [self setNeedsDisplay];
}

- (void)setStyle:(SCRowStyle)style {
    _style = style;
    _title.textColor = SCColor(style == SCRowDig ? SCRoomColor : SCInk);
    _detail.textColor = SCColor(style == SCRowDig      ? SCRoomColor
                                : style == SCRowClosed ? SCInk
                                                       : SCQuietOnRoom);
    [self setNeedsDisplay];
}

- (void)setHasTunnel:(BOOL)hasTunnel {
    _hasTunnel = hasTunnel;
    [self setNeedsDisplay];
    [self setNeedsLayout];
}

- (NSString *)title {
    return _title.text;
}
- (NSString *)detail {
    return _detail.text;
}

- (void)setTitle:(NSString *)title {
    _title.text = title;
    self.accessibilityLabel = title;
    [self setNeedsLayout];
}

- (void)setDetail:(NSString *)detail {
    _detail.text = detail;
    self.accessibilityValue = detail;
    [self setNeedsLayout];
}

@end
