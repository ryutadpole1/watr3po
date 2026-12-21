#import "FTTeamTableViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTCells.h"
#import "FTStanding.h"
#import "FTMatch.h"

@interface FTTeamTableViewController ()
@property (nonatomic, strong) NSDictionary *team;
@property (nonatomic, strong) NSArray *standings;
@property (nonatomic, strong) UISegmentedControl *segments;
@property (nonatomic, copy) NSString *ownSlug;
@property (nonatomic, copy) NSString *selectedSlug;
@property (nonatomic, copy) NSString *teamId;
@property (nonatomic, assign) BOOL nation;
@property (nonatomic, assign) BOOL loading;
@end

@implementation FTTeamTableViewController

- (id)initWithTeam:(NSDictionary *)team {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _team = team;
        _standings = @[];
        _nation = [team[@"isNation"] boolValue] || [FTMatch isNationSlug:team[@"slug"]];
        NSString *slug = team[@"leagueAbbrev"];
        if (![slug isKindOfClass:[NSString class]] || slug.length == 0) {
            slug = team[@"slug"];
        }
        if (![slug isKindOfClass:[NSString class]] || slug.length == 0 || [slug isEqualToString:@"all"]) {
            slug = _nation ? @"fifa.world" : @"eng.1";
        }
        _ownSlug = [slug copy];
        _selectedSlug = [slug copy];
        id teamId = team[@"id"];
        _teamId = [teamId isKindOfClass:[NSString class]] ? teamId : [teamId description];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Table";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 34;

    CGFloat width = self.view.bounds.size.width;
    if (self.nation) {
        FTStandingsHeaderView *header = [[FTStandingsHeaderView alloc] initWithFrame:CGRectMake(0, 0, width, 24)];
        header.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        self.tableView.tableHeaderView = header;
    } else {
        UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 60)];
        header.backgroundColor = [FTTheme header];
        self.segments = [[UISegmentedControl alloc] initWithItems:@[@"League", @"UCL"]];
        self.segments.frame = CGRectMake(14, 4, width - 28, 28);
        self.segments.segmentedControlStyle = UISegmentedControlStyleBar;
        self.segments.selectedSegmentIndex = 0;
        self.segments.tintColor = [FTTheme bar];
        [self.segments addTarget:self action:@selector(segmentChanged) forControlEvents:UIControlEventValueChanged];
        [header addSubview:self.segments];

        FTStandingsHeaderView *columns = [[FTStandingsHeaderView alloc] initWithFrame:CGRectMake(0, 36, width, 24)];
        columns.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        [header addSubview:columns];
        self.tableView.tableHeaderView = header;
    }

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [UIColor whiteColor];
    [self.refreshControl addTarget:self action:@selector(load) forControlEvents:UIControlEventValueChanged];

    [self load];
}

- (void)segmentChanged {
    self.selectedSlug = self.segments.selectedSegmentIndex == 1 ? @"uefa.champions" : self.ownSlug;
    [self load];
}

- (void)load {
    if (self.loading) {
        [self.refreshControl endRefreshing];
        return;
    }
    self.loading = YES;
    [[FTClient sharedClient] fetchStandingsForLeague:self.selectedSlug completion:^(id json, NSError *error) {
        self.loading = NO;
        [self.refreshControl endRefreshing];
        if (error) {
            [self showError:error];
            return;
        }
        [self parseStandings:json];
        [self.tableView reloadData];
    }];
}

- (void)parseStandings:(NSDictionary *)json {
    id childrenObject = json[@"children"];
    NSArray *children = [childrenObject isKindOfClass:[NSArray class]] ? childrenObject : @[];
    NSMutableArray *entries = [NSMutableArray array];
    for (NSDictionary *child in children) {
        if (![child isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        id standingsObject = child[@"standings"];
        if (![standingsObject isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        id childEntries = standingsObject[@"entries"];
        if ([childEntries isKindOfClass:[NSArray class]]) {
            [entries addObjectsFromArray:childEntries];
        }
    }
    NSMutableArray *rows = [NSMutableArray array];
    NSInteger position = 0;
    for (NSDictionary *entry in entries) {
        if (![entry isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        position++;
        [rows addObject:[FTStanding standingFromEntry:entry fallbackRank:position]];
    }
    [rows sortUsingComparator:^NSComparisonResult(FTStanding *a, FTStanding *b) {
        if (a.rankValue < b.rankValue) return NSOrderedAscending;
        if (a.rankValue > b.rankValue) return NSOrderedDescending;
        return NSOrderedSame;
    }];
    self.standings = rows;

    if (rows.count == 0) {
        UILabel *label = [[UILabel alloc] initWithFrame:self.tableView.bounds];
        label.backgroundColor = [FTTheme background];
        label.textColor = [FTTheme muted];
        label.font = [FTTheme font:14];
        label.textAlignment = NSTextAlignmentCenter;
        label.text = self.nation ? @"No table for this national team." : @"No table available.";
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
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.standings.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    FTStandingCell *cell = [tableView dequeueReusableCellWithIdentifier:@"standing"];
    if (!cell) {
        cell = [[FTStandingCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"standing"];
    }
    FTStanding *standing = self.standings[indexPath.row];
    BOOL highlighted = self.teamId.length > 0 && [standing.teamId isEqualToString:self.teamId];
    [cell configureWithStanding:standing highlighted:highlighted];
    return cell;
}

@end
