//
//  ZakaKeyAccount.m
//  ZakaKey — Subscription / Account panel
//
//  Visual match of the mod-menu "Account" tab:
//      • top tab strip with icons (ESP / AutoPlay / Queue / Skins / Account)
//      • "SUBSCRIPTION EXPIRES IN" + live  DAYS HRS MIN SEC  countdown
//      • glowing avatar, masked key, ACTIVE status
//      • stacked action rows (Telegram / Reseller / Refresh / Expires / Plan)
//
//  Opened by the floating Z badge, or right after activation.
//

#import "ZakaKey.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

#define ZKA_CYAN        [UIColor colorWithRed:0.13 green:0.83 blue:0.93 alpha:1.0]
#define ZKA_CYAN_SOFT   [UIColor colorWithRed:0.13 green:0.83 blue:0.93 alpha:0.55]
#define ZKA_CYAN_FAINT  [UIColor colorWithRed:0.13 green:0.83 blue:0.93 alpha:0.16]
#define ZKA_BG          [UIColor colorWithRed:0.020 green:0.043 blue:0.063 alpha:1.0]
#define ZKA_CARD        [UIColor colorWithRed:0.031 green:0.063 blue:0.086 alpha:0.985]
#define ZKA_BOX         [UIColor colorWithRed:0.043 green:0.086 blue:0.118 alpha:1.0]
#define ZKA_ROW         [UIColor colorWithRed:0.039 green:0.078 blue:0.106 alpha:1.0]
#define ZKA_LINE        [UIColor colorWithRed:0.098 green:0.180 blue:0.235 alpha:1.0]
#define ZKA_TXT         [UIColor colorWithRed:0.906 green:0.953 blue:0.973 alpha:1.0]
#define ZKA_UNIT        [UIColor colorWithRed:0.478 green:0.596 blue:0.643 alpha:1.0]
#define ZKA_DIM         [UIColor colorWithRed:0.443 green:0.529 blue:0.588 alpha:1.0]
#define ZKA_AMBER       [UIColor colorWithRed:0.976 green:0.780 blue:0.298 alpha:1.0]
#define ZKA_GREEN       [UIColor colorWithRed:0.204 green:0.827 blue:0.600 alpha:1.0]
#define ZKA_RED         [UIColor colorWithRed:0.937 green:0.267 blue:0.267 alpha:1.0]

static const CGFloat ZKA_COLUMN_MAX = 430.0;

#pragma mark - helpers

static UILabel *ZKALabel(UIFont *font, UIColor *color, NSString *text, NSTextAlignment align) {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectZero];
    l.font = font;
    l.textColor = color;
    l.text = text ?: @"";
    l.textAlignment = align;
    l.backgroundColor = [UIColor clearColor];
    l.adjustsFontSizeToFitWidth = YES;
    l.minimumScaleFactor = 0.6;
    l.lineBreakMode = NSLineBreakByTruncatingTail;
    return l;
}

static UIImage *ZKASymbol(NSString *name, CGFloat size, CGFloat weight, UIColor *tint) {
    if (@available(iOS 13.0, *)) {
        UIImageSymbolConfiguration *cfg =
            [UIImageSymbolConfiguration configurationWithPointSize:size
                                                            weight:(UIImageSymbolWeight)weight];
        UIImage *img = [UIImage systemImageNamed:name withConfiguration:cfg];
        if (img && tint) return [img imageWithTintColor:tint renderingMode:UIImageRenderingModeAlwaysOriginal];
        return img;
    }
    return nil;
}

static NSString *ZKATwoDigits(long long v) {
    return [NSString stringWithFormat:@"%02lld", v];
}

static NSString *ZKADateString(NSDate *date) {
    if (!date) return @"LIFETIME";
    NSDateFormatter *df = [[NSDateFormatter alloc] init];
    df.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    df.dateFormat = @"yyyy-MM-dd  HH:mm";
    return [df stringFromDate:date];
}

#pragma mark - action button (icon + title [+ value] [+ chevron])

typedef NS_ENUM(NSInteger, ZKABtnStyle) {
    ZKABtnStyleOutline = 0,   // cyan tinted — "Telegram Channel"
    ZKABtnStyleFilled,        // dark filled   — "Refresh License"
    ZKABtnStyleRow            // dark row w/ right value — "Language  English"
};

