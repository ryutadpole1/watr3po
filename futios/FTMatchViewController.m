#import "FTMatchViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTCells.h"

@interface FTMatchViewController ()
@property (nonatomic, strong) FTMatch *match;
@property (nonatomic, strong) UIView *headerView;
@property (nonatomic, strong) UILabel *homeLabel;
@property (nonatomic, strong) UILabel *awayLabel;
@property (nonatomic, strong) UILabel *scoreLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) NSArray *events;
@property (nonatomic, strong) NSArray *stats;
@property (nonatomic, strong) NSArray *infoRows;
@property (nonatomic, strong) NSTimer *refreshTimer;
@end

@implementation FTMatchViewController

- (id)initWithMatch:(FTMatch *)match {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _match = match;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Match";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 44;

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [UIColor whiteColor];
    [self.refreshControl addTarget:self action:@selector(load) forControlEvents:UIControlEventValueChanged];

    CGFloat width = self.view.bounds.size.width;
    self.headerView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 132)];
    self.headerView.backgroundColor = [FTTheme cell];

    self.homeLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 26, width - 128, 26)];
    self.homeLabel.font = [FTTheme boldFont:19];
    self.homeLabel.textColor = [FTTheme text];
    self.homeLabel.backgroundColor = [UIColor clearColor];
    self.homeLabel.adjustsFontSizeToFitWidth = YES;
    self.homeLabel.minimumScaleFactor = 0.7;

    self.awayLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 60, width - 128, 26)];
    self.awayLabel.font = [FTTheme font:19];
    self.awayLabel.textColor = [FTTheme text];
    self.awayLabel.backgroundColor = [UIColor clearColor];
    self.awayLabel.adjustsFontSizeToFitWidth = YES;
    self.awayLabel.minimumScaleFactor = 0.7;

    self.scoreLabel = [[UILabel alloc] initWithFrame:CGRectMake(width - 112, 20, 96, 48)];
    self.scoreLabel.font = [FTTheme boldFont:30];
    self.scoreLabel.textColor = [FTTheme text];
    self.scoreLabel.backgroundColor = [UIColor clearColor];
    self.scoreLabel.textAlignment = NSTextAlignmentRight;
    self.scoreLabel.adjustsFontSizeToFitWidth = YES;
    self.scoreLabel.minimumScaleFactor = 0.6;

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(width - 112, 76, 96, 18)];
    self.statusLabel.font = [FTTheme font:12];
    self.statusLabel.textColor = [FTTheme muted];
    self.statusLabel.backgroundColor = [UIColor clearColor];
    self.statusLabel.textAlignment = NSTextAlignmentRight;

    [self.headerView addSubview:self.homeLabel];
    [self.headerView addSubview:self.awayLabel];
    [self.headerView addSubview:self.scoreLabel];
    [self.headerView addSubview:self.statusLabel];
    self.tableView.tableHeaderView = self.headerView;

    [self updateHeader];
    [self load];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (!self.refreshTimer) {
        self.refreshTimer = [NSTimer scheduledTimerWithTimeInterval:30.0
                                                             target:self
                                                           selector:@selector(load)
                                                           userInfo:nil
                                                            repeats:YES];
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.refreshTimer invalidate];
    self.refreshTimer = nil;
}

- (void)dealloc {
    [self.refreshTimer invalidate];
}

- (void)updateHeader {
    self.homeLabel.text = self.match.home ?: @"";
    self.awayLabel.text = self.match.away ?: @"";
    self.scoreLabel.text = [self.match.state isEqualToString:@"pre"]
        ? @"-"
        : [NSString stringWithFormat:@"%@ - %@", self.match.homeScore ?: @"0", self.match.awayScore ?: @"0"];
    self.statusLabel.text = [self.match displayStatus];
    self.statusLabel.textColor = self.match.live ? [FTTheme accent] : [FTTheme muted];
    if (self.match.live) {
        self.statusLabel.text = [NSString stringWithFormat:@"LIVE  %@", [self.match displayStatus]];
    }
}

