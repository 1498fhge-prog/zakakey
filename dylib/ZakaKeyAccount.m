//
//  ZakaKeyAccount.m
//  ZakaKey — Subscription / Account panel
//
//  Reads the activated license and renders a live countdown:
//      DAYS   HRS   MIN   SEC
//  matching the mod-menu account tab (dark + neon cyan).
//
//  Opened by the small floating badge, or right after activation.
//

#import "ZakaKey.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

#define ZKA_CYAN      [UIColor colorWithRed:0.13 green:0.83 blue:0.93 alpha:1.0]
#define ZKA_CYAN_SOFT [UIColor colorWithRed:0.13 green:0.83 blue:0.93 alpha:0.55]
#define ZKA_BG        [UIColor colorWithRed:0.031 green:0.055 blue:0.078 alpha:1.0]
#define ZKA_CARD      [UIColor colorWithRed:0.047 green:0.082 blue:0.114 alpha:1.0]
#define ZKA_BOX       [UIColor colorWithRed:0.055 green:0.106 blue:0.145 alpha:1.0]
#define ZKA_LINE      [UIColor colorWithRed:0.098 green:0.169 blue:0.224 alpha:1.0]
#define ZKA_TXT       [UIColor colorWithRed:0.91 green:0.957 blue:0.973 alpha:1.0]
#define ZKA_DIM       [UIColor colorWithRed:0.49 green:0.58 blue:0.64 alpha:1.0]
#define ZKA_GREEN     [UIColor colorWithRed:0.204 green:0.827 blue:0.6 alpha:1.0]
#define ZKA_RED       [UIColor colorWithRed:0.937 green:0.267 blue:0.267 alpha:1.0]

static const CGFloat ZKA_W = 340.0;
static const CGFloat ZKA_H = 560.0;

#pragma mark - helpers

static UILabel *ZKAMakeLabel(CGRect frame, UIFont *font, UIColor *color, NSString *text) {
    UILabel *l = [[UILabel alloc] initWithFrame:frame];
    l.font = font;
    l.textColor = color;
    l.text = text ?: @"";
    l.textAlignment = NSTextAlignmentCenter;
    l.adjustsFontSizeToFitWidth = YES;
    l.minimumScaleFactor = 0.6;
    l.backgroundColor = [UIColor clearColor];
    return l;
}

static UIButton *ZKAMakeButton(CGRect frame, NSString *title, BOOL primary) {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = frame;
    [b setTitle:title forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
    [b setTitleColor:(primary ? ZKA_CYAN : ZKA_TXT) forState:UIControlStateNormal];
    b.backgroundColor = primary ? [ZKA_CYAN colorWithAlphaComponent:0.10] : ZKA_BOX;
    b.layer.cornerRadius = 10;
    b.layer.borderWidth = 1;
    b.layer.borderColor = (primary ? ZKA_CYAN_SOFT : ZKA_LINE).CGColor;
    return b;
}

static NSString *ZKATwoDigits(long long v) {
    return [NSString stringWithFormat:@"%02lld", v];
}

static NSString *ZKADateString(NSDate *date) {
    if (!date) return @"—";
    NSDateFormatter *df = [[NSDateFormatter alloc] init];
    df.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    df.dateFormat = @"yyyy-MM-dd  HH:mm";
    return [df stringFromDate:date];
}

#pragma mark - account view controller

@interface ZKAccountViewController : UIViewController
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UILabel *dayVal;
@property (nonatomic, strong) UILabel *hrVal;
@property (nonatomic, strong) UILabel *minVal;
@property (nonatomic, strong) UILabel *secVal;
@property (nonatomic, strong) UILabel *keyLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *expiresLabel;
@property (nonatomic, strong) UILabel *planLabel;
@property (nonatomic, strong) UILabel *deviceLabel;
@property (nonatomic, strong) UIView *statusDot;
@property (nonatomic, strong) UIButton *refreshButton;
@property (nonatomic, strong) NSTimer *timer;
@end

@implementation ZKAccountViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.55];
    [self buildCard];
    [self reloadValues];
    self.timer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                  target:self
                                                selector:@selector(onTick:)
                                                userInfo:nil
                                                 repeats:YES];
    [[NSRunLoop mainRunLoop] addTimer:self.timer forMode:NSRunLoopCommonModes];
}

