#import "FTHTTP.h"

static NSMutableSet *FTActiveConnections = nil;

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
