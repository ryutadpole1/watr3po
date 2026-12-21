#import "FTClient.h"
#import "FTHTTP.h"
#import "FTMatch.h"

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

- (void)getJSONAny:(NSString *)urlString completion:(FTJSONCompletion)completion {
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) {
        completion(nil, [NSError errorWithDomain:@"FutiOS" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"Invalid URL."}]);
        return;
    }
    [FTHTTP getURL:url completion:^(NSData *data, NSError *error) {
        if (error) {
            completion(nil, error);
            return;
        }
        NSError *jsonError = nil;
        id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
        if (!json) {
            completion(nil, jsonError ?: [NSError errorWithDomain:@"FutiOS" code:-2 userInfo:@{NSLocalizedDescriptionKey: @"Could not read the response."}]);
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
    [self fetchTeamScheduleForTeam:teamId league:slug season:0 completion:completion];
}

- (void)fetchTeamScheduleForTeam:(NSString *)teamId league:(NSString *)slug season:(NSInteger)season completion:(FTJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://site.api.espn.com/apis/site/v2/sports/soccer/%@/teams/%@/schedule", slug, teamId];
    if (season > 0) {
        url = [url stringByAppendingFormat:@"?season=%ld", (long)season];
    }
    [self getJSON:url completion:completion];
}

- (void)fetchTeamForTeam:(NSString *)teamId league:(NSString *)slug completion:(FTJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://site.api.espn.com/apis/site/v2/sports/soccer/%@/teams/%@", slug, teamId];
    [self getJSON:url completion:completion];
}

- (void)fetchCoreTeamForTeam:(NSString *)teamId league:(NSString *)slug completion:(FTJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://sports.core.api.espn.com/v2/sports/soccer/leagues/%@/teams/%@", slug, teamId];
    [self getJSON:url completion:completion];
}

- (void)fetchNewsForTeam:(NSString *)teamId league:(NSString *)slug completion:(FTJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://site.api.espn.com/apis/site/v2/sports/soccer/%@/news?team=%@", slug, teamId];
    [self getJSON:url completion:completion];
}

- (void)fetchTeamRosterForTeam:(NSString *)teamId league:(NSString *)slug completion:(FTJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://site.web.api.espn.com/apis/common/v3/sports/soccer/%@/teams/%@/roster", slug, teamId];
    [self getJSON:url completion:completion];
}

- (void)fetchTeamStatisticsForTeam:(NSString *)teamId league:(NSString *)slug season:(NSInteger)season completion:(FTJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://sports.core.api.espn.com/v2/sports/soccer/leagues/%@/seasons/%ld/types/1/teams/%@/statistics", slug, (long)season, teamId];
    [self getJSON:url completion:completion];
}

- (void)fetchTeamTransactionsForTeam:(NSString *)teamId league:(NSString *)slug season:(NSInteger)season completion:(FTJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://site.api.espn.com/apis/site/v2/sports/soccer/%@/transactions?team=%@&season=%ld", slug, teamId, (long)season];
    [self getJSON:url completion:completion];
}

- (NSDictionary *)sofaTeamInObject:(id)object name:(NSString *)name {
    if ([object isKindOfClass:[NSDictionary class]]) {
        NSDictionary *dictionary = object;
        NSDictionary *entity = [dictionary[@"entity"] isKindOfClass:[NSDictionary class]] ? dictionary[@"entity"] : nil;
        NSString *type = dictionary[@"type"];
        if (entity && (![type isKindOfClass:[NSString class]] || [type isEqualToString:@"team"])) {
            NSString *entityName = entity[@"name"];
            if ([entityName isKindOfClass:[NSString class]] && [FTMatch name:entityName matchesName:name] && entity[@"id"]) {
                return entity;
            }
        }
        for (id value in [dictionary allValues]) {
            NSDictionary *found = [self sofaTeamInObject:value name:name];
            if (found) {
                return found;
            }
        }
    } else if ([object isKindOfClass:[NSArray class]]) {
        for (id value in object) {
            NSDictionary *found = [self sofaTeamInObject:value name:name];
            if (found) {
                return found;
            }
        }
    }
    return nil;
}

- (void)fetchSofaTeamForName:(NSString *)name completion:(FTJSONCompletion)completion {
    NSString *escaped = [name stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
    NSString *url = [NSString stringWithFormat:@"https://www.sofascore.com/api/v1/search/all?q=%@", escaped];
    [self getJSON:url completion:^(id json, NSError *error) {
        if (error) {
            completion(nil, error);
            return;
        }
        NSDictionary *team = [self sofaTeamInObject:json name:name];
        if (!team) {
            completion(nil, [NSError errorWithDomain:@"FutiOS" code:-3 userInfo:@{NSLocalizedDescriptionKey: @"SofaScore could not find this team."}]);
            return;
        }
        completion(team, nil);
    }];
}

- (void)fetchSofaTeamTrophiesForId:(NSString *)teamId completion:(FTJSONCompletion)completion {
    NSString *achievementsURL = [NSString stringWithFormat:@"https://www.sofascore.com/api/v1/team/%@/achievements", teamId];
    [self getJSONAny:achievementsURL completion:^(id json, NSError *error) {
        if (!error) {
            completion(json, nil);
            return;
        }
        NSString *trophiesURL = [NSString stringWithFormat:@"https://www.sofascore.com/api/v1/team/%@/trophies", teamId];
        [self getJSONAny:trophiesURL completion:^(id trophiesJSON, NSError *trophiesError) {
            if (!trophiesError) {
                completion(trophiesJSON, nil);
                return;
            }
            NSString *teamURL = [NSString stringWithFormat:@"https://www.sofascore.com/api/v1/team/%@", teamId];
            [self getJSONAny:teamURL completion:^(id teamJSON, NSError *teamError) {
                if (!teamError && [teamJSON isKindOfClass:[NSDictionary class]]) {
                    completion(teamJSON, nil);
                    return;
                }
                completion(nil, error);
            }];
        }];
    }];
}

- (void)fetchPlayerResource:(NSString *)resource athleteId:(NSString *)athleteId completion:(FTJSONCompletion)completion {
    NSString *url = [NSString stringWithFormat:@"https://site.web.api.espn.com/apis/common/v3/sports/soccer/all/athletes/%@", athleteId];
    if (resource.length > 0) {
        url = [url stringByAppendingFormat:@"/%@", resource];
    }
    [self getJSON:url completion:completion];
}

- (void)fetchPlayerProfileForId:(NSString *)athleteId completion:(FTJSONCompletion)completion {
    [self fetchPlayerResource:nil athleteId:athleteId completion:completion];
}

- (void)fetchPlayerOverviewForId:(NSString *)athleteId completion:(FTJSONCompletion)completion {
    [self fetchPlayerResource:@"overview" athleteId:athleteId completion:completion];
}

- (void)fetchPlayerBioForId:(NSString *)athleteId completion:(FTJSONCompletion)completion {
    [self fetchPlayerResource:@"bio" athleteId:athleteId completion:completion];
}

- (void)fetchPlayerGamelogForId:(NSString *)athleteId completion:(FTJSONCompletion)completion {
    [self fetchPlayerResource:@"gamelog" athleteId:athleteId completion:completion];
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


- (NSString *)sofaTeamName:(id)object {
    if ([object isKindOfClass:[NSString class]]) {
        return object;
    }
    if ([object isKindOfClass:[NSDictionary class]]) {
        id name = object[@"name"];
        return [name isKindOfClass:[NSString class]] ? name : @"";
    }
    return @"";
}

- (NSDictionary *)sofaEventInObject:(id)object match:(FTMatch *)match {
    if ([object isKindOfClass:[NSDictionary class]]) {
        id homeObject = object[@"homeTeam"];
        id awayObject = object[@"awayTeam"];
        id eventId = object[@"id"];
        if (homeObject && awayObject && eventId) {
            NSString *home = [self sofaTeamName:homeObject];
            NSString *away = [self sofaTeamName:awayObject];
            BOOL namesMatch = [FTMatch name:home matchesName:match.home] &&
                              [FTMatch name:away matchesName:match.away];
            id timestampObject = object[@"startTimestamp"];
            BOOL timeMatches = !match.kickoff || ![timestampObject isKindOfClass:[NSNumber class]] ||
                fabs([timestampObject doubleValue] - [match.kickoff timeIntervalSince1970]) < 172800;
            if (namesMatch && timeMatches) {
                return object;
            }
        }
        for (id value in [object allValues]) {
            NSDictionary *found = [self sofaEventInObject:value match:match];
            if (found) {
                return found;
            }
        }
    } else if ([object isKindOfClass:[NSArray class]]) {
        for (id value in object) {
            NSDictionary *found = [self sofaEventInObject:value match:match];
            if (found) {
                return found;
            }
        }
    }
    return nil;
}

- (void)fetchSofaLineupsForEvent:(NSDictionary *)event completion:(FTJSONCompletion)completion {
    id eventId = event[@"id"];
    if (![eventId isKindOfClass:[NSNumber class]] && ![eventId isKindOfClass:[NSString class]]) {
        completion(nil, nil);
        return;
    }
    NSString *url = [NSString stringWithFormat:@"https://www.sofascore.com/api/v1/event/%@/lineups", [eventId description]];
    [self getJSON:url completion:^(id json, NSError *error) {
        if (![json isKindOfClass:[NSDictionary class]]) {
            completion(nil, error);
            return;
        }
        completion([self parseSofaLineups:json], nil);
    }];
}

- (void)fetchSofaEventsForMatch:(FTMatch *)match completion:(FTJSONCompletion)completion {
    NSDate *base = match.kickoff ?: [NSDate date];
    [self fetchSofaEventsForOffset:-1 base:base match:match completion:completion];
}

- (void)fetchSofaEventsForOffset:(NSInteger)offset
                            base:(NSDate *)base
                           match:(FTMatch *)match
                      completion:(FTJSONCompletion)completion {
    if (offset > 1) {
        completion(nil, nil);
        return;
    }
    NSDate *day = [base dateByAddingTimeInterval:86400.0 * offset];
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
    formatter.dateFormat = @"yyyy-MM-dd";
    NSString *url = [NSString stringWithFormat:@"https://www.sofascore.com/api/v1/sport/football/scheduled-events/%@",
                     [formatter stringFromDate:day]];
    [self getJSON:url completion:^(id json, NSError *error) {
        NSDictionary *event = [self sofaEventInObject:json match:match];
        if (event) {
            [self fetchSofaLineupsForEvent:event completion:completion];
            return;
        }
        [self fetchSofaEventsForOffset:offset + 1 base:base match:match completion:completion];
    }];
}

- (NSDictionary *)parseSofaLineups:(NSDictionary *)json {
    NSMutableDictionary *players = [NSMutableDictionary dictionary];
    for (NSString *sideKey in @[@"home", @"away"]) {
        id sideObject = json[sideKey];
        if (![sideObject isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        id playersObject = sideObject[@"players"];
        if (![playersObject isKindOfClass:[NSArray class]]) {
            continue;
        }
        for (id entry in playersObject) {
            if (![entry isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            id playerObject = entry[@"player"];
            if (![playerObject isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            id nameObject = playerObject[@"name"];
            id shortNameObject = playerObject[@"shortName"];
            id lastNameObject = playerObject[@"lastName"];
            NSString *name = [nameObject isKindOfClass:[NSString class]] ? nameObject : @"";
            if (name.length == 0 && [shortNameObject isKindOfClass:[NSString class]]) {
                name = shortNameObject;
            }
            if (name.length == 0) {
                continue;
            }

            id ratingObject = nil;
            id statsObject = entry[@"statistics"];
            if ([statsObject isKindOfClass:[NSDictionary class]]) {
                ratingObject = statsObject[@"rating"];
            }
            if (!ratingObject) {
                ratingObject = entry[@"rating"];
            }
            NSNumber *rating = nil;
            if ([ratingObject isKindOfClass:[NSNumber class]]) {
                rating = ratingObject;
            } else if ([ratingObject isKindOfClass:[NSString class]] && [ratingObject doubleValue] > 0) {
                rating = @([ratingObject doubleValue]);
            }

            id playerId = playerObject[@"id"];
            NSString *imageURL = nil;
            if ([playerId isKindOfClass:[NSNumber class]] || [playerId isKindOfClass:[NSString class]]) {
                imageURL = [NSString stringWithFormat:@"https://img.sofascore.com/api/v1/player/%@/image",
                            [playerId description]];
            }

            NSMutableDictionary *info = [NSMutableDictionary dictionary];
            info[@"name"] = name;
            if ([shortNameObject isKindOfClass:[NSString class]]) info[@"shortName"] = shortNameObject;
            if ([lastNameObject isKindOfClass:[NSString class]]) info[@"lastName"] = lastNameObject;
            if (rating) info[@"rating"] = rating;
            if (imageURL) info[@"imageURL"] = imageURL;
            if ([playerId isKindOfClass:[NSNumber class]] || [playerId isKindOfClass:[NSString class]]) {
                info[@"playerId"] = [playerId description];
            }

            NSMutableArray *keys = [NSMutableArray array];
            [keys addObject:name];
            if ([shortNameObject isKindOfClass:[NSString class]]) [keys addObject:shortNameObject];
            if ([lastNameObject isKindOfClass:[NSString class]]) [keys addObject:lastNameObject];
            NSArray *parts = [name componentsSeparatedByString:@" "];
            if (parts.count > 1) [keys addObject:parts.lastObject];
            for (NSString *candidate in keys) {
                NSString *key = [FTMatch normalizedName:candidate];
                if (key.length) {
                    players[key] = info;
                }
            }
        }
    }
    return players;
}

- (void)fetchSofaScoreLineupForMatch:(FTMatch *)match completion:(FTJSONCompletion)completion {
    if (!match) {
        completion(nil, nil);
        return;
    }
    NSString *query = [NSString stringWithFormat:@"%@ %@", match.home ?: @"", match.away ?: @""];
    NSString *escaped = [query stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
    NSString *url = [NSString stringWithFormat:@"https://www.sofascore.com/api/v1/search/all?q=%@", escaped];
    [self getJSON:url completion:^(id json, NSError *error) {
        NSDictionary *event = [self sofaEventInObject:json match:match];
        if (event) {
            [self fetchSofaLineupsForEvent:event completion:completion];
            return;
        }
        [self fetchSofaEventsForMatch:match completion:completion];
    }];
}

@end