- (void)dealloc {
    [_timer invalidate];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize screen = self.view.bounds.size;
    CGFloat scale = MIN(1.0, MIN((screen.width - 24.0) / ZKA_W, (screen.height - 24.0) / ZKA_H));
    self.card.transform = CGAffineTransformMakeScale(scale, scale);
    self.card.center = CGPointMake(screen.width / 2.0, screen.height / 2.0);
}

- (UIView *)makeValueBoxAtX:(CGFloat)x {
    UIView *box = [[UIView alloc] initWithFrame:CGRectMake(x, 84, 70, 64)];
    box.backgroundColor = ZKA_BOX;
    box.layer.cornerRadius = 10;
    box.layer.borderWidth = 1;
    box.layer.borderColor = ZKA_LINE.CGColor;

    UILabel *val = ZKAMakeLabel(CGRectMake(0, 8, 70, 30),
                                [UIFont systemFontOfSize:22 weight:UIFontWeightHeavy],
                                ZKA_TXT,
                                @"00");
    val.tag = 1001;
    [box addSubview:val];
    return box;
}

- (UILabel *)valueLabelOfBox:(UIView *)box {
    return (UILabel *)[box viewWithTag:1001];
}

- (void)buildCard {
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(0, 0, ZKA_W, ZKA_H)];
    card.backgroundColor = ZKA_CARD;
    card.layer.cornerRadius = 22;
    card.layer.borderWidth = 1;
    card.layer.borderColor = ZKA_LINE.CGColor;
    card.layer.shadowColor = [UIColor blackColor].CGColor;
    card.layer.shadowOpacity = 0.6;
    card.layer.shadowRadius = 30;
    card.layer.shadowOffset = CGSizeMake(0, 16);
    [self.view addSubview:card];
    self.card = card;

    // ── close ───────────────────────────────────────────────────────────
    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(ZKA_W - 46, 12, 34, 34);
    [close setTitle:@"✕" forState:UIControlStateNormal];
    close.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [close setTitleColor:ZKA_RED forState:UIControlStateNormal];
    [close addTarget:self action:@selector(onClose) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:close];

    // ── tab strip (visual, matches the menu) ────────────────────────────
    NSArray *tabs = @[@"ESP", @"AutoPlay", @"Queue", @"Skins", @"Account"];
    CGFloat tabW = 288.0 / tabs.count;
    for (NSUInteger i = 0; i < tabs.count; i++) {
        BOOL on = (i == tabs.count - 1);
        UILabel *tab = ZKAMakeLabel(CGRectMake(26 + tabW * i, 20, tabW, 14),
                                    [UIFont systemFontOfSize:8.5 weight:UIFontWeightBold],
                                    on ? ZKA_CYAN : [ZKA_DIM colorWithAlphaComponent:0.65],
                                    tabs[i]);
        tab.textAlignment = NSTextAlignmentCenter;
        [card addSubview:tab];
        if (on) {
            UIView *underline = [[UIView alloc] initWithFrame:CGRectMake(26 + tabW * i + 6, 40, tabW - 12, 2)];
            underline.backgroundColor = ZKA_CYAN;
            underline.layer.cornerRadius = 1;
            [card addSubview:underline];
        }
    }
    UIView *topLine = [[UIView alloc] initWithFrame:CGRectMake(0, 52, ZKA_W, 1)];
    topLine.backgroundColor = ZKA_LINE;
    [card addSubview:topLine];

    // ── title ───────────────────────────────────────────────────────────
    UILabel *title = ZKAMakeLabel(CGRectMake(20, 64, ZKA_W - 40, 14),
                                  [UIFont systemFontOfSize:10.5 weight:UIFontWeightBold],
                                  ZKA_CYAN,
                                  @"SUBSCRIPTION EXPIRES IN");
    title.attributedText = [[NSAttributedString alloc] initWithString:@"SUBSCRIPTION EXPIRES IN"
        attributes:@{NSKernAttributeName: @0.8,
                     NSForegroundColorAttributeName: ZKA_CYAN,
                     NSFontAttributeName: [UIFont systemFontOfSize:10.5 weight:UIFontWeightBold]}];
    [card addSubview:title];

    // ── countdown boxes ─────────────────────────────────────────────────
    NSArray *units = @[@"DAYS", @"HRS", @"MIN", @"SEC"];
    for (NSUInteger i = 0; i < units.count; i++) {
        CGFloat x = 18 + i * 78;     // 70 wide + 8 gap
        UIView *box = [self makeValueBoxAtX:x];
        UILabel *unit = ZKAMakeLabel(CGRectMake(0, 40, 70, 12),
                                     [UIFont systemFontOfSize:8.5 weight:UIFontWeightBold],
                                     [ZKA_CYAN colorWithAlphaComponent:0.8],
                                     units[i]);
        unit.attributedText = [[NSAttributedString alloc] initWithString:units[i]
            attributes:@{NSKernAttributeName: @0.7,
                         NSForegroundColorAttributeName: [ZKA_CYAN colorWithAlphaComponent:0.8],
                         NSFontAttributeName: [UIFont systemFontOfSize:8.5 weight:UIFontWeightBold]}];
        [box addSubview:unit];
        [card addSubview:box];

        UILabel *v = [self valueLabelOfBox:box];
        if (i == 0) self.dayVal = v;
        else if (i == 1) self.hrVal = v;
        else if (i == 2) self.minVal = v;
        else self.secVal = v;
    }

    // ── avatar ──────────────────────────────────────────────────────────
    UIView *avatar = [[UIView alloc] initWithFrame:CGRectMake((ZKA_W - 76) / 2.0, 168, 76, 76)];
    avatar.backgroundColor = [ZKA_CYAN colorWithAlphaComponent:0.10];
    avatar.layer.cornerRadius = 38;
    avatar.layer.borderWidth = 1.5;
    avatar.layer.borderColor = ZKA_CYAN.CGColor;
    avatar.layer.shadowColor = [ZKA_CYAN colorWithAlphaComponent:0.55].CGColor;
    avatar.layer.shadowOpacity = 1;
    avatar.layer.shadowRadius = 18;
    avatar.layer.shadowOffset = CGSizeZero;
    [card addSubview:avatar];

    if (@available(iOS 13.0, *)) {
        UIImageView *person = [[UIImageView alloc] initWithImage:
            [UIImage systemImageNamed:@"person.fill"]];
        person.frame = CGRectMake(22, 22, 32, 32);
        person.tintColor = ZKA_CYAN;
        person.contentMode = UIViewContentModeScaleAspectFit;
        [avatar addSubview:person];
    } else {
        UILabel *person = ZKAMakeLabel(CGRectMake(0, 0, 76, 76),
                                       [UIFont systemFontOfSize:30 weight:UIFontWeightRegular],
                                       ZKA_CYAN, @"👤");
        [avatar addSubview:person];
    }

    // ── key ─────────────────────────────────────────────────────────────
    self.keyLabel = ZKAMakeLabel(CGRectMake(20, 254, ZKA_W - 40, 16),
                                 [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightMedium],
                                 [ZKA_TXT colorWithAlphaComponent:0.85],
                                 @"—");
    [card addSubview:self.keyLabel];

    // ── status ──────────────────────────────────────────────────────────
    UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 7, 7)];
    dot.backgroundColor = ZKA_GREEN;
    dot.layer.cornerRadius = 3.5;
    [card addSubview:dot];
    self.statusDot = dot;

    self.statusLabel = ZKAMakeLabel(CGRectMake(0, 276, 120, 14),
                                    [UIFont systemFontOfSize:10 weight:UIFontWeightBold],
                                    ZKA_GREEN, @"ACTIVE");
    self.statusLabel.textAlignment = NSTextAlignmentLeft;
    [card addSubview:self.statusLabel];

    // center dot + label as a pair
    CGSize txtSize = [@"LIFETIME" sizeWithAttributes:@{NSFontAttributeName: self.statusLabel.font}];
    CGFloat pair = 7 + 6 + txtSize.width + 10;
    dot.frame = CGRectMake((ZKA_W - pair) / 2.0 + 2, 282, 7, 7);
    self.statusLabel.frame = CGRectMake(CGRectGetMaxX(dot.frame) + 6, 276, txtSize.width + 12, 14);

    // ── info rows ───────────────────────────────────────────────────────
    UIView *divider = [[UIView alloc] initWithFrame:CGRectMake(18, 302, ZKA_W - 36, 1)];
    divider.backgroundColor = ZKA_LINE;
    [card addSubview:divider];

    UILabel *expTitle = ZKAMakeLabel(CGRectMake(18, 314, 120, 14),
                                     [UIFont systemFontOfSize:9 weight:UIFontWeightBold],
                                     ZKA_DIM, @"EXPIRES");
    expTitle.textAlignment = NSTextAlignmentLeft;
    [expTitle setAttributedText:[[NSAttributedString alloc] initWithString:@"EXPIRES"
        attributes:@{NSKernAttributeName: @0.6, NSForegroundColorAttributeName: ZKA_DIM,
                     NSFontAttributeName: [UIFont systemFontOfSize:9 weight:UIFontWeightBold]}]];
    [card addSubview:expTitle];

    self.expiresLabel = ZKAMakeLabel(CGRectMake(ZKA_W - 200, 312, 182, 16),
                                     [UIFont monospacedSystemFontOfSize:10 weight:UIFontWeightRegular],
                                     ZKA_TXT, @"—");
    self.expiresLabel.textAlignment = NSTextAlignmentRight;
    [card addSubview:self.expiresLabel];

    UILabel *planTitle = ZKAMakeLabel(CGRectMake(18, 338, 120, 14),
                                      [UIFont systemFontOfSize:9 weight:UIFontWeightBold],
                                      ZKA_DIM, @"PLAN");
    planTitle.textAlignment = NSTextAlignmentLeft;
    [planTitle setAttributedText:[[NSAttributedString alloc] initWithString:@"PLAN"
        attributes:@{NSKernAttributeName: @0.6, NSForegroundColorAttributeName: ZKA_DIM,
                     NSFontAttributeName: [UIFont systemFontOfSize:9 weight:UIFontWeightBold]}]];
    [card addSubview:planTitle];

    self.planLabel = ZKAMakeLabel(CGRectMake(ZKA_W - 200, 336, 182, 16),
                                  [UIFont systemFontOfSize:10.5 weight:UIFontWeightSemibold],
                                  ZKA_TXT, @"—");
    self.planLabel.textAlignment = NSTextAlignmentRight;
    [card addSubview:self.planLabel];

    // ── buttons ─────────────────────────────────────────────────────────
    UIButton *tg = ZKAMakeButton(CGRectMake(18, 366, 148, 42), @"✈  Telegram Channel", YES);
    [tg addTarget:self action:@selector(onTelegram) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:tg];

    UIButton *copy = ZKAMakeButton(CGRectMake(174, 366, 148, 42), @"⧉  Copy Device ID", NO);
    [copy addTarget:self action:@selector(onCopyDevice) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:copy];

    UIButton *refresh = ZKAMakeButton(CGRectMake(18, 414, ZKA_W - 36, 42), @"⟳  Refresh License", YES);
    [refresh addTarget:self action:@selector(onRefresh) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:refresh];
    self.refreshButton = refresh;

    // ── footer ──────────────────────────────────────────────────────────
    UIView *bottomLine = [[UIView alloc] initWithFrame:CGRectMake(18, 474, ZKA_W - 36, 1)];
    bottomLine.backgroundColor = ZKA_LINE;
    [card addSubview:bottomLine];

    UILabel *foot = ZKAMakeLabel(CGRectMake(18, 488, ZKA_W - 36, 14),
                                 [UIFont systemFontOfSize:9 weight:UIFontWeightSemibold],
                                 [ZKA_DIM colorWithAlphaComponent:0.9],
                                 @"ZakaKey • License System");
    [card addSubview:foot];

    self.deviceLabel = ZKAMakeLabel(CGRectMake(18, 508, ZKA_W - 36, 14),
                                    [UIFont monospacedSystemFontOfSize:8 weight:UIFontWeightRegular],
                                    [ZKA_DIM colorWithAlphaComponent:0.7],
                                    [[ZakaKey shared] deviceIdentifier]);
    self.deviceLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
    [card addSubview:self.deviceLabel];

    UILabel *hint = ZKAMakeLabel(CGRectMake(18, 528, ZKA_W - 36, 12),
                                 [UIFont systemFontOfSize:8 weight:UIFontWeightRegular],
                                 [ZKA_DIM colorWithAlphaComponent:0.45],
                                 @"Tap the floating Z badge any time to reopen this panel.");
    [card addSubview:hint];
}

