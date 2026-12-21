#import "FTImageLoader.h"
#import "FTHTTP.h"
#import "FTMatch.h"

static NSMutableDictionary *FTImageCache;
static NSMutableDictionary *FTPlayerImageURLs;
static NSMutableDictionary *FTPlayerImageRequests;

@implementation FTImageLoader

+ (void)initialize {
    if (self == [FTImageLoader class]) {
        FTImageCache = [NSMutableDictionary dictionary];
        FTPlayerImageURLs = [NSMutableDictionary dictionary];
        FTPlayerImageRequests = [NSMutableDictionary dictionary];
    }
}

+ (void)loadImageAtURL:(NSString *)url completion:(FTImageCompletion)completion {
    if (url.length == 0) {
        completion(nil);
        return;
    }
    id cached = FTImageCache[url];
    if (cached) {
        completion(cached == [NSNull null] ? nil : cached);
        return;
    }
    [FTHTTP getURL:[NSURL URLWithString:url] completion:^(NSData *data, NSError *error) {
        UIImage *image = (!error && data.length > 0) ? [UIImage imageWithData:data] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            FTImageCache[url] = image ?: [NSNull null];
            completion(image);
        });
    }];
}

+ (UIImage *)cachedImageForURL:(NSString *)url {
    if (url.length == 0) {
        return nil;
    }
    id cached = FTImageCache[url];
    return (cached && cached != [NSNull null]) ? cached : nil;
}

+ (UIImage *)cachedImageForName:(NSString *)name {
    NSString *key = [FTMatch normalizedName:name];
    id url = key.length ? FTPlayerImageURLs[key] : nil;
    return [url isKindOfClass:[NSString class]] ? [self cachedImageForURL:url] : nil;
}

+ (void)loadPlayerImageForName:(NSString *)name faceURL:(NSString *)faceURL completion:(FTImageCompletion)completion {
    if (faceURL.length > 0) {
        [self loadImageAtURL:faceURL completion:^(UIImage *image) {
            if (image) {
                completion(image);
            } else {
                [self loadPlayerImageForName:name completion:completion];
            }
        }];
        return;
    }
    [self loadPlayerImageForName:name completion:completion];
}

+ (void)loadPlayerImageForName:(NSString *)name completion:(FTImageCompletion)completion {
    NSString *key = [FTMatch normalizedName:name];
    if (key.length == 0) {
        completion(nil);
        return;
    }

    id cachedURL = FTPlayerImageURLs[key];
    if (cachedURL) {
        if (cachedURL == [NSNull null]) {
            completion(nil);
        } else {
            [self loadImageAtURL:cachedURL completion:completion];
        }
        return;
    }

    NSMutableArray *waiting = FTPlayerImageRequests[key];
    if (waiting) {
        [waiting addObject:[completion copy]];
        return;
    }
    waiting = [NSMutableArray arrayWithObject:[completion copy]];
    FTPlayerImageRequests[key] = waiting;

    NSString *escaped = [name stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
    NSString *urlString = [NSString stringWithFormat:@"https://www.thesportsdb.com/api/v1/json/123/searchplayers.php?p=%@", escaped];
    [FTHTTP getURL:[NSURL URLWithString:urlString] completion:^(NSData *data, NSError *error) {
        NSString *imageURL = nil;
        if (!error && data.length > 0) {
            id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
            id players = [json isKindOfClass:[NSDictionary class]] ? json[@"player"] : nil;
            if ([players isKindOfClass:[NSDictionary class]]) {
                players = @[players];
            }
            if ([players isKindOfClass:[NSArray class]]) {
                for (NSDictionary *player in players) {
                    if (![player isKindOfClass:[NSDictionary class]]) {
                        continue;
                    }
                    id thumb = player[@"strThumb"];
                    id cutout = player[@"strCutout"];
                    if ([thumb isKindOfClass:[NSString class]] && [thumb hasPrefix:@"http"]) {
                        imageURL = thumb;
                        break;
                    }
                    if ([cutout isKindOfClass:[NSString class]] && [cutout hasPrefix:@"http"]) {
                        imageURL = cutout;
                        break;
                    }
                }
            }
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            NSArray *waiting = FTPlayerImageRequests[key];
            [FTPlayerImageRequests removeObjectForKey:key];
            FTPlayerImageURLs[key] = imageURL ?: [NSNull null];

            if (!imageURL) {
                for (FTImageCompletion block in waiting) {
                    block(nil);
                }
                return;
            }
            [self loadImageAtURL:imageURL completion:^(UIImage *image) {
                for (FTImageCompletion block in waiting) {
                    block(image);
                }
            }];
        });
    }];
}

@end
