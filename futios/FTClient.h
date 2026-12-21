#import <Foundation/Foundation.h>

@class FTMatch;

typedef void (^FTJSONCompletion)(id json, NSError *error);

@interface FTClient : NSObject

+ (instancetype)sharedClient;

- (void)fetchScoreboardForDate:(NSString *)date completion:(FTJSONCompletion)completion;
- (void)fetchScoreboardForLeague:(NSString *)slug date:(NSString *)date completion:(FTJSONCompletion)completion;
- (void)fetchStandingsForLeague:(NSString *)slug completion:(FTJSONCompletion)completion;
- (void)fetchSummaryForEvent:(NSString *)eventId league:(NSString *)slug completion:(FTJSONCompletion)completion;
- (void)fetchTeamScheduleForTeam:(NSString *)teamId league:(NSString *)slug completion:(FTJSONCompletion)completion;
- (void)searchTeams:(NSString *)query completion:(FTJSONCompletion)completion;
- (void)fetchNewsWithCompletion:(FTJSONCompletion)completion;
- (void)fetchSofaScoreLineupForMatch:(FTMatch *)match completion:(FTJSONCompletion)completion;

@end
