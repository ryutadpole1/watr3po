#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <stdarg.h>
#import <stdlib.h>

static NSString *const WSCLogPrefix = @"[wat3rsound]";
static NSString *const WSCWebClientID = @"cmBYJoehwPPHLkKD9pjZXL0lIPgeYNb2";
static NSString *const WSCRedirectURI = @"https://secure.soundcloud.com/oauth2_callback";
static NSString *const WSCAuthHost = @"https://api-auth.soundcloud.com";
static NSString *const WSCChallengeUserAgent = @"Mozilla/5.0 (iPhone; CPU iPhone OS 12_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/12.1 Mobile/15E148 Safari/604.1";
static NSString *const WSCOAuthHost = @"https://secure.soundcloud.com";
static NSString *const WSCCsrfToken = @"e7c332657c1c3f8f979df727c11f57a17063d99c3cd06174a8a05642dce16f6e";
static NSString *const WSCSignatureSecret = @"0763ed7314c69015fd4a0dc16bbf4b90";
static NSString *const WSCDefaultRecaptchaKey = @"6Lf_t_wUAAAAACyAReaZlQzxI0fxbxhNCwrngjp6";
static NSString *WSCClientID;
static NSString *WSCToken;
static NSString *WSCUserID;
static NSString *WSCRefreshToken;

static NSString *WSCPendingUsername;
static NSString *WSCPendingPassword;
static id WSCPendingAuthObject;
static NSUInteger WSCDataDomeRound;
static void WSCPerformLogin(NSString *username, NSString *password, id authObject);
typedef void (^WSCDataDomeCompletion)(BOOL solved);

static void WSCClearPendingLogin(void)
{
    [WSCPendingUsername release];
    [WSCPendingPassword release];
    [WSCPendingAuthObject release];
    WSCPendingUsername = nil;
    WSCPendingPassword = nil;
    WSCPendingAuthObject = nil;
}

static void WSCLog(NSString *format, ...)
{
    va_list args;
    va_start(args, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    NSLog(@"%@ %@", WSCLogPrefix, message);
    [message release];
}

static NSString *WSCString(id value)
{
    if ([value isKindOfClass:[NSString class]])
        return value;
    if ([value isKindOfClass:[NSNumber class]])
        return [value stringValue];
    return nil;
}

static NSString *WSCFirstString(NSDictionary *dictionary, NSArray *keys)
{
    for (NSString *key in keys) {
        NSString *value = WSCString([dictionary objectForKey:key]);
        if (value.length)
            return value;
    }
    return nil;
}

static void WSCLoadCredentials(void)
{
    NSMutableDictionary *values = [NSMutableDictionary dictionary];

    NSData *fileData = [NSData dataWithContentsOfFile:@"/var/mobile/Documents/wat3rsound.json"];
    if (fileData) {
        id parsed = [NSJSONSerialization JSONObjectWithData:fileData options:0 error:NULL];
        if ([parsed isKindOfClass:[NSDictionary class]])
            [values addEntriesFromDictionary:parsed];
    }

    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:
                           @"/var/mobile/Library/Preferences/com.wat3ruse.wat3rsound.plist"];
    if (prefs)
        [values addEntriesFromDictionary:prefs];

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSArray *appKeys = @[ @"SC_ActiveClientID", @"SC_DataDomeClientID", @"SC_SavedOAuthUserID",
                          @"SC_SavedOAuthToken", @"SC_SavedOAuthEmail",
                          @"wat3rsound_client_id", @"wat3rsound_oauth_token",
                          @"wat3rsound_refresh_token", @"wat3rsound_user_id" ];
    for (NSString *key in appKeys) {
        id value = [defaults objectForKey:key];
        if (value)
            [values setObject:value forKey:key];
    }

    WSCClientID = [WSCFirstString(values, @[ @"client_id", @"ClientID", @"clientId", @"SC_ActiveClientID",
                                             @"SC_DataDomeClientID", @"wat3rsound_client_id" ]) copy];
    WSCToken = [WSCFirstString(values, @[ @"oauth_token", @"OAuthToken", @"token", @"SC_SavedOAuthToken",
                                          @"wat3rsound_oauth_token" ]) copy];
    WSCUserID = [WSCFirstString(values, @[ @"user_id", @"UserID", @"uid", @"SC_SavedOAuthUserID",
                                           @"wat3rsound_user_id" ]) copy];
    WSCRefreshToken = [WSCFirstString(values, @[ @"refresh_token", @"wat3rsound_refresh_token" ]) copy];

    if (!WSCClientID.length)
        WSCClientID = [WSCWebClientID copy];

    if ([WSCToken hasPrefix:@"OAuth "])
        WSCToken = [WSCToken substringFromIndex:6];

    WSCLog(@"credentials client_id=%@ token=%@ user_id=%@",
           WSCClientID.length ? @"yes" : @"no",
           WSCToken.length ? @"yes" : @"no",
           WSCUserID.length ? WSCUserID : @"unknown");
}

static BOOL WSCContains(NSString *string, NSString *needle)
{
    return [string rangeOfString:needle].location != NSNotFound;
}

static NSString *WSCReplace(NSString *string, NSString *from, NSString *to)
{
    return [string stringByReplacingOccurrencesOfString:from withString:to];
}

static NSString *WSCReplacePrefix(NSString *string, NSString *prefix, NSString *replacement)
{
    if (![string hasPrefix:prefix])
        return string;
    return [replacement stringByAppendingString:[string substringFromIndex:prefix.length]];
}