@interface ZKActionButton : UIControl
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *textLabel;
@property (nonatomic, strong) UILabel *valueLabel;
@property (nonatomic, strong) UIImageView *chevronView;
@property (nonatomic, assign) ZKABtnStyle btnStyle;
- (instancetype)initWithIcon:(NSString *)iconName
                       title:(NSString *)title
                       style:(ZKABtnStyle)style;
- (void)setValueText:(NSString *)value;
- (void)showChevron:(BOOL)show;
@end

@implementation ZKActionButton

- (instancetype)initWithIcon:(NSString *)iconName
                       title:(NSString *)title
                       style:(ZKABtnStyle)style {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    _btnStyle = style;
    BOOL outline = (style == ZKABtnStyleOutline);

    self.backgroundColor = outline ? [ZKA_CYAN colorWithAlphaComponent:0.09] : ZKA_ROW;
    self.layer.cornerRadius = 10.0;
    self.layer.borderWidth = 1.0;
    self.layer.borderColor = (outline ? [ZKA_CYAN colorWithAlphaComponent:0.50] : ZKA_LINE).CGColor;

    _iconView = [[UIImageView alloc] initWithImage:ZKASymbol(iconName, 14.0, 6.0, ZKA_CYAN)];
    _iconView.contentMode = UIViewContentModeScaleAspectFit;
    _iconView.userInteractionEnabled = NO;
    [self addSubview:_iconView];

    _textLabel = ZKALabel([UIFont systemFontOfSize:13.0 weight:UIFontWeightSemibold],
                          outline ? ZKA_CYAN : ZKA_TXT, title, NSTextAlignmentLeft);
    _textLabel.userInteractionEnabled = NO;
    [self addSubview:_textLabel];

    _valueLabel = ZKALabel([UIFont systemFontOfSize:12.0 weight:UIFontWeightMedium],
                           ZKA_CYAN, @"", NSTextAlignmentRight);
    _valueLabel.hidden = YES;
    _valueLabel.userInteractionEnabled = NO;
    [self addSubview:_valueLabel];

    _chevronView = [[UIImageView alloc] initWithImage:
                    ZKASymbol(@"chevron.right", 12.0, 6.0, [ZKA_DIM colorWithAlphaComponent:0.85])];
    _chevronView.contentMode = UIViewContentModeScaleAspectFit;
    _chevronView.hidden = YES;
    _chevronView.userInteractionEnabled = NO;
    [self addSubview:_chevronView];

    return self;
}

- (void)setValueText:(NSString *)value {
    self.valueLabel.text = value ?: @"";
    self.valueLabel.hidden = (value.length == 0);
    [self setNeedsLayout];
}

- (void)showChevron:(BOOL)show {
    self.chevronView.hidden = !show;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];

    CGFloat h = self.bounds.size.height;
    CGFloat w = self.bounds.size.width;

    self.iconView.frame = CGRectMake(14.0, (h - 17.0) / 2.0, 17.0, 17.0);

    CGFloat right = w - 14.0;
    if (!self.chevronView.hidden) {
        self.chevronView.frame = CGRectMake(w - 22.0, (h - 13.0) / 2.0, 9.0, 13.0);
        right -= 16.0;
    }

    if (!self.valueLabel.hidden) {
        CGSize fit = [self.valueLabel sizeThatFits:CGSizeMake(w * 0.55, h)];
        CGFloat vw = MIN(fit.width + 2.0, w * 0.55);
        self.valueLabel.frame = CGRectMake(right - vw, 0.0, vw, h);
        right -= (vw + 8.0);
    }

    CGFloat tx = 14.0 + 17.0 + 9.0;
    self.textLabel.frame = CGRectMake(tx, 0.0, MAX(0.0, right - tx), h);
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.12 animations:^{
        self.alpha = highlighted ? 0.55 : 1.0;
    }];
}

@end

#pragma mark - account view controller

@interface ZKAccountViewController : UIViewController <UIScrollViewDelegate>
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UIView *scrollBar;

@property (nonatomic, strong) NSArray<UIImageView *> *tabIcons;
@property (nonatomic, strong) NSArray<UILabel *> *tabLabels;
@property (nonatomic, strong) UIView *tabUnderline;

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIView *titleLine;
@property (nonatomic, strong) NSArray<UIView *> *boxes;
@property (nonatomic, strong) NSArray<UILabel *> *boxValues;
@property (nonatomic, strong) NSArray<UILabel *> *boxUnits;

