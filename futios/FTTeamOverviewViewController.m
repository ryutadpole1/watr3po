#import "FTTeamOverviewViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTMatch.h"

@interface FTTeamOverviewViewController ()
@property (nonatomic, strong) NSDictionary *team;
@property (nonatomic, strong) NSDictionary *coreTeam;
@property (nonatomic, strong) NSArray *rows;
@property (nonatomic, assign) BOOL loading;
@end

@implementation FTTeamOverviewViewController

- (id)initWithTeam:(NSDictionary *)team {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _team = team;
        _rows = @[];
    }
    return self;
}

- (NSString *)dataSlug {
    NSString *slug = self.team[@"leagueAbbrev"];
    if (![slug isKindOfClass:[NSString class]] || slug.length == 0) {
        slug = self.team[@"slug"];
    }
    if (![slug isKindOfClass:[NSString class]] || slug.length == 0 || [slug isEqualToString:@"all"]) {
        return [self.team[@"isNation"] boolValue] ? @"fifa.world" : @"all";
    }
    return slug;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Overview";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 52;

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [UIColor whiteColor];
    [self.refreshControl addTarget:self action:@selector(load) forControlEvents:UIControlEventValueChanged];

    [self load];
}

- (void)load {
    if (self.loading) {
        [self.refreshControl endRefreshing];
        return;
    }
    self.loading = YES;
    NSString *teamId = self.team[@"id"];
    if (![teamId isKindOfClass:[NSString class]]) {
        teamId = [teamId description];
    }
    NSString *slug = [self dataSlug];

    dispatch_group_t group = dispatch_group_create();
    dispatch_group_enter(group);
    [[FTClient sharedClient] fetchTeamForTeam:teamId league:slug completion:^(id json, NSError *error) {
        if ([json isKindOfClass:[NSDictionary class]] && [json[@"team"] isKindOfClass:[NSDictionary class]]) {
            NSMutableDictionary *team = [json[@"team"] mutableCopy];
            if (self.team[@"isNation"]) {
                team[@"isNation"] = self.team[@"isNation"];
            }
            if (self.team[@"slug"]) {
                team[@"slug"] = self.team[@"slug"];
            }
            self.team = team;
        }
        dispatch_group_leave(group);
    }];
    dispatch_group_enter(group);
    [[FTClient sharedClient] fetchCoreTeamForTeam:teamId league:slug completion:^(id json, NSError *error) {
        if ([json isKindOfClass:[NSDictionary class]]) {
            self.coreTeam = json;
        }
        dispatch_group_leave(group);
    }];

    dispatch_group_notify(group, dispatch_get_main_queue(), ^{
        self.loading = NO;
        [self.refreshControl endRefreshing];
        [self buildRows];
        [self.tableView reloadData];
    });
}

- (NSString *)recordSummary {
    NSString *record = self.team[@"recordSummary"];
    if (![record isKindOfClass:[NSString class]] || record.length == 0) {
        NSDictionary *recordObject = [self.team[@"record"] isKindOfClass:[NSDictionary class]] ? self.team[@"record"] : @{};
        NSArray *items = [recordObject[@"items"] isKindOfClass:[NSArray class]] ? recordObject[@"items"] : @[];
        if (items.count > 0 && [items[0] isKindOfClass:[NSDictionary class]]) {
            NSArray *stats = [items[0][@"stats"] isKindOfClass:[NSArray class]] ? items[0][@"stats"] : @[];
            NSMutableDictionary *values = [NSMutableDictionary dictionary];
            for (NSDictionary *stat in stats) {
                if ([stat isKindOfClass:[NSDictionary class]] && stat[@"name"]) {
                    values[stat[@"name"]] = stat[@"value"] ?: @"";
                }
            }
            return [NSString stringWithFormat:@"%@-%@-%@", values[@"wins"] ?: @"0", values[@"ties"] ?: @"0", values[@"losses"] ?: @"0"];
        }
    }
    return [record isKindOfClass:[NSString class]] ? record : @"";
}

- (NSString *)nextMatchText {
    id eventsObject = self.team[@"nextEvent"];
    NSArray *events = [eventsObject isKindOfClass:[NSArray class]] ? eventsObject : @[];
    if (events.count == 0) {
        return @"";
    }
    FTMatch *match = [FTMatch matchFromEvent:events[0]];
    if (!match || match.home.length == 0) {
        return @"";
    }
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateFormat = @"EEE d MMM HH:mm";
    NSString *date = match.kickoff ? [formatter stringFromDate:match.kickoff] : @"";
    return date.length ? [NSString stringWithFormat:@"%@ vs %@ · %@", match.home, match.away, date] : [NSString stringWithFormat:@"%@ vs %@", match.home, match.away];
}

- (void)buildRows {
    NSMutableArray *rows = [NSMutableArray array];
    NSString *name = self.team[@"displayName"] ?: self.team[@"name"] ?: @"";
    NSString *standing = self.team[@"standingSummary"] ?: @"";
    NSString *record = [self recordSummary];
    NSString *league = @"";
    id leagueObject = self.team[@"defaultLeague"];
    if ([leagueObject isKindOfClass:[NSDictionary class]]) {
        league = leagueObject[@"name"] ?: leagueObject[@"abbreviation"] ?: @"";
    }
    NSString *venue = @"";
    id venueObject = self.coreTeam[@"venue"];
    if ([venueObject isKindOfClass:[NSDictionary class]]) {
        venue = venueObject[@"fullName"] ?: @"";
    }
    NSString *form = self.coreTeam[@"form"];
    if (![form isKindOfClass:[NSString class]]) {
        form = @"";
    }
    NSString *next = [self nextMatchText];

    if (name.length) [rows addObject:@{@"title": @"Team", @"value": name}];
    if (league.length) [rows addObject:@{@"title": @"League", @"value": league}];
    if (standing.length) [rows addObject:@{@"title": @"Standing", @"value": standing}];
    if (record.length) [rows addObject:@{@"title": @"Record", @"value": record}];
    if (form.length) [rows addObject:@{@"title": @"Form", @"value": form}];
    if (next.length) [rows addObject:@{@"title": @"Next match", @"value": next}];
    if (venue.length) [rows addObject:@{@"title": @"Venue", @"value": venue}];
    BOOL nation = [self.team[@"isNational"] boolValue] || [self.coreTeam[@"isNational"] boolValue] || [FTMatch isNationSlug:self.team[@"slug"]];
    [rows addObject:@{@"title": @"Type", @"value": nation ? @"National team" : @"Club"}];
    self.rows = rows;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self buildRows];
    [self.tableView reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.rows.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return @"TEAM PROFILE";
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 26)];
    view.backgroundColor = [FTTheme header];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, tableView.bounds.size.width - 28, 26)];
    label.font = [FTTheme boldFont:11];
    label.textColor = [FTTheme muted];
    label.backgroundColor = [UIColor clearColor];
    label.text = @"TEAM PROFILE";
    [view addSubview:label];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 26;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"info"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"info"];
        cell.backgroundColor = [FTTheme cell];
        cell.contentView.backgroundColor = [FTTheme cell];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.textLabel.font = [FTTheme boldFont:12];
        cell.textLabel.textColor = [FTTheme muted];
        cell.detailTextLabel.font = [FTTheme font:14];
        cell.detailTextLabel.textColor = [FTTheme text];
        cell.detailTextLabel.numberOfLines = 2;
    }
    NSDictionary *row = self.rows[indexPath.row];
    cell.textLabel.text = row[@"title"];
    cell.detailTextLabel.text = row[@"value"];
    return cell;
}

@end
