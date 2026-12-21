#import "FTMatch.h"

@implementation FTMatch

+ (NSDictionary *)leagueMap {
    static NSDictionary *map = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        map = @{
            @"700": @{@"name": @"Premier League", @"slug": @"eng.1"},
            @"740": @{@"name": @"LaLiga", @"slug": @"esp.1"},
            @"730": @{@"name": @"Serie A", @"slug": @"ita.1"},
            @"720": @{@"name": @"Bundesliga", @"slug": @"ger.1"},
            @"710": @{@"name": @"Ligue 1", @"slug": @"fra.1"},
            @"775": @{@"name": @"Champions League", @"slug": @"uefa.champions"},
            @"770": @{@"name": @"MLS", @"slug": @"usa.1"},
            @"760": @{@"name": @"Liga MX", @"slug": @"mex.1"},
            @"725": @{@"name": @"Eredivisie", @"slug": @"ned.1"},
            @"715": @{@"name": @"Primeira Liga", @"slug": @"por.1"},
            @"3946": @{@"name": @"Super Lig", @"slug": @"tur.1"},
            @"630": @{@"name": @"Brasileirao", @"slug": @"bra.1"},
            @"606": @{@"name": @"World Cup", @"slug": @"fifa.world", @"nation": @YES},
            @"2395": @{@"name": @"Nations League", @"slug": @"uefa.nations", @"nation": @YES},
            @"781": @{@"name": @"European Championship", @"slug": @"uefa.euro", @"nation": @YES},
            @"780": @{@"name": @"Copa América", @"slug": @"conmebol.america", @"nation": @YES},
            @"4004": @{@"name": @"Gold Cup", @"slug": @"concacaf.gold", @"nation": @YES},
            @"3922": @{@"name": @"International Friendly", @"slug": @"fifa.friendly", @"nation": @YES},
            @"3947": @{@"name": @"Euro Qualifying", @"slug": @"uefa.euroq", @"nation": @YES},
            @"786": @{@"name": @"WC Qualifying - UEFA", @"slug": @"fifa.worldq.uefa", @"nation": @YES},
            @"795": @{@"name": @"Women's World Cup", @"slug": @"fifa.wwc", @"nation": @YES},
            @"23088": @{@"name": @"Women's Nations League", @"slug": @"uefa.w.nations", @"nation": @YES},
            @"20219": @{@"name": @"AFC Asian Cup", @"slug": @"afc.asian.cup", @"nation": @YES},
            @"19267": @{@"name": @"Concacaf Nations League", @"slug": @"concacaf.nations.league", @"nation": @YES},
            @"4006": @{@"name": @"Confederations Cup", @"slug": @"fifa.confederations", @"nation": @YES},
            @"787": @{@"name": @"WC Qualifying - CONMEBOL", @"slug": @"fifa.worldq.conmebol", @"nation": @YES},
            @"788": @{@"name": @"WC Qualifying - Concacaf", @"slug": @"fifa.worldq.concacaf", @"nation": @YES},
            @"789": @{@"name": @"WC Qualifying - AFC", @"slug": @"fifa.worldq.afc", @"nation": @YES},
            @"790": @{@"name": @"WC Qualifying - CAF", @"slug": @"fifa.worldq.caf", @"nation": @YES}
        };
    });
    return map;
}

+ (BOOL)isNationSlug:(NSString *)slug {
    if (![slug isKindOfClass:[NSString class]] || slug.length == 0) {
        return NO;
    }
    static NSSet *slugs = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        slugs = [NSSet setWithObjects:
            @"fifa.world", @"fifa.worldq.uefa", @"fifa.worldq.conmebol", @"fifa.worldq.concacaf",
            @"fifa.worldq.afc", @"fifa.worldq.caf", @"fifa.friendly", @"fifa.wwc", @"fifa.wworldq.uefa",
            @"fifa.confederations", @"fifa.world.u17", @"fifa.wworld.u17", @"fifa.world.u20",
            @"fifa.wworld.u20", @"fifa.olympics",
            @"uefa.nations", @"uefa.euro", @"uefa.euroq", @"uefa.euro_u21_qual", @"uefa.euro.u19",
            @"uefa.w.nations", @"uefa.w.euro",
            @"conmebol.america", @"concacaf.gold", @"concacaf.nations.league", @"afc.asian.cup",
            nil];
    });
    if ([slugs containsObject:slug]) {
        return YES;
    }
    if ([slug hasPrefix:@"fifa."] && ![slug hasPrefix:@"fifa.cwc"] && ![slug hasPrefix:@"fifa.club"]) {
        return YES;
    }
    return [slug hasPrefix:@"uefa.w."];
}