#pragma mark live values

- (void)reloadValues {
    ZakaKey *zk = [ZakaKey shared];

    self.keyLabel.text = [zk maskedLicenseKey];
    self.expiresLabel.text = ZKADateString([zk licenseExpiryDate]);
    self.deviceLabel.text = [zk deviceIdentifier];

    NSInteger plan = [zk licensePlanDays];
    if ([zk isLifetimeLicense]) {
        self.planLabel.text = @"LIFETIME";
    } else if (plan > 0) {
        self.planLabel.text = [NSString stringWithFormat:@"%ld DAYS", (long)plan];
    } else {
        self.planLabel.text = @"CUSTOM";
    }

    [self onTick:nil];
}

- (void)onTick:(NSTimer *)timer {
    ZakaKey *zk = [ZakaKey shared];
    BOOL active = [zk isActivated];
    NSTimeInterval rem = [zk secondsRemaining];

    if (active && rem < 0) {                       // lifetime
        self.dayVal.text = @"∞";
        self.hrVal.text = @"∞";
        self.minVal.text = @"∞";
        self.secVal.text = @"∞";
        [self setStatus:@"LIFETIME" color:ZKA_CYAN];
        return;
    }

    if (!active || rem <= 0) {
        self.dayVal.text = @"00";
        self.hrVal.text = @"00";
        self.minVal.text = @"00";
        self.secVal.text = @"00";
        [self setStatus:@"EXPIRED" color:ZKA_RED];
        return;
    }

    long long total = (long long)rem;
    long long d = total / 86400;
    long long h = (total % 86400) / 3600;
    long long m = (total % 3600) / 60;
    long long s = total % 60;

    self.dayVal.text = [NSString stringWithFormat:@"%lld", d];
    self.hrVal.text = ZKATwoDigits(h);
    self.minVal.text = ZKATwoDigits(m);
    self.secVal.text = ZKATwoDigits(s);

    [self setStatus:@"ACTIVE" color:ZKA_GREEN];
}

