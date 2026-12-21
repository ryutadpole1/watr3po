#import "FTWiki.h"
#import "FTHTTP.h"

@implementation FTWiki

+ (NSString *)encode:(NSString *)value {
    NSString *escaped = (__bridge_transfer NSString *)CFURLCreateStringByAddingPercentEscapes(
        kCFAllocatorDefault,
        (__bridge CFStringRef)value,
        NULL,
        CFSTR("!*'();:@&=+$,/?%#[]"),
        kCFStringEncodingUTF8);
    return escaped ?: value;
}

+ (NSString *)replace:(NSString *)text pattern:(NSString *)pattern template:(NSString *)template dotAll:(BOOL)dotAll {
    NSError *error = nil;
    NSRegularExpressionOptions options = dotAll ? NSRegularExpressionDotMatchesLineSeparators : 0;
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:pattern options:options error:&error];
    if (!regex) {
        return text;
    }
    return [regex stringByReplacingMatchesInString:text options:0 range:NSMakeRange(0, text.length) withTemplate:template];
}

+ (NSString *)plainText:(NSString *)wikitext {
    if (![wikitext isKindOfClass:[NSString class]]) {
        return @"";
    }
    NSString *text = wikitext;
    text = [self replace:text pattern:@"<!--.*?-->" template:@"" dotAll:YES];
    text = [self replace:text pattern:@"<ref[^>]*>.*?</ref>" template:@"" dotAll:YES];
    text = [self replace:text pattern:@"<ref[^>]*/>" template:@"" dotAll:NO];
    text = [self replace:text pattern:@"\\{\\{abbr\\|([^|{}]*)\\|[^{}]*\\}\\}" template:@"$1" dotAll:NO];
    text = [self replace:text pattern:@"\\{\\{flagg\\|[^{}]*\\}\\}" template:@"" dotAll:NO];
    text = [self replace:text pattern:@"\\{\\{efn\\|[^{}]*\\}\\}" template:@"" dotAll:NO];
    for (NSInteger i = 0; i < 6; i++) {
        NSString *next = [self replace:text pattern:@"\\{\\{[^{}]*\\}\\}" template:@"" dotAll:NO];
        if ([next isEqualToString:text]) {
            break;
        }
        text = next;
    }
    text = [self replace:text pattern:@"\\[\\[([^\\]|]+)\\|([^\\]]+)\\]\\]" template:@"$2" dotAll:NO];
    text = [self replace:text pattern:@"\\[\\[([^\\]]+)\\]\\]" template:@"$1" dotAll:NO];
    text = [text stringByReplacingOccurrencesOfString:@"'''" withString:@""];
    text = [text stringByReplacingOccurrencesOfString:@"''" withString:@""];
    text = [self replace:text pattern:@"<[^>]+>" template:@"" dotAll:NO];
    text = [text stringByReplacingOccurrencesOfString:@"&amp;" withString:@"&"];
    text = [text stringByReplacingOccurrencesOfString:@"&nbsp;" withString:@" "];
    text = [text stringByReplacingOccurrencesOfString:@"&ndash;" withString:@"–"];
    text = [text stringByReplacingOccurrencesOfString:@"&mdash;" withString:@"—"];
    text = [self replace:text pattern:@"[ \\t]+" template:@" " dotAll:NO];
    return [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

+ (NSString *)cellFromLine:(NSString *)line isHeader:(BOOL *)isHeader {
    NSString *cell = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (cell.length == 0) {
        return @"";
    }
    unichar first = [cell characterAtIndex:0];
    if (first != '!' && first != '|') {
        return @"";
    }
    *isHeader = (first == '!');
    cell = [cell substringFromIndex:1];
    NSRange pipe = [cell rangeOfString:@"|"];
    if (pipe.location != NSNotFound) {
        NSString *prefix = [cell substringToIndex:pipe.location];
        if ([prefix rangeOfString:@"="].location != NSNotFound) {
            cell = [cell substringFromIndex:pipe.location + 1];
        }
    }
    return [self plainText:cell];
}

+ (NSArray *)tableRowsFromWikitext:(NSString *)wikitext {
    NSMutableArray *rows = [NSMutableArray array];
    NSMutableArray *current = nil;
    BOOL currentIsHeader = NO;
    BOOL inTable = NO;

    NSArray *lines = [wikitext componentsSeparatedByString:@"\n"];
    for (NSString *rawLine in lines) {
        NSString *line = [rawLine stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if ([line hasPrefix:@"{|"]) {
            inTable = YES;
            continue;
        }
        if ([line hasPrefix:@"|}"]) {
            if (current.count > 0 && !currentIsHeader) {
                [rows addObject:[current copy]];
            }
            current = nil;
            currentIsHeader = NO;
            inTable = NO;
            continue;
        }
        if (!inTable) {
            continue;
        }
        if ([line hasPrefix:@"|-"]) {
            if (current.count > 0 && !currentIsHeader) {
                [rows addObject:[current copy]];
            }
            current = nil;
            currentIsHeader = NO;
            continue;
        }
        if ([line hasPrefix:@"|+"] || line.length == 0) {
            continue;
        }
        if ([line hasPrefix:@"| scope=\"rowgroup\""] || [line hasPrefix:@"|scope=\"rowgroup\""]) {
            current = nil;
            currentIsHeader = NO;
            continue;
        }
        BOOL header = NO;
        NSString *cell = [self cellFromLine:line isHeader:&header];
        if (cell.length == 0) {
            continue;
        }
        if (!current) {
            current = [NSMutableArray array];
        }
        if (header && ![line hasPrefix:@"! scope=\"row\""] && ![line hasPrefix:@"!scope=\"row\""]) {
            currentIsHeader = YES;
        }
        [current addObject:cell];
    }
    if (current.count > 0 && !currentIsHeader) {
        [rows addObject:[current copy]];
    }
    return rows;
}

+ (NSArray *)bulletLinesFromWikitext:(NSString *)wikitext {
    NSMutableArray *lines = [NSMutableArray array];
    for (NSString *rawLine in [wikitext componentsSeparatedByString:@"\n"]) {
        NSString *line = [rawLine stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (![line hasPrefix:@"*"] || [line hasPrefix:@"**"]) {
            continue;
        }
        NSString *text = [self plainText:[line substringFromIndex:1]];
        if (text.length > 0 && ![text isEqualToString:@"record"] && ![text isEqualToString:@"shared record"]) {
            [lines addObject:text];
        }
    }
    return lines;
}

+ (void)getJSON:(NSString *)urlString completion:(void (^)(NSDictionary *json, NSError *error))completion {
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) {
        completion(nil, [NSError errorWithDomain:@"FutiOS" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"Invalid Wikipedia URL."}]);
        return;
    }
    [FTHTTP getURL:url completion:^(NSData *data, NSError *error) {
        if (error) {
            completion(nil, error);
            return;
        }
        NSError *jsonError = nil;
        id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
        if (![json isKindOfClass:[NSDictionary class]]) {
            completion(nil, jsonError ?: [NSError errorWithDomain:@"FutiOS" code:-2 userInfo:@{NSLocalizedDescriptionKey: @"Could not read Wikipedia."}]);
            return;
        }
        completion(json, nil);
    }];
}

+ (void)searchPage:(NSString *)query completion:(FTWikiPageCompletion)completion {
    NSString *escaped = [self encode:query];
    NSString *url = [NSString stringWithFormat:@"https://en.wikipedia.org/w/api.php?action=query&list=search&srsearch=%@&format=json&srlimit=5", escaped];
    [self getJSON:url completion:^(NSDictionary *json, NSError *error) {
        if (error) {
            completion(nil, error);
            return;
        }
        NSDictionary *queryObject = [json[@"query"] isKindOfClass:[NSDictionary class]] ? json[@"query"] : @{};
        NSArray *results = [queryObject[@"search"] isKindOfClass:[NSArray class]] ? queryObject[@"search"] : @[];
        for (NSDictionary *result in results) {
            if ([result isKindOfClass:[NSDictionary class]] && [result[@"title"] isKindOfClass:[NSString class]]) {
                completion(result[@"title"], nil);
                return;
            }
        }
        completion(nil, [NSError errorWithDomain:@"FutiOS" code:-3 userInfo:@{NSLocalizedDescriptionKey: @"No Wikipedia page found."}]);
    }];
}

+ (void)sectionsForPage:(NSString *)page completion:(FTWikiSectionsCompletion)completion {
    NSString *escaped = [self encode:page];
    NSString *url = [NSString stringWithFormat:@"https://en.wikipedia.org/w/api.php?action=parse&page=%@&prop=sections&format=json&redirects=1", escaped];
    [self getJSON:url completion:^(NSDictionary *json, NSError *error) {
        if (error) {
            completion(nil, error);
            return;
        }
        NSDictionary *parse = [json[@"parse"] isKindOfClass:[NSDictionary class]] ? json[@"parse"] : @{};
        NSArray *sections = [parse[@"sections"] isKindOfClass:[NSArray class]] ? parse[@"sections"] : @[];
        completion(sections, nil);
    }];
}

+ (void)wikitextForPage:(NSString *)page section:(NSInteger)section completion:(FTWikiTextCompletion)completion {
    NSString *escaped = [self encode:page];
    NSString *url = [NSString stringWithFormat:@"https://en.wikipedia.org/w/api.php?action=parse&page=%@&prop=wikitext&section=%ld&format=json&redirects=1", escaped, (long)section];
    [self getJSON:url completion:^(NSDictionary *json, NSError *error) {
        if (error) {
            completion(nil, error);
            return;
        }
        NSDictionary *parse = [json[@"parse"] isKindOfClass:[NSDictionary class]] ? json[@"parse"] : @{};
        id wikitextObject = parse[@"wikitext"];
        NSString *wikitext = nil;
        if ([wikitextObject isKindOfClass:[NSDictionary class]]) {
            wikitext = wikitextObject[@"*"];
        } else if ([wikitextObject isKindOfClass:[NSString class]]) {
            wikitext = wikitextObject;
        }
        completion([wikitext isKindOfClass:[NSString class]] ? wikitext : @"", nil);
    }];
}

@end