static NSString *WSCEncoded(NSString *value)
{
    return [value stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
}

static NSString *WSCRemoveQueryParameter(NSString *url, NSString *key)
{
    NSRange question = [url rangeOfString:@"?"];
    if (question.location == NSNotFound)
        return url;

    NSString *base = [url substringToIndex:question.location];
    NSString *query = [url substringFromIndex:question.location + 1];
    NSMutableArray *kept = [NSMutableArray array];
    NSString *prefix = [key stringByAppendingString:@"="];

    for (NSString *part in [query componentsSeparatedByString:@"&"]) {
        if (!part.length || [part hasPrefix:prefix])
            continue;
        [kept addObject:part];
    }

    if (!kept.count)
        return base;
    return [base stringByAppendingFormat:@"?%@", [kept componentsJoinedByString:@"&"]];
}

static NSString *WSCAppendCredentials(NSString *url)
{
    if (!WSCClientID.length && !WSCToken.length)
        return url;

    NSMutableArray *params = [NSMutableArray array];
    if (WSCClientID.length)
        [params addObject:[@"client_id=" stringByAppendingString:WSCEncoded(WSCClientID)]];
    if (WSCToken.length)
        [params addObject:[@"oauth_token=" stringByAppendingString:WSCEncoded(WSCToken)]];
    if (!params.count)
        return url;

    NSString *separator = WSCContains(url, @"?") ? @"&" : @"?";
    return [url stringByAppendingFormat:@"%@%@", separator, [params componentsJoinedByString:@"&"]];
}

static NSString *WSCRewritePath(NSString *path)
{
    path = WSCReplacePrefix(path, @"/e1/", @"/");
    path = WSCReplace(path, @"/users/soundcloud%3Ausers%3A", @"/users/");

    path = WSCReplacePrefix(path, @"/me/stream/exclusive", @"/stream");
    path = WSCReplacePrefix(path, @"/me/stream", @"/stream");
    path = WSCReplacePrefix(path, @"/me/activities", @"/activities");
    path = WSCReplacePrefix(path, @"/me/feed", @"/stream");

    if (WSCUserID.length) {
        NSString *user = WSCUserID;
        path = WSCReplacePrefix(path, @"/me/favorites", [@"/users/" stringByAppendingFormat:@"%@/likes", user]);
        path = WSCReplacePrefix(path, @"/me/likes", [@"/users/" stringByAppendingFormat:@"%@/likes", user]);
        path = WSCReplacePrefix(path, @"/me/tracks", [@"/stream/users/" stringByAppendingString:user]);
        path = WSCReplacePrefix(path, @"/me/sounds", [@"/stream/users/" stringByAppendingString:user]);
        path = WSCReplacePrefix(path, @"/me/followings/ids",
                                [@"/users/" stringByAppendingFormat:@"%@/followings/ids", user]);
        path = WSCReplacePrefix(path, @"/me/followings",
                                [@"/users/" stringByAppendingFormat:@"%@/followings", user]);
        path = WSCReplacePrefix(path, @"/me/followers",
                                [@"/users/" stringByAppendingFormat:@"%@/followers", user]);
        path = WSCReplacePrefix(path, @"/me/playlists",
                                [@"/users/" stringByAppendingFormat:@"%@/playlists", user]);
        path = WSCReplacePrefix(path, @"/me/playlist_likes",
                                [@"/users/" stringByAppendingFormat:@"%@/playlist_likes", user]);
        path = WSCReplacePrefix(path, @"/me/playlist_reposts",
                                [@"/users/" stringByAppendingFormat:@"%@/playlist_reposts", user]);
        if (WSCContains(path, @"/track_likes/") && !WSCContains(path, @"/track_likes/ids"))
            path = WSCReplacePrefix(path, @"/me/track_likes/",
                                    [@"/users/" stringByAppendingFormat:@"%@/track_likes/", user]);
        if (WSCContains(path, @"/track_reposts/") && !WSCContains(path, @"/track_reposts/ids"))
            path = WSCReplacePrefix(path, @"/me/track_reposts/",
                                    [@"/users/" stringByAppendingFormat:@"%@/track_reposts/", user]);

        NSArray *emptyEndpoints = @[ @"/me/permissions", @"/me/devices", @"/me/friends",
                                     @"/me/photos", @"/me/orders", @"/me/connections",
                                     @"/me/email-confirmations" ];
        for (NSString *endpoint in emptyEndpoints) {
            if (WSCContains(path, endpoint)) {
                path = [@"/users/" stringByAppendingFormat:@"%@/followings", user];
                break;
            }
        }
    }

    path = WSCReplacePrefix(path, @"/search/suggest/sounds", @"/search/queries");
    path = WSCReplacePrefix(path, @"/search/suggest/people", @"/search/queries");
    path = WSCReplacePrefix(path, @"/search/suggest", @"/search/queries");
    path = WSCReplacePrefix(path, @"/search/queries/sounds", @"/search/queries");
    path = WSCReplacePrefix(path, @"/search/queries/people", @"/search/queries");
    path = WSCReplacePrefix(path, @"/search/sounds", @"/search/tracks");
    path = WSCReplacePrefix(path, @"/search/people", @"/search/users");
    path = WSCReplacePrefix(path, @"/search/sets", @"/search/playlists");

    path = WSCReplace(path, @"/favoriters", @"/likers");

    if ([path hasPrefix:@"/users/"] && [path hasSuffix:@"/sounds"]) {
        path = [path substringToIndex:path.length - 7];
        path = [@"/stream" stringByAppendingString:path];
    }

    return path;
}

static NSString *WSCRewriteURLString(NSString *url)
{
    if (!WSCContains(url, @"api.soundcloud.com") && !WSCContains(url, @"api-v2.soundcloud.com"))
        return url;

    if (WSCContains(url, @"/oauth2/"))
        return url;

    NSString *host = nil;
    if ([url hasPrefix:@"https://api.soundcloud.com"])
        host = @"https://api.soundcloud.com";
    else if ([url hasPrefix:@"http://api.soundcloud.com"])
        host = @"http://api.soundcloud.com";
    else if ([url hasPrefix:@"https://api-v2.soundcloud.com"])
        host = @"https://api-v2.soundcloud.com";
    else
        return url;

    NSString *rest = [url substringFromIndex:host.length];

    NSRange question = [rest rangeOfString:@"?"];
    NSString *path = question.location == NSNotFound ? rest : [rest substringToIndex:question.location];
    NSString *query = question.location == NSNotFound ? nil : [rest substringFromIndex:question.location + 1];

    path = WSCRewritePath(path);

    if (query.length) {
        if (WSCContains(path, @"/ids"))
            query = WSCReplace(query, @"limit=10&", @"limit=200&");
        if (WSCContains(path, @"/comments")) {
            query = WSCReplace(query, @"linked_partitioning=1", @"threaded=0&filter_replies=1");
        }
    }

    NSString *rewritten = [@"https://api-v2.soundcloud.com" stringByAppendingString:path];
    if (query.length)
        rewritten = [rewritten stringByAppendingFormat:@"?%@", query];

    rewritten = WSCRemoveQueryParameter(rewritten, @"client_id");
    rewritten = WSCRemoveQueryParameter(rewritten, @"oauth_token");
    return WSCAppendCredentials(rewritten);
}

static void WSCNormalizeUser(NSMutableDictionary *user)
{
    if (user[@"likes_count"] && !user[@"public_favorites_count"])
        user[@"public_favorites_count"] = user[@"likes_count"];
    if (!user[@"permalink_url"] && user[@"permalink"])
        user[@"permalink_url"] = [@"https://soundcloud.com/" stringByAppendingString:user[@"permalink"]];
}

static void WSCNormalizeTrack(NSMutableDictionary *track)
{
    NSDictionary *media = track[@"media"];
    if (!track[@"stream_url"] && [media isKindOfClass:[NSDictionary class]]) {
        NSArray *transcodings = media[@"transcodings"];
        if ([transcodings isKindOfClass:[NSArray class]]) {
            for (NSDictionary *transcoding in transcodings) {
                NSDictionary *format = transcoding[@"format"];
                NSString *protocol = [format isKindOfClass:[NSDictionary class]] ? format[@"protocol"] : nil;
                NSString *url = transcoding[@"url"];
                if ([protocol isEqualToString:@"progressive"] && url.length) {
                    if ([url hasPrefix:@"/"])
                        url = [@"https://api-v2.soundcloud.com" stringByAppendingString:url];
                    track[@"stream_url"] = url;
                    break;
                }
            }
        }
    }

    if (!track[@"stream_url"] && track[@"id"]) {
        track[@"stream_url"] = [NSString stringWithFormat:@"https://api-v2.soundcloud.com/tracks/%@/stream", track[@"id"]];
    }

    if (track[@"likes_count"] && !track[@"public_favorites_count"])
        track[@"public_favorites_count"] = track[@"likes_count"];
    if (!track[@"streamable"])
        track[@"streamable"] = @YES;

    NSDictionary *user = track[@"user"];
    if ([user isKindOfClass:[NSDictionary class]]) {
        NSMutableDictionary *mutableUser = [user mutableCopy];
        WSCNormalizeUser(mutableUser);
        track[@"user"] = mutableUser;
    }
}

static id WSCNormalizeJSON(id object)
{
    if ([object isKindOfClass:[NSArray class]]) {
        NSMutableArray *result = [NSMutableArray arrayWithCapacity:[object count]];
        for (id item in object)
            [result addObject:WSCNormalizeJSON(item)];
        return result;
    }

    if (![object isKindOfClass:[NSDictionary class]])
        return object;

    NSMutableDictionary *dictionary = [[object mutableCopy] autorelease];
    for (NSString *key in [dictionary allKeys]) {
        id value = WSCNormalizeJSON(dictionary[key]);
        if (value)
            dictionary[key] = value;
    }

    NSString *kind = dictionary[@"kind"];
    if ([kind isEqualToString:@"track"] || dictionary[@"stream_url"] || dictionary[@"media"])
        WSCNormalizeTrack(dictionary);
    else if ([kind isEqualToString:@"user"] || (dictionary[@"username"] && dictionary[@"permalink"]))
        WSCNormalizeUser(dictionary);
    else if ([kind isEqualToString:@"playlist"] && [dictionary[@"tracks"] isKindOfClass:[NSArray class]]) {
        NSMutableArray *tracks = [NSMutableArray array];
        for (id track in dictionary[@"tracks"]) {
            if ([track isKindOfClass:[NSDictionary class]]) {
                NSMutableDictionary *mutableTrack = [track mutableCopy];
                WSCNormalizeTrack(mutableTrack);
                [tracks addObject:mutableTrack];
            } else {
                [tracks addObject:track];
            }
        }
        dictionary[@"tracks"] = tracks;
    }

    if ([dictionary[@"collection"] isKindOfClass:[NSArray class]])
        return [[dictionary[@"collection"] retain] autorelease];

    return dictionary;
}

static void WSCExchangeInstanceMethod(Class cls, SEL original, SEL replacement)
{
    Method first = class_getInstanceMethod(cls, original);
    Method second = class_getInstanceMethod(cls, replacement);
    if (first && second)
        method_exchangeImplementations(first, second);
}

static void WSCExchangeClassMethod(Class cls, SEL original, SEL replacement)
{
    Method first = class_getClassMethod(cls, original);
    Method second = class_getClassMethod(cls, replacement);
    if (first && second)
        method_exchangeImplementations(first, second);
}

static void WSCSetInstanceImplementation(Class cls, SEL selector, IMP implementation)
{
    Method method = class_getInstanceMethod(cls, selector);
    if (method)
        method_setImplementation(method, implementation);
}

@interface NSMutableURLRequest (Watscloud)
- (void)wsc_setURL:(NSURL *)URL;
- (void)wsc_setValue:(NSString *)value forHTTPHeaderField:(NSString *)field;
@end

@implementation NSMutableURLRequest (Watscloud)

- (void)wsc_setURL:(NSURL *)URL
{
    NSString *rewritten = WSCRewriteURLString([URL absoluteString]);
    NSURL *finalURL = [NSURL URLWithString:rewritten];
    [self wsc_setURL:finalURL ?: URL];

    BOOL isAuthHost = WSCContains(finalURL.host, @"api-auth.soundcloud.com") ||
                      WSCContains(finalURL.host, @"secure.soundcloud.com");
    if (WSCToken.length && finalURL && WSCContains(finalURL.host, @"soundcloud.com") && !isAuthHost) {
        NSString *authorization = [@"OAuth " stringByAppendingString:WSCToken];
        [self setValue:authorization forHTTPHeaderField:@"Authorization"];
    }
}

- (void)wsc_setValue:(NSString *)value forHTTPHeaderField:(NSString *)field
{
    if (WSCToken.length && [field caseInsensitiveCompare:@"Authorization"] == NSOrderedSame) {
        NSString *host = [[self URL] host];
        BOOL isAuthHost = WSCContains(host, @"api-auth.soundcloud.com") ||
                          WSCContains(host, @"secure.soundcloud.com");
        if (WSCContains(host, @"soundcloud.com") && !isAuthHost)
            value = [@"OAuth " stringByAppendingString:WSCToken];
    }
    [self wsc_setValue:value forHTTPHeaderField:field];
}

@end

@interface NSJSONSerialization (Watscloud)
+ (id)wsc_JSONObjectWithData:(NSData *)data options:(NSJSONReadingOptions)options error:(NSError **)error;
@end

@implementation NSJSONSerialization (Watscloud)

+ (id)wsc_JSONObjectWithData:(NSData *)data options:(NSJSONReadingOptions)options error:(NSError **)error
{
    id object = [self wsc_JSONObjectWithData:data options:options error:error];
    return WSCNormalizeJSON(object);
}

@end

#import <CommonCrypto/CommonDigest.h>

static NSError *WSCError(NSString *message)
{
    return [NSError errorWithDomain:@"com.wat3ruse.wat3rsound"
                               code:1
                           userInfo:@{ NSLocalizedDescriptionKey: message ?: @"SoundCloud login failed." }];
}

static NSString *WSCWebUserAgent(void)
{
    NSString *version = [[[UIDevice currentDevice] systemVersion] stringByReplacingOccurrencesOfString:@"." withString:@"_"];
    return [NSString stringWithFormat:
            @"Mozilla/5.0 (iPhone; CPU iPhone OS %@ like Mac OS X) AppleWebKit/536.26 (KHTML, like Gecko) Version/6.0 Mobile/10B350 Safari/8536.25",
            version];
}

static NSString *WSCDeviceID(void)
{
    static NSString *deviceID;
    if (deviceID)
        return deviceID;

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    deviceID = [[defaults stringForKey:@"wat3rsound_device_id"] copy];
    if (!deviceID.length) {
        deviceID = [[[NSUUID UUID] UUIDString] copy];
        [defaults setObject:deviceID forKey:@"wat3rsound_device_id"];
        [defaults synchronize];
    }
    return deviceID;
}

static NSData *WSCRandomData(NSUInteger length)
{
    NSMutableData *data = [NSMutableData dataWithLength:length];
    arc4random_buf(data.mutableBytes, length);
    return data;
}

static NSString *WSCBase64Data(NSData *data, BOOL urlSafe)
{
    static const char standard[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    static const char web[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
    const char *table = urlSafe ? web : standard;
    const unsigned char *bytes = data.bytes;
    NSUInteger length = data.length;
    NSMutableString *result = [NSMutableString stringWithCapacity:((length + 2) / 3) * 4];

    for (NSUInteger i = 0; i < length; i += 3) {
        NSUInteger remaining = length - i;
        unsigned int value = (unsigned int)bytes[i] << 16;
        if (remaining > 1) value |= (unsigned int)bytes[i + 1] << 8;
        if (remaining > 2) value |= (unsigned int)bytes[i + 2];

        [result appendFormat:@"%c", table[(value >> 18) & 0x3f]];
        [result appendFormat:@"%c", table[(value >> 12) & 0x3f]];
        if (remaining > 1)
            [result appendFormat:@"%c", table[(value >> 6) & 0x3f]];
        else if (!urlSafe)
            [result appendString:@"="];
        if (remaining > 2)
            [result appendFormat:@"%c", table[value & 0x3f]];
        else if (!urlSafe)
            [result appendString:@"="];
    }
    return result;
}

static NSString *WSCBase64URL(NSData *data)
{
    return WSCBase64Data(data, YES);
}

static NSString *WSCBase64(NSData *data)
{
    return WSCBase64Data(data, NO);
}

static NSData *WSCSHA256(NSData *data)
{
    unsigned char digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes, (CC_LONG)data.length, digest);
    return [NSData dataWithBytes:digest length:sizeof(digest)];
}

static NSString *WSCFormEncode(NSString *value)
{
    if (!value.length)
        return @"";
    CFStringRef escaped = CFURLCreateStringByAddingPercentEscapes(NULL,
                                                                  (CFStringRef)value,
                                                                  NULL,
                                                                  CFSTR("!*'();:@&=+$,/?%#[]"),
                                                                  kCFStringEncodingUTF8);
    return [(NSString *)escaped autorelease];
}

static NSString *WSCQueryValue(NSString *url, NSString *key)
{
    if (!url.length)
        return nil;

    NSRange question = [url rangeOfString:@"?"];
    if (question.location == NSNotFound)
        return nil;

    NSString *query = [url substringFromIndex:question.location + 1];
    NSRange fragment = [query rangeOfString:@"#"];
    if (fragment.location != NSNotFound)
        query = [query substringToIndex:fragment.location];

    for (NSString *part in [query componentsSeparatedByString:@"&"]) {
        NSRange equals = [part rangeOfString:@"="];
        NSString *name = equals.location == NSNotFound ? part : [part substringToIndex:equals.location];
        NSString *value = equals.location == NSNotFound ? @"" : [part substringFromIndex:equals.location + 1];
        if ([name isEqualToString:key])
            return [value stringByReplacingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
    }
    return nil;
}

static NSString *WSCSignature(NSString *identifier, NSString *clientID, NSString *secret, NSString *userAgent)
{
    NSString *version = @"8";
    NSString *values = @"1-1-500-0-153600-1024-0-0";
    NSString *payload = [NSString stringWithFormat:@"%@%@%@%@%@%@%@%@",
                         secret, version, values, userAgent, identifier, clientID, values, secret];

    unsigned int hash = 8011470;
    for (NSUInteger i = 0; i < payload.length; ++i) {
        hash = (hash >> 1) + ((hash & 1) << 23);
        hash += [payload characterAtIndex:i];
        hash &= 0xFFFFFF;
    }
    return [NSString stringWithFormat:@"%@:%@:%x:0", version, values, hash];
}

static NSMutableURLRequest *WSCBaseRequest(NSString *urlString)
{
    NSURL *url = [NSURL URLWithString:urlString];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:30];
    [request setValue:WSCWebUserAgent() forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://secure.soundcloud.com" forHTTPHeaderField:@"Origin"];
    [request setValue:@"https://secure.soundcloud.com/" forHTTPHeaderField:@"Referer"];
    [request setValue:WSCCsrfToken forHTTPHeaderField:@"X-Csrf-Token"];
    [request setValue:@"unknown" forHTTPHeaderField:@"X-Anonymous-Id"];
    [request setValue:WSCDeviceID() forHTTPHeaderField:@"X-Tracking-Anonymous-Id"];
    [request setHTTPShouldHandleCookies:YES];
    return request;
}

static NSMutableURLRequest *WSCJSONRequest(NSString *urlString, NSDictionary *body)
{
    NSMutableURLRequest *request = WSCBaseRequest(urlString);
    [request setHTTPMethod:@"POST"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    if (body) {
        NSData *data = [NSJSONSerialization dataWithJSONObject:body options:0 error:NULL];
        if (data)
            [request setHTTPBody:data];
    }
    return request;
}

static NSMutableURLRequest *WSCFormRequest(NSString *urlString, NSDictionary *body)
{
    NSMutableURLRequest *request = WSCBaseRequest(urlString);
    [request setHTTPMethod:@"POST"];
    [request setValue:@"application/x-www-form-urlencoded; charset=UTF-8" forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];

    NSMutableArray *pairs = [NSMutableArray array];
    for (NSString *key in body) {
        NSString *value = WSCString(body[key]) ?: @"";
        [pairs addObject:[NSString stringWithFormat:@"%@=%@", WSCFormEncode(key), WSCFormEncode(value)]];
    }
    [request setHTTPBody:[[pairs componentsJoinedByString:@"&"] dataUsingEncoding:NSUTF8StringEncoding]];
    return request;
}

static NSString *WSCLoginErrorMessage(NSData *data, NSInteger status)
{
    id json = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
    if ([json isKindOfClass:[NSDictionary class]]) {
        if ([json[@"url"] isKindOfClass:[NSString class]])
            return @"SoundCloud blocked the login request with its bot protection (DataDome). Try a different Wi-Fi or cellular network.";

        id errors = json[@"errors"];
        if ([errors isKindOfClass:[NSArray class]] && [errors count]) {
            id first = errors[0];
            if ([first isKindOfClass:[NSDictionary class]]) {
                NSString *message = WSCString(first[@"error_message"]) ?: WSCString(first[@"code"]);
                if (message.length)
                    return message;
            }
        }

        NSString *message = WSCString(json[@"error"]) ?: WSCString(json[@"message"]) ?: WSCString(json[@"error_description"]);
        if (message.length)
            return message;

        NSString *required = WSCString(json[@"required"]);
        if ([required isEqualToString:@"2fa"])
            return @"This account has two-factor authentication enabled. The beta cannot complete the 2FA step yet.";
        if ([required isEqualToString:@"email_verification"])
            return @"SoundCloud requires email verification before this account can sign in.";
    }
    return [NSString stringWithFormat:@"SoundCloud login failed (HTTP %ld).", (long)status];
}

typedef void (^WSCLoginCompletion)(NSData *data, NSHTTPURLResponse *response, NSURL *finalURL, NSString *location, NSError *error);

@interface WSCLoginHTTP : NSObject <NSURLConnectionDelegate, NSURLConnectionDataDelegate>
@property (nonatomic, retain) NSURLRequest *request;
@property (nonatomic, retain) NSURLConnection *connection;
@property (nonatomic, retain) NSMutableData *data;
@property (nonatomic, retain) NSHTTPURLResponse *response;
@property (nonatomic, retain) NSURL *finalURL;
@property (nonatomic, retain) NSString *redirectLocation;
@property (nonatomic, copy) WSCLoginCompletion completion;
@property (nonatomic, assign) BOOL finished;
- (id)initWithRequest:(NSURLRequest *)request completion:(WSCLoginCompletion)completion;
- (void)start;
@end

@implementation WSCLoginHTTP

- (id)initWithRequest:(NSURLRequest *)request completion:(WSCLoginCompletion)completion
{
    self = [super init];
    if (self) {
        self.request = request;
        self.completion = completion;
        self.data = [NSMutableData data];
        self.finalURL = request.URL;
    }
    return self;
}

- (void)start
{
    [self retain];
    self.connection = [[[NSURLConnection alloc] initWithRequest:self.request delegate:self startImmediately:NO] autorelease];
    [self.connection scheduleInRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    [self.connection start];
}

- (void)finishWithError:(NSError *)error
{
    if (self.finished)
        return;
    self.finished = YES;

    NSData *data = [[self.data copy] autorelease];
    NSHTTPURLResponse *response = [[self.response retain] autorelease];
    NSURL *finalURL = [[self.finalURL retain] autorelease];
    NSString *location = [[self.redirectLocation copy] autorelease];
    WSCLoginCompletion completion = [[self.completion copy] autorelease];
    self.completion = nil;

    if (completion)
        completion(data, response, finalURL, location, error);
    [self autorelease];
}

- (void)connection:(NSURLConnection *)connection didReceiveResponse:(NSURLResponse *)response
{
    self.response = (NSHTTPURLResponse *)response;
    self.finalURL = response.URL;
    [self.data setLength:0];

    if ([response isKindOfClass:[NSHTTPURLResponse class]]) {
        NSDictionary *headers = [(NSHTTPURLResponse *)response allHeaderFields];
        NSArray *cookies = [NSHTTPCookie cookiesWithResponseHeaderFields:headers forURL:response.URL];
        if (cookies.count)
            [[NSHTTPCookieStorage sharedHTTPCookieStorage] setCookies:cookies forURL:response.URL mainDocumentURL:nil];
        for (NSString *key in headers) {
            if ([key caseInsensitiveCompare:@"Location"] == NSOrderedSame) {
                self.redirectLocation = [[(NSHTTPURLResponse *)response allHeaderFields] objectForKey:key];
                break;
            }
        }
    }
}

- (void)connection:(NSURLConnection *)connection didReceiveData:(NSData *)data
{
    [self.data appendData:data];
}

- (NSURLRequest *)connection:(NSURLConnection *)connection
             willSendRequest:(NSURLRequest *)request
            redirectResponse:(NSURLResponse *)redirectResponse
{
    if (redirectResponse) {
        self.finalURL = request.URL;
        if ([redirectResponse isKindOfClass:[NSHTTPURLResponse class]]) {
            NSDictionary *headers = [(NSHTTPURLResponse *)redirectResponse allHeaderFields];
            NSArray *cookies = [NSHTTPCookie cookiesWithResponseHeaderFields:headers forURL:redirectResponse.URL];
            if (cookies.count)
                [[NSHTTPCookieStorage sharedHTTPCookieStorage] setCookies:cookies forURL:redirectResponse.URL mainDocumentURL:nil];
            for (NSString *key in headers) {
                if ([key caseInsensitiveCompare:@"Location"] == NSOrderedSame) {
                    self.redirectLocation = [headers objectForKey:key];
                    break;
                }
            }
        }
    }
    return request;
}

- (void)connectionDidFinishLoading:(NSURLConnection *)connection
{
    [self finishWithError:nil];
}

- (void)connection:(NSURLConnection *)connection didFailWithError:(NSError *)error
{
    [self finishWithError:error];
}

- (BOOL)connection:(NSURLConnection *)connection canAuthenticateAgainstProtectionSpace:(NSURLProtectionSpace *)space
{
    return [[space authenticationMethod] isEqualToString:NSURLAuthenticationMethodServerTrust];
}

- (void)connection:(NSURLConnection *)connection didReceiveAuthenticationChallenge:(NSURLAuthenticationChallenge *)challenge
{
    if ([challenge.protectionSpace.authenticationMethod isEqualToString:NSURLAuthenticationMethodServerTrust] &&
        [challenge.protectionSpace.host hasSuffix:@"soundcloud.com"]) {
        [challenge.sender useCredential:[NSURLCredential credentialForTrust:challenge.protectionSpace.serverTrust]
             forAuthenticationChallenge:challenge];
        return;
    }
    [challenge.sender performDefaultHandlingForAuthenticationChallenge:challenge];
}

- (void)connection:(NSURLConnection *)connection willSendRequestForAuthenticationChallenge:(NSURLAuthenticationChallenge *)challenge
{
    [self connection:connection didReceiveAuthenticationChallenge:challenge];
}

- (void)dealloc
{
    [_request release];
    [_connection release];
    [_data release];
    [_response release];
    [_finalURL release];
    [_redirectLocation release];
    [_completion release];
    [super dealloc];
}

@end

static NSString *WSCFindCode(NSURL *finalURL, NSString *location, id json)
{
    NSString *code = WSCQueryValue([finalURL absoluteString], @"code");
    if (!code.length)
        code = WSCQueryValue(location, @"code");
    if (!code.length && [json isKindOfClass:[NSDictionary class]]) {
        code = WSCString(json[@"code"]) ?: WSCString(json[@"authorization_code"]);
        if (!code.length) {
            NSString *redirect = WSCString(json[@"redirect_uri"]) ?: WSCString(json[@"redirect_url"]) ?: WSCString(json[@"url"]);
            code = WSCQueryValue(redirect, @"code");
        }
    }
    return code;
}

static void WSCSaveCredentials(void)
{
    NSMutableDictionary *values = [NSMutableDictionary dictionary];
    NSDictionary *existing = [NSDictionary dictionaryWithContentsOfFile:@"/var/mobile/Documents/wat3rsound.json"];
    if (existing)
        [values addEntriesFromDictionary:existing];
    if (WSCClientID.length) values[@"client_id"] = WSCClientID;
    if (WSCToken.length) values[@"oauth_token"] = WSCToken;
    if (WSCRefreshToken.length) values[@"refresh_token"] = WSCRefreshToken;
    if (WSCUserID.length) values[@"user_id"] = WSCUserID;

    NSData *data = [NSJSONSerialization dataWithJSONObject:values options:NSJSONWritingPrettyPrinted error:NULL];
    [data writeToFile:@"/var/mobile/Documents/wat3rsound.json" atomically:YES];

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if (WSCClientID.length) [defaults setObject:WSCClientID forKey:@"wat3rsound_client_id"];
    if (WSCToken.length) [defaults setObject:WSCToken forKey:@"wat3rsound_oauth_token"];
    if (WSCRefreshToken.length) [defaults setObject:WSCRefreshToken forKey:@"wat3rsound_refresh_token"];
    if (WSCUserID.length) [defaults setObject:WSCUserID forKey:@"wat3rsound_user_id"];
    [defaults synchronize];
}

static void WSCApplyToken(id authObject, NSDictionary *tokenInfo)
{
    NSString *access = WSCString(tokenInfo[@"access_token"]);
    NSString *refresh = WSCString(tokenInfo[@"refresh_token"]);
    NSNumber *expiresIn = [tokenInfo[@"expires_in"] isKindOfClass:[NSNumber class]] ? tokenInfo[@"expires_in"] : nil;
    NSDate *expiresAt = expiresIn ? [NSDate dateWithTimeIntervalSinceNow:[expiresIn doubleValue]] : nil;

    NSSet *scope = nil;
    NSString *scopeString = WSCString(tokenInfo[@"scope"]);
    if (scopeString.length)
        scope = [NSSet setWithArray:[scopeString componentsSeparatedByString:@" "]];

    NSString *body = nil;
    NSData *bodyData = [NSJSONSerialization dataWithJSONObject:tokenInfo options:0 error:NULL];
    if (bodyData)
        body = [[[NSString alloc] initWithData:bodyData encoding:NSUTF8StringEncoding] autorelease];

    Class tokenClass = objc_getClass("NXOAuth2AccessToken");
    id token = nil;
    if (tokenClass) {
        token = [[tokenClass alloc] initWithAccessToken:access
                                            refreshToken:refresh
                                               expiresAt:expiresAt
                                                   scope:scope
                                            responseBody:body
                                               tokenType:WSCString(tokenInfo[@"token_type"]) ?: @"OAuth"];
    }

    id oauthClient = nil;
    @try {
        oauthClient = [authObject valueForKey:@"oauthClient"];
    } @catch (NSException *exception) {
    }

    if (token && oauthClient && [oauthClient respondsToSelector:@selector(setAccessToken:)])
        [oauthClient setAccessToken:token];

    if (token && [authObject respondsToSelector:@selector(oauthClientDidGetAccessToken:)]) {
        [authObject performSelector:@selector(oauthClientDidGetAccessToken:) withObject:token];
    } else if ([authObject respondsToSelector:@selector(setAuthenticated:)]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(authObject, @selector(setAuthenticated:), YES);
    }

    [token release];
}

static void WSCFetchMe(NSString *accessToken, void (^completion)(NSString *userID))
{
    NSString *url = [NSString stringWithFormat:@"https://api-v2.soundcloud.com/me?client_id=%@",
                     WSCFormEncode(WSCWebClientID)];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:30];
    [request setValue:[@"OAuth " stringByAppendingString:accessToken] forHTTPHeaderField:@"Authorization"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    [request setHTTPShouldHandleCookies:YES];

    WSCLoginHTTP *http = [[WSCLoginHTTP alloc] initWithRequest:request completion:^(NSData *data, NSHTTPURLResponse *response, NSURL *finalURL, NSString *location, NSError *error) {
        NSString *userID = nil;
        if (!error && data) {
            id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
            if ([json isKindOfClass:[NSDictionary class]]) {
                userID = WSCString(json[@"id"]) ?: WSCString(json[@"urn"]);
                if ([userID hasPrefix:@"soundcloud:users:"])
                    userID = [userID substringFromIndex:@"soundcloud:users:".length];
            }
        }
        if (completion)
            completion(userID);
    }];
    [http start];
    [http release];
}

static void WSCLoginSucceeded(id authObject, NSDictionary *tokenInfo)
{
    NSString *access = WSCString(tokenInfo[@"access_token"]);
    if (!access.length) {
        WSCLog(@"login response had no access token");
        return;
    }

    WSCClearPendingLogin();
    WSCDataDomeRound = 0;

    [WSCClientID release];
    WSCClientID = [WSCWebClientID copy];
    [WSCToken release];
    WSCToken = [access copy];
    [WSCRefreshToken release];
    WSCRefreshToken = [WSCString(tokenInfo[@"refresh_token"]) copy];

    WSCSaveCredentials();
    WSCLog(@"login succeeded, applying token");
    WSCApplyToken(authObject, tokenInfo);

    WSCFetchMe(access, ^(NSString *userID) {
        if (userID.length) {
            [WSCUserID release];
            WSCUserID = [userID copy];
            WSCSaveCredentials();
        }
        WSCLog(@"login user_id=%@", WSCUserID ?: @"unknown");
    });
}

static void WSCLoginFailed(id authObject, NSError *error)
{
    WSCLog(@"login failed: %@", error.localizedDescription);
    WSCClearPendingLogin();
    WSCDataDomeRound = 0;

    id oauthClient = nil;
    @try {
        oauthClient = [authObject valueForKey:@"oauthClient"];
    } @catch (NSException *exception) {
    }

    if ([authObject respondsToSelector:@selector(oauthClient:didFailToGetAccessTokenWithError:)]) {
        ((void (*)(id, SEL, id, id))objc_msgSend)(authObject,
                                                  @selector(oauthClient:didFailToGetAccessTokenWithError:),
                                                  oauthClient,
                                                  error);
    }

    dispatch_async(dispatch_get_main_queue(), ^{
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"wat3rsound login"
                                                        message:error.localizedDescription
                                                       delegate:nil
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
        [alert show];
        [alert release];
    });
}
static NSString *WSCDataDomeUIJS(void)
{
    static NSString *javascript;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSString *path = @"/usr/share/wat3rsound/datadome-ui.js";
        javascript = [[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL] retain];
        if (!javascript.length) {
            WSCLog(@"DataDome UI resource is missing at %@", path);
            javascript = [@"" retain];
        }
    });
    return javascript;
}

static void WSCSetDataDomeCookie(NSString *cookie)
{
    if (!cookie.length)
        return;

    NSString *value = nil;
    for (NSString *part in [cookie componentsSeparatedByString:@";"]) {
        NSString *item = [part stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if ([item hasPrefix:@"datadome="]) {
            value = [item substringFromIndex:[@"datadome=" length]];
            break;
        }
    }
    if (!value.length)
        return;

    NSDictionary *properties = @{
        NSHTTPCookieName: @"datadome",
        NSHTTPCookieValue: value,
        NSHTTPCookieDomain: @".soundcloud.com",
        NSHTTPCookiePath: @"/",
        NSHTTPCookieSecure: @"TRUE",
        NSHTTPCookieExpires: [NSDate dateWithTimeIntervalSinceNow:31536000]
    };
    NSHTTPCookie *parsed = [NSHTTPCookie cookieWithProperties:properties];
    if (parsed)
        [[NSHTTPCookieStorage sharedHTTPCookieStorage] setCookie:parsed];
}



@interface WSCDataDomeProtocol : NSURLProtocol
@end

@implementation WSCDataDomeProtocol
+ (BOOL)canInitWithRequest:(NSURLRequest *)request
{
    return [request.URL.host isEqualToString:@"ct.captcha-delivery.com"];
}

+ (NSURLRequest *)canonicalRequestForRequest:(NSURLRequest *)request
{
    return request;
}

- (void)startLoading
{
    NSHTTPURLResponse *response = [[NSHTTPURLResponse alloc] initWithURL:self.request.URL
                                                              statusCode:200
                                                             HTTPVersion:@"HTTP/1.1"
                                                            headerFields:@{ @"Content-Type": @"application/javascript" }];
    [self.client URLProtocol:self didReceiveResponse:response cacheStoragePolicy:NSURLCacheStorageNotAllowed];
    [self.client URLProtocol:self didLoadData:[NSData data]];
    [self.client URLProtocolDidFinishLoading:self];
    [response release];
}

- (void)stopLoading
{
}
@end

static void WSCInstallDataDomeProtocol(void)
{
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        [NSURLProtocol registerClass:[WSCDataDomeProtocol class]];
    });
}

@interface WSCDataDomeController : UIViewController <UIWebViewDelegate>
@property (nonatomic, retain) UIWebView *webView;
@property (nonatomic, retain) NSString *challengeURL;
@property (nonatomic, copy) WSCDataDomeCompletion completion;
@property (nonatomic, assign) BOOL finished;
@property (nonatomic, assign) BOOL injected;
@property (nonatomic, assign) NSUInteger injectionAttempts;
- (id)initWithChallengeURL:(NSString *)url completion:(WSCDataDomeCompletion)completion;
@end

@implementation WSCDataDomeController

- (id)initWithChallengeURL:(NSString *)url completion:(WSCDataDomeCompletion)completion
{
    self = [super init];
    if (self) {
        self.challengeURL = url;
        self.completion = completion;
        self.title = @"SoundCloud check";
        self.navigationItem.prompt = @"Complete the check. If it stays on verifying, tap the audio button.";
        self.navigationItem.leftBarButtonItem = [[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
                                                                                              target:self
                                                                                              action:@selector(cancelTapped:)] autorelease];
        self.navigationItem.rightBarButtonItem = [[[UIBarButtonItem alloc] initWithTitle:@"Continue"
                                                                                  style:UIBarButtonItemStyleDone
                                                                                 target:self
                                                                                 action:@selector(doneTapped:)] autorelease];
    }
    return self;
}

- (void)loadView
{
    UIView *root = [[UIView alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    root.backgroundColor = [UIColor whiteColor];
    root.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.view = root;
    [root release];

    UIWebView *web = [[UIWebView alloc] initWithFrame:self.view.bounds];
    web.delegate = self;
    web.scalesPageToFit = YES;
    web.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.webView = web;
    [web release];
    [self.view addSubview:self.webView];
}

- (void)viewDidLoad
{
    [super viewDidLoad];

    NSURL *url = [NSURL URLWithString:self.challengeURL];
    if (!url)
        return;

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:30];
    [request setValue:WSCChallengeUserAgent forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://api-auth.soundcloud.com/" forHTTPHeaderField:@"Referer"];
    [request setValue:@"text/html,application/xhtml+xml" forHTTPHeaderField:@"Accept"];
    [request setValue:@"en-US,en;q=0.9" forHTTPHeaderField:@"Accept-Language"];
    WSCInstallDataDomeProtocol();
    [self.webView loadRequest:request];
    [self performSelector:@selector(injectDataDome) withObject:nil afterDelay:3.0];
}

- (BOOL)webView:(UIWebView *)webView shouldStartLoadWithRequest:(NSURLRequest *)request navigationType:(UIWebViewNavigationType)navigationType
{
    if ([[[request URL] scheme] isEqualToString:@"wscdatadome"]) {
        NSString *cookie = WSCQueryValue([[request URL] absoluteString], @"cookie");
        WSCSetDataDomeCookie(cookie);
        [self finishWithSolved:YES];
        return NO;
    }
    return YES;
}

- (void)cancelTapped:(id)sender
{
    [self finishWithSolved:NO];
}

- (void)doneTapped:(id)sender
{
    [self finishWithSolved:YES];
}

- (void)finishWithSolved:(BOOL)solved
{
    if (self.finished)
        return;
    self.finished = YES;
    if (solved)
        WSCLog(@"captcha finished, cookies=%lu", (unsigned long)[[NSHTTPCookieStorage sharedHTTPCookieStorage] cookies].count);
    WSCDataDomeCompletion completion = [[self.completion copy] autorelease];
    self.completion = nil;
    UIViewController *presenter = self.navigationController ?: self;
    [presenter dismissViewControllerAnimated:YES completion:^{
        if (completion)
            completion(solved);
    }];
}

- (void)webViewDidFinishLoad:(UIWebView *)webView
{
    WSCLog(@"captcha page loaded: %@", webView.request.URL.absoluteString);
    [self injectDataDome];
}

- (void)injectDataDome
{
    if (self.injected || self.injectionAttempts >= 10)
        return;
    self.injectionAttempts++;

    NSString *hasBody = [self.webView stringByEvaluatingJavaScriptFromString:@"document.body ? '1' : '0'"];
    if (![hasBody isEqualToString:@"1"]) {
        [self performSelector:@selector(injectDataDome) withObject:nil afterDelay:2.0];
        return;
    }

    NSString *javascript = WSCDataDomeUIJS();
    if (!javascript.length) {
        WSCLog(@"captcha UI could not be injected: resource missing");
        return;
    }

    NSString *result = [self.webView stringByEvaluatingJavaScriptFromString:[javascript stringByAppendingString:@"\n'1';"]];
    if ([result isEqualToString:@"1"]) {
        self.injected = YES;
        WSCLog(@"captcha UI injected on attempt %lu", (unsigned long)self.injectionAttempts);
    } else {
        [self performSelector:@selector(injectDataDome) withObject:nil afterDelay:2.0];
    }
}

- (void)webView:(UIWebView *)webView didFailLoadWithError:(NSError *)error
{
    WSCLog(@"captcha page failed: %@", error.localizedDescription);
}

- (void)dealloc
{
    self.webView.delegate = nil;
    [_webView release];
    [_challengeURL release];
    [_completion release];
    [super dealloc];
}

@end

static UIViewController *WSCTopViewController(void)
{
    UIWindow *window = [[UIApplication sharedApplication] keyWindow];
    if (!window) {
        NSArray *windows = [[UIApplication sharedApplication] windows];
        if (windows.count)
            window = windows[0];
    }
    UIViewController *controller = window.rootViewController;
    while (controller.presentedViewController)
        controller = controller.presentedViewController;
    return controller;
}

static NSString *WSCDataDomeChallengeURL(NSData *data)
{
    if (!data)
        return nil;
    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    if (![json isKindOfClass:[NSDictionary class]])
        return nil;
    NSString *url = WSCString(json[@"url"]);
    if ([url rangeOfString:@"captcha-delivery.com"].location == NSNotFound)
        return nil;
    return url;
}

static void WSCSetDataDomeCookie(NSString *cookie);


static NSString *WSCNativeMatch(NSString *text, NSString *pattern)
{
    if (!text.length)
        return nil;
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:pattern options:0 error:NULL];
    NSTextCheckingResult *match = [regex firstMatchInString:text options:0 range:NSMakeRange(0, text.length)];
    if (!match || match.numberOfRanges < 2)
        return nil;
    return [text substringWithRange:[match rangeAtIndex:1]];
}

static NSString *WSCNativeValue(NSString *html, NSString *key)
{
    NSString *pattern = [NSString stringWithFormat:@"%@\\s*:\\s*['\"]([^'\"]+)['\"]", key];
    return WSCNativeMatch(html, pattern);
}

static NSString *WSCNativeQueryValue(NSString *urlString, NSString *key)
{
    NSURL *url = [NSURL URLWithString:urlString];
    for (NSString *pair in [[url query] componentsSeparatedByString:@"&"]) {
        NSArray *parts = [pair componentsSeparatedByString:@"="];
        if (parts.count == 2 && [[parts objectAtIndex:0] isEqualToString:key])
            return [[parts objectAtIndex:1] stringByReplacingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
    }
    return nil;
}

static NSString *WSCNativeDecode(NSString *value)
{
    return [[[value stringByReplacingOccurrencesOfString:@"&amp;" withString:@"&"]
             stringByReplacingOccurrencesOfString:@"&#39;" withString:@"'"]
            stringByReplacingOccurrencesOfString:@"&quot;" withString:@"\""];
}

static NSString *WSCNativeEncode(NSString *value)
{
    if (!value)
        return @"";
    CFStringRef escaped = CFURLCreateStringByAddingPercentEscapes(NULL,
                                                                  (CFStringRef)value,
                                                                  NULL,
                                                                  CFSTR("!*'();:@&=+$,/?%#[]"),
                                                                  kCFStringEncodingUTF8);
    return [(NSString *)escaped autorelease];
}

@interface WSCNativeCaptchaController : UIViewController
@property (nonatomic, retain) NSString *challengeURL;
@property (nonatomic, copy) WSCDataDomeCompletion completion;
@property (nonatomic, retain) NSDictionary *config;
@property (nonatomic, retain) AVAudioPlayer *audioPlayer;
@property (nonatomic, retain) UILabel *statusLabel;
@property (nonatomic, retain) UIButton *playButton;
@property (nonatomic, retain) UIButton *verifyButton;
@property (nonatomic, retain) UIButton *reloadButton;
@property (nonatomic, retain) UITextField *codeField;
@property (nonatomic, assign) BOOL finished;
@property (nonatomic, assign) BOOL loading;
- (id)initWithChallengeURL:(NSString *)url completion:(WSCDataDomeCompletion)completion;
@end

@implementation WSCNativeCaptchaController

- (id)initWithChallengeURL:(NSString *)url completion:(WSCDataDomeCompletion)completion
{
    self = [super init];
    if (self) {
        self.challengeURL = url;
        self.completion = completion;
        self.title = @"SoundCloud check";
        self.navigationItem.leftBarButtonItem = [[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
                                                                                              target:self
                                                                                              action:@selector(cancelTapped:)] autorelease];
    }
    return self;
}

- (void)loadView
{
    UIView *root = [[UIView alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    root.backgroundColor = [UIColor whiteColor];
    root.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.view = root;
    [root release];

    CGFloat width = CGRectGetWidth(self.view.bounds);
    UILabel *intro = [[UILabel alloc] initWithFrame:CGRectMake(18, 24, width - 36, 70)];
    intro.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    intro.backgroundColor = [UIColor clearColor];
    intro.numberOfLines = 0;
    intro.font = [UIFont systemFontOfSize:15];
    intro.text = @"Tap Play audio, listen to the six digits, then type them below.";
    [self.view addSubview:intro];
    [intro release];

    UIButton *play = [UIButton buttonWithType:UIButtonTypeRoundedRect];
    play.frame = CGRectMake(18, 108, width - 36, 44);
    play.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [play setTitle:@"Play audio" forState:UIControlStateNormal];
    [play addTarget:self action:@selector(playTapped:) forControlEvents:UIControlEventTouchUpInside];
    play.enabled = NO;
    self.playButton = play;
    [self.view addSubview:play];

    UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(18, 166, width - 36, 52)];
    field.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    field.borderStyle = UITextBorderStyleRoundedRect;
    field.font = [UIFont boldSystemFontOfSize:28];
    field.keyboardType = UIKeyboardTypeNumberPad;
    field.textAlignment = NSTextAlignmentCenter;
    field.placeholder = @"6 digits";
    self.codeField = field;
    [self.view addSubview:field];
    [field release];

    UIButton *verify = [UIButton buttonWithType:UIButtonTypeRoundedRect];
    verify.frame = CGRectMake(18, 230, width - 36, 44);
    verify.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [verify setTitle:@"Verify" forState:UIControlStateNormal];
    [verify addTarget:self action:@selector(verifyTapped:) forControlEvents:UIControlEventTouchUpInside];
    verify.enabled = NO;
    self.verifyButton = verify;
    [self.view addSubview:verify];

    UIButton *reload = [UIButton buttonWithType:UIButtonTypeRoundedRect];
    reload.frame = CGRectMake(18, 284, width - 36, 40);
    reload.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [reload setTitle:@"Reload check" forState:UIControlStateNormal];
    [reload addTarget:self action:@selector(reloadTapped:) forControlEvents:UIControlEventTouchUpInside];
    self.reloadButton = reload;
    [self.view addSubview:reload];

    UILabel *status = [[UILabel alloc] initWithFrame:CGRectMake(18, 336, width - 36, 80)];
    status.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    status.backgroundColor = [UIColor clearColor];
    status.numberOfLines = 0;
    status.font = [UIFont systemFontOfSize:14];
    status.textColor = [UIColor darkGrayColor];
    status.text = @"Loading check...";
    self.statusLabel = status;
    [self.view addSubview:status];
    [status release];
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.view.userInteractionEnabled = YES;
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:NULL];
    [self fetchChallenge];
}

- (void)viewDidAppear:(BOOL)animated
{
    [super viewDidAppear:animated];
    self.view.userInteractionEnabled = YES;
    self.view.window.userInteractionEnabled = YES;
    UIView *view = self.view;
    while (view) {
        view.userInteractionEnabled = YES;
        view = view.superview;
    }
    NSInteger guard = 0;
    while ([[UIApplication sharedApplication] isIgnoringInteractionEvents] && guard++ < 20)
        [[UIApplication sharedApplication] endIgnoringInteractionEvents];
}

- (void)fetchChallenge
{
    if (self.loading)
        return;
    self.loading = YES;
    self.playButton.enabled = NO;
    self.verifyButton.enabled = NO;
    self.statusLabel.text = @"Loading check...";

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:self.challengeURL]
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:30];
    [request setValue:WSCChallengeUserAgent forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"https://api-auth.soundcloud.com/" forHTTPHeaderField:@"Referer"];
    [request setValue:@"text/html,application/xhtml+xml" forHTTPHeaderField:@"Accept"];
    [request setValue:@"en-US,en;q=0.9" forHTTPHeaderField:@"Accept-Language"];
    [request setValue:@"identity" forHTTPHeaderField:@"Accept-Encoding"];

    WSCLoginHTTP *http = [[WSCLoginHTTP alloc] initWithRequest:request
                                                    completion:^(NSData *data, NSHTTPURLResponse *response, NSURL *finalURL, NSString *location, NSError *error) {
        self.loading = NO;
        if (error || !data.length) {
            self.statusLabel.text = @"Could not load the check. Tap Reload check.";
            return;
        }
        if (finalURL.absoluteString.length)
            self.challengeURL = finalURL.absoluteString;

        NSString *html = [[[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] autorelease];
        html = [html stringByReplacingOccurrencesOfString:@"\\/" withString:@"/"];
        html = [html stringByReplacingOccurrencesOfString:@"\\u002F" withString:@"/"];
        html = [html stringByReplacingOccurrencesOfString:@"&quot;" withString:@"\""];
        html = [html stringByReplacingOccurrencesOfString:@"&#39;" withString:@"'"];
        NSString *audioPath = WSCNativeValue(html, @"captchaAudioChallengePath");
        if (!audioPath.length)
            audioPath = WSCNativeMatch(html, @"https?://[^'\"\\s]+\\.wav");
        NSString *cid = WSCNativeValue(html, @"cid");
        if (!cid.length)
            cid = WSCNativeQueryValue(self.challengeURL, @"cid");
        NSString *hash = WSCNativeValue(html, @"hash");
        if (!hash.length)
            hash = WSCNativeQueryValue(self.challengeURL, @"hash");
        NSString *userEnv = WSCNativeValue(html, @"userEnv");
        NSString *sParam = WSCNativeValue(html, @"s");
        NSString *ua = WSCNativeValue(html, @"ua");
        NSString *seed = WSCNativeValue(html, @"captchaChallengeSeed");
        if (!seed.length)
            seed = WSCNativeMatch(html, @"image/\\d{4}-\\d{2}-\\d{2}/([A-Fa-f0-9]+)\\.jpg");
        NSString *audioChallenge = WSCNativeValue(html, @"captchaAudioChallenge");
        NSString *icid = WSCNativeMatch(html, @"'&icid='\\s*\\+\\s*encodeURIComponent\\(\\s*'([^']+)'\\s*\\)");
        if (!icid.length)
            icid = WSCNativeQueryValue(self.challengeURL, @"initialCid");
        NSString *env = WSCNativeMatch(html, @"'&ddCaptchaEnv='\\s*\\+\\s*encodeURIComponent\\(\\s*'([^']+)'\\s*\\)");
        NSString *referer = WSCNativeMatch(html, @"ddm\\.referer\\s*=\\s*htmlDecode\\(\\s*'([^']+)'\\s*\\)");

        if (!audioPath.length || !cid.length || !hash.length || !userEnv.length || !seed.length) {
            NSString *title = WSCNativeMatch(html, @"<title>([^<]*)</title>") ?: @"no title";
            NSString *debugPath = @"/var/mobile/Library/Preferences/wat3rsound-check.html";
            [data writeToFile:debugPath atomically:YES];
            if ([title rangeOfString:@"device" options:NSCaseInsensitiveSearch].location != NSNotFound)
                self.statusLabel.text = @"DataDome sent a Device check page. It has no audio puzzle and needs JavaScript. Tap Reload or try another network.";
            else
                self.statusLabel.text = [NSString stringWithFormat:@"Could not read the check (%lu bytes, %@). Saved to Preferences/wat3rsound-check.html.", (unsigned long)data.length, title];
            return;
        }

        self.config = @{
            @"audio": WSCNativeDecode(audioPath),
            @"cid": WSCNativeDecode(cid),
            @"hash": WSCNativeDecode(hash),
            @"userEnv": WSCNativeDecode(userEnv),
            @"s": WSCNativeDecode(sParam ?: @""),
            @"ua": WSCNativeDecode(ua ?: WSCWebUserAgent()),
            @"seed": WSCNativeDecode(seed),
            @"audioChallenge": WSCNativeDecode(audioChallenge ?: @""),
            @"icid": WSCNativeDecode(icid ?: @""),
            @"env": WSCNativeDecode(env ?: @""),
            @"referer": WSCNativeDecode(referer ?: @"https://api-auth.soundcloud.com/")
        };
        self.statusLabel.text = @"Ready. Tap Play audio.";
        self.playButton.enabled = YES;
        self.verifyButton.enabled = YES;
    }];
    [http start];
    [http release];
}

- (void)playTapped:(id)sender
{
    NSString *audio = WSCString(self.config[@"audio"]);
    NSURL *url = [NSURL URLWithString:audio relativeToURL:[NSURL URLWithString:self.challengeURL]];
    if (!url) {
        self.statusLabel.text = @"Audio URL is missing.";
        return;
    }

    [self.audioPlayer stop];
    self.audioPlayer = nil;
    self.playButton.enabled = NO;
    self.statusLabel.text = @"Loading audio...";

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:30];
    [request setValue:WSCChallengeUserAgent forHTTPHeaderField:@"User-Agent"];
    [request setValue:self.challengeURL forHTTPHeaderField:@"Referer"];
    [request setValue:@"identity" forHTTPHeaderField:@"Accept-Encoding"];

    WSCLoginHTTP *http = [[WSCLoginHTTP alloc] initWithRequest:request
                                                    completion:^(NSData *data, NSHTTPURLResponse *response, NSURL *finalURL, NSString *location, NSError *error) {
        self.playButton.enabled = YES;
        if (error || !data.length || response.statusCode >= 400) {
            self.statusLabel.text = [NSString stringWithFormat:@"Audio download failed (HTTP %ld, %lu bytes).",
                                     (long)response.statusCode, (unsigned long)data.length];
            return;
        }
        NSError *audioError = nil;
        AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithData:data error:&audioError];
        if (!player) {
            self.statusLabel.text = [NSString stringWithFormat:@"Audio format not supported: %@",
                                     audioError.localizedDescription ?: @"unknown error"];
            return;
        }
        self.audioPlayer = player;
        [player release];
        [[AVAudioSession sharedInstance] setActive:YES error:NULL];
        [self.audioPlayer prepareToPlay];
        if (![self.audioPlayer play])
            self.statusLabel.text = @"Audio could not start.";
        else
            self.statusLabel.text = @"Playing. Enter the six digits you hear.";
    }];
    [http start];
    [http release];
}

- (void)verifyTapped:(id)sender
{
    [self.codeField resignFirstResponder];
    NSString *code = [[self.codeField.text stringByReplacingOccurrencesOfString:@" " withString:@""] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (code.length != 6) {
        self.statusLabel.text = @"Enter all six digits.";
        return;
    }

    NSURL *base = [NSURL URLWithString:self.challengeURL];
    NSMutableArray *parts = [NSMutableArray array];
    void (^add)(NSString *, NSString *) = ^(NSString *key, NSString *value) {
        [parts addObject:[NSString stringWithFormat:@"%@=%@", key, WSCNativeEncode(value)]];
    };
    add(@"cid", WSCString(self.config[@"cid"]));
    add(@"icid", WSCString(self.config[@"icid"]));
    add(@"ccid", @"");
    add(@"userEnv", WSCString(self.config[@"userEnv"]));
    add(@"dm", @"");
    add(@"ddCaptchaChallenge", WSCString(self.config[@"seed"]));
    add(@"ddCaptchaResponse", code);
    add(@"ddCaptchaEnv", WSCString(self.config[@"env"]));
    add(@"ddCaptchaAudioChallenge", WSCString(self.config[@"audioChallenge"]));
    add(@"hash", WSCString(self.config[@"hash"]));
    add(@"ua", WSCString(self.config[@"ua"]));
    add(@"referer", WSCString(self.config[@"referer"]));
    add(@"parent_url", self.challengeURL);
    add(@"x-forwarded-for", @"");
    add(@"s", WSCString(self.config[@"s"]));
    add(@"ir", @"");

    NSString *urlString = [NSString stringWithFormat:@"%@://%@/captcha/check?%@", base.scheme, base.host, [parts componentsJoinedByString:@"&"]];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:urlString]
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:30];
    [request setValue:WSCWebUserAgent() forHTTPHeaderField:@"User-Agent"];
    [request setValue:self.challengeURL forHTTPHeaderField:@"Referer"];

    self.verifyButton.enabled = NO;
    self.statusLabel.text = @"Checking...";
    WSCLoginHTTP *http = [[WSCLoginHTTP alloc] initWithRequest:request
                                                    completion:^(NSData *data, NSHTTPURLResponse *response, NSURL *finalURL, NSString *location, NSError *error) {
        self.verifyButton.enabled = YES;
        id json = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
        NSString *cookie = [json isKindOfClass:[NSDictionary class]] ? WSCString(json[@"cookie"]) : nil;
        if (!error && response.statusCode >= 200 && response.statusCode < 400 && cookie.length) {
            WSCSetDataDomeCookie(cookie);
            [self finishSolved:YES];
            return;
        }
        self.statusLabel.text = @"That code was not accepted. Tap Reload check and try again.";
    }];
    [http start];
    [http release];
}

