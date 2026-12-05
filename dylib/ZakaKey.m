//
//  ZakaKey.m
//  ZakaKey — License verification dylib
//
//  Flow:
//    1. dylib loads  ->  bootstrap() after a short delay
//    2. valid local cache?  -> unlocked
//    3. otherwise fetch keys.json from GitHub, hash the entered key,
//       compare fingerprints, check status / expiry / device lock.
//    4. on success -> write signed local cache (72h offline grace)
//    5. on failure -> activation window (cannot be dismissed)
//

#import "ZakaKey.h"
#import <CommonCrypto/CommonDigest.h>
#import <UIKit/UIKit.h>
#import <sys/utsname.h>
#import <dlfcn.h>

#ifndef ZAKAKEY_URL
#define ZAKAKEY_URL "https://raw.githubusercontent.com/USER/REPO/main/docs/data/keys.json"
#endif

static NSString *const kZKKeysURL = @ZAKAKEY_URL;

#ifndef ZAKAKEY_SIG_SALT
#define ZAKAKEY_SIG_SALT @"ZK::local::sig::v1"
#endif

static NSString *const kZKCacheKeyAlt   = @"com.zakakey.license.cache";
static const NSTimeInterval kZKOfflineGrace = 72 * 60 * 60; // 72 hours

extern void ZKPresentActivationWindow(void);
extern void ZKDismissActivationWindow(void);
extern void ZKUpdateActivationStatus(NSString *status, BOOL isError);

#pragma mark - helpers

static NSString *ZKSHA256(NSString *input) {
    if (!input) input = @"";
    const char *str = [input UTF8String];
    unsigned char digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(str, (CC_LONG)strlen(str), digest);
    NSMutableString *out = [NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH * 2];
    for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; i++) {
        [out appendFormat:@"%02x", digest[i]];
    }
    return out;
}

/// Upper-case, strip every non-alphanumeric char (dashes, spaces, emoji…).
static NSString *ZKNormalize(NSString *raw) {
    if (raw.length == 0) return @"";
    NSString *up = [raw uppercaseString];
    NSMutableString *out = [NSMutableString stringWithCapacity:up.length];
    for (NSUInteger i = 0; i < up.length; i++) {
        unichar c = [up characterAtIndex:i];
        if ((c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')) {
            [out appendFormat:@"%C", c];
        }
    }
    return out;
}

static NSString *ZKUDID(void) {
    static NSString *cached = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        // Jailbroken devices: real hardware UDID via MobileGestalt.
        void *handle = dlopen("/usr/lib/libMobileGestalt.dylib", RTLD_LAZY);
        if (handle) {
            typedef NSString *(*MGCopyAnswerFn)(NSString *);
            MGCopyAnswerFn fn = (MGCopyAnswerFn)dlsym(handle, "MGCopyAnswer");
            if (fn) {
                @try {
                    NSString *udid = fn(@"UniqueDeviceID");
                    if ([udid isKindOfClass:[NSString class]] && udid.length > 0) cached = udid;
                } @catch (NSException *e) { /* ignore */ }
            }
        }
        if (!cached.length) {
            NSString *idfv = [[[UIDevice currentDevice] identifierForVendor] UUIDString];
            cached = idfv.length ? idfv : @"unknown-device";
        }
    });
    return cached ?: @"unknown-device";
}

static NSString *ZKCacheSignature(NSString *normKey, NSString *device, long long until) {
    NSString *payload = [NSString stringWithFormat:@"%@|%@|%lld|%@", normKey, device, until, ZAKAKEY_SIG_SALT];
    return ZKSHA256(payload);
}

#pragma mark - ZakaKey

@interface ZakaKey ()
@property (nonatomic, assign) BOOL activated;
@property (nonatomic, strong) NSDictionary *cache;
@property (nonatomic, assign) BOOL verifying;
@end

@implementation ZakaKey

+ (instancetype)shared {
    static ZakaKey *inst = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ inst = [[ZakaKey alloc] init]; });
    return inst;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _activated = NO;
        _cache = [self loadCache];
    }
    return self;
}

#pragma mark cache

- (NSString *)cacheFilePath {
    NSArray *paths = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES);
    NSString *base = paths.firstObject ?: NSTemporaryDirectory();
    NSString *dir = [base stringByAppendingPathComponent:@".zkcache"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return [dir stringByAppendingPathComponent:@"lic.bin"];
}

