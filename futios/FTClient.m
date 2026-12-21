#import "FTClient.h"
#import "FTHTTP.h"

@implementation FTClient

+ (instancetype)sharedClient {
    static FTClient *client = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        client = [[FTClient alloc] init];
    });
    return client;
}

- (void)getJSON:(NSString *)urlString completion:(FTJSONCompletion)completion {
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) {
        completion(nil, [NSError errorWithDomain:@"FutiOS" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"Invalid ESPN URL."}]);
        return;
    }
    [FTHTTP getURL:url completion:^(NSData *data, NSError *error) {
        if (error) {
            completion(nil, error);
            return;
        }
        NSError *jsonError = nil;
        id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
        if (!json || ![json isKindOfClass:[NSDictionary class]]) {
            NSError *bad = [NSError errorWithDomain:@"FutiOS" code:-2 userInfo:@{NSLocalizedDescriptionKey: @"Could not read the ESPN response."}];
            completion(nil, jsonError ?: bad);
            return;
        }
        completion(json, nil);
    }];
}

- (void)fetchScoreboardForDate:(NSString *)date completion:(FTJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://site.api.espn.com/apis/site/v2/sports/soccer/all/scoreboard?dates=%@", date];
    [self getJSON:url completion:completion];
}

- (void)fetchScoreboardForLeague:(NSString *)slug date:(NSString *)date completion:(FTJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://site.api.espn.com/apis/site/v2/sports/soccer/%@/scoreboard?dates=%@", slug, date];
    [self getJSON:url completion:completion];
}

- (void)fetchStandingsForLeague:(NSString *)slug completion:(FTJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://site.api.espn.com/apis/v2/sports/soccer/%@/standings", slug];
    [self getJSON:url completion:completion];
}

- (void)fetchTeamScheduleForTeam:(NSString *)teamId league:(NSString *)slug completion:(FTJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://site.api.espn.com/apis/site/v2/sports/soccer/%@/teams/%@/schedule", slug, teamId];
    [self getJSON:url completion:completion];
}

- (void)searchTeams:(NSString *)query completion:(FTJSONCompletion)completion {
    NSString *escaped = [query stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
    NSString *url = [NSString stringWithFormat:@"https://site.web.api.espn.com/apis/common/v3/search?query=%@&limit=30", escaped];
    [self getJSON:url completion:completion];
}

- (void)fetchNewsWithCompletion:(FTJSONCompletion)completion {
    [self getJSON:@"https://site.api.espn.com/apis/site/v2/sports/soccer/all/news?limit=30" completion:completion];
}

- (void)fetchSummaryForEvent:(NSString *)eventId league:(NSString *)slug completion:(FTJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://site.api.espn.com/apis/site/v2/sports/soccer/%@/summary?event=%@", slug, eventId];
    [self getJSON:url completion:completion];
}

@end
