#import <Foundation/Foundation.h>

@interface FTFollowStore : NSObject

+ (NSArray *)clubs;
+ (BOOL)isFollowing:(NSString *)clubId;
+ (void)follow:(NSDictionary *)club;
+ (void)unfollow:(NSString *)clubId;

@end