- (void)setStatus:(NSString *)text color:(UIColor *)color {
    self.statusLabel.text = text;
    self.statusLabel.textColor = color;
    self.statusDot.backgroundColor = color;

    CGSize txtSize = [text sizeWithAttributes:@{NSFontAttributeName: self.statusLabel.font}];
    CGFloat w = MAX(txtSize.width, 30) + 12;
    CGFloat pair = 7 + 6 + w;
    self.statusDot.frame = CGRectMake((ZKA_W - pair) / 2.0 + 2, 282, 7, 7);
    self.statusLabel.frame = CGRectMake(CGRectGetMaxX(self.statusDot.frame) + 6, 276, w, 14);
}

#pragma mark actions

- (void)onClose {
    [self.timer invalidate];
    self.timer = nil;
    ZKDismissAccountPanel();
}

- (void)onCopyDevice {
    UIPasteboard.generalPasteboard.string = [[ZakaKey shared] deviceIdentifier];
    self.planLabel.text = @"COPIED ✓";
}

- (void)onTelegram {
    NSURL *url = [NSURL URLWithString:@"https://t.me/zakanews3"];
    if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

- (void)onRefresh {
    self.refreshButton.enabled = NO;
    [self.refreshButton setTitle:@"⟳  Checking…" forState:UIControlStateNormal];
    [[ZakaKey shared] refreshLicenseOnline:^(BOOL ok) {
        self.refreshButton.enabled = YES;
        [self.refreshButton setTitle:(ok ? @"⟳  License is valid ✓" : @"⟳  Check failed — tap to retry")
                            forState:UIControlStateNormal];
        [self reloadValues];
    }];
}

@end

#pragma mark - window management

static UIWindow *ZKAccountWindow = nil;
static ZKAccountViewController *ZKAccountVC = nil;

static UIWindowScene *ZKAccountScene(void) {
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]] &&
                scene.activationState == UISceneActivationStateForegroundActive) {
                return (UIWindowScene *)scene;
            }
        }
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) return (UIWindowScene *)scene;
        }
    }
    return nil;
}

