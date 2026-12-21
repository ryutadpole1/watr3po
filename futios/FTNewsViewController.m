#import "FTNewsViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTCells.h"

@interface FTNewsViewController ()
@property (nonatomic, strong) NSArray *articles;
@property (nonatomic, copy) NSString *teamId;
@property (nonatomic, copy) NSString *leagueSlug;
@end

@implementation FTNewsViewController

- (id)initWithTeam:(NSDictionary *)team {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        id teamId = team[@"id"];
        _teamId = [teamId isKindOfClass:[NSString class]] ? teamId : [teamId description];
        NSString *slug = team[@"leagueAbbrev"];
        if (![slug isKindOfClass:[NSString class]] || slug.length == 0) {
            slug = team[@"slug"];
        }
        if (![slug isKindOfClass:[NSString class]] || slug.length == 0 || [slug isEqualToString:@"all"]) {
            slug = @"fifa.world";
        }
        _leagueSlug = [slug copy];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"News";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 100;

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [UIColor whiteColor];
    [self.refreshControl addTarget:self action:@selector(load) forControlEvents:UIControlEventValueChanged];

    [self load];
}

- (void)load {
    FTJSONCompletion completion = ^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (error) {
            [self showError:error];
            return;
        }
        [self parseNews:json];
        [self.tableView reloadData];
    };
    if (self.teamId.length > 0) {
        [[FTClient sharedClient] fetchNewsForTeam:self.teamId league:self.leagueSlug completion:completion];
    } else {
        [[FTClient sharedClient] fetchNewsWithCompletion:completion];
    }
}

- (void)parseNews:(NSDictionary *)json {
    id articlesObject = json[@"articles"];
    NSArray *articles = [articlesObject isKindOfClass:[NSArray class]] ? articlesObject : @[];
    NSMutableArray *items = [NSMutableArray array];

    for (NSDictionary *article in articles) {
        if (![article isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSString *headline = article[@"headline"];
        if (![headline isKindOfClass:[NSString class]] || headline.length == 0) {
            continue;
        }
        NSString *summary = article[@"description"];
        if (![summary isKindOfClass:[NSString class]]) {
            summary = @"";
        }
        NSDate *publishedDate = [self dateFromString:article[@"published"]];
        NSDictionary *links = [article[@"links"] isKindOfClass:[NSDictionary class]] ? article[@"links"] : @{};
        NSDictionary *web = [links[@"web"] isKindOfClass:[NSDictionary class]] ? links[@"web"] : @{};
        NSDictionary *mobile = [links[@"mobile"] isKindOfClass:[NSDictionary class]] ? links[@"mobile"] : @{};
        NSString *url = web[@"href"] ?: mobile[@"href"];

        [items addObject:@{
            @"headline": headline,
            @"summary": summary,
            @"meta": [self metaForArticle:article date:publishedDate],
            @"url": [url isKindOfClass:[NSString class]] ? url : @"",
            @"date": publishedDate ?: [NSDate distantPast]
        }];
    }

    [items sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [b[@"date"] compare:a[@"date"]];
    }];
    self.articles = items;

    if (items.count == 0) {
        UILabel *label = [[UILabel alloc] initWithFrame:self.tableView.bounds];
        label.backgroundColor = [FTTheme background];
        label.textColor = [FTTheme muted];
        label.font = [FTTheme font:14];
        label.textAlignment = NSTextAlignmentCenter;
        label.text = @"No news right now.";
        self.tableView.backgroundView = label;
    } else {
        self.tableView.backgroundView = nil;
    }
}

- (NSString *)metaForArticle:(NSDictionary *)article date:(NSDate *)date {
    NSString *league = @"Soccer";
    id categoriesObject = article[@"categories"];
    if ([categoriesObject isKindOfClass:[NSArray class]]) {
        for (NSDictionary *category in categoriesObject) {
            if (![category isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            id type = category[@"type"];
            if (![type isKindOfClass:[NSString class]] || ![type isEqualToString:@"league"]) {
                continue;
            }
            NSString *description = category[@"description"];
            if ([description isKindOfClass:[NSString class]] && description.length &&
                ![description isEqualToString:@"Soccer"]) {
                league = description;
                break;
            }
        }
    }

    NSString *dateText = date ? [self displayDate:date] : @"";
    return dateText.length ? [NSString stringWithFormat:@"%@ · %@", league, dateText] : league;
}

- (NSDate *)dateFromString:(id)value {
    if (![value isKindOfClass:[NSString class]]) {
        return nil;
    }
    static NSDateFormatter *withSeconds = nil;
    static NSDateFormatter *withoutSeconds = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        withSeconds = [[NSDateFormatter alloc] init];
        withSeconds.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
        withSeconds.dateFormat = @"yyyy-MM-dd'T'HH:mm:ssZ";
        withoutSeconds = [[NSDateFormatter alloc] init];
        withoutSeconds.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
        withoutSeconds.dateFormat = @"yyyy-MM-dd'T'HH:mmZ";
    });
    return [withSeconds dateFromString:value] ?: [withoutSeconds dateFromString:value];
}

- (NSString *)displayDate:(NSDate *)date {
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
    NSDateFormatter *dayFormatter = [[NSDateFormatter alloc] init];
    dayFormatter.dateFormat = @"yyyyMMdd";
    if ([[dayFormatter stringFromDate:date] isEqualToString:[dayFormatter stringFromDate:[NSDate date]]]) {
        formatter.dateFormat = @"'Today' HH:mm";
    } else {
        formatter.dateFormat = @"d MMM HH:mm";
    }
    return [formatter stringFromDate:date];
}

- (void)showError:(NSError *)error {
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"FutiOS"
                                                    message:error.localizedDescription
                                                   delegate:nil
                                          cancelButtonTitle:@"OK"
                                          otherButtonTitles:nil];
    [alert show];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.articles.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return @"LATEST MATCH NEWS";
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 26)];
    view.backgroundColor = [FTTheme header];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, tableView.bounds.size.width - 28, 26)];
    label.font = [FTTheme boldFont:11];
    label.textColor = [FTTheme muted];
    label.backgroundColor = [UIColor clearColor];
    label.text = @"LATEST MATCH NEWS";
    [view addSubview:label];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 26;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    FTNewsCell *cell = [tableView dequeueReusableCellWithIdentifier:@"news"];
    if (!cell) {
        cell = [[FTNewsCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"news"];
    }
    [cell configureWithArticle:self.articles[indexPath.row]];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *url = self.articles[indexPath.row][@"url"];
    if (url.length) {
        [[UIApplication sharedApplication] openURL:[NSURL URLWithString:url]];
    }
}

@end