@property (nonatomic, strong) UIView *avatar;
@property (nonatomic, strong) UIImageView *avatarIcon;
@property (nonatomic, strong) UILabel *keyLabel;
@property (nonatomic, strong) UIStackView *statusStack;
@property (nonatomic, strong) UIView *statusDot;
@property (nonatomic, strong) UILabel *statusLabel;

@property (nonatomic, strong) ZKActionButton *btnTelegram;
@property (nonatomic, strong) ZKActionButton *btnReseller;
@property (nonatomic, strong) ZKActionButton *btnRefresh;
@property (nonatomic, strong) ZKActionButton *btnExpires;
@property (nonatomic, strong) ZKActionButton *btnPlan;
@property (nonatomic, strong) UILabel *footLabel;

@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, assign) CGFloat statusY;
@property (nonatomic, assign) CGFloat contentX;
@property (nonatomic, assign) CGFloat contentW;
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
    _timer = nil;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutCard];
}

#pragma mark build

- (void)buildCard {
    UIView *card = [[UIView alloc] initWithFrame:CGRectZero];
    card.backgroundColor = ZKA_CARD;
    card.layer.cornerRadius = 22.0;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = ZKA_LINE.CGColor;
    card.layer.shadowColor = [UIColor blackColor].CGColor;
    card.layer.shadowOpacity = 0.55;
    card.layer.shadowRadius = 26.0;
    card.layer.shadowOffset = CGSizeMake(0, 14);
    card.clipsToBounds = NO;
    [self.view addSubview:card];
    self.card = card;

    UITapGestureRecognizer *bgTap =
        [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onBackdropTap:)];
    [self.view addGestureRecognizer:bgTap];

    // ── close ───────────────────────────────────────────────────────────
    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    [close setTitle:@"✕" forState:UIControlStateNormal];
    close.titleLabel.font = [UIFont systemFontOfSize:17.0 weight:UIFontWeightSemibold];
    [close setTitleColor:ZKA_RED forState:UIControlStateNormal];
    [close addTarget:self action:@selector(onClose) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:close];
    close.tag = 9001;

    // ── tab strip ───────────────────────────────────────────────────────
    NSArray *tabs = @[@[@"paintpalette.fill", @"ESP"],
                      @[@"gearshape.fill", @"AutoPlay"],
                      @[@"list.bullet", @"Queue"],
                      @[@"flame.fill", @"Skins"],
                      @[@"person.crop.circle.fill", @"Account"]];

    NSMutableArray *icons = [NSMutableArray array];
    NSMutableArray *labels = [NSMutableArray array];

    for (NSUInteger i = 0; i < tabs.count; i++) {
        BOOL on = (i == tabs.count - 1);
        UIColor *tint = on ? ZKA_CYAN : [ZKA_DIM colorWithAlphaComponent:0.55];

        UIImageView *iv = [[UIImageView alloc] initWithImage:ZKASymbol(tabs[i][0], 16.0, 6.0, tint)];
        iv.contentMode = UIViewContentModeScaleAspectFit;
        [card addSubview:iv];
        [icons addObject:iv];

        UILabel *lb = ZKALabel([UIFont systemFontOfSize:10.5 weight:UIFontWeightSemibold],
                               on ? ZKA_CYAN : [ZKA_DIM colorWithAlphaComponent:0.60],
                               tabs[i][1], NSTextAlignmentCenter);
        lb.minimumScaleFactor = 0.55;
        [card addSubview:lb];
        [labels addObject:lb];
    }
    self.tabIcons = icons;
    self.tabLabels = labels;

    UIView *underline = [[UIView alloc] initWithFrame:CGRectZero];
    underline.backgroundColor = ZKA_CYAN;
    underline.layer.cornerRadius = 1.0;
    [card addSubview:underline];
    self.tabUnderline = underline;

    UIView *tabDivider = [[UIView alloc] initWithFrame:CGRectZero];
    tabDivider.backgroundColor = ZKA_LINE;
    tabDivider.tag = 9002;
    [card addSubview:tabDivider];

    // ── scroll body ─────────────────────────────────────────────────────
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scroll.backgroundColor = [UIColor clearColor];
    scroll.showsVerticalScrollIndicator = NO;
    scroll.alwaysBounceVertical = NO;
    scroll.delegate = self;
    scroll.scrollEnabled = YES;
    [card addSubview:scroll];
    self.scroll = scroll;

    UIView *bar = [[UIView alloc] initWithFrame:CGRectZero];
    bar.backgroundColor = [ZKA_CYAN colorWithAlphaComponent:0.75];
    bar.layer.cornerRadius = 1.5;
    bar.hidden = YES;
    bar.userInteractionEnabled = NO;
    [card addSubview:bar];
    self.scrollBar = bar;

    // ── title ───────────────────────────────────────────────────────────
    UILabel *title = ZKALabel([UIFont systemFontOfSize:11.0 weight:UIFontWeightBold],
                              ZKA_CYAN, @"SUBSCRIPTION EXPIRES IN", NSTextAlignmentCenter);
    title.attributedText = [[NSAttributedString alloc]
        initWithString:@"SUBSCRIPTION EXPIRES IN"
            attributes:@{NSKernAttributeName: @1.2,
                         NSForegroundColorAttributeName: ZKA_CYAN,
                         NSFontAttributeName: [UIFont systemFontOfSize:11.0 weight:UIFontWeightBold]}];
    [scroll addSubview:title];
    self.titleLabel = title;

    UIView *tline = [[UIView alloc] initWithFrame:CGRectZero];
    tline.backgroundColor = ZKA_LINE;
    [scroll addSubview:tline];
    self.titleLine = tline;

    // ── countdown boxes ─────────────────────────────────────────────────
    NSArray *units = @[@"DAYS", @"HRS", @"MIN", @"SEC"];
    NSMutableArray *boxes = [NSMutableArray array];
    NSMutableArray *values = [NSMutableArray array];
    NSMutableArray *unitLabels = [NSMutableArray array];

    for (NSUInteger i = 0; i < units.count; i++) {
        UIView *box = [[UIView alloc] initWithFrame:CGRectZero];
        box.backgroundColor = ZKA_BOX;
        box.layer.cornerRadius = 10.0;
        box.layer.borderWidth = 1.0;
        box.layer.borderColor = ZKA_LINE.CGColor;
        [scroll addSubview:box];
        [boxes addObject:box];

        UILabel *val = ZKALabel([UIFont systemFontOfSize:30.0 weight:UIFontWeightHeavy],
                                ZKA_TXT, @"--", NSTextAlignmentCenter);
        [box addSubview:val];
        [values addObject:val];

        UILabel *unit = ZKALabel([UIFont systemFontOfSize:10.0 weight:UIFontWeightBold],
                                 ZKA_UNIT, units[i], NSTextAlignmentCenter);
        unit.attributedText = [[NSAttributedString alloc]
            initWithString:units[i]
                attributes:@{NSKernAttributeName: @1.0,
                             NSForegroundColorAttributeName: ZKA_UNIT,
                             NSFontAttributeName: [UIFont systemFontOfSize:10.0 weight:UIFontWeightBold]}];
        [box addSubview:unit];
        [unitLabels addObject:unit];
    }
    self.boxes = boxes;
    self.boxValues = values;
    self.boxUnits = unitLabels;

    // ── avatar ──────────────────────────────────────────────────────────
    UIView *avatar = [[UIView alloc] initWithFrame:CGRectZero];
    avatar.backgroundColor = [ZKA_CYAN colorWithAlphaComponent:0.07];
    avatar.layer.cornerRadius = 42.0;
    avatar.layer.borderWidth = 1.5;
    avatar.layer.borderColor = ZKA_CYAN.CGColor;
    avatar.layer.shadowColor = [ZKA_CYAN colorWithAlphaComponent:0.65].CGColor;
    avatar.layer.shadowOpacity = 1.0;
    avatar.layer.shadowRadius = 16.0;
    avatar.layer.shadowOffset = CGSizeZero;
    [scroll addSubview:avatar];
    self.avatar = avatar;

    UIView *inner = [[UIView alloc] initWithFrame:CGRectZero];
    inner.backgroundColor = [ZKA_CYAN colorWithAlphaComponent:0.06];
    inner.layer.cornerRadius = 34.0;
    inner.layer.borderWidth = 1.0;
    inner.layer.borderColor = [ZKA_CYAN colorWithAlphaComponent:0.30].CGColor;
    inner.tag = 9003;
    [avatar addSubview:inner];

    UIImageView *person = [[UIImageView alloc] initWithImage:ZKASymbol(@"person.fill", 34.0, 6.0, ZKA_CYAN)];
    person.contentMode = UIViewContentModeScaleAspectFit;
    [avatar addSubview:person];
    self.avatarIcon = person;

    // ── key ─────────────────────────────────────────────────────────────
    UILabel *key = ZKALabel([UIFont monospacedSystemFontOfSize:11.5 weight:UIFontWeightMedium],
                            [ZKA_TXT colorWithAlphaComponent:0.88], @"—", NSTextAlignmentCenter);
    [scroll addSubview:key];
    self.keyLabel = key;

    // ── status ──────────────────────────────────────────────────────────
    UIView *dotWrap = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 8, 8)];
    UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 7, 7)];
    dot.backgroundColor = ZKA_AMBER;
    dot.layer.cornerRadius = 3.5;
    dot.layer.shadowColor = [ZKA_AMBER colorWithAlphaComponent:0.8].CGColor;
    dot.layer.shadowOpacity = 1.0;
    dot.layer.shadowRadius = 3.0;
    dot.layer.shadowOffset = CGSizeZero;
    [dotWrap addSubview:dot];
    self.statusDot = dot;

    UILabel *status = ZKALabel([UIFont systemFontOfSize:10.5 weight:UIFontWeightBold],
                               ZKA_TXT, @"ACTIVE", NSTextAlignmentLeft);
    status.attributedText = [[NSAttributedString alloc]
        initWithString:@"ACTIVE"
            attributes:@{NSKernAttributeName: @1.4,
                         NSForegroundColorAttributeName: ZKA_TXT,
                         NSFontAttributeName: [UIFont systemFontOfSize:10.5 weight:UIFontWeightBold]}];
    self.statusLabel = status;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[dotWrap, status]];
    stack.axis = UILayoutConstraintAxisHorizontal;
    stack.alignment = UIStackViewAlignmentCenter;
    stack.spacing = 6.0;
    stack.userInteractionEnabled = NO;
    [scroll addSubview:stack];
    self.statusStack = stack;

    // ── action rows ─────────────────────────────────────────────────────
    ZKActionButton *tg = [[ZKActionButton alloc] initWithIcon:@"paperplane.fill"
                                                        title:@"Telegram Channel"
                                                        style:ZKABtnStyleOutline];
    [tg addTarget:self action:@selector(onTelegram) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:tg];
    self.btnTelegram = tg;

    ZKActionButton *resell = [[ZKActionButton alloc] initWithIcon:@"shield.lefthalf.fill"
                                                            title:@"Reseller Shop"
                                                            style:ZKABtnStyleOutline];
    [resell addTarget:self action:@selector(onReseller) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:resell];
    self.btnReseller = resell;

    ZKActionButton *refresh = [[ZKActionButton alloc] initWithIcon:@"arrow.triangle.2.circlepath"
                                                             title:@"Refresh License"
                                                             style:ZKABtnStyleFilled];
    [refresh showChevron:YES];
    [refresh addTarget:self action:@selector(onRefresh) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:refresh];
    self.btnRefresh = refresh;

    ZKActionButton *exp = [[ZKActionButton alloc] initWithIcon:@"calendar"
                                                         title:@"Expires"
                                                         style:ZKABtnStyleRow];
    [exp addTarget:self action:@selector(onCopyDevice) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:exp];
    self.btnExpires = exp;

    ZKActionButton *plan = [[ZKActionButton alloc] initWithIcon:@"tag.fill"
                                                          title:@"Plan"
                                                          style:ZKABtnStyleRow];
    [plan addTarget:self action:@selector(onCopyDevice) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:plan];
    self.btnPlan = plan;

    // ── footer ──────────────────────────────────────────────────────────
    UILabel *foot = ZKALabel([UIFont systemFontOfSize:9.0 weight:UIFontWeightMedium],
                             [ZKA_DIM colorWithAlphaComponent:0.75], @"", NSTextAlignmentCenter);
    [scroll addSubview:foot];
    self.footLabel = foot;
}

