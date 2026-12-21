#import "FTTeamMatchesViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTCells.h"
#import "FTMatch.h"
#import "FTMatchViewController.h"

@interface FTTeamMatchesViewController ()
@property (nonatomic, strong) NSDictionary *club;
@property (nonatomic, strong) NSMutableArray *upcoming;
@property (nonatomic, strong) NSMutableArray *past;
@property (nonatomic, strong) NSMutableSet *eventIds;
@property (nonatomic, assign) NSInteger visiblePastCount;
@property (nonatomic, assign) NSInteger currentSeasonYear;
@property (nonatomic, assign) NSInteger nextSeasonYear;
@property (nonatomic, assign) BOOL canLoadOlder;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL loadingOlder;
@end

@implementation FTTeamMatchesViewController

- (id)initWithClub:(NSDictionary *)club {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _club = club;
        _upcoming = [NSMutableArray array];
        _past = [NSMutableArray array];
        _eventIds = [NSMutableSet set];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Matches";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 62;

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [UIColor whiteColor];
    [self.refreshControl addTarget:self action:@selector(load) forControlEvents:UIControlEventValueChanged];

    [self load];
}

- (void)resetState {
    [self.upcoming removeAllObjects];
    [self.past removeAllObjects];
    [self.eventIds removeAllObjects];
    self.visiblePastCount = 0;
    self.currentSeasonYear = 0;
    self.nextSeasonYear = 0;
    self.canLoadOlder = YES;
    self.loadingOlder = NO;
}

- (NSString *)scheduleSlug {
    NSString *slug = self.club[@"leagueAbbrev"];
    if (![slug isKindOfClass:[NSString class]] || slug.length == 0) {
        slug = self.club[@"slug"];
    }
    if ([self.club[@"isNation"] boolValue] || [FTMatch isNationSlug:slug]) {
        return @"all";
    }
    return slug.length ? slug : @"all";
}

- (void)load {
    if (self.loading || self.loadingOlder) {
        [self.refreshControl endRefreshing];
        return;
    }
    self.loading = YES;
    [self resetState];
    [self.tableView reloadData];

    [[FTClient sharedClient] fetchTeamScheduleForTeam:self.club[@"id"]
                                              league:[self scheduleSlug]
                                          completion:^(id json, NSError *error) {
        self.loading = NO;
        [self.refreshControl endRefreshing];
        if (error) {
            [self showError:error];
            [self updateBackground];
            return;
        }
        [self parseSchedule:json append:NO];
        [self.tableView reloadData];
        [self updateBackground];
    }];
}

