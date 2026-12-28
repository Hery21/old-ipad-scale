#import "SCTextViewController.h"

#import "SCArt.h"

@implementation SCTextViewController {
    NSString *_text;
    UITextView *_view;
}

- (instancetype)initWithTitle:(NSString *)title text:(NSString *)text {
    self = [super init];
    if (!self)
        return nil;
    self.title = title;
    _text = [text copy];
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    _view = [[UITextView alloc] init];
    _view.editable = NO;
    _view.font = [UIFont fontWithName:@"Menlo"
                                 size:14]; // plain on purpose: it has to be read closely and copied
    _view.textColor = SCColor(SCInk);
    _view.backgroundColor = SCColor(SCRoomColor);
    _view.layer.borderColor = SCColor(SCInk).CGColor;
    _view.layer.borderWidth = 4;
    _view.textContainerInset = UIEdgeInsetsMake(16, 12, 16, 12);
    _view.text = _text;
    [self.body addSubview:_view];
}

- (void)layoutBody {
    _view.frame = CGRectInset(self.body.bounds, 32, 24);
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [_view scrollRangeToVisible:NSMakeRange(_text.length, 0)];
}

@end