- (NSDictionary *)loadCache {
    NSString *path = [self cacheFilePath];
    NSData *data = [NSData dataWithContentsOfFile:path];
    if (!data) {
        // fallback to UserDefaults in case the sandbox path changed
        id fallback = [[NSUserDefaults standardUserDefaults] objectForKey:kZKCacheKeyAlt];
        if ([fallback isKindOfClass:[NSData class]]) data = (NSData *)fallback;
    }
    if (!data) return nil;

    // de-obfuscate: xor with a repeating byte pattern then base64-decode
    const uint8_t *bytes = data.bytes;
    NSMutableData *plain = [NSMutableData dataWithCapacity:data.length];
    for (NSUInteger i = 0; i < data.length; i++) {
        uint8_t b = bytes[i] ^ (uint8_t)(0x5A + (i % 7));
        [plain appendBytes:&b length:1];
    }
    id parsed = [NSJSONSerialization JSONObjectWithData:plain options:0 error:nil];
    if (![parsed isKindOfClass:[NSDictionary class]]) return nil;
    NSDictionary *dict = (NSDictionary *)parsed;

    // validate signature
    NSString *norm = dict[@"k"];
    NSString *dev  = dict[@"d"];
    long long until = [dict[@"u"] longLongValue];
    NSString *sig  = dict[@"s"];
    if (!norm.length || !dev.length || !sig.length) return nil;
    if (![dev isEqualToString:ZKUDID()]) return nil;
    if (![ZKSHA256([NSString stringWithFormat:@"%@|%@|%lld|%@", norm, dev, until, ZAKAKEY_SIG_SALT]) isEqualToString:sig]) {
        return nil;
    }
    return dict;
}

- (void)saveCacheForKey:(NSString *)normKey expires:(id)expires {
    long long until = (long long)([[NSDate date] timeIntervalSince1970] + kZKOfflineGrace);
    NSString *dev = ZKUDID();
    NSMutableDictionary *dict = [@{
        @"k": normKey,
        @"d": dev,
        @"u": @(until),
        @"s": ZKCacheSignature(normKey, dev, until)
    } mutableCopy];
    if ([expires isKindOfClass:[NSString class]]) dict[@"e"] = expires;

    NSData *json = [NSJSONSerialization dataWithJSONObject:dict options:0 error:nil];
    if (!json) return;
    const uint8_t *bytes = json.bytes;
    NSMutableData *obf = [NSMutableData dataWithCapacity:json.length];
    for (NSUInteger i = 0; i < json.length; i++) {
        uint8_t b = bytes[i] ^ (uint8_t)(0x5A + (i % 7));
        [obf appendBytes:&b length:1];
    }
    [obf writeToFile:[self cacheFilePath] atomically:YES];
    [[NSUserDefaults standardUserDefaults] setObject:obf forKey:kZKCacheKeyAlt];
    [[NSUserDefaults standardUserDefaults] synchronize];

    self.cache = dict;
    self.activated = YES;
}

- (void)clearCache {
    // keep the file around but neutered so a re-check is forced
    [[NSFileManager defaultManager] removeItemAtPath:[self cacheFilePath] error:nil];
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:kZKCacheKeyAlt];
    [[NSUserDefaults standardUserDefaults] synchronize];
    self.cache = nil;
    self.activated = NO;
}

- (BOOL)isActivated {
    if (_activated) return YES;
    NSDictionary *c = self.cache;
    if (!c) return NO;

    long long until = [c[@"u"] longLongValue];
    long long now = (long long)[[NSDate date] timeIntervalSince1970];
    if (until <= now) return NO;

    // the license itself may have an absolute expiry
    id exp = c[@"e"];
    if ([exp isKindOfClass:[NSString class]]) {
        NSDateFormatter *df = [[NSDateFormatter alloc] init];
        df.dateFormat = @"yyyy-MM-dd'T'HH:mm:ss.SSSZ";
        df.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
        NSDate *d = [df dateFromString:exp];
        if (!d) {
            df.dateFormat = @"yyyy-MM-dd'T'HH:mm:ssZ";
            d = [df dateFromString:exp];
        }
        if (d && [d timeIntervalSinceNow] < 0) {
            return NO;
        }
    }
    _activated = YES;
    return YES;
}

- (NSString *)deviceIdentifier {
    return ZKUDID();
}

#pragma mark network

- (void)fetchDatabase:(void (^)(NSDictionary *db, NSError *err))done {
    NSString *urlString = [NSString stringWithFormat:@"%@%@t=%lld",
                           kZKKeysURL,
                           [kZKKeysURL containsString:@"?"] ? @"&" : @"?",
                           (long long)[[NSDate date] timeIntervalSince1970]];

    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) {
        done(nil, [NSError errorWithDomain:@"zk" code:1 userInfo:@{NSLocalizedDescriptionKey: @"bad url"}]);
        return;
    }

    NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    cfg.timeoutIntervalForRequest = 15.0;
    cfg.timeoutIntervalForResource = 20.0;
    cfg.requestCachePolicy = NSURLRequestReloadIgnoringLocalAndRemoteCacheData;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:cfg];

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    req.HTTPMethod = @"GET";
    [req setValue:@"no-cache" forHTTPHeaderField:@"Cache-Control"];
    [req setValue:@"ZakaKey/1.0" forHTTPHeaderField:@"User-Agent"];

    NSURLSessionDataTask *task =
        [session dataTaskWithRequest:req
                   completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (error || !data.length) {
                    done(nil, error ?: [NSError errorWithDomain:@"zk" code:2 userInfo:nil]);
                    return;
                }
                NSError *jsonErr = nil;
                id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonErr];
                if (![obj isKindOfClass:[NSDictionary class]]) {
                    done(nil, jsonErr ?: [NSError errorWithDomain:@"zk" code:3 userInfo:nil]);
                    return;
                }
                done((NSDictionary *)obj, nil);
            });
        }];
    [task resume];
}

