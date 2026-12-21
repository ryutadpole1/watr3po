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

static BOOL PinterestAPIPath(NSURL *url) {
    NSString *path = url.path.lowercaseString;
    return [path hasPrefix:@"/resource/"] ||
           [path hasPrefix:@"/v3/"] ||
           [path hasPrefix:@"/secure/"] ||
           [path hasPrefix:@"/api/"] ||
           [path hasPrefix:@"/oauth"];
}

static BOOL PinterestRequestIsSafeToAdjust(NSURLRequest *request) {
    if (!PinterestHost(request.URL) || PinterestAPIHost(request.URL) || PinterestAPIPath(request.URL)) {
        return NO;
    }
    NSString *method = request.HTTPMethod.uppercaseString;
    if (![method isEqualToString:@"GET"] && ![method isEqualToString:@"HEAD"]) {
        return NO;
    }
    if (request.HTTPBody.length > 0 || request.HTTPBodyStream != nil) {
        return NO;
    }
    if ([request valueForHTTPHeaderField:@"Authorization"].length > 0) {
        return NO;
    }
    return YES;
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
    if (!PinterestRequestIsSafeToAdjust(request)) {
        return;
    }
    [request setValue:kPinterestUserAgent forHTTPHeaderField:@"User-Agent"];
}

static NSURLRequest *PinterestAdjustedRequest(NSURLRequest *request) {
    if (!PinterestRequestIsSafeToAdjust(request)) {
        return request;
    }
    @try {
        NSMutableURLRequest *adjusted = [request mutableCopy];
        NSURL *httpsURL = PinterestHTTPSURL(adjusted.URL);
        if (httpsURL) {
            adjusted.URL = httpsURL;
        }
        PinterestApplyHeaders(adjusted);
        NSLog(@"[wat3ruse] adjusted %@ %@", adjusted.HTTPMethod, adjusted.URL.absoluteString);
        return adjusted;
    } @catch (NSException *exception) {
        NSLog(@"[wat3ruse] request adjustment failed: %@", exception);
        return request;
    }
}

%group PinterestFix

%hook NSMutableURLRequest
- (void)setValue:(NSString *)value forHTTPHeaderField:(NSString *)field {
    if (field.length > 0 &&
        [field caseInsensitiveCompare:@"User-Agent"] == NSOrderedSame &&
        PinterestRequestIsSafeToAdjust(self)) {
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

%end

%ctor {
    %init(PinterestFix);
    NSLog(@"[wat3ruse] Pinterest iOS 6 fix 1.0.3 loaded");
}