- (void)reloadTapped:(id)sender
{
    [self.audioPlayer stop];
    self.audioPlayer = nil;
    self.config = nil;
    self.codeField.text = @"";
    [self fetchChallenge];
}

- (void)cancelTapped:(id)sender
{
    [self finishSolved:NO];
}

- (void)finishSolved:(BOOL)solved
{
    if (self.finished)
        return;
    self.finished = YES;
    [self.audioPlayer stop];
    WSCDataDomeCompletion completion = [[self.completion copy] autorelease];
    self.completion = nil;
    UIViewController *presenter = self.navigationController ?: self;
    [presenter dismissViewControllerAnimated:YES completion:^{
        if (completion)
            completion(solved);
    }];
}

- (void)dealloc
{
    [_challengeURL release];
    [_completion release];
    [_config release];
    [_audioPlayer release];
    [_statusLabel release];
    [_playButton release];
    [_verifyButton release];
    [_reloadButton release];
    [_codeField release];
    [super dealloc];
}
@end

static void WSCPresentDataDomeChallenge(NSString *challengeURL, id authObject)
{
    if (WSCDataDomeRound >= 3) {
        WSCDataDomeRound = 0;
        WSCLoginFailed(authObject, WSCError(@"SoundCloud's bot check could not be completed. Try again later."));
        return;
    }
    WSCDataDomeRound++;

    [[NSUserDefaults standardUserDefaults] registerDefaults:@{ @"UserAgent": WSCWebUserAgent() }];

    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *top = WSCTopViewController();
        if (!top) {
            WSCLoginFailed(authObject, WSCError(@"Could not open the SoundCloud bot check."));
            return;
        }

        WSCNativeCaptchaController *controller = [[WSCNativeCaptchaController alloc] initWithChallengeURL:challengeURL
                                                                                     completion:^(BOOL solved) {
            if (solved) {
                WSCPerformLogin(WSCPendingUsername, WSCPendingPassword, WSCPendingAuthObject);
            } else {
                WSCLoginFailed(WSCPendingAuthObject, WSCError(@"Login cancelled."));
            }
        }];
        UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:controller];
        [top presentViewController:navigation animated:YES completion:NULL];
        [navigation release];
        [controller release];
    });
}