#pragma mark verification

- (void)verifyKey:(NSString *)rawKey completion:(void (^)(BOOL ok, NSString *message))completion {
    NSString *norm = ZKNormalize(rawKey);
    if (norm.length < 8) {
        completion(NO, @"invalid");
        return;
    }
    if (self.verifying) return;
    self.verifying = YES;

    [self fetchDatabase:^(NSDictionary *db, NSError *error) {
        self.verifying = NO;

        if (!db) {
            completion(NO, @"network");
            return;
        }

        id saltRaw = db[@"salt"];
        NSString *salt = [saltRaw isKindOfClass:[NSString class]] ? (NSString *)saltRaw : @"ZakaKey_2026_v1";
        if (!salt.length) salt = @"ZakaKey_2026_v1";

        NSString *fingerprint = ZKSHA256([norm stringByAppendingString:salt]);

        id keysRaw = db[@"keys"];
        NSArray *keys = [keysRaw isKindOfClass:[NSArray class]] ? (NSArray *)keysRaw : @[];

        NSDictionary *match = nil;
        for (id item in keys) {
            if (![item isKindOfClass:[NSDictionary class]]) continue;
            NSDictionary *rec = (NSDictionary *)item;
            id h = rec[@"hash"];
            if ([h isKindOfClass:[NSString class]] && [h isEqualToString:fingerprint]) {
                match = rec;
                break;
            }
        }

        if (!match) {
            completion(NO, @"invalid");
            return;
        }

        id statusRaw = match[@"status"];
        NSString *status = [statusRaw isKindOfClass:[NSString class]] ? (NSString *)statusRaw : nil;
        if (status && ![status isEqualToString:@"active"]) {
            completion(NO, @"disabled");
            return;
        }

        // absolute expiry
        id expires = match[@"expires"];
        if ([expires isKindOfClass:[NSString class]] && [expires length] > 0) {
            NSDateFormatter *df = [[NSDateFormatter alloc] init];
            df.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
            df.dateFormat = @"yyyy-MM-dd'T'HH:mm:ss.SSSZ";
            NSDate *d = [df dateFromString:expires];
            if (!d) { df.dateFormat = @"yyyy-MM-dd'T'HH:mm:ssZ"; d = [df dateFromString:expires]; }
            if (!d) { df.dateFormat = @"yyyy-MM-dd"; d = [df dateFromString:expires]; }
            if (d && [d timeIntervalSinceNow] < 0) {
                completion(NO, @"expired");
                return;
            }
        }

        // device lock
        id boundRaw = match[@"device"];
        NSString *bound = [boundRaw isKindOfClass:[NSString class]] ? (NSString *)boundRaw : nil;
        if (bound.length > 0) {
            NSString *mine = ZKUDID();
            if (![bound isEqualToString:mine]) {
                completion(NO, @"device_mismatch");
                return;
            }
        }

        [self saveCacheForKey:norm expires:expires];
        completion(YES, @"ok");
    }];
}

#pragma mark bootstrap

- (void)bootstrap {
    if (self.activated) return;

    if ([self isActivated]) {
        NSLog(@"[ZakaKey] unlocked from cache");
        return;
    }

    // cache exists but expired: try silent re-check with the stored key
    NSDictionary *c = self.cache;
    NSString *stored = c[@"k"];
    if ([stored isKindOfClass:[NSString class]] && stored.length > 8) {
        [self verifyKey:stored completion:^(BOOL ok, NSString *message) {
            if (ok) {
                NSLog(@"[ZakaKey] re-verified");
            } else {
                [self presentActivationPanel];
            }
        }];
    } else {
        [self presentActivationPanel];
    }
}

- (void)presentActivationPanel {
    if ([self isActivated]) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        ZKPresentActivationWindow();
    });
}

#pragma mark - called by the UI

- (void)submitKeyFromUI:(NSString *)key {
    ZKUpdateActivationStatus(@"checking", NO);
    __weak typeof(self) weakSelf = self;
    [self verifyKey:key completion:^(BOOL ok, NSString *message) {
        typeof(self) strongSelf = weakSelf;
        if (ok) {
            ZKUpdateActivationStatus(@"ok", NO);
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.55 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                ZKDismissActivationWindow();
                NSLog(@"[ZakaKey] activated");
                (void)strongSelf;
            });
        } else {
            ZKUpdateActivationStatus(message, YES);
        }
    }];
}

@end

#pragma mark - auto start

__attribute__((constructor))
static void ZakaKeyAutoStart(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.9 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        @try {
            [[ZakaKey shared] bootstrap];
        } @catch (NSException *e) {
            NSLog(@"[ZakaKey] bootstrap failed: %@", e);
        }
    });
}
