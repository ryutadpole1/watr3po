#import "FTHTTP.h"
#import <Security/Security.h>

static NSMutableSet *FTActiveConnections = nil;

static NSArray *FTAnchorCertificatesForHost(NSString *host) {
    static NSArray *allAnchors = nil;
    static NSArray *wikipediaAnchors = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSMutableArray *certs = [NSMutableArray array];
        SecCertificateRef x1 = NULL;
        for (NSString *name in @[@"isrg-root-yr", @"isrg-root-x1", @"isrg-root-x2", @"isrg-root-ye", @"usertrust-rsa", @"starfield-g2", @"gts-root-r4", @"globalsign-root-ca"]) {
            NSString *path = [[NSBundle mainBundle] pathForResource:name ofType:@"cer"];
            NSData *data = path ? [NSData dataWithContentsOfFile:path] : nil;
            if (!data) {
                continue;
            }
            SecCertificateRef cert = SecCertificateCreateWithData(NULL, (__bridge CFDataRef)data);
            if (cert) {
                [certs addObject:(__bridge id)cert];
                if ([name isEqualToString:@"isrg-root-x1"]) {
                    x1 = (SecCertificateRef)CFRetain(cert);
                }
                CFRelease(cert);
            }
        }
        allAnchors = [certs copy];
        wikipediaAnchors = x1 ? @[(__bridge id)x1] : allAnchors;
        if (x1) {
            CFRelease(x1);
        }
    });
    return [host hasSuffix:@"wikipedia.org"] ? wikipediaAnchors : allAnchors;
}

@interface FTHTTP ()
@property (nonatomic, strong) NSURL *url;
@property (nonatomic, strong) NSURLConnection *connection;
@property (nonatomic, strong) NSMutableData *buffer;
@property (nonatomic, copy) FTDataCompletion completion;
@end

@implementation FTHTTP

+ (void)initialize {
    if (self == [FTHTTP class]) {
        FTActiveConnections = [NSMutableSet set];
    }
}

+ (void)getURL:(NSURL *)url completion:(FTDataCompletion)completion {
    FTHTTP *request = [[FTHTTP alloc] init];
    request.url = url;
    request.completion = completion;
    [request start];
}

- (void)start {
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:self.url
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:20.0];
    [request setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 6_1_3 like Mac OS X) AppleWebKit/536.26 (KHTML, like Gecko) Version/6.0 Mobile/10B329 Safari/8536.25" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"application/json, text/plain, */*" forHTTPHeaderField:@"Accept"];
    [request setValue:@"https://www.sofascore.com/" forHTTPHeaderField:@"Referer"];

    self.buffer = [NSMutableData data];
    self.connection = [[NSURLConnection alloc] initWithRequest:request delegate:self startImmediately:NO];
    [FTActiveConnections addObject:self];
    [self.connection start];
}

- (void)finishWithData:(NSData *)data error:(NSError *)error {
    [FTActiveConnections removeObject:self];
    self.connection = nil;
    FTDataCompletion completion = self.completion;
    self.completion = nil;
    if (completion) {
        completion(data, error);
    }
}

- (void)connection:(NSURLConnection *)connection willSendRequestForAuthenticationChallenge:(NSURLAuthenticationChallenge *)challenge {
    if ([challenge.protectionSpace.authenticationMethod isEqualToString:NSURLAuthenticationMethodServerTrust]) {
        SecTrustRef trust = challenge.protectionSpace.serverTrust;
        NSString *host = challenge.protectionSpace.host ?: @"";
        NSArray *anchors = FTAnchorCertificatesForHost(host);
        if (trust && anchors.count > 0) {
            SecTrustSetAnchorCertificates(trust, (__bridge CFArrayRef)anchors);
            SecTrustSetAnchorCertificatesOnly(trust, false);

            SecTrustResultType result = kSecTrustResultInvalid;
            OSStatus status = SecTrustEvaluate(trust, &result);
            NSLog(@"[FutiOS] TLS %@ anchors=%lu status=%d result=%d", host, (unsigned long)anchors.count, (int)status, (int)result);
            if (status == errSecSuccess &&
                (result == kSecTrustResultProceed || result == kSecTrustResultUnspecified)) {
                [challenge.sender useCredential:[NSURLCredential credentialForTrust:trust]
                     forAuthenticationChallenge:challenge];
                return;
            }
        }
        // Let iOS validate with its system trust store when the bundled roots do not match.
        // This also honors user-installed root profiles on old iOS versions.
        [challenge.sender performDefaultHandlingForAuthenticationChallenge:challenge];
        return;
    }
    [challenge.sender performDefaultHandlingForAuthenticationChallenge:challenge];
}

- (void)connection:(NSURLConnection *)connection didReceiveData:(NSData *)data {
    [self.buffer appendData:data];
}

- (void)connection:(NSURLConnection *)connection didFailWithError:(NSError *)error {
    [self finishWithData:nil error:error];
}

- (void)connectionDidFinishLoading:(NSURLConnection *)connection {
    [self finishWithData:self.buffer error:nil];
}

@end
