#import "FTFollowStore.h"

static NSString *const FTFollowedClubsKey = @"FTFollowedClubs";

@implementation FTFollowStore

+ (NSArray *)clubs {
    NSArray *stored = [[NSUserDefaults standardUserDefaults] arrayForKey:FTFollowedClubsKey];
    NSArray *clubs = [stored isKindOfClass:[NSArray class]] ? stored : @[];
    return [clubs sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]];
    }];
}

+ (BOOL)isFollowing:(NSString *)clubId {
    if (clubId.length == 0) {
        return NO;
    }
    for (NSDictionary *club in [self clubs]) {
        if ([club[@"id"] isEqualToString:clubId]) {
            return YES;
        }
    }
    return NO;
}

+ (void)follow:(NSDictionary *)club {
    NSString *clubId = club[@"id"];
    if (clubId.length == 0 || [self isFollowing:clubId]) {
        return;
    }
    NSMutableArray *clubs = [[self clubs] mutableCopy];
    [clubs addObject:club];
    [[NSUserDefaults standardUserDefaults] setObject:clubs forKey:FTFollowedClubsKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

+ (void)unfollow:(NSString *)clubId {
    NSMutableArray *clubs = [NSMutableArray array];
    for (NSDictionary *club in [self clubs]) {
        if (![club[@"id"] isEqualToString:clubId]) {
            [clubs addObject:club];
        }
    }
    [[NSUserDefaults standardUserDefaults] setObject:clubs forKey:FTFollowedClubsKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

@end