#pragma mark layout

- (void)layoutCard {
    CGSize scr = self.view.bounds.size;
    if (scr.width < 10.0 || scr.height < 10.0) return;

    CGFloat cardW = MIN(scr.width - 24.0, 520.0);
    CGFloat cardH = MIN(scr.height - 24.0, 700.0);
    self.card.frame = CGRectMake(floorf((scr.width - cardW) / 2.0),
                                 floorf((scr.height - cardH) / 2.0),
                                 cardW, cardH);

    UIButton *close = (UIButton *)[self.card viewWithTag:9001];
    close.frame = CGRectMake(cardW - 44.0, 8.0, 36.0, 36.0);

    CGFloat tabInset = 20.0;
    CGFloat tabW = (cardW - tabInset * 2.0) / 5.0;

    for (NSUInteger i = 0; i < self.tabIcons.count; i++) {
        UIImageView *iv = self.tabIcons[i];
        iv.frame = CGRectMake(tabInset + tabW * i + (tabW - 18.0) / 2.0, 16.0, 18.0, 18.0);
        self.tabLabels[i].frame = CGRectMake(tabInset + tabW * i, 39.0, tabW, 13.0);
    }
    self.tabUnderline.frame = CGRectMake(tabInset + tabW * 4.0 + 12.0, 56.0, tabW - 24.0, 2.0);

    UIView *tabDivider = [self.card viewWithTag:9002];
    tabDivider.frame = CGRectMake(0, 66.0, cardW, 1.0);

    CGFloat bodyY = 67.0;
    self.scroll.frame = CGRectMake(0, bodyY, cardW, cardH - bodyY);
    self.scroll.contentInset = UIEdgeInsetsMake(0, 0, 12.0, 0);

    CGFloat colW = MIN(cardW - 40.0, ZKA_COLUMN_MAX);
    CGFloat colX = (cardW - colW) / 2.0;
    self.contentX = colX;
    self.contentW = colW;

    CGFloat y = 18.0;

    self.titleLabel.frame = CGRectMake(colX, y, colW, 14.0);
    y += 14.0 + 9.0;
    self.titleLine.frame = CGRectMake(colX, y, colW, 1.0);
    y += 1.0 + 20.0;

    CGFloat gap = 9.0;
    CGFloat boxW = (colW - gap * 3.0) / 4.0;
    CGFloat boxH = 90.0;
    for (NSUInteger i = 0; i < self.boxes.count; i++) {
        UIView *box = self.boxes[i];
        box.frame = CGRectMake(colX + (boxW + gap) * i, y, boxW, boxH);
        self.boxValues[i].frame = CGRectMake(0, 13.0, boxW, 38.0);
        self.boxUnits[i].frame = CGRectMake(0, boxH - 26.0, boxW, 13.0);
    }
    y += boxH + 26.0;

    // avatar
    CGFloat av = 84.0;
    self.avatar.frame = CGRectMake((cardW - av) / 2.0, y, av, av);
    UIView *inner = [self.avatar viewWithTag:9003];
    inner.frame = CGRectMake(8.0, 8.0, av - 16.0, av - 16.0);
    inner.layer.cornerRadius = (av - 16.0) / 2.0;
    self.avatarIcon.frame = CGRectMake((av - 38.0) / 2.0, (av - 38.0) / 2.0, 38.0, 38.0);
    y += av + 18.0;

    self.keyLabel.frame = CGRectMake(colX, y, colW, 17.0);
    y += 17.0 + 24.0;

    self.statusY = y;
    self.statusStack.frame = CGRectMake(colX, y, colW, 14.0);
    y += 14.0 + 26.0;

    CGFloat btnH = 46.0;
    CGFloat half = (colW - 10.0) / 2.0;

    self.btnTelegram.frame = CGRectMake(colX, y, half, btnH);
    self.btnReseller.frame = CGRectMake(colX + half + 10.0, y, half, btnH);
    y += btnH + 10.0;

    self.btnRefresh.frame = CGRectMake(colX, y, colW, btnH);
    y += btnH + 10.0;

    self.btnExpires.frame = CGRectMake(colX, y, colW, btnH);
    y += btnH + 10.0;

    self.btnPlan.frame = CGRectMake(colX, y, colW, btnH);
    y += btnH + 22.0;

    self.footLabel.frame = CGRectMake(colX, y, colW, 13.0);
    y += 13.0 + 16.0;

    self.scroll.contentSize = CGSizeMake(cardW, y);
    [self updateScrollBar];
}