+ (BOOL)isNationTeam:(NSDictionary *)team {
    if (![team isKindOfClass:[NSDictionary class]]) {
        return NO;
    }
    id logosObject = team[@"logos"];
    if ([logosObject isKindOfClass:[NSArray class]]) {
        for (NSDictionary *logo in logosObject) {
            if (![logo isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            id hrefObject = logo[@"href"];
            if ([hrefObject isKindOfClass:[NSString class]] &&
                [hrefObject rangeOfString:@"/countries/"].location != NSNotFound) {
                return YES;
            }
        }
    }
    return NO;
}

+ (NSDictionary *)leagueInfoForEvent:(NSDictionary *)event {
    id leagueObject = event[@"league"];
    if ([leagueObject isKindOfClass:[NSDictionary class]]) {
        NSString *name = leagueObject[@"name"];
        NSString *slug = leagueObject[@"slug"];
        if ([name isKindOfClass:[NSString class]] && name.length) {
            NSString *safeSlug = [slug isKindOfClass:[NSString class]] ? slug : @"";
            return @{@"name": name, @"slug": safeSlug, @"nation": @([self isNationSlug:safeSlug])};
        }
    }
    NSString *uid = event[@"uid"];
    if (![uid isKindOfClass:[NSString class]]) {
        return @{@"name": @"Other Soccer", @"slug": @"", @"nation": @NO};
    }
    NSRange range = [uid rangeOfString:@"~l:"];
    if (range.location == NSNotFound) {
        return @{@"name": @"Other Soccer", @"slug": @"", @"nation": @NO};
    }
    NSString *rest = [uid substringFromIndex:NSMaxRange(range)];
    NSArray *parts = [rest componentsSeparatedByString:@"~"];
    NSString *leagueId = parts.count ? parts[0] : @"";
    NSDictionary *info = [self leagueMap][leagueId];
    return info ?: @{@"name": @"Other Soccer", @"slug": @"", @"nation": @NO};
}

+ (NSString *)logoURLForTeam:(NSDictionary *)team {
    if (![team isKindOfClass:[NSDictionary class]]) {
        return @"";
    }
    id logos = team[@"logos"];
    if ([logos isKindOfClass:[NSArray class]]) {
        for (NSDictionary *logo in logos) {
            if (![logo isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            NSString *href = logo[@"href"];
            if ([href isKindOfClass:[NSString class]] && href.length) {
                return href;
            }
        }
    }
    id logo = team[@"logo"];
    return [logo isKindOfClass:[NSString class]] ? logo : @"";
}

+ (NSString *)normalizedName:(NSString *)name {
    if (![name isKindOfClass:[NSString class]]) {
        return @"";
    }
    NSString *folded = [[name lowercaseString] stringByFoldingWithOptions:NSDiacriticInsensitiveSearch
                                                                  locale:[[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"]];
    NSMutableString *result = [NSMutableString string];
    NSCharacterSet *letters = [NSCharacterSet alphanumericCharacterSet];
    BOOL lastWasSpace = YES;
    for (NSUInteger i = 0; i < folded.length; i++) {
        unichar c = [folded characterAtIndex:i];
        if ([letters characterIsMember:c]) {
            [result appendFormat:@"%C", c];
            lastWasSpace = NO;
        } else if (!lastWasSpace) {
            [result appendString:@" "];
            lastWasSpace = YES;
        }
    }
    return [result stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
}

+ (BOOL)name:(NSString *)a matchesName:(NSString *)b {
    NSString *left = [self normalizedName:a];
    NSString *right = [self normalizedName:b];
    if (left.length == 0 || right.length == 0) {
        return NO;
    }
    if ([left isEqualToString:right]) {
        return YES;
    }
    if (left.length >= 4 && right.length >= 4 &&
        ([left rangeOfString:right].location != NSNotFound ||
         [right rangeOfString:left].location != NSNotFound)) {
        return YES;
    }
    NSArray *leftWords = [left componentsSeparatedByString:@" "];
    NSArray *rightWords = [right componentsSeparatedByString:@" "];
    NSString *leftLast = leftWords.lastObject;
    NSString *rightLast = rightWords.lastObject;
    if (leftLast.length >= 4 && [leftLast isEqualToString:rightLast]) {
        return YES;
    }
    return NO;
}

+ (NSDate *)dateFromString:(NSString *)string {
    if (![string isKindOfClass:[NSString class]]) {
        return nil;
    }
    static NSDateFormatter *withSeconds = nil;
    static NSDateFormatter *withoutSeconds = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        withSeconds = [[NSDateFormatter alloc] init];
        withSeconds.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
        withSeconds.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
        withSeconds.dateFormat = @"yyyy-MM-dd'T'HH:mm:ss'Z'";

        withoutSeconds = [[NSDateFormatter alloc] init];
        withoutSeconds.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
        withoutSeconds.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
        withoutSeconds.dateFormat = @"yyyy-MM-dd'T'HH:mm'Z'";
    });
    return [withSeconds dateFromString:string] ?: [withoutSeconds dateFromString:string];
}

+ (instancetype)matchFromEvent:(NSDictionary *)event {
    FTMatch *match = [[FTMatch alloc] init];
    id eventIdObject = event[@"id"];
    match.eventId = [eventIdObject isKindOfClass:[NSString class]] || [eventIdObject isKindOfClass:[NSNumber class]]
        ? [eventIdObject description] : @"";
    NSDictionary *leagueInfo = [self leagueInfoForEvent:event];
    match.league = leagueInfo[@"name"];
    match.leagueSlug = leagueInfo[@"slug"];
    match.nationMatch = [leagueInfo[@"nation"] boolValue];

    id competitionsObject = event[@"competitions"];
    NSArray *competitions = [competitionsObject isKindOfClass:[NSArray class]] ? competitionsObject : @[];
    NSDictionary *competition = (competitions.count > 0 && [competitions[0] isKindOfClass:[NSDictionary class]]) ? competitions[0] : nil;
    id statusObject = competition[@"status"] ?: event[@"status"];
    NSDictionary *status = [statusObject isKindOfClass:[NSDictionary class]] ? statusObject : @{};
    id typeObject = status[@"type"];
    NSDictionary *statusType = [typeObject isKindOfClass:[NSDictionary class]] ? typeObject : @{};

    id stateObject = statusType[@"state"];
    match.state = [stateObject isKindOfClass:[NSString class]] ? stateObject : @"pre";
    id shortDetail = statusType[@"shortDetail"];
    id detail = statusType[@"detail"];
    id description = statusType[@"description"];
    if ([shortDetail isKindOfClass:[NSString class]]) {
        match.status = shortDetail;
    } else if ([detail isKindOfClass:[NSString class]]) {
        match.status = detail;
    } else if ([description isKindOfClass:[NSString class]]) {
        match.status = description;
    } else {
        match.status = @"";
    }
    match.live = [match.state isEqualToString:@"in"];

    id competitorsObject = competition[@"competitors"];
    NSArray *competitors = [competitorsObject isKindOfClass:[NSArray class]] ? competitorsObject : @[];
    BOOL homeNation = NO;
    BOOL awayNation = NO;
    for (NSDictionary *competitor in competitors) {
        if (![competitor isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        id sideObject = competitor[@"homeAway"];
        NSString *side = [sideObject isKindOfClass:[NSString class]] ? sideObject : @"";
        id teamObject = competitor[@"team"];
        NSDictionary *team = [teamObject isKindOfClass:[NSDictionary class]] ? teamObject : @{};
        id nameObject = team[@"displayName"] ?: team[@"name"];
        NSString *name = [nameObject isKindOfClass:[NSString class]] ? nameObject : @"";
        id teamIdObject = team[@"id"];
        NSString *teamId = [teamIdObject isKindOfClass:[NSString class]] || [teamIdObject isKindOfClass:[NSNumber class]]
            ? [teamIdObject description] : @"";
        id scoreObject = competitor[@"score"];
        NSString *score = @"0";
        if ([scoreObject isKindOfClass:[NSDictionary class]]) {
            id display = scoreObject[@"displayValue"] ?: scoreObject[@"value"];
            score = [display isKindOfClass:[NSString class]] || [display isKindOfClass:[NSNumber class]]
                ? [display description] : @"0";
        } else if ([scoreObject isKindOfClass:[NSString class]] || [scoreObject isKindOfClass:[NSNumber class]]) {
            score = [scoreObject description];
        }
        NSString *logo = [self logoURLForTeam:team];
        if ([side isEqualToString:@"home"]) {
            match.home = name;
            match.homeId = teamId;
            match.homeScore = score;
            match.homeLogo = logo;
            homeNation = [self isNationTeam:team];
        } else if ([side isEqualToString:@"away"]) {
            match.away = name;
            match.awayId = teamId;
            match.awayScore = score;
            match.awayLogo = logo;
            awayNation = [self isNationTeam:team];
        }
    }
    if (homeNation && awayNation) {
        match.nationMatch = YES;
    }

    match.kickoff = [self dateFromString:event[@"date"]];
    if (match.kickoff) {
        NSDateFormatter *time = [[NSDateFormatter alloc] init];
        time.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
        time.timeZone = [NSTimeZone localTimeZone];
        time.dateFormat = @"HH:mm";
        match.dateText = [time stringFromDate:match.kickoff];
    } else {
        match.dateText = @"";
    }

    return match;
}

- (NSString *)displayStatus {
    if ([self.state isEqualToString:@"pre"]) {
        return self.dateText.length ? self.dateText : @"Scheduled";
    }
    if (self.status.length) {
        return self.status;
    }
    return self.dateText;
}

@end