static BOOL WSCMaybePresentDataDomeChallenge(NSData *data, NSInteger status, id authObject)
{
    if (status != 403)
        return NO;
    NSString *url = WSCDataDomeChallengeURL(data);
    if (!url.length)
        return NO;
    WSCPresentDataDomeChallenge(url, authObject);
    return YES;
}

static void WSCPerformLogin(NSString *username, NSString *password, id authObject)
{
    if (!username.length || !password.length) {
        WSCLoginFailed(authObject, WSCError(@"Enter your SoundCloud email and password."));
        return;
    }

    [WSCPendingUsername release];
    WSCPendingUsername = [username copy];
    [WSCPendingPassword release];
    WSCPendingPassword = [password copy];
    [WSCPendingAuthObject release];
    WSCPendingAuthObject = [authObject retain];

    [[NSHTTPCookieStorage sharedHTTPCookieStorage] setCookieAcceptPolicy:NSHTTPCookieAcceptPolicyAlways];

    NSString *deviceID = WSCDeviceID();
    NSString *verifier = WSCBase64URL(WSCRandomData(32));
    NSString *challenge = WSCBase64URL(WSCSHA256([verifier dataUsingEncoding:NSUTF8StringEncoding]));
    NSDictionary *stateObject = @{ @"client_id": WSCWebClientID, @"nonce": WSCBase64URL(WSCRandomData(16)) };
    NSData *stateData = [NSJSONSerialization dataWithJSONObject:stateObject options:0 error:NULL];
    NSString *state = WSCBase64(stateData);
    NSString *userAgent = WSCWebUserAgent();
    NSString *signature = WSCSignature(username, WSCWebClientID, WSCSignatureSecret, userAgent);

    void (^finish)(NSDictionary *, NSError *) = ^(NSDictionary *token, NSError *error) {
        if (error)
            WSCLoginFailed(authObject, error);
        else
            WSCLoginSucceeded(authObject, token);
    };

    void (^exchange)(NSString *) = ^(NSString *code) {
        NSString *tokenURL = [WSCOAuthHost stringByAppendingString:@"/oauth/token"];
        NSDictionary *tokenBody = @{
            @"grant_type": @"authorization_code",
            @"code": code,
            @"redirect_uri": WSCRedirectURI,
            @"code_verifier": verifier,
            @"client_id": WSCWebClientID
        };

        WSCLoginHTTP *token = [[WSCLoginHTTP alloc] initWithRequest:WSCFormRequest(tokenURL, tokenBody)
                                                        completion:^(NSData *tokenData, NSHTTPURLResponse *tokenResponse, NSURL *tokenFinalURL, NSString *tokenLocation, NSError *tokenError) {
            if (tokenError) {
                finish(nil, tokenError);
                return;
            }
            if (WSCMaybePresentDataDomeChallenge(tokenData, tokenResponse.statusCode, authObject))
                return;
            id tokenJSON = tokenData ? [NSJSONSerialization JSONObjectWithData:tokenData options:0 error:NULL] : nil;
            if ([tokenJSON isKindOfClass:[NSDictionary class]] && WSCString(tokenJSON[@"access_token"]).length) {
                finish(tokenJSON, nil);
            } else {
                finish(nil, WSCError(WSCLoginErrorMessage(tokenData, tokenResponse.statusCode)));
            }
        }];
        [token start];
        [token release];
    };

    void (^authorize)(void) = ^{
        NSString *authorizeURL = [NSString stringWithFormat:@"%@/oauth/authorize?client_id=%@",
                                  WSCAuthHost, WSCFormEncode(WSCWebClientID)];
        NSDictionary *authorizeBody = @{
            @"client_id": WSCWebClientID,
            @"redirect_uri": WSCRedirectURI,
            @"response_type": @"code",
            @"state": state,
            @"code_challenge": challenge,
            @"code_challenge_method": @"S256"
        };

        WSCLoginHTTP *request = [[WSCLoginHTTP alloc] initWithRequest:WSCJSONRequest(authorizeURL, authorizeBody)
                                                          completion:^(NSData *data, NSHTTPURLResponse *response, NSURL *finalURL, NSString *location, NSError *error) {
            if (error) {
                finish(nil, error);
                return;
            }
            if (WSCMaybePresentDataDomeChallenge(data, response.statusCode, authObject))
                return;
            id json = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
            if (response.statusCode >= 400) {
                finish(nil, WSCError(WSCLoginErrorMessage(data, response.statusCode)));
                return;
            }
            NSString *code = WSCFindCode(finalURL, location, json);
            if (!code.length) {
                finish(nil, WSCError(@"SoundCloud authorized the session but did not return a code."));
                return;
            }
            exchange(code);
        }];
        [request start];
        [request release];
    };

    NSString *allowURL = [WSCAuthHost stringByAppendingString:@"/allow"];
    NSDictionary *allowBody = @{ @"client_id": WSCWebClientID, @"redirect_uri": WSCRedirectURI };
    WSCLoginHTTP *allow = [[WSCLoginHTTP alloc] initWithRequest:WSCJSONRequest(allowURL, allowBody)
                                                     completion:^(NSData *data, NSHTTPURLResponse *response, NSURL *finalURL, NSString *location, NSError *error) {
        if (WSCMaybePresentDataDomeChallenge(data, response.statusCode, authObject))
            return;
        NSString *signInURL = [NSString stringWithFormat:@"%@/sign-in?client_id=%@",
                               WSCAuthHost, WSCFormEncode(WSCWebClientID)];
        NSDictionary *signInBody = @{
            @"client_id": WSCWebClientID,
            @"recaptcha_pubkey": WSCDefaultRecaptchaKey,
            @"recaptcha_response": [NSNull null],
            @"credentials": @{ @"identifier": username, @"password": password },
            @"signature": signature,
            @"device_id": deviceID,
            @"user_agent": userAgent
        };

        WSCLoginHTTP *signIn = [[WSCLoginHTTP alloc] initWithRequest:WSCJSONRequest(signInURL, signInBody)
                                                          completion:^(NSData *signData, NSHTTPURLResponse *signResponse, NSURL *signFinalURL, NSString *signLocation, NSError *signError) {
            if (signError) {
                finish(nil, signError);
                return;
            }

            NSInteger status = signResponse.statusCode;
            if (WSCMaybePresentDataDomeChallenge(signData, status, authObject))
                return;
            id json = signData ? [NSJSONSerialization JSONObjectWithData:signData options:0 error:NULL] : nil;

            if ([json isKindOfClass:[NSDictionary class]] && WSCString(json[@"access_token"]).length) {
                finish(json, nil);
                return;
            }
            if (status >= 400) {
                finish(nil, WSCError(WSCLoginErrorMessage(signData, status)));
                return;
            }

            NSString *code = WSCFindCode(signFinalURL, signLocation, json);
            if (code.length) {
                exchange(code);
                return;
            }

            NSString *required = [json isKindOfClass:[NSDictionary class]] ? WSCString(json[@"required"]) : nil;
            if (required.length) {
                finish(nil, WSCError(WSCLoginErrorMessage(signData, status)));
                return;
            }

            authorize();
        }];
        [signIn start];
        [signIn release];
    }];
    [allow start];
    [allow release];
}