- (void)updateScrollBar {
    CGFloat visible = self.scroll.bounds.size.height;
    CGFloat total = self.scroll.contentSize.height;
    if (total <= visible + 2.0) {
        self.scrollBar.hidden = YES;
        return;
    }
    self.scrollBar.hidden = NO;

    CGFloat track = visible - 18.0;
    CGFloat barH = MAX(30.0, track * visible / total);
    CGFloat maxOffset = total - visible;
    CGFloat progress = maxOffset > 0 ? self.scroll.contentOffset.y / maxOffset : 0.0;
    progress = MAX(0.0, MIN(1.0, progress));

    CGFloat y = self.scroll.frame.origin.y + 9.0 + progress * (track - barH);
    self.scrollBar.frame = CGRectMake(self.card.bounds.size.width - 9.0, y, 3.0, barH);
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    [self updateScrollBar];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self updateScrollBar];
}

#pragma mark live values

- (void)reloadValues {
    ZakaKey *zk = [ZakaKey shared];

    NSString *masked = [zk maskedLicenseKey];
    self.keyLabel.text = masked.length ? masked : @"—";

    NSDate *expiry = [zk licenseExpiryDate];
    self.btnExpires.valueLabel.text = ZKADateString(expiry);
    self.btnExpires.valueLabel.hidden = NO;
    [self.btnExpires setNeedsLayout];

    NSString *planText = @"—";
    NSInteger plan = [zk licensePlanDays];
    if ([zk isLifetimeLicense]) {
        planText = @"LIFETIME";
    } else if (plan > 0) {
        planText = [NSString stringWithFormat:@"%ld DAYS", (long)plan];
    }
    [self.btnPlan setValueText:planText];

    NSString *dev = [zk deviceIdentifier] ?: @"";
    self.footLabel.text = dev.length > 22
        ? [NSString stringWithFormat:@"ID  %@…%@", [dev substringToIndex:8], [dev substringFromIndex:dev.length - 8]]
        : [NSString stringWithFormat:@"ID  %@", dev];

    [self onTick:nil];
}

