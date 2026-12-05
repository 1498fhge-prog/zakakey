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

@end
