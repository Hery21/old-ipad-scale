#import "SCGuideViewController.h"

#import "SCArt.h"
#import "SCDialog.h"
#import "SCEngine.h"
#import "SCGuide.h"
#import "SCRow.h"

// Art pixels.
static const CGFloat Margin = 16, Pad = 12;

/// One step on its sheet, with the mole beside it if it has a pose.
@interface SCGuideSheet : UIView
- (instancetype)initWithItem:(SCGuideItem *)item;
- (CGFloat)heightForWidth:(CGFloat)width;
@end

@implementation SCGuideSheet {
    SCLabel *_title, *_text;
    SCMoleView *_mole;
}

- (instancetype)initWithItem:(SCGuideItem *)item {
    self = [super init];
    if (!self)
        return nil;
    self.opaque = NO;
    self.contentMode = UIViewContentModeRedraw;
    _title = [SCLabel labelWithFont:SCBoldFont() color:SCInk];
    _title.text = item.title;
    _text = [SCLabel labelWithFont:SCTextFont() color:SCQuietOnRoom];
    _text.numberOfLines = 0;
    _text.text = item.text;
    [self addSubview:_title];
    [self addSubview:_text];
    if (item.pose != SCGuideNoPose) {
        _mole = [[SCMoleView alloc] init];
        _mole.pose = (SCPose)item.pose;
        [self addSubview:_mole];
    }
    return self;
}

- (CGFloat)left {
    return _mole ? Pad + 48 : Pad;
}

- (CGFloat)textHeightForWidth:(CGFloat)width {
    CGSize room = CGSizeMake(2 * (width - [self left] - Pad), CGFLOAT_MAX);
    return ceil([_text sizeThatFits:room].height / 2);
}

- (CGFloat)heightForWidth:(CGFloat)width {
    return MAX(Pad + 20 + [self textHeightForWidth:width] + Pad, _mole ? 62 : 0);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width / 2, left = [self left];
    _title.frame = SCRect(left, Pad, width - left - Pad, 16);
    _text.frame = SCRect(left, Pad + 20, width - left - Pad, [self textHeightForWidth:width]);
    _mole.frame = SCRect(Pad, Pad, 38, 38);
}

- (void)drawRect:(CGRect)rect {
    CGFloat width = self.bounds.size.width / 2, height = self.bounds.size.height / 2;
    SCFillBox(SCInk, 0, 0, width, height);
    SCFillBox(SCRoomColor, 2, 2, width - 4, height - 4);
}

@end

@interface SCTopicViewController : SCScreen
- (instancetype)initWithTopic:(SCTopic *)topic;
@end

@implementation SCTopicViewController {
    SCTopic *_topic;
    UIScrollView *_scroll;
    NSMutableArray<SCGuideSheet *> *_sheets;
    SCKey *_copy;
}

- (instancetype)initWithTopic:(SCTopic *)topic {
    self = [super init];
    if (!self)
        return nil;
    _topic = topic;
    self.title = topic.title;
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    _scroll = [[UIScrollView alloc] init];
    _scroll.alwaysBounceVertical = YES;
    [self.body addSubview:_scroll];
    _sheets = [NSMutableArray array];
    for (SCGuideItem *item in _topic.items) {
        SCGuideSheet *sheet = [[SCGuideSheet alloc] initWithItem:item];
        [_sheets addObject:sheet];
        [_scroll addSubview:sheet];
    }
    if (_topic != SCGuideTopicForSafari())
        return;
    _copy = [SCKey keyWithTitle:@"Copy the address" target:self action:@selector(copyAddress)];
    _copy.prominent = YES;
    [_scroll addSubview:_copy];
}

- (void)layoutBody {
    _scroll.frame = self.body.bounds;
    CGFloat width = self.body.bounds.size.width / 2, y = Margin;
    for (SCGuideSheet *sheet in _sheets) {
        CGFloat height = [sheet heightForWidth:width - 2 * Margin];
        sheet.frame = SCRect(Margin, y, width - 2 * Margin, height);
        y += height + 8;
    }
    if (_copy) {
        _copy.frame = SCRect(Margin, y + 4, 140, 24);
        y += 36;
    }
    _scroll.contentSize = SCRect(0, 0, width, y + 8).size;
}

- (void)copyAddress {
    NSString *address =
        [NSString stringWithFormat:@"http://127.0.0.1:%ld/proxy.pac", (long)SCProxyPort];
    [UIPasteboard generalPasteboard].string = address;
    SCTell(@"Copied", address);
}

@end

@implementation SCGuideViewController {
    UIScrollView *_scroll;
    NSMutableArray<SCRow *> *_rows;
}

- (void)viewDidLoad {
    self.title = @"Guide";
    [super viewDidLoad];
    _scroll = [[UIScrollView alloc] init];
    [self.body addSubview:_scroll];
    _rows = [NSMutableArray array];
    for (SCTopic *topic in SCGuideTopics()) {
        SCRow *row = [[SCRow alloc] init];
        row.title = topic.title;
        [row addTarget:self
                      action:@selector(didTapRow:)
            forControlEvents:UIControlEventTouchUpInside];
        [_rows addObject:row];
        [_scroll addSubview:row];
    }
}

- (void)layoutBody {
    _scroll.frame = self.body.bounds;
    CGFloat width = self.body.bounds.size.width / 2;
    [_rows enumerateObjectsUsingBlock:^(SCRow *row, NSUInteger i, BOOL *stop) {
        row.frame = SCRect(0, 16 + 46 * i, width, 38);
    }];
    _scroll.contentSize = SCRect(0, 0, width, 16 + 46 * _rows.count + 8).size;
}

- (void)didTapRow:(SCRow *)row {
    SCTopic *topic = SCGuideTopics()[[_rows indexOfObjectIdenticalTo:row]];
    [self.navigationController
        pushViewController:[[SCTopicViewController alloc] initWithTopic:topic]
                  animated:NO];
}

@end
