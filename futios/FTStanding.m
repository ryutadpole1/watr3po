#import "FTStanding.h"

@implementation FTStanding

+ (NSString *)statInEntry:(NSDictionary *)entry name:(NSString *)name {
    id statsObject = entry[@"stats"];
    NSArray *stats = [statsObject isKindOfClass:[NSArray class]] ? statsObject : @[];
    for (NSDictionary *stat in stats) {
        if ([stat isKindOfClass:[NSDictionary class]] && [stat[@"name"] isEqualToString:name]) {
            return [stat[@"displayValue"] description] ?: @"";
        }
    }
    return @"";
}

+ (instancetype)standingFromEntry:(NSDictionary *)entry fallbackRank:(NSInteger)rank {
    FTStanding *standing = [[FTStanding alloc] init];
    id teamObject = entry[@"team"];
    NSDictionary *team = [teamObject isKindOfClass:[NSDictionary class]] ? teamObject : @{};
    standing.team = team[@"displayName"] ?: team[@"shortDisplayName"] ?: team[@"name"] ?: @"";
    id teamId = team[@"id"];
    standing.teamId = [teamId isKindOfClass:[NSString class]] ? teamId : [teamId description];
    standing.played = [self statInEntry:entry name:@"gamesPlayed"];
    standing.wins = [self statInEntry:entry name:@"wins"];
    standing.draws = [self statInEntry:entry name:@"ties"];
    standing.losses = [self statInEntry:entry name:@"losses"];
    standing.goalDiff = [self statInEntry:entry name:@"pointDifferential"];
    if (standing.goalDiff.length == 0) {
        standing.goalDiff = [self statInEntry:entry name:@"goalDifference"];
    }
    standing.points = [self statInEntry:entry name:@"points"];

    NSString *rankString = [self statInEntry:entry name:@"rank"];
    standing.rankValue = rankString.length ? [rankString floatValue] : (CGFloat)rank;
    standing.rank = rankString.length ? [rankString integerValue] : rank;
    return standing;
}

@end
