#import "FTStandingsViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTCells.h"

@interface FTStandingsViewController ()
@property (nonatomic, strong) NSDictionary *league;
@property (nonatomic, strong) NSArray *standings;
@property (nonatomic, assign) BOOL loading;
@end

@implementation FTStandingsViewController

- (id)initWithLeague:(NSDictionary *)league {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _league = league;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = self.league[@"name"];
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 34;

    CGFloat width = self.view.bounds.size.width;
    FTStandingsHeaderView *header = [[FTStandingsHeaderView alloc] initWithFrame:CGRectMake(0, 0, width, 24)];
    header.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    self.tableView.tableHeaderView = header;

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
    [[FTClient sharedClient] fetchStandingsForLeague:self.league[@"slug"] completion:^(id json, NSError *error) {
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
    NSDictionary *child = (children.count > 0 && [children[0] isKindOfClass:[NSDictionary class]]) ? children[0] : nil;
    id standingsObject = child[@"standings"];
    NSDictionary *standings = [standingsObject isKindOfClass:[NSDictionary class]] ? standingsObject : @{};
    id entriesObject = standings[@"entries"];
    NSArray *entries = [entriesObject isKindOfClass:[NSArray class]] ? entriesObject : @[];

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
        label.font = [FTTheme font:15];
        label.textAlignment = NSTextAlignmentCenter;
        label.text = @"No table available.";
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
    [cell configureWithStanding:self.standings[indexPath.row]];
    return cell;
}

@end
