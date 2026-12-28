#import "SCBrowserViewController.h"

#import "SCArt.h"
#import "SCDialog.h"
#import "SCInput.h"

@interface SCBrowserViewController () <UIWebViewDelegate, UITextFieldDelegate>
@end

@implementation SCBrowserViewController {
    UIWebView
        *_web; // not WKWebView: that one loads in another process, out of reach of SCProxyProtocol
    UITextField *_address;
    SCKey *_previous, *_open;
    NSString *_first;
}

- (instancetype)initWithAddress:(NSString *)address {
    self = [super init];
    if (!self)
        return nil;
    _first = [address copy];
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    _web = [[UIWebView alloc] init];
    _web.delegate = self;
    _web.scalesPageToFit = YES;
    [self.body addSubview:_web];

    _address = [[UITextField alloc] init];
    _address.font = SCTextFont();
    _address.textColor = SCColor(SCInk);
    _address.backgroundColor = SCColor(SCWhite);
    _address.layer.borderColor = SCColor(SCInk).CGColor;
    _address.layer.borderWidth = 2;
    _address.leftView = [[UIView alloc] initWithFrame:SCRect(0, 0, 5, 1)];
    _address.leftViewMode = UITextFieldViewModeAlways;
    _address.keyboardType = UIKeyboardTypeURL;
    _address.autocapitalizationType = UITextAutocapitalizationTypeNone;
    _address.autocorrectionType = UITextAutocorrectionTypeNo;
    _address.clearButtonMode = UITextFieldViewModeWhileEditing;
    _address.returnKeyType = UIReturnKeyGo;
    _address.delegate = self;
    _address.text = _first;
    _previous = [SCKey keyWithTitle:@"<" target:self action:@selector(goToPreviousPage)];
    _previous.accessibilityLabel = @"Previous page";
    _previous.hidden = YES;
    _open = [SCKey keyWithTitle:@"Go" target:self action:@selector(open)];
    UIView *bar = [[UIView alloc] init];
    for (UIView *view in @[ _previous, _address, _open ])
        [bar addSubview:view];
    self.barView = bar;
    [self open];
}

- (void)layoutBody {
    _web.frame = self.body.bounds;
    CGFloat width = self.barView.bounds.size.width / 2, left = _previous.hidden ? 0 : 30;
    _previous.frame = SCRect(0, 0, 24, 24);
    _address.frame = SCRect(left, 0, width - left - 46, 23);
    _open.frame = SCRect(width - 40, 0, 40, 24);
}

- (void)goToPreviousPage {
    [_web goBack];
}

- (void)dealloc {
    _web.delegate = nil;
    [_web stopLoading];
}

- (void)open {
    NSURL *url = SCPageFromText(_address.text);
    [_address resignFirstResponder];
    if (!url)
        return SCTell(@"That is no address",
                      @"Type a name or an address, such as nas or nas:8080.");
    [_web loadRequest:[NSURLRequest requestWithURL:url]];
}

- (BOOL)textFieldShouldReturn:(UITextField *)field {
    [self open];
    return YES;
}

- (void)webViewDidStartLoad:(UIWebView *)web {
    [UIApplication sharedApplication].networkActivityIndicatorVisible = YES;
}

- (void)webViewDidFinishLoad:(UIWebView *)web {
    [UIApplication sharedApplication].networkActivityIndicatorVisible = web.loading;
    _previous.hidden = !web.canGoBack;
    [self layoutBody];
    NSString *shown = web.request.URL.absoluteString;
    if (!_address.editing && shown.length > 0)
        _address.text = shown;
}

- (void)webView:(UIWebView *)web didFailLoadWithError:(NSError *)error {
    [UIApplication sharedApplication].networkActivityIndicatorVisible = web.loading;
    BOOL interrupted = error.code == NSURLErrorCancelled || error.code == NSUserCancelledError ||
                       error.code == 102;
    if (interrupted)
        return; // another page was opened meanwhile, or a download
    SCTell(@"The page did not open", error.localizedDescription);
}

@end
