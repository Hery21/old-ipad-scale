#import "SCLoginViewController.h"

#import <CoreImage/CoreImage.h>

#import "SCEngine.h"

static const CGFloat CodeSize = 360;

/// Core Image makes one pixel per square; draw it large with hard edges.
static UIImage *QRCode(NSString *text) {
    CIFilter *filter = [CIFilter filterWithName:@"CIQRCodeGenerator"];
    [filter setValue:[text dataUsingEncoding:NSUTF8StringEncoding] forKey:@"inputMessage"];
    CIImage *small = filter.outputImage;
    if (!small)
        return nil;
    CGImageRef image = [[CIContext contextWithOptions:nil] createCGImage:small
                                                                fromRect:small.extent];
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(CodeSize, CodeSize), YES, 0);
    CGContextSetInterpolationQuality(UIGraphicsGetCurrentContext(), kCGInterpolationNone);
    [[UIImage imageWithCGImage:image] drawInRect:CGRectMake(0, 0, CodeSize, CodeSize)];
    UIImage *large = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    CGImageRelease(image);
    return large;
}

@implementation SCLoginViewController {
    UIImageView *_code;
    UITextView *_link;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Sign in";
    self.view.backgroundColor = [UIColor whiteColor];
    self.edgesForExtendedLayout = UIRectEdgeNone;

    UILabel *help = [[UILabel alloc] init];
    help.text =
        @"Scan this with your phone, or open the link on another device, and approve this iPad.";
    help.numberOfLines = 0;
    help.textAlignment = NSTextAlignmentCenter;
    _code = [[UIImageView alloc] init];
    _link = [[UITextView alloc] init];
    _link.editable = NO;
    _link.scrollEnabled = NO;
    _link.dataDetectorTypes = UIDataDetectorTypeLink;
    _link.font = [UIFont systemFontOfSize:15];
    _link.textAlignment = NSTextAlignmentCenter;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[ help, _code, _link ]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentCenter;
    stack.spacing = 24;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [stack.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],
        [stack.widthAnchor constraintEqualToConstant:560],
        [_link.widthAnchor constraintEqualToAnchor:stack.widthAnchor],
        [_code.widthAnchor constraintEqualToConstant:CodeSize],
        [_code.heightAnchor constraintEqualToConstant:CodeSize],
    ]];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(statusDidChange)
                                                 name:SCStatusDidChangeNotification
                                               object:nil];
    [self statusDidChange];
}

- (void)statusDidChange {
    SCStatus *status = [SCEngine shared].status;
    if (status.state == SCStateRunning && self.navigationController.topViewController == self)
        [self.navigationController popViewControllerAnimated:YES];
    if (status.state != SCStateNeedsLogin || [status.loginURL isEqualToString:_link.text])
        return;
    _link.text = status.loginURL;
    _code.image = QRCode(status.loginURL);
}

@end
