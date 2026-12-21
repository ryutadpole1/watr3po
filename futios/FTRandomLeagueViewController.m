#import "FTRandomLeagueViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTCells.h"
#import "FTMatchViewController.h"
#import "FTLeaguesViewController.h"

@interface FTRandomLeagueViewController ()
@property (nonatomic, strong) NSDictionary *league;
@property (nonatomic, strong) NSDate *matchDate;
@property (nonatomic, assign) BOOL fixedLeague;
@property (nonatomic, strong) NSArray *matches;
@property (nonatomic, strong) UILabel *dateLabel;
@property (nonatomic, assign) BOOL loading;
@end

@implementation FTRandomLeagueViewController

- (id)initWithLeague:(NSDictionary *)league {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _league = league;
        _matchDate = [NSDate date];
        _fixedLeague = YES;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = self.fixedLeague ? (self.league[@"name"] ?: @"Matches") : @"Discover";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 62;

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [UIColor whiteColor];
    [self.refreshControl addTarget:self action:@selector(load) forControlEvents:UIControlEventValueChanged];

    if (self.fixedLeague) {
        [self addDateHeader];
        [self load];
    } else {
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Shuffle"
                                                                                  style:UIBarButtonItemStyleBordered
                                                                                 target:self
                                                                                 action:@selector(shuffle)];
        [self shuffle];
    }
}

- (void)addDateHeader {
    CGFloat width = self.view.bounds.size.width;
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 32)];
    header.backgroundColor = [FTTheme header];

    UIButton *older = [UIButton buttonWithType:UIButtonTypeCustom];
    older.frame = CGRectMake(4, 0, 44, 32);
    older.titleLabel.font = [FTTheme boldFont:22];
    [older setTitle:@"‹" forState:UIControlStateNormal];
    [older setTitleColor:[FTTheme text] forState:UIControlStateNormal];
    older.accessibilityLabel = @"Older matches";
    [older addTarget:self action:@selector(goOlder) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:older];

    UIButton *newer = [UIButton buttonWithType:UIButtonTypeCustom];
    newer.frame = CGRectMake(width - 48, 0, 44, 32);
    newer.titleLabel.font = [FTTheme boldFont:22];
    [newer setTitle:@"›" forState:UIControlStateNormal];
    [newer setTitleColor:[FTTheme text] forState:UIControlStateNormal];
    newer.accessibilityLabel = @"Newer matches";
    [newer addTarget:self action:@selector(goNewer) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:newer];

    self.dateLabel = [[UILabel alloc] initWithFrame:CGRectMake(50, 0, width - 100, 32)];
    self.dateLabel.backgroundColor = [UIColor clearColor];
    self.dateLabel.textColor = [FTTheme muted];
    self.dateLabel.font = [FTTheme font:12];
    self.dateLabel.textAlignment = NSTextAlignmentCenter;
    [header addSubview:self.dateLabel];
    self.tableView.tableHeaderView = header;
    [self updateDateLabel];
}

- (void)updateDateLabel {
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateFormat = @"EEE d MMM";
    self.dateLabel.text = [formatter stringFromDate:self.matchDate];
}

- (void)goOlder {
    [self changeDateBy:-1];
}

- (void)goNewer {
    [self changeDateBy:1];
}

- (void)changeDateBy:(NSInteger)days {
    if (self.loading) {
        return;
    }
    self.matchDate = [self.matchDate dateByAddingTimeInterval:days * 86400.0];
    [self updateDateLabel];
    [self load];
}

- (void)shuffle {
    if (self.fixedLeague) {
        return;
    }
    NSArray *leagues = [FTLeaguesViewController allLeagues];
    self.league = leagues[arc4random_uniform((uint32_t)leagues.count)];
    NSInteger offset = (NSInteger)arc4random_uniform(7) - 3;
    self.matchDate = [NSDate dateWithTimeIntervalSinceNow:offset * 86400.0];
    [self load];
}

- (void)load {
    if (self.loading) {
        [self.refreshControl endRefreshing];
        return;
    }
    self.loading = YES;
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateFormat = @"yyyyMMdd";
    NSString *dateText = [formatter stringFromDate:self.matchDate];

    [[FTClient sharedClient] fetchScoreboardForLeague:self.league[@"slug"]
                                                 date:dateText
                                           completion:^(id json, NSError *error) {
        self.loading = NO;
        [self.refreshControl endRefreshing];
        if (error) {
            [self showError:error];
            return;
        }
        [self parseScoreboard:json];
        [self.tableView reloadData];
    }];
}

- (void)parseScoreboard:(NSDictionary *)json {
    id eventsObject = json[@"events"];
    NSArray *events = [eventsObject isKindOfClass:[NSArray class]] ? eventsObject : @[];
    NSMutableArray *matches = [NSMutableArray array];
    for (NSDictionary *event in events) {
        if (![event isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        FTMatch *match = [FTMatch matchFromEvent:event];
        if ([match.league isEqualToString:@"Other Soccer"]) {
            match.league = self.league[@"name"];
            match.leagueSlug = self.league[@"slug"];
        }
        [matches addObject:match];
    }
    [matches sortUsingComparator:^NSComparisonResult(FTMatch *a, FTMatch *b) {
        return [a.kickoff compare:b.kickoff];
    }];
    self.matches = matches;

    if (matches.count == 0) {
        UILabel *label = [[UILabel alloc] initWithFrame:self.tableView.bounds];
        label.backgroundColor = [FTTheme background];
        label.textColor = [FTTheme muted];
        label.font = [FTTheme font:14];
        label.textAlignment = NSTextAlignmentCenter;
        label.text = self.fixedLeague ? @"No matches for this date." : @"No matches — tap Shuffle.";
        self.tableView.backgroundView = label;
    } else {
        self.tableView.backgroundView = nil;
    }
}

- (void)showError:(NSError *)error {
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"FutiOS"
                                                    message:error.localizedDescription
                                                   delegate:nil
                                          cancelButtonTitle:@"OK"
                                          otherButtonTitles:nil];
    [alert show];
}

- (NSString *)sectionTitle {
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateFormat = @"EEE d MMM";
    return [NSString stringWithFormat:@"%@ · %@", self.league[@"name"], [formatter stringFromDate:self.matchDate]];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.matches.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return [self sectionTitle];
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 26)];
    view.backgroundColor = [FTTheme header];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, tableView.bounds.size.width - 28, 26)];
    label.font = [FTTheme boldFont:11];
    label.textColor = [FTTheme muted];
    label.backgroundColor = [UIColor clearColor];
    label.text = [self sectionTitle];
    [view addSubview:label];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 26;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    FTMatchCell *cell = [tableView dequeueReusableCellWithIdentifier:@"match"];
    if (!cell) {
        cell = [[FTMatchCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"match"];
    }
    [cell configureWithMatch:self.matches[indexPath.row]];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    FTMatchViewController *controller = [[FTMatchViewController alloc] initWithMatch:self.matches[indexPath.row]];
    [self.navigationController pushViewController:controller animated:YES];
}

@end
