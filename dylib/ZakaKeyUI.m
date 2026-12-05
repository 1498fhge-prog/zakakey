//
//  ZakaKeyUI.m
//  ZakaKey — Activation window
//
//  A full-screen, non-dismissable window rendered above the host app.
//  Styled to match the loader's dark / neon-cyan aesthetic.
//

#import "ZakaKey.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

#pragma mark - localization

static BOOL ZKIsArabic(void) {
    NSString *lang = [[NSLocale preferredLanguages] firstObject] ?: @"en";
    return [lang hasPrefix:@"ar"];
}

static NSString *ZKLoc(NSString *ar, NSString *en) {
    return ZKIsArabic() ? ar : en;
}

#pragma mark - theme

#define ZK_CYAN      [UIColor colorWithRed:0.13 green:0.83 blue:0.93 alpha:1.0]
#define ZK_CYAN_DIM  [UIColor colorWithRed:0.05 green:0.45 blue:0.55 alpha:1.0]
#define ZK_BG        [UIColor colorWithRed:0.035 green:0.055 blue:0.078 alpha:1.0]
#define ZK_CARD      [UIColor colorWithRed:0.063 green:0.102 blue:0.137 alpha:1.0]
#define ZK_LINE      [UIColor colorWithRed:0.11 green:0.165 blue:0.21 alpha:1.0]
#define ZK_TXT       [UIColor colorWithRed:0.91 green:0.957 blue:0.973 alpha:1.0]
#define ZK_TXT_DIM   [UIColor colorWithRed:0.576 green:0.659 blue:0.72 alpha:1.0]
#define ZK_RED       [UIColor colorWithRed:0.937 green:0.267 blue:0.267 alpha:1.0]
#define ZK_GREEN     [UIColor colorWithRed:0.204 green:0.827 blue:0.6 alpha:1.0]

#pragma mark - view controller

@interface ZKActivationViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UITextField *input;
@property (nonatomic, strong) UIButton *submitButton;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *deviceLabel;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UIVisualEffectView *blur;

- (void)onSubmit;
- (void)onCopyDevice;
- (void)setStatus:(NSString *)text error:(BOOL)error;
- (void)spinnerOn:(BOOL)on;
@end

@implementation ZKActivationViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.82];

    // subtle radial glow
    UIView *glow = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 320)];
    glow.center = self.view.center;
    glow.backgroundColor = [ZK_CYAN colorWithAlphaComponent:0.055];
    glow.layer.cornerRadius = 160;
    glow.userInteractionEnabled = NO;
    [self.view addSubview:glow];

    [self buildCard];
}

