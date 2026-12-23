#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

extern void MSHookMessageEx(Class cls, SEL sel, IMP imp, IMP *result);

static NSString *const WTFacebookAppVersion = @"544.0.0.57.70";
static NSString *const WTFacebookPlatformVersion = @"544.0.0";
static NSString *const WTFacebookShortVersion = @"544.0.0";
static BOOL WTFacebookEnabled = NO;
static NSBundle *WTFacebookMainBundle = nil;

static id (*WTOriginalObjectForInfo)(id, SEL, NSString *);
static NSDictionary *(*WTOriginalInfoDictionary)(id, SEL);
static void (*WTOriginalSetValue)(id, SEL, id, NSString *);
static void (*WTOriginalAlertShow)(id, SEL);

static id WTFacebookObjectForInfo(id self, SEL _cmd, NSString *key) {
    if (WTFacebookEnabled && self == WTFacebookMainBundle) {
        if ([key isEqualToString:@"FBAppVersion"])
            return WTFacebookAppVersion;
        if ([key isEqualToString:@"FBPlatformVersion"])
            return WTFacebookPlatformVersion;
        if ([key isEqualToString:@"CFBundleShortVersionString"])
            return WTFacebookShortVersion;
        if ([key isEqualToString:@"CFBundleVersion"])
            return WTFacebookAppVersion;
    }
    return WTOriginalObjectForInfo(self, _cmd, key);
}

static NSDictionary *WTFacebookInfoDictionary(id self, SEL _cmd) {
    NSDictionary *info = WTOriginalInfoDictionary(self, _cmd);
    if (!WTFacebookEnabled || self != WTFacebookMainBundle || !info)
        return info;
    NSMutableDictionary *copy = [[info mutableCopy] autorelease];
    [copy setObject:WTFacebookAppVersion forKey:@"FBAppVersion"];
    [copy setObject:WTFacebookPlatformVersion forKey:@"FBPlatformVersion"];
    [copy setObject:WTFacebookShortVersion forKey:@"CFBundleShortVersionString"];
    [copy setObject:WTFacebookAppVersion forKey:@"CFBundleVersion"];
    return copy;
}

static NSString *WTFacebookUpdatedUserAgent(NSString *agent) {
    NSRange marker = [agent rangeOfString:@"FBAV/"];
    if (marker.location == NSNotFound)
        return agent;
    NSRange tail = [agent rangeOfString:@";" options:0 range:NSMakeRange(marker.location, agent.length - marker.location)];
    NSUInteger end = tail.location == NSNotFound ? agent.length : tail.location;
    return [agent stringByReplacingCharactersInRange:NSMakeRange(marker.location, end - marker.location)
                                         withString:[@"FBAV/" stringByAppendingString:WTFacebookAppVersion]];
}

static void WTFacebookSetValue(id self, SEL _cmd, id value, NSString *field) {
    if (WTFacebookEnabled && [field caseInsensitiveCompare:@"User-Agent"] == NSOrderedSame &&
        [value isKindOfClass:[NSString class]])
        value = WTFacebookUpdatedUserAgent(value);
    WTOriginalSetValue(self, _cmd, value, field);
}

static void WTFacebookAlertShow(id self, SEL _cmd) {
    if (WTFacebookEnabled) {
        NSString *title = [self title] ?: @"";
        NSString *message = [self message] ?: @"";
        NSArray *phrases = @[ @"update required", @"new version", @"no longer supported",
                              @"please update", @"upgrade required" ];
        for (NSString *phrase in phrases) {
            if ([title rangeOfString:phrase options:NSCaseInsensitiveSearch].location != NSNotFound ||
                [message rangeOfString:phrase options:NSCaseInsensitiveSearch].location != NSNotFound) {
                NSLog(@"[wat3rbook] suppressed Messenger alert: %@ / %@", title, message);
                return;
            }
        }
    }
    WTOriginalAlertShow(self, _cmd);
}

static void WTFacebookInstallCookies(void) {
    NSData *data = [NSData dataWithContentsOfFile:(@"/var/mobile/Documents/wat3rbook.json")];
    if (!data.length)
        return;
    NSError *error = nil;
    NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
    NSDictionary *cookies = [json isKindOfClass:[NSDictionary class]] ? json[@"cookies"] : nil;
    if (![cookies isKindOfClass:[NSDictionary class]])
        cookies = json;
    if (![cookies isKindOfClass:[NSDictionary class]]) {
        NSLog(@"[wat3rbook] messenger.json is not a dictionary: %@", error);
        return;
    }

    NSArray *domains = @[ @".facebook.com", @".messenger.com" ];
    NSDate *expiry = [NSDate dateWithTimeIntervalSinceNow:31536000];
    NSUInteger added = 0;
    for (NSString *domain in domains) {
        for (NSString *name in cookies) {
            id value = cookies[name];
            if (![value isKindOfClass:[NSString class]])
                continue;
            NSDictionary *properties = @{
                NSHTTPCookieName: name,
                NSHTTPCookieValue: value,
                NSHTTPCookieDomain: domain,
                NSHTTPCookiePath: @"/",
                NSHTTPCookieSecure: @"TRUE",
                NSHTTPCookieExpires: expiry
            };
            NSHTTPCookie *cookie = [NSHTTPCookie cookieWithProperties:properties];
            if (cookie) {
                [[NSHTTPCookieStorage sharedHTTPCookieStorage] setCookie:cookie];
                added++;
            }
        }
    }
    NSLog(@"[wat3rbook] installed %lu Facebook cookies", (unsigned long)added);
}

__attribute__((constructor)) static void WTFacebookFixInitialize(void) {
    NSString *bundle = [[NSBundle mainBundle] bundleIdentifier];
    if (![bundle isEqualToString:@"com.facebook.Facebook"])
        return;

    WTFacebookMainBundle = [NSBundle mainBundle];
    WTFacebookEnabled = YES;
    WTFacebookInstallCookies();

    MSHookMessageEx([NSBundle class], @selector(objectForInfoDictionaryKey:),
                    (IMP)WTFacebookObjectForInfo, (IMP *)&WTOriginalObjectForInfo);
    MSHookMessageEx([NSBundle class], @selector(infoDictionary),
                    (IMP)WTFacebookInfoDictionary, (IMP *)&WTOriginalInfoDictionary);
    MSHookMessageEx([NSMutableURLRequest class], @selector(setValue:forHTTPHeaderField:),
                    (IMP)WTFacebookSetValue, (IMP *)&WTOriginalSetValue);
    MSHookMessageEx([UIAlertView class], @selector(show),
                    (IMP)WTFacebookAlertShow, (IMP *)&WTOriginalAlertShow);

    NSLog(@"[wat3rbook] Facebook fix loaded (FBAppVersion %@)", WTFacebookAppVersion);
}
