#import <Foundation/Foundation.h>

typedef void (^FTDataCompletion)(NSData *data, NSError *error);

@interface FTHTTP : NSObject <NSURLConnectionDataDelegate>

+ (void)getURL:(NSURL *)url completion:(FTDataCompletion)completion;

@end