- (void)buildCard {
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 340, 400)];
    card.backgroundColor = ZK_CARD;
    card.layer.cornerRadius = 22;
    card.layer.borderWidth = 1;
    card.layer.borderColor = ZK_LINE.CGColor;
    card.layer.shadowColor = [UIColor blackColor].CGColor;
    card.layer.shadowOpacity = 0.55;
    card.layer.shadowRadius = 34;
    card.layer.shadowOffset = CGSizeMake(0, 18);
    card.center = self.view.center;
    [self.view addSubview:card];
    self.card = card;

    // logo
    UILabel *logo = [[UILabel alloc] initWithFrame:CGRectMake((340 - 62) / 2, 30, 62, 62)];
    logo.text = @"Z";
    logo.font = [UIFont systemFontOfSize:30 weight:UIFontWeightHeavy];
    logo.textColor = [UIColor colorWithRed:0.008 green:0.086 blue:0.11 alpha:1.0];
    logo.textAlignment = NSTextAlignmentCenter;
    logo.backgroundColor = ZK_CYAN;
    logo.layer.cornerRadius = 18;
    logo.clipsToBounds = YES;
    logo.layer.shadowColor = [ZK_CYAN colorWithAlphaComponent:0.6].CGColor;
    logo.layer.shadowOpacity = 1;
    logo.layer.shadowRadius = 20;
    logo.layer.shadowOffset = CGSizeZero;
    [card addSubview:logo];

    // title
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(20, 104, 300, 26)];
    title.text = @"ZakaKey";
    title.font = [UIFont systemFontOfSize:20 weight:UIFontWeightBold];
    title.textColor = ZK_TXT;
    title.textAlignment = NSTextAlignmentCenter;
    [card addSubview:title];

    // subtitle
    UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(20, 132, 300, 22)];
    sub.text = ZKLoc(@"أدخل كود التفعيل للمتابعة", @"Enter your activation key to continue");
    sub.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    sub.textColor = ZK_TXT_DIM;
    sub.textAlignment = NSTextAlignmentCenter;
    sub.adjustsFontSizeToFitWidth = YES;
    sub.minimumScaleFactor = 0.8;
    [card addSubview:sub];

    // input
    UITextField *input = [[UITextField alloc] initWithFrame:CGRectMake(24, 176, 292, 50)];
    input.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.45];
    input.layer.cornerRadius = 12;
    input.layer.borderWidth = 1;
    input.layer.borderColor = ZK_LINE.CGColor;
    input.textColor = ZK_CYAN;
    input.font = [UIFont monospacedSystemFontOfSize:15 weight:UIFontWeightSemibold];
    input.textAlignment = NSTextAlignmentCenter;
    input.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
    input.autocorrectionType = UITextAutocorrectionTypeNo;
    input.spellCheckingType = UITextSpellCheckingTypeNo;
    input.clearButtonMode = UITextFieldViewModeWhileEditing;
    input.returnKeyType = UIReturnKeyGo;
    input.delegate = self;
    input.keyboardType = UIKeyboardTypeASCIICapable;
    input.attributedPlaceholder = [[NSAttributedString alloc]
        initWithString:@"ZAKA-XXXX-XXXX-XXXX"
            attributes:@{NSForegroundColorAttributeName: [ZK_TXT_DIM colorWithAlphaComponent:0.55]}];
    // padding
    UIView *pad = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 50)];
    input.leftView = pad;
    input.leftViewMode = UITextFieldViewModeAlways;
    [card addSubview:input];
    self.input = input;

    // button
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.frame = CGRectMake(24, 240, 292, 50);
    [btn setTitle:ZKLoc(@"تفعيل", @"Activate") forState:UIControlStateNormal];
    [btn setTitleColor:[UIColor colorWithRed:0.008 green:0.086 blue:0.11 alpha:1.0] forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    btn.backgroundColor = ZK_CYAN;
    btn.layer.cornerRadius = 12;
    btn.layer.shadowColor = [ZK_CYAN colorWithAlphaComponent:0.45].CGColor;
    btn.layer.shadowOpacity = 1;
    btn.layer.shadowRadius = 18;
    btn.layer.shadowOffset = CGSizeMake(0, 4);
    [btn addTarget:self action:@selector(onSubmit) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:btn];
    self.submitButton = btn;

    // spinner
    UIActivityIndicatorView *spin = [[UIActivityIndicatorView alloc]
        initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    spin.color = [UIColor colorWithRed:0.008 green:0.086 blue:0.11 alpha:1.0];
    spin.center = CGPointMake(292 - 22, 25);
    spin.hidesWhenStopped = YES;
    [btn addSubview:spin];
    self.spinner = spin;

    // status
    UILabel *status = [[UILabel alloc] initWithFrame:CGRectMake(24, 300, 292, 20)];
    status.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    status.textColor = ZK_TXT_DIM;
    status.textAlignment = NSTextAlignmentCenter;
    status.text = @"";
    status.numberOfLines = 2;
    [card addSubview:status];
    self.statusLabel = status;

    // divider
    UIView *divider = [[UIView alloc] initWithFrame:CGRectMake(24, 332, 292, 1)];
    divider.backgroundColor = ZK_LINE;
    [card addSubview:divider];

    // device id
    UILabel *devIcon = [[UILabel alloc] initWithFrame:CGRectMake(24, 348, 22, 18)];
    devIcon.text = @"📱";
    devIcon.font = [UIFont systemFontOfSize:11];
    [card addSubview:devIcon];

    UILabel *dev = [[UILabel alloc] initWithFrame:CGRectMake(46, 348, 216, 18)];
    dev.font = [UIFont monospacedSystemFontOfSize:9.5 weight:UIFontWeightRegular];
    dev.textColor = [ZK_TXT_DIM colorWithAlphaComponent:0.75];
    dev.text = [NSString stringWithFormat:@"%@", [[ZakaKey shared] deviceIdentifier]];
    dev.lineBreakMode = NSLineBreakByTruncatingMiddle;
    [card addSubview:dev];
    self.deviceLabel = dev;

    UIButton *copyBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    copyBtn.frame = CGRectMake(292 - 34, 344, 58, 26);
    [copyBtn setTitle:ZKLoc(@"نسخ", @"Copy") forState:UIControlStateNormal];
    copyBtn.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    [copyBtn setTitleColor:ZK_CYAN forState:UIControlStateNormal];
    [copyBtn addTarget:self action:@selector(onCopyDevice) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:copyBtn];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize screen = self.view.bounds.size;
    CGFloat w = MIN(340.0, screen.width - 40.0);
    CGFloat h = 400.0;
    self.card.frame = CGRectMake((screen.width - w) / 2, (screen.height - h) / 2, w, h);
    // reflow children for the current width
    CGFloat inner = w - 48;
    self.input.frame = CGRectMake(24, 176, inner, 50);
    self.submitButton.frame = CGRectMake(24, 240, inner, 50);
    self.statusLabel.frame = CGRectMake(24, 300, inner, 20);
}

- (void)onSubmit {
    NSString *value = [self.input.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (value.length < 8) {
        [self setStatus:ZKLoc(@"أدخل الكود أولاً", @"Enter a key first") error:YES];
        return;
    }
    [self.input resignFirstResponder];
    self.submitButton.enabled = NO;
    [self spinnerOn:YES];
    [[ZakaKey shared] submitKeyFromUI:value];
}

- (void)onCopyDevice {
    UIPasteboard.generalPasteboard.string = [[ZakaKey shared] deviceIdentifier];
    [self setStatus:ZKLoc(@"تم نسخ معرّف الجهاز", @"Device ID copied") error:NO];
}

- (void)setStatus:(NSString *)text error:(BOOL)error {
    self.statusLabel.text = text;
    self.statusLabel.textColor = error ? ZK_RED : ZK_GREEN;
}

- (void)spinnerOn:(BOOL)on {
    if (on) { [self.spinner startAnimating]; }
    else { [self.spinner stopAnimating]; }
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self onSubmit];
    return YES;
}

@end

#pragma mark - window management

static UIWindow *ZKActivationWindow = nil;
static ZKActivationViewController *ZKActivationVC = nil;

static UIWindowScene *ZKActiveWindowScene(void) {
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]] &&
                scene.activationState == UISceneActivationStateForegroundActive) {
                return (UIWindowScene *)scene;
            }
        }
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                return (UIWindowScene *)scene;
            }
        }
    }
    return nil;
}