- (void)parseSchedule:(NSDictionary *)json append:(BOOL)append {
    if (![json isKindOfClass:[NSDictionary class]]) {
        self.canLoadOlder = NO;
        return;
    }
    if (!append) {
        id seasonObject = json[@"season"];
        NSDictionary *season = [seasonObject isKindOfClass:[NSDictionary class]] ? seasonObject : @{};
        self.currentSeasonYear = [season[@"year"] integerValue];
        if (self.currentSeasonYear <= 0) {
            NSDateComponents *components = [[NSCalendar currentCalendar] components:NSYearCalendarUnit fromDate:[NSDate date]];
            self.currentSeasonYear = [components year];
        }
        self.nextSeasonYear = self.currentSeasonYear - 1;
    }

    id eventsObject = json[@"events"];
    NSArray *events = [eventsObject isKindOfClass:[NSArray class]] ? eventsObject : @[];
    NSDate *now = [NSDate date];
    NSInteger added = 0;

    for (NSDictionary *event in events) {
        if (![event isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        FTMatch *match = [FTMatch matchFromEvent:event];
        if (!match.kickoff || match.eventId.length == 0) {
            continue;
        }
        if ([self.eventIds containsObject:match.eventId]) {
            continue;
        }
        [self.eventIds addObject:match.eventId];
        if ([match.kickoff timeIntervalSinceDate:now] < -3600) {
            [self.past addObject:match];
            added++;
        } else {
            [self.upcoming addObject:match];
        }
    }

    [self.upcoming sortUsingComparator:^NSComparisonResult(FTMatch *a, FTMatch *b) {
        return [a.kickoff compare:b.kickoff];
    }];
    [self.past sortUsingComparator:^NSComparisonResult(FTMatch *a, FTMatch *b) {
        return [b.kickoff compare:a.kickoff];
    }];

    if (!append) {
        self.visiblePastCount = MIN((NSInteger)8, (NSInteger)self.past.count);
    } else if (added > 0) {
        self.visiblePastCount = MIN((NSInteger)self.past.count, self.visiblePastCount + 8);
    }
    self.canLoadOlder = (self.visiblePastCount < (NSInteger)self.past.count) || (self.nextSeasonYear >= 2000);
}

- (void)loadOlder {
    if (self.loading || self.loadingOlder) {
        return;
    }
    if (self.visiblePastCount < (NSInteger)self.past.count) {
        self.visiblePastCount = MIN((NSInteger)self.past.count, self.visiblePastCount + 8);
        self.canLoadOlder = (self.visiblePastCount < (NSInteger)self.past.count) || (self.nextSeasonYear >= 2000);
        [self.tableView reloadData];
        return;
    }
    if (self.nextSeasonYear < 2000) {
        self.canLoadOlder = NO;
        [self.tableView reloadData];
        return;
    }

    self.loadingOlder = YES;
    [self.tableView reloadData];
    NSInteger season = self.nextSeasonYear;
    [[FTClient sharedClient] fetchTeamScheduleForTeam:self.club[@"id"]
                                              league:[self scheduleSlug]
                                              season:season
                                          completion:^(id json, NSError *error) {
        self.loadingOlder = NO;
        if (error) {
            [self showError:error];
            [self.tableView reloadData];
            return;
        }
        self.nextSeasonYear = season - 1;
        [self parseSchedule:json append:YES];
        [self.tableView reloadData];
        [self updateBackground];
    }];
}

- (void)updateBackground {
    if (self.upcoming.count == 0 && self.past.count == 0 && !self.canLoadOlder) {
        UILabel *label = [[UILabel alloc] initWithFrame:self.tableView.bounds];
        label.backgroundColor = [FTTheme background];
        label.textColor = [FTTheme muted];
        label.font = [FTTheme font:14];
        label.textAlignment = NSTextAlignmentCenter;
        label.text = @"No matches yet.";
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

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) {
        return self.upcoming.count;
    }
    return self.visiblePastCount + (self.canLoadOlder ? 1 : 0);
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if ([self tableView:tableView numberOfRowsInSection:section] == 0) {
        return nil;
    }
    return section == 0 ? @"UPCOMING" : @"RESULTS";
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    NSString *title = [self tableView:tableView titleForHeaderInSection:section];
    if (!title) {
        return nil;
    }
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 26)];
    view.backgroundColor = [FTTheme header];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, tableView.bounds.size.width - 28, 26)];
    label.font = [FTTheme boldFont:11];
    label.textColor = [FTTheme muted];
    label.backgroundColor = [UIColor clearColor];
    label.text = title;
    [view addSubview:label];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return [self tableView:tableView numberOfRowsInSection:section] ? 26 : 0.01;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 1 && indexPath.row >= self.visiblePastCount) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"loadOlder"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"loadOlder"];
            cell.backgroundColor = [FTTheme cell];
            cell.contentView.backgroundColor = [FTTheme cell];
            cell.textLabel.font = [FTTheme boldFont:12];
            cell.textLabel.textColor = [FTTheme accent];
            cell.textLabel.textAlignment = NSTextAlignmentCenter;
        }
        cell.textLabel.text = self.loadingOlder ? @"Loading older results…" : @"Load older results";
        cell.selectionStyle = self.loadingOlder ? UITableViewCellSelectionStyleNone : UITableViewCellSelectionStyleGray;
        return cell;
    }

    FTMatch *match = indexPath.section == 0 ? self.upcoming[indexPath.row] : self.past[indexPath.row];
    FTMatchCell *cell = [tableView dequeueReusableCellWithIdentifier:@"match"];
    if (!cell) {
        cell = [[FTMatchCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"match"];
    }
    [cell configureWithMatch:match];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 1 && indexPath.row >= self.visiblePastCount) {
        [self loadOlder];
        return;
    }
    FTMatch *match = indexPath.section == 0 ? self.upcoming[indexPath.row] : self.past[indexPath.row];
    FTMatchViewController *controller = [[FTMatchViewController alloc] initWithMatch:match];
    [self.navigationController pushViewController:controller animated:YES];
}

@end
