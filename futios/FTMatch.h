#import <Foundation/Foundation.h>

@interface FTMatch : NSObject

@property (nonatomic, copy) NSString *eventId;
@property (nonatomic, copy) NSString *league;
@property (nonatomic, copy) NSString *leagueSlug;
@property (nonatomic, copy) NSString *home;
@property (nonatomic, copy) NSString *away;
@property (nonatomic, copy) NSString *homeId;
@property (nonatomic, copy) NSString *awayId;
@property (nonatomic, copy) NSString *homeLogo;
@property (nonatomic, copy) NSString *awayLogo;
@property (nonatomic, copy) NSString *homeScore;
@property (nonatomic, copy) NSString *awayScore;
@property (nonatomic, copy) NSString *status;
@property (nonatomic, copy) NSString *state;
@property (nonatomic, copy) NSString *dateText;
@property (nonatomic, strong) NSDate *kickoff;
@property (nonatomic, assign) BOOL live;
@property (nonatomic, assign) BOOL nationMatch;

+ (instancetype)matchFromEvent:(NSDictionary *)event;
+ (NSString *)logoURLForTeam:(NSDictionary *)team;
+ (BOOL)isNationSlug:(NSString *)slug;
+ (BOOL)isNationTeam:(NSDictionary *)team;
+ (NSString *)normalizedName:(NSString *)name;
+ (BOOL)name:(NSString *)a matchesName:(NSString *)b;
- (NSString *)displayStatus;

@end
