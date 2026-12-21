#import <Foundation/Foundation.h>

static NSString *const kPinterestUserAgent =
    @"Mozilla/5.0 (iPhone; CPU iPhone OS 6_1_3 like Mac OS X) "
    @"AppleWebKit/536.26 (KHTML, like Gecko) Version/6.0 Mobile/10B329 Safari/8536.25";

static BOOL PinterestHost(NSURL *url) {
    NSString *host = url.host.lowercaseString;
    if (host.length == 0) {
        return NO;
    }
    return [host isEqualToString:@"pinterest.com"] ||
           [host hasSuffix:@".pinterest.com"] ||
           [host isEqualToString:@"pinimg.com"] ||
           [host hasSuffix:@".pinimg.com"];
}

static BOOL PinterestAPIHost(NSURL *url) {
    return [url.host.lowercaseString isEqualToString:@"api.pinterest.com"];
}

static NSURL *PinterestHTTPSURL(NSURL *url) {
    if (!PinterestHost(url) || ![url.scheme.lowercaseString isEqualToString:@"http"]) {
        return url;
    }
    NSString *absolute = url.absoluteString;
    if (![absolute hasPrefix:@"http://"]) {
        return url;
    }
    return [NSURL URLWithString:[@"https://" stringByAppendingString:[absolute substringFromIndex:7]]];
}

static void PinterestApplyHeaders(NSMutableURLRequest *request) {
    if (!PinterestHost(request.URL) || PinterestAPIHost(request.URL)) {
        return;
    }
    [request setValue:kPinterestUserAgent forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://www.pinterest.com/" forHTTPHeaderField:@"Referer"];
    [request setValue:@"en-US,en;q=0.9" forHTTPHeaderField:@"Accept-Language"];
    if (![request valueForHTTPHeaderField:@"Accept"]) {
        [request setValue:@"application/json, text/plain, */*" forHTTPHeaderField:@"Accept"];
    }
    if (![request valueForHTTPHeaderField:@"X-Pinterest-AppState"]) {
        [request setValue:@"active" forHTTPHeaderField:@"X-Pinterest-AppState"];
    }
}

static NSURLRequest *PinterestAdjustedRequest(NSURLRequest *request) {
    // Signed API calls must reach Pinterest exactly as the app built them.
    if (!PinterestHost(request.URL) || PinterestAPIHost(request.URL)) {
        return request;
    }
    NSMutableURLRequest *adjusted = [request mutableCopy];
    adjusted.URL = PinterestHTTPSURL(adjusted.URL);
    PinterestApplyHeaders(adjusted);
    return adjusted;
}

%group PinterestFix

%hook NSMutableURLRequest
- (void)setValue:(NSString *)value forHTTPHeaderField:(NSString *)field {
    if ([field caseInsensitiveCompare:@"User-Agent"] == NSOrderedSame &&
        PinterestHost(self.URL) && !PinterestAPIHost(self.URL)) {
        value = kPinterestUserAgent;
    }
    %orig(value, field);
}
%end

%hook NSURLConnection
+ (NSURLConnection *)connectionWithRequest:(NSURLRequest *)request delegate:(id)delegate {
    return %orig(PinterestAdjustedRequest(request), delegate);
}

+ (NSData *)sendSynchronousRequest:(NSURLRequest *)request
                 returningResponse:(NSURLResponse **)response
                             error:(NSError **)error {
    return %orig(PinterestAdjustedRequest(request), response, error);
}

- (id)initWithRequest:(NSURLRequest *)request delegate:(id)delegate {
    return %orig(PinterestAdjustedRequest(request), delegate);
}

- (id)initWithRequest:(NSURLRequest *)request
             delegate:(id)delegate
     startImmediately:(BOOL)startImmediately {
    return %orig(PinterestAdjustedRequest(request), delegate, startImmediately);
}
%end

%hook NSHTTPCookieStorage
+ (NSHTTPCookieStorage *)sharedHTTPCookieStorage {
    NSHTTPCookieStorage *storage = %orig;
    [storage setCookieAcceptPolicy:NSHTTPCookieAcceptPolicyAlways];
    return storage;
}
%end

%end

%ctor {
    %init(PinterestFix);
    NSLog(@"[wat3ruse] Pinterest iOS 6 fix loaded");
}