- (void)onTick:(NSTimer *)timer {
    ZakaKey *zk = [ZakaKey shared];
    BOOL active = [zk isActivated];
    NSTimeInterval rem = [zk secondsRemaining];

    if (active && rem < 0) {                       // lifetime
        for (UILabel *v in self.boxValues) v.text = @"∞";
        [self setStatus:@"LIFETIME" color:ZKA_CYAN];
        return;
    }

    if (!active || rem <= 0) {
        for (UILabel *v in self.boxValues) v.text = @"--";
        [self setStatus:(active ? @"EXPIRED" : @"INACTIVE")
                  color:(active ? ZKA_RED : ZKA_DIM)];
        return;
    }

    long long total = (long long)rem;
    long long d = total / 86400;
    long long h = (total % 86400) / 3600;
    long long m = (total % 3600) / 60;
    long long s = total % 60;

    self.boxValues[0].text = d > 0 ? [NSString stringWithFormat:@"%lld", d] : @"00";
    self.boxValues[1].text = ZKATwoDigits(h);
    self.boxValues[2].text = ZKATwoDigits(m);
    self.boxValues[3].text = ZKATwoDigits(s);

    [self setStatus:@"ACTIVE" color:ZKA_AMBER];
}

- (void)setStatus:(NSString *)text color:(UIColor *)color {
    self.statusLabel.text = text;
    self.statusDot.backgroundColor = color;
    self.statusDot.layer.shadowColor = [color colorWithAlphaComponent:0.8].CGColor;

    self.statusLabel.attributedText = [[NSAttributedString alloc]
        initWithString:text ?: @""
            attributes:@{NSKernAttributeName: @1.4,
                         NSForegroundColorAttributeName: ZKA_TXT,
                         NSFontAttributeName: [UIFont systemFontOfSize:10.5 weight:UIFontWeightBold]}];
}

