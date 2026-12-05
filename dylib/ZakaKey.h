//
//  ZakaKey.h
//  ZakaKey — License verification dylib
//

#import <Foundation/Foundation.h>

@interface ZakaKey : NSObject

+ (instancetype)shared;

/// Starts the verification flow. Called automatically on dylib load.
- (void)bootstrap;

/// YES once a valid license has been confirmed (cached or live).
- (BOOL)isActivated;

/// Stable per-installation device identifier.
- (NSString *)deviceIdentifier;

/// Shows the activation window (no-op if already activated).
- (void)presentActivationPanel;

/// Called by the activation UI with the key typed by the user.
- (void)submitKeyFromUI:(NSString *)key;

#pragma mark - subscription info (used by the account panel)

/// Absolute expiry date of the active license. nil == lifetime license.
- (NSDate *)licenseExpiryDate;

/// YES when the active license never expires.
- (BOOL)isLifetimeLicense;

/// The stored key, masked for display: ZAKA-MQ7T-••••-9F3X
- (NSString *)maskedLicenseKey;

/// Plan length in days (0 == lifetime).
- (NSInteger)licensePlanDays;

/// Seconds left until expiry; returns -1 for lifetime licenses.
- (NSTimeInterval)secondsRemaining;

/// Forces an online re-check of the stored key.
- (void)refreshLicenseOnline:(void (^)(BOOL ok))completion;

@end

/// Shows the small floating badge that opens the account panel.
void ZKShowLicenseWidget(void);

/// Opens the subscription / account panel (no-op if not activated).
void ZKPresentAccountPanel(void);

/// Closes the account panel.
void ZKDismissAccountPanel(void);

/// Asks the account panel to repaint (after a refresh).
void ZKReloadAccountPanel(void);