void ZKPresentAccountPanel(void) {
    if (ZKAccountWindow) return;

    UIWindow *window = nil;
    if (@available(iOS 13.0, *)) {
        UIWindowScene *scene = ZKAccountScene();
        if (scene) window = [[UIWindow alloc] initWithWindowScene:scene];
    }
    if (!window) window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];

    ZKAccountViewController *vc = [[ZKAccountViewController alloc] init];
    window.rootViewController = vc;
    window.windowLevel = UIWindowLevelAlert + 90;
    window.backgroundColor = [UIColor clearColor];
    [window makeKeyAndVisible];

    ZKAccountWindow = window;
    ZKAccountVC = vc;
}

void ZKDismissAccountPanel(void) {
    if (!ZKAccountWindow) return;
    UIWindow *w = ZKAccountWindow;
    ZKAccountWindow = nil;
    ZKAccountVC = nil;
    [UIView animateWithDuration:0.22 animations:^{
        w.alpha = 0;
    } completion:^(BOOL finished) {
        w.hidden = YES;
    }];
}

void ZKReloadAccountPanel(void) {
    if (!ZKAccountVC) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        [ZKAccountVC reloadValues];
    });
}

#pragma mark - floating badge

@interface ZKLicenseBadge : UIButton
@property (nonatomic, assign) BOOL dragged;
@property (nonatomic, assign) CGPoint originStart;
- (void)onTap;
@end

