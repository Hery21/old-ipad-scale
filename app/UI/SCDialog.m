#import "SCDialog.h"

#import "SCArt.h"

static const CGFloat Width = 280, Pad = 16; // art pixels

@interface SCPanel : UIView
@end

@implementation SCPanel
- (void)drawRect:(CGRect)rect {
    CGFloat width = self.bounds.size.width / 2, height = self.bounds.size.height / 2;
    SCFillBox(SCInk, 0, 0, width, height);
    SCFillBox(SCRoomColor, 2, 2, width - 4, height - 4);
}
@end

@interface SCDialog : UIView <UITextFieldDelegate>
@end

@implementation SCDialog {
    SCPanel *_panel;
    SCLabel *_title, *_text;
    UITextField *_field;
    SCKey *_ok, *_cancel;
    void (^_done)(NSString *);
}

- (instancetype)initWithTitle:(NSString *)title
                         text:(NSString *)text
                         done:(void (^)(NSString *))done {
    self = [super init];
    if (!self)
        return nil;
    _done = [done copy];
    self.backgroundColor = [SCColor(SCInk) colorWithAlphaComponent:0.6];
    self.accessibilityViewIsModal = YES;
    _panel = [[SCPanel alloc] init];
    _panel.opaque = NO;
    _panel.contentMode = UIViewContentModeRedraw;
    [self addSubview:_panel];
    _title = [SCLabel labelWithFont:SCBoldFont() color:SCInk];
    _title.text = title;
    _text = [SCLabel labelWithFont:SCTextFont() color:SCQuietOnRoom];
    _text.numberOfLines = 0;
    _text.text = text;
    _ok = [SCKey keyWithTitle:@"OK" target:self action:@selector(ok)];
    _ok.prominent = YES;
    for (UIView *view in @[ _title, _text, _ok ])
        [_panel addSubview:view];
    if (!done)
        return self;
    _cancel = [SCKey keyWithTitle:@"Cancel" target:self action:@selector(close)];
    _field = [[UITextField alloc] init];
    _field.font = SCTextFont();
    _field.textColor = SCColor(SCInk);
    _field.backgroundColor = SCColor(SCWhite);
    _field.layer.borderColor = SCColor(SCInk).CGColor;
    _field.layer.borderWidth = 2;
    _field.leftView = [[UIView alloc] initWithFrame:SCRect(0, 0, 5, 1)];
    _field.leftViewMode = UITextFieldViewModeAlways;
    _field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    _field.autocorrectionType = UITextAutocorrectionTypeNo;
    _field.spellCheckingType = UITextSpellCheckingTypeNo;
    _field.clearButtonMode = UITextFieldViewModeWhileEditing;
    _field.returnKeyType = UIReturnKeyDone;
    _field.delegate = self;
    [_panel addSubview:_cancel];
    [_panel addSubview:_field];
    return self;
}

- (void)showWithAnswer:(NSString *)answer {
    UIView *root = [UIApplication sharedApplication].keyWindow.rootViewController.view;
    self.frame = root.bounds;
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [root addSubview:self];
    _field.text = answer;
    [_field becomeFirstResponder];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat inner = Width - 2 * Pad;
    CGFloat text = ceil([_text sizeThatFits:CGSizeMake(2 * inner, CGFLOAT_MAX)].height / 2);
    CGFloat y = Pad;
    _title.frame = SCRect(Pad, y, inner, 16);
    _text.frame = SCRect(Pad, y += 20, inner, text);
    y += text + 10;
    if (_field) {
        _field.frame = SCRect(Pad, y, inner, 24);
        y += 34;
        _cancel.frame = SCRect(Width - Pad - 144, y, 68, 24);
    }
    _ok.frame = SCRect(Width - Pad - 68, y, 68, 24);
    CGFloat height = y + 24 + Pad, room = self.bounds.size.height / 2;
    // The keyboard takes the lower half in landscape.
    CGFloat top = _field ? 16 : floor((room - height) / 2);
    _panel.frame = SCRect(floor((self.bounds.size.width / 2 - Width) / 2), top, Width, height);
}

- (void)close {
    [_field resignFirstResponder];
    [self removeFromSuperview];
}

- (void)ok {
    NSString *answer = _field.text;
    void (^done)(NSString *) = _done;
    [self close];
    if (done)
        done(answer);
}

- (BOOL)textFieldShouldReturn:(UITextField *)field {
    [self ok];
    return NO;
}

@end

void SCTell(NSString *title, NSString *text) {
    [[[SCDialog alloc] initWithTitle:title text:text done:nil] showWithAnswer:nil];
}

void SCAsk(NSString *title, NSString *help, NSString *text, void (^done)(NSString *)) {
    [[[SCDialog alloc] initWithTitle:title text:help done:done] showWithAnswer:text];
}
