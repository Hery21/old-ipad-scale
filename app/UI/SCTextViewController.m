#import "SCTextViewController.h"

@implementation SCTextViewController {
    NSString *_text;
}

- (instancetype)initWithTitle:(NSString *)title text:(NSString *)text {
    self = [super init];
    if (!self)
        return nil;
    self.title = title;
    _text = [text copy];
    return self;
}

- (void)loadView {
    UITextView *view = [[UITextView alloc] init];
    view.editable = NO;
    view.font = [UIFont fontWithName:@"Menlo" size:14];
    view.text = _text;
    self.view = view;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [(UITextView *)self.view scrollRangeToVisible:NSMakeRange(_text.length, 0)];
}

@end