static void WSCAuthenticateWithUsernamePassword(id self, SEL _cmd, NSString *username, NSString *password)
{
    WSCLog(@"native login requested for %@", username);
    WSCPerformLogin(username, password, self);
}

static BOOL WSCIsAuthenticated(id self, SEL _cmd)
{
    return WSCToken.length > 0;
}

static void WSCInstallHooks(void)
{
    Class requestClass = objc_getClass("NSMutableURLRequest");
    WSCExchangeInstanceMethod(requestClass, @selector(setURL:), @selector(wsc_setURL:));
    WSCExchangeInstanceMethod(requestClass, @selector(setValue:forHTTPHeaderField:),
                              @selector(wsc_setValue:forHTTPHeaderField:));

    Class jsonClass = objc_getClass("NSJSONSerialization");
    WSCExchangeClassMethod(jsonClass, @selector(JSONObjectWithData:options:error:),
                           @selector(wsc_JSONObjectWithData:options:error:));

    const char *apiNames[] = { "SCSoundCloudAPI", "SCSoundCloudAPIAuthentication" };
    for (size_t i = 0; i < sizeof(apiNames) / sizeof(apiNames[0]); ++i) {
        Class cls = objc_getClass(apiNames[i]);
        if (cls)
            WSCSetInstanceImplementation(cls, @selector(isAuthenticated), (IMP)WSCIsAuthenticated);
    }

    Class authClass = objc_getClass("SCSoundCloudAPIAuthentication");
    if (authClass)
        WSCSetInstanceImplementation(authClass, @selector(authenticateWithUsername:password:),
                                     (IMP)WSCAuthenticateWithUsernamePassword);

    WSCLog(@"hooks installed");
}

__attribute__((constructor)) static void WSCInitialize(void)
{
    WSCLoadCredentials();
    WSCInstallHooks();
}