@implementation ZKLicenseBadge

- (void)onTap {
    if (self.dragged) { self.dragged = NO; return; }
    ZKPresentAccountPanel();
}

- (void)handlePan:(UIPanGestureRecognizer *)g {
    UIWindow *w = self.window;
    if (!w) return;
    CGPoint t = [g translationInView:nil];

    if (g.state == UIGestureRecognizerStateBegan) {
        self.dragged = NO;
        self.originStart = w.frame.origin;
    } else if (g.state == UIGestureRecognizerStateChanged) {
        if (fabs(t.x) > 4 || fabs(t.y) > 4) self.dragged = YES;
        w.frame = CGRectMake(self.originStart.x + t.x, self.originStart.y + t.y, w.frame.size.width, w.frame.size.height);
    } else if (g.state == UIGestureRecognizerStateEnded ||
               g.state == UIGestureRecognizerStateCancelled) {
        // keep it on screen
        CGRect screen = [UIScreen mainScreen].bounds;
        CGRect f = w.frame;
        f.origin.x = MAX(4, MIN(f.origin.x, screen.size.width - f.size.width - 4));
        f.origin.y = MAX(4, MIN(f.origin.y, screen.size.height - f.size.height - 4));
        [UIView animateWithDuration:0.16 animations:^{ w.frame = f; }];
        [[NSUserDefaults standardUserDefaults] setObject:NSStringFromCGPoint(f.origin)
                                                  forKey:@"com.zakakey.badge.origin"];
        [[NSUserDefaults standardUserDefaults] synchronize];
    }
}

@end

static UIWindow *ZKBadgeWindow = nil;

void ZKShowLicenseWidget(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (ZKBadgeWindow) return;

        UIWindow *window = nil;
        if (@available(iOS 13.0, *)) {
            UIWindowScene *scene = ZKAccountScene();
            if (scene) window = [[UIWindow alloc] initWithWindowScene:scene];
        }
        if (!window) window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 44, 44)];

        CGRect screen = [UIScreen mainScreen].bounds;
        CGPoint origin = CGPointMake(screen.size.width - 52, screen.size.height * 0.42);
        NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:@"com.zakakey.badge.origin"];
        if (saved.length) {
            CGPoint p = CGPointFromString(saved);
            if (p.x > 0 && p.y > 0) origin = p;
        }

        window.frame = CGRectMake(origin.x, origin.y, 44, 44);
        window.windowLevel = UIWindowLevelAlert - 1;
        window.backgroundColor = [UIColor clearColor];
        window.rootViewController = [[UIViewController alloc] init];

        ZKLicenseBadge *badge = [ZKLicenseBadge buttonWithType:UIButtonTypeCustom];
        badge.frame = CGRectMake(0, 0, 44, 44);
        badge.backgroundColor = [UIColor colorWithRed:0.031 green:0.075 blue:0.098 alpha:0.85];
        badge.layer.cornerRadius = 22;
        badge.layer.borderWidth = 1.5;
        badge.layer.borderColor = ZKA_CYAN_SOFT.CGColor;
        badge.layer.shadowColor = [ZKA_CYAN colorWithAlphaComponent:0.5].CGColor;
        badge.layer.shadowOpacity = 1;
        badge.layer.shadowRadius = 10;
        badge.layer.shadowOffset = CGSizeZero;
        [badge setTitle:@"Z" forState:UIControlStateNormal];
        [badge setTitleColor:ZKA_CYAN forState:UIControlStateNormal];
        badge.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightHeavy];
        [badge addTarget:badge action:@selector(onTap) forControlEvents:UIControlEventTouchUpInside];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:badge action:@selector(handlePan:)];
        [badge addGestureRecognizer:pan];

        window.rootViewController.view.backgroundColor = [UIColor clearColor];
        [window.rootViewController.view addSubview:badge];
        window.hidden = NO;

        ZKBadgeWindow = window;
    });
}
