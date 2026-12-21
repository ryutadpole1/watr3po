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
- (void)fetchTeamScheduleForTeam:(NSString *)teamId league:(NSString *)slug season:(NSInteger)season completion:(FTJSONCompletion)completion;
- (void)fetchTeamForTeam:(NSString *)teamId league:(NSString *)slug completion:(FTJSONCompletion)completion;
- (void)fetchCoreTeamForTeam:(NSString *)teamId league:(NSString *)slug completion:(FTJSONCompletion)completion;
- (void)fetchNewsForTeam:(NSString *)teamId league:(NSString *)slug completion:(FTJSONCompletion)completion;
- (void)fetchTeamRosterForTeam:(NSString *)teamId league:(NSString *)slug completion:(FTJSONCompletion)completion;
- (void)fetchTeamStatisticsForTeam:(NSString *)teamId league:(NSString *)slug season:(NSInteger)season completion:(FTJSONCompletion)completion;
- (void)fetchTeamTransactionsForTeam:(NSString *)teamId league:(NSString *)slug season:(NSInteger)season completion:(FTJSONCompletion)completion;
- (void)fetchSofaTeamForName:(NSString *)name completion:(FTJSONCompletion)completion;
- (void)fetchSofaTeamTrophiesForId:(NSString *)teamId completion:(FTJSONCompletion)completion;
- (void)fetchPlayerProfileForId:(NSString *)athleteId completion:(FTJSONCompletion)completion;
- (void)fetchPlayerOverviewForId:(NSString *)athleteId completion:(FTJSONCompletion)completion;
- (void)fetchPlayerBioForId:(NSString *)athleteId completion:(FTJSONCompletion)completion;
- (void)fetchPlayerGamelogForId:(NSString *)athleteId completion:(FTJSONCompletion)completion;
- (void)searchTeams:(NSString *)query completion:(FTJSONCompletion)completion;
- (void)fetchNewsWithCompletion:(FTJSONCompletion)completion;
- (void)fetchSofaScoreLineupForMatch:(FTMatch *)match completion:(FTJSONCompletion)completion;

@end
