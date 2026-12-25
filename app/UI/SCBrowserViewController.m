#import "SCBrowserViewController.h"

#import "SCInput.h"

@interface SCBrowserViewController () <UIWebViewDelegate, UITextFieldDelegate>
@end

@implementation SCBrowserViewController {
    UIWebView
        *_web; // not WKWebView: that one loads in another process, out of reach of SCProxyProtocol
    UITextField *_address;
    UIBarButtonItem *_back, *_reload;
    NSString *_first;
}

- (instancetype)initWithAddress:(NSString *)address {
    self = [super init];
    if (!self)
        return nil;
    _first = [address copy];
    return self;
}

- (void)loadView {
    _web = [[UIWebView alloc] init];
    _web.delegate = self;
    _web.scalesPageToFit = YES;
    self.view = _web;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    _address = [[UITextField alloc] initWithFrame:CGRectMake(0, 0, 520, 30)];
    _address.borderStyle = UITextBorderStyleRoundedRect;
    _address.keyboardType = UIKeyboardTypeURL;
    _address.autocapitalizationType = UITextAutocapitalizationTypeNone;
    _address.autocorrectionType = UITextAutocorrectionTypeNo;
    _address.clearButtonMode = UITextFieldViewModeWhileEditing;
    _address.returnKeyType = UIReturnKeyGo;
    _address.delegate = self;
    _address.text = _first;
    self.navigationItem.titleView = _address;
    _back = [[UIBarButtonItem alloc] initWithTitle:@"Page back"
                                             style:UIBarButtonItemStylePlain
                                            target:_web
                                            action:@selector(goBack)];
    _back.enabled = NO;
    _reload = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemRefresh
                                                            target:self
                                                            action:@selector(open)];
    self.navigationItem.rightBarButtonItems = @[ _reload, _back ];
    [self open];
}

- (void)dealloc {
    _web.delegate = nil;
    [_web stopLoading];
}

- (void)open {
    NSURL *url = SCPageFromText(_address.text);
    if (url)
        [_web loadRequest:[NSURLRequest requestWithURL:url]];
}

- (BOOL)textFieldShouldReturn:(UITextField *)field {
    [field resignFirstResponder];
    [self open];
    return YES;
}

- (void)webViewDidStartLoad:(UIWebView *)web {
    [UIApplication sharedApplication].networkActivityIndicatorVisible = YES;
}

- (void)webViewDidFinishLoad:(UIWebView *)web {
    [UIApplication sharedApplication].networkActivityIndicatorVisible = web.loading;
    _back.enabled = web.canGoBack;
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
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:@"The page did not open"
                                            message:error.localizedDescription
                                     preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK"
                                              style:UIAlertActionStyleDefault
                                            handler:nil]];
    if (!self.presentedViewController)
        [self presentViewController:alert animated:YES completion:nil];
}

@end