- (void)load {
    if (self.match.leagueSlug.length == 0 || self.match.eventId.length == 0) {
        [self.refreshControl endRefreshing];
        return;
    }
    [[FTClient sharedClient] fetchSummaryForEvent:self.match.eventId
                                           league:self.match.leagueSlug
                                       completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (error) {
            return;
        }
        [self applySummary:json];
        [self.tableView reloadData];
    }];
}

- (void)applySummary:(NSDictionary *)json {
    NSDictionary *header = json[@"header"];
    NSArray *competitions = header[@"competitions"];
    NSDictionary *competition = competitions.count > 0 ? competitions[0] : nil;

    NSDictionary *status = competition[@"status"] ?: @{};
    NSDictionary *statusType = status[@"type"] ?: @{};
    self.match.state = statusType[@"state"] ?: self.match.state;
    self.match.status = statusType[@"shortDetail"] ?: statusType[@"detail"] ?: self.match.status;
    self.match.live = [self.match.state isEqualToString:@"in"];

    for (NSDictionary *competitor in competition[@"competitors"] ?: @[]) {
        NSString *side = competitor[@"homeAway"];
        NSDictionary *team = competitor[@"team"] ?: @{};
        NSString *name = team[@"displayName"] ?: team[@"name"];
        NSString *score = [competitor[@"score"] description];
        if ([side isEqualToString:@"home"]) {
            if (name.length) self.match.home = name;
            if (score) self.match.homeScore = score;
        } else if ([side isEqualToString:@"away"]) {
            if (name.length) self.match.away = name;
            if (score) self.match.awayScore = score;
        }
    }
    [self updateHeader];

    NSMutableArray *events = [NSMutableArray array];
    for (NSDictionary *event in json[@"keyEvents"] ?: @[]) {
        NSString *text = event[@"text"] ?: event[@"shortText"];
        if (![text isKindOfClass:[NSString class]] || text.length == 0) {
            continue;
        }
        NSDictionary *clock = event[@"clock"] ?: @{};
        NSString *clockText = clock[@"displayValue"] ?: @"";
        NSString *typeText = @"";
        if ([event[@"type"] isKindOfClass:[NSDictionary class]]) {
            typeText = event[@"type"][@"text"] ?: @"";
        }
        [events addObject:@{@"text": text, @"clock": clockText, @"type": typeText}];
    }
    self.events = events;

    NSMutableArray *stats = [NSMutableArray array];
    NSArray *teams = json[@"boxscore"][@"teams"];
    if ([teams isKindOfClass:[NSArray class]] && teams.count >= 2) {
        NSDictionary *first = teams[0];
        BOOL firstIsHome = [[first[@"team"][@"displayName"] description] isEqualToString:self.match.home];
        NSDictionary *homeTeam = firstIsHome ? teams[0] : teams[1];
        NSDictionary *awayTeam = firstIsHome ? teams[1] : teams[0];

        NSMutableDictionary *homeStats = [NSMutableDictionary dictionary];
        for (NSDictionary *stat in homeTeam[@"statistics"] ?: @[]) {
            NSString *key = stat[@"name"];
            if (key) {
                homeStats[key] = [stat[@"displayValue"] description] ?: @"";
            }
        }
        NSMutableDictionary *awayStats = [NSMutableDictionary dictionary];
        for (NSDictionary *stat in awayTeam[@"statistics"] ?: @[]) {
            NSString *key = stat[@"name"];
            if (key) {
                awayStats[key] = [stat[@"displayValue"] description] ?: @"";
            }
        }

        NSDictionary *labels = @{
            @"possession": @"Possession",
            @"totalShots": @"Shots",
            @"shotsSummary": @"Shots",
            @"shotsOnTarget": @"On target",
            @"foulsCommitted": @"Fouls",
            @"corners": @"Corners",
            @"offsides": @"Offsides",
            @"yellowCards": @"Yellow cards",
            @"redCards": @"Red cards",
            @"saves": @"Saves",
            @"totalPasses": @"Passes",
            @"passingAccuracy": @"Pass accuracy"
        };
        NSArray *order = @[@"possession", @"shotsSummary", @"totalShots", @"shotsOnTarget", @"foulsCommitted",
                           @"corners", @"offsides", @"yellowCards", @"redCards", @"saves",
                           @"totalPasses", @"passingAccuracy"];
        NSMutableSet *seen = [NSMutableSet set];
        for (NSString *key in order) {
            if ([seen containsObject:key]) {
                continue;
            }
            NSString *homeValue = homeStats[key];
            NSString *awayValue = awayStats[key];
            if (homeValue.length == 0 && awayValue.length == 0) {
                continue;
            }
            [seen addObject:key];
            [stats addObject:@{@"name": labels[key] ?: key, @"home": homeValue ?: @"-", @"away": awayValue ?: @"-"}];
        }
    }
    self.stats = stats;

    NSMutableArray *info = [NSMutableArray array];
    if (self.match.league.length) {
        [info addObject:@{@"label": @"Competition", @"value": self.match.league}];
    }
    NSDictionary *gameInfo = json[@"gameInfo"];
    NSString *venue = gameInfo[@"venue"][@"fullName"];
    if ([venue isKindOfClass:[NSString class]] && venue.length) {
        [info addObject:@{@"label": @"Venue", @"value": venue}];
    }
    id attendance = gameInfo[@"attendance"];
    if (attendance) {
        [info addObject:@{@"label": @"Attendance", @"value": [attendance description]}];
    }
    if (self.match.dateText.length) {
        [info addObject:@{@"label": @"Kickoff", @"value": self.match.dateText}];
    }
    self.infoRows = info;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 3;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return self.events.count;
    if (section == 1) return self.stats.count;
    return self.infoRows.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return self.events.count ? @"EVENTS" : nil;
    if (section == 1) return self.stats.count ? @"STATS" : nil;
    return self.infoRows.count ? @"INFO" : nil;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    if ([self tableView:tableView numberOfRowsInSection:section] == 0) {
        return nil;
    }
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 26)];
    view.backgroundColor = [FTTheme header];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, tableView.bounds.size.width - 28, 26)];
    label.font = [FTTheme boldFont:11];
    label.textColor = [FTTheme muted];
    label.backgroundColor = [UIColor clearColor];
    label.text = [self tableView:tableView titleForHeaderInSection:section];
    [view addSubview:label];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return [self tableView:tableView numberOfRowsInSection:section] ? 26 : 0.01;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        NSDictionary *event = self.events[indexPath.row];
        CGSize size = [event[@"text"] sizeWithFont:[FTTheme font:13]
                                constrainedToSize:CGSizeMake(tableView.bounds.size.width - 28, CGFLOAT_MAX)
                                    lineBreakMode:NSLineBreakByWordWrapping];
        return MAX(48, size.height + 26);
    }
    if (indexPath.section == 1) return 30;
    return 34;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"event"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"event"];
            cell.backgroundColor = [FTTheme cell];
            cell.contentView.backgroundColor = [FTTheme cell];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            cell.textLabel.numberOfLines = 2;
            cell.textLabel.font = [FTTheme font:13];
            cell.textLabel.textColor = [FTTheme text];
            cell.detailTextLabel.font = [FTTheme font:10];
            cell.detailTextLabel.textColor = [FTTheme muted];
        }
        NSDictionary *event = self.events[indexPath.row];
        cell.textLabel.text = event[@"text"];
        NSString *detail = [NSString stringWithFormat:@"%@ %@", event[@"clock"], event[@"type"]];
        cell.detailTextLabel.text = [detail stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        return cell;
    }

    if (indexPath.section == 1) {
        FTStatCell *cell = [tableView dequeueReusableCellWithIdentifier:@"stat"];
        if (!cell) {
            cell = [[FTStatCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"stat"];
        }
        NSDictionary *row = self.stats[indexPath.row];
        [cell configureName:row[@"name"] home:row[@"home"] away:row[@"away"]];
        return cell;
    }

    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"info"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"info"];
        cell.backgroundColor = [FTTheme cell];
        cell.contentView.backgroundColor = [FTTheme cell];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.textLabel.font = [FTTheme font:12];
        cell.textLabel.textColor = [FTTheme muted];
        cell.detailTextLabel.font = [FTTheme font:12];
        cell.detailTextLabel.textColor = [FTTheme text];
    }
    NSDictionary *row = self.infoRows[indexPath.row];
    cell.textLabel.text = row[@"label"];
    cell.detailTextLabel.text = row[@"value"];
    return cell;
}

@end