#pragma mark actions

- (void)onBackdropTap:(UITapGestureRecognizer *)g {
    CGPoint p = [g locationInView:self.view];
    if (!CGRectContainsPoint(self.card.frame, p)) {
        [self onClose];
    }
}

- (void)onClose {
    [self.timer invalidate];
    self.timer = nil;
    ZKDismissAccountPanel();
}

- (void)onCopyDevice {
    NSString *dev = [[ZakaKey shared] deviceIdentifier] ?: @"";
    UIPasteboard.generalPasteboard.string = dev;
    [self flashMessage:@"Device ID copied ✓"];
}

- (void)onTelegram {
    NSURL *url = [NSURL URLWithString:@"https://t.me/zakanews3"];
    if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

- (void)onReseller {
    NSURL *url = [NSURL URLWithString:@"https://t.me/zakanews3"];
    if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

- (void)onRefresh {
    self.btnRefresh.enabled = NO;
    [self.btnRefresh setValueText:@"CHECKING…"];
    __weak typeof(self) weakSelf = self;
    [[ZakaKey shared] refreshLicenseOnline:^(BOOL ok) {
        __strong typeof(weakSelf) self2 = weakSelf;
        if (!self2) return;
        self2.btnRefresh.enabled = YES;
        [self2.btnRefresh setValueText:(ok ? @"VALID ✓" : @"FAILED")];
        [self2 reloadValues];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [self2.btnRefresh setValueText:@""];
        });
    }];
}