void ZKPresentActivationWindow(void) {
    if (ZKActivationWindow) return;

    UIWindow *window = nil;
    if (@available(iOS 13.0, *)) {
        UIWindowScene *scene = ZKActiveWindowScene();
        if (scene) window = [[UIWindow alloc] initWithWindowScene:scene];
    }
    if (!window) {
        window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    }

    ZKActivationViewController *vc = [[ZKActivationViewController alloc] init];
    window.rootViewController = vc;
    window.windowLevel = UIWindowLevelAlert + 100;
    window.backgroundColor = [UIColor clearColor];
    [window makeKeyAndVisible];

    ZKActivationWindow = window;
    ZKActivationVC = vc;
}

void ZKDismissActivationWindow(void) {
    if (!ZKActivationWindow) return;
    [UIView animateWithDuration:0.28 animations:^{
        ZKActivationWindow.alpha = 0;
    } completion:^(BOOL finished) {
        ZKActivationWindow.hidden = YES;
        ZKActivationWindow = nil;
        ZKActivationVC = nil;
    }];
}

void ZKUpdateActivationStatus(NSString *status, BOOL isError) {
    if (!ZKActivationVC) return;

    NSString *text = status;
    UIColor *color = isError ? ZK_RED : ZK_GREEN;

    if ([status isEqualToString:@"checking"]) {
        text = ZKLoc(@"جارٍ التحقق…", @"Checking…");
        color = ZK_TXT_DIM;
        ZKActivationVC.submitButton.enabled = NO;
        [ZKActivationVC.spinner startAnimating];
    } else if ([status isEqualToString:@"ok"]) {
        text = ZKLoc(@"تم التفعيل ✓", @"Activated ✓");
        color = ZK_GREEN;
        [ZKActivationVC.spinner stopAnimating];
    } else if ([status isEqualToString:@"network"]) {
        text = ZKLoc(@"لا يوجد اتصال — تحقّق من الإنترنت", @"No connection — check your internet");
        color = ZK_RED;
        ZKActivationVC.submitButton.enabled = YES;
        [ZKActivationVC.spinner stopAnimating];
    } else if ([status isEqualToString:@"invalid"]) {
        text = ZKLoc(@"الكود غير صحيح", @"Invalid key");
        color = ZK_RED;
        ZKActivationVC.submitButton.enabled = YES;
        [ZKActivationVC.spinner stopAnimating];
    } else if ([status isEqualToString:@"disabled"]) {
        text = ZKLoc(@"هذا الكود معطّل", @"This key has been disabled");
        color = ZK_RED;
        ZKActivationVC.submitButton.enabled = YES;
        [ZKActivationVC.spinner stopAnimating];
    } else if ([status isEqualToString:@"expired"]) {
        text = ZKLoc(@"انتهت صلاحية الكود", @"This key has expired");
        color = ZK_RED;
        ZKActivationVC.submitButton.enabled = YES;
        [ZKActivationVC.spinner stopAnimating];
    } else if ([status isEqualToString:@"device_mismatch"]) {
        text = ZKLoc(@"هذا الكود مربوط بجهاز آخر", @"Key is bound to another device");
        color = ZK_RED;
        ZKActivationVC.submitButton.enabled = YES;
        [ZKActivationVC.spinner stopAnimating];
    }

    ZKActivationVC.statusLabel.text = text;
    ZKActivationVC.statusLabel.textColor = color;
}
