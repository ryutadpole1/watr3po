#import <UIKit/UIKit.h>

typedef void (^FTImageCompletion)(UIImage *image);

@interface FTImageLoader : NSObject

+ (void)loadImageAtURL:(NSString *)url completion:(FTImageCompletion)completion;
+ (UIImage *)cachedImageForURL:(NSString *)url;
+ (UIImage *)cachedImageForName:(NSString *)name;
+ (void)loadPlayerImageForName:(NSString *)name faceURL:(NSString *)faceURL completion:(FTImageCompletion)completion;
+ (void)loadPlayerImageForName:(NSString *)name completion:(FTImageCompletion)completion;

@end