- (void)flashMessage:(NSString *)msg {
    [self.btnPlan setValueText:msg];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.6 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [self reloadValues];
    });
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
    dispatch_async(dispatch_get_main_queue(), ^{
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
    });
}

void ZKDismissAccountPanel(void) {
    if (!ZKAccountWindow) return;
    UIWindow *w = ZKAccountWindow;
    ZKAccountWindow = nil;
    ZKAccountVC = nil;
    [UIView animateWithDuration:0.18 animations:^{
        w.alpha = 0.0;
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
        w.frame = CGRectMake(self.originStart.x + t.x,
                             self.originStart.y + t.y,
                             w.frame.size.width,
                             w.frame.size.height);
    } else if (g.state == UIGestureRecognizerStateEnded ||
               g.state == UIGestureRecognizerStateCancelled) {
        CGRect screen = [UIScreen mainScreen].bounds;
        CGRect f = w.frame;
        f.origin.x = MAX(4.0, MIN(f.origin.x, screen.size.width - f.size.width - 4.0));
        f.origin.y = MAX(4.0, MIN(f.origin.y, screen.size.height - f.size.height - 4.0));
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
        CGPoint origin = CGPointMake(screen.size.width - 52.0, screen.size.height * 0.42);
        NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:@"com.zakakey.badge.origin"];
        if (saved.length) {
            CGPoint p = CGPointFromString(saved);
            if (p.x > 0 && p.y > 0) origin = p;
        }

        window.frame = CGRectMake(origin.x, origin.y, 44.0, 44.0);
        window.windowLevel = UIWindowLevelAlert - 1;
        window.backgroundColor = [UIColor clearColor];
        window.rootViewController = [[UIViewController alloc] init];

        ZKLicenseBadge *badge = [ZKLicenseBadge buttonWithType:UIButtonTypeCustom];
        badge.frame = CGRectMake(0, 0, 44.0, 44.0);
        badge.backgroundColor = [UIColor colorWithRed:0.024 green:0.063 blue:0.086 alpha:0.86];
        badge.layer.cornerRadius = 22.0;
        badge.layer.borderWidth = 1.5;
        badge.layer.borderColor = ZKA_CYAN_SOFT.CGColor;
        badge.layer.shadowColor = [ZKA_CYAN colorWithAlphaComponent:0.5].CGColor;
        badge.layer.shadowOpacity = 1.0;
        badge.layer.shadowRadius = 10.0;
        badge.layer.shadowOffset = CGSizeZero;
        [badge setTitle:@"Z" forState:UIControlStateNormal];
        [badge setTitleColor:ZKA_CYAN forState:UIControlStateNormal];
        badge.titleLabel.font = [UIFont systemFontOfSize:17.0 weight:UIFontWeightHeavy];
        [badge addTarget:badge action:@selector(onTap) forControlEvents:UIControlEventTouchUpInside];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:badge
                                                                            action:@selector(handlePan:)];
        [badge addGestureRecognizer:pan];

        window.rootViewController.view.backgroundColor = [UIColor clearColor];
        [window.rootViewController.view addSubview:badge];
        window.hidden = NO;

        ZKBadgeWindow = window;
    });
}
