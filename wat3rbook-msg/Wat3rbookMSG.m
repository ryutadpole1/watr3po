#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

extern void MSHookMessageEx(Class cls, SEL sel, IMP imp, IMP *result);

static NSString *const WTMessengerAppVersion = @"447.0.0.43.106";
static NSString *const WTMessengerPlatformVersion = @"447.0.0";
static BOOL WTMessengerEnabled = NO;
static NSBundle *WTMessengerMainBundle = nil;

static id (*WTOriginalObjectForInfo)(id, SEL, NSString *);
static NSDictionary *(*WTOriginalInfoDictionary)(id, SEL);
static void (*WTOriginalSetValue)(id, SEL, id, NSString *);
static void (*WTOriginalAlertShow)(id, SEL);

static id WTMessengerObjectForInfo(id self, SEL _cmd, NSString *key) {
    if (WTMessengerEnabled && self == WTMessengerMainBundle) {
        if ([key isEqualToString:@"FBAppVersion"])
            return WTMessengerAppVersion;
        if ([key isEqualToString:@"FBPlatformVersion"])
            return WTMessengerPlatformVersion;
    }
    return WTOriginalObjectForInfo(self, _cmd, key);
}

static NSDictionary *WTMessengerInfoDictionary(id self, SEL _cmd) {
    NSDictionary *info = WTOriginalInfoDictionary(self, _cmd);
    if (!WTMessengerEnabled || self != WTMessengerMainBundle || !info)
        return info;
    NSMutableDictionary *copy = [[info mutableCopy] autorelease];
    [copy setObject:WTMessengerAppVersion forKey:@"FBAppVersion"];
    [copy setObject:WTMessengerPlatformVersion forKey:@"FBPlatformVersion"];
    return copy;
}

static NSString *WTMessengerUpdatedUserAgent(NSString *agent) {
    NSRange marker = [agent rangeOfString:@"FBAV/"];
    if (marker.location == NSNotFound)
        return agent;
    NSRange tail = [agent rangeOfString:@";" options:0 range:NSMakeRange(marker.location, agent.length - marker.location)];
    NSUInteger end = tail.location == NSNotFound ? agent.length : tail.location;
    return [agent stringByReplacingCharactersInRange:NSMakeRange(marker.location, end - marker.location)
                                         withString:[@"FBAV/" stringByAppendingString:WTMessengerAppVersion]];
}

static void WTMessengerSetValue(id self, SEL _cmd, id value, NSString *field) {
    if (WTMessengerEnabled && [field caseInsensitiveCompare:@"User-Agent"] == NSOrderedSame &&
        [value isKindOfClass:[NSString class]])
        value = WTMessengerUpdatedUserAgent(value);
    WTOriginalSetValue(self, _cmd, value, field);
}

static void WTMessengerAlertShow(id self, SEL _cmd) {
    if (WTMessengerEnabled) {
        NSString *title = [self title] ?: @"";
        NSString *message = [self message] ?: @"";
        NSArray *phrases = @[ @"update required", @"new version", @"no longer supported",
                              @"please update", @"upgrade required" ];
        for (NSString *phrase in phrases) {
            if ([title rangeOfString:phrase options:NSCaseInsensitiveSearch].location != NSNotFound ||
                [message rangeOfString:phrase options:NSCaseInsensitiveSearch].location != NSNotFound) {
                NSLog(@"[wat3rbook-MSG] suppressed Messenger alert: %@ / %@", title, message);
                return;
            }
        }
    }
    WTOriginalAlertShow(self, _cmd);
}

static void WTMessengerInstallCookies(void) {
    NSData *data = [NSData dataWithContentsOfFile:@"/var/mobile/Documents/wat3rbook-msg.json"];
    if (!data.length)
        data = [NSData dataWithContentsOfFile:@"/var/mobile/Documents/messenger.json"];
    if (!data.length)
        return;
    NSError *error = nil;
    NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
    NSDictionary *cookies = [json isKindOfClass:[NSDictionary class]] ? json[@"cookies"] : nil;
    if (![cookies isKindOfClass:[NSDictionary class]])
        cookies = json;
    if (![cookies isKindOfClass:[NSDictionary class]]) {
        NSLog(@"[wat3rbook-MSG] messenger.json is not a dictionary: %@", error);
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
    NSLog(@"[wat3rbook-MSG] installed %lu Facebook cookies", (unsigned long)added);
}

__attribute__((constructor)) static void WTMessengerFixInitialize(void) {
    NSString *bundle = [[NSBundle mainBundle] bundleIdentifier];
    if (![bundle isEqualToString:@"com.facebook.Messenger"])
        return;

    WTMessengerMainBundle = [NSBundle mainBundle];
    WTMessengerEnabled = YES;
    WTMessengerInstallCookies();

    MSHookMessageEx([NSBundle class], @selector(objectForInfoDictionaryKey:),
                    (IMP)WTMessengerObjectForInfo, (IMP *)&WTOriginalObjectForInfo);
    MSHookMessageEx([NSBundle class], @selector(infoDictionary),
                    (IMP)WTMessengerInfoDictionary, (IMP *)&WTOriginalInfoDictionary);
    MSHookMessageEx([NSMutableURLRequest class], @selector(setValue:forHTTPHeaderField:),
                    (IMP)WTMessengerSetValue, (IMP *)&WTOriginalSetValue);
    MSHookMessageEx([UIAlertView class], @selector(show),
                    (IMP)WTMessengerAlertShow, (IMP *)&WTOriginalAlertShow);

    NSLog(@"[wat3rbook-MSG] Messenger fix loaded (FBAppVersion %@)", WTMessengerAppVersion);
}
