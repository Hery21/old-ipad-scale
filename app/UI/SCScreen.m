#import "SCScreen.h"

#import "SCArt.h"

static const CGFloat BarHeight = 46; // art pixels, with 10 for the status bar

@interface SCBar : UIView
@end

@implementation SCBar
- (void)drawRect:(CGRect)rect {
    CGFloat width = self.bounds.size.width / 2;
    SCFill(SCEarth, 0, BarHeight - 2, width, 2);
    SCFill(SCSky, 0, 0, width, BarHeight - 8);
    SCFillGrass(BarHeight - 8, width);
}
@end

@implementation SCScreen {
    SCBar *_bar;
    SCKey *_back;
    SCLabel *_title;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = SCColor(SCEarth);
    _body = [[UIView alloc] init];
    _bar = [[SCBar alloc] init];
    _bar.contentMode = UIViewContentModeRedraw;
    _back = [SCKey keyWithTitle:@"Back" target:self action:@selector(goBack)];
    _title = [SCLabel labelWithFont:SCBoldFont() color:SCInk];
    _title.text = self.title;
    for (UIView *view in @[ _body, _bar ])
        [self.view addSubview:view];
    for (UIView *view in @[ _back, _title ])
        [_bar addSubview:view];
}

- (void)setBarView:(UIView *)view {
    [_barView removeFromSuperview];
    _barView = view;
    _title.hidden = view != nil;
    if (view)
        [_bar addSubview:view];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = self.view.bounds.size.width / 2, height = self.view.bounds.size.height / 2;
    _bar.frame = SCRect(0, 0, width, BarHeight);
    _back.frame = SCRect(8, 12, 52, 24);
    _title.frame = SCRect(70, 15, width - 80, 16);
    _barView.frame = SCRect(66, 12, width - 74, 24);
    _body.frame = SCRect(0, BarHeight, width, height - BarHeight);
    [self layoutBody];
}

- (void)layoutBody {
}

- (void)goBack {
    [self.navigationController popViewControllerAnimated:NO];
}

@end
