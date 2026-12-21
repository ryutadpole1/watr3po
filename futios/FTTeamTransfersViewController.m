#import "FTTeamTransfersViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTMatch.h"

@interface FTTeamTransfersViewController ()
@property (nonatomic, strong) NSDictionary *team;
@property (nonatomic, strong) NSArray *transfers;
@property (nonatomic, copy) NSString *seasonTitle;
@property (nonatomic, assign) BOOL loading;
@end

@implementation FTTeamTransfersViewController

- (id)initWithTeam:(NSDictionary *)team {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _team = team;
        _transfers = @[];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Transfers";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 62;

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [UIColor whiteColor];
    [self.refreshControl addTarget:self action:@selector(load) forControlEvents:UIControlEventValueChanged];

    [self load];
}

- (NSInteger)seasonStart {
    NSDateComponents *components = [[NSCalendar currentCalendar] components:NSYearCalendarUnit | NSMonthCalendarUnit fromDate:[NSDate date]];
    NSInteger year = [components year];
    return [components month] >= 7 ? year : year - 1;
}

- (void)showMessage:(NSString *)message {
    UILabel *label = [[UILabel alloc] initWithFrame:self.tableView.bounds];
    label.backgroundColor = [FTTheme background];
    label.textColor = [FTTheme muted];
    label.font = [FTTheme font:14];
    label.textAlignment = NSTextAlignmentCenter;
    label.numberOfLines = 0;
    label.text = message;
    self.tableView.backgroundView = label;
}

- (NSString *)teamId {
    id value = self.team[@"id"];
    return [value isKindOfClass:[NSString class]] ? value : [value description];
}

- (NSString *)leagueSlug {
    NSString *slug = self.team[@"leagueAbbrev"];
    if (![slug isKindOfClass:[NSString class]] || slug.length == 0) {
        slug = self.team[@"slug"];
    }
    return [slug isKindOfClass:[NSString class]] ? slug : @"eng.1";
}

- (void)load {
    if (self.loading) {
        [self.refreshControl endRefreshing];
        return;
    }
    if ([self.team[@"isNation"] boolValue] || [FTMatch isNationSlug:self.team[@"slug"]]) {
        [self.refreshControl endRefreshing];
        [self showMessage:@"Transfer lists are only available for clubs."];
        return;
    }
    self.loading = YES;
    [self showMessage:@"Loading transfers…"];
    [self.tableView reloadData];
    [self loadSeason:[self seasonStart] remaining:3];
}

- (void)loadSeason:(NSInteger)year remaining:(NSInteger)remaining {
    [[FTClient sharedClient] fetchTeamTransactionsForTeam:[self teamId] league:[self leagueSlug] season:year completion:^(id json, NSError *error) {
        if (error) {
            self.loading = NO;
            [self.refreshControl endRefreshing];
            [self showMessage:[NSString stringWithFormat:@"ESPN transfers unavailable: %@", error.localizedDescription]];
            [self.tableView reloadData];
            return;
        }
        NSDictionary *response = [json isKindOfClass:[NSDictionary class]] ? json : @{};
        NSDictionary *transactions = [response[@"transactions"] isKindOfClass:[NSDictionary class]] ? response[@"transactions"] : @{};
        NSArray *incoming = [transactions[@"in"] isKindOfClass:[NSArray class]] ? transactions[@"in"] : @[];
        NSArray *outgoing = [transactions[@"out"] isKindOfClass:[NSArray class]] ? transactions[@"out"] : @[];
        if (incoming.count == 0 && outgoing.count == 0 && remaining > 1) {
            [self loadSeason:year - 1 remaining:remaining - 1];
            return;
        }
        [self finishWithIncoming:incoming outgoing:outgoing year:year];
    }];
}

- (NSString *)dateText:(NSString *)value {
    if (![value isKindOfClass:[NSString class]] || value.length < 10) {
        return value ?: @"";
    }
    return [value substringToIndex:10];
}

- (NSArray *)rowsFromItems:(NSArray *)items direction:(NSString *)direction {
    NSMutableArray *rows = [NSMutableArray array];
    for (NSDictionary *item in items) {
        if (![item isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSDictionary *athlete = [item[@"athlete"] isKindOfClass:[NSDictionary class]] ? item[@"athlete"] : @{};
        NSString *player = athlete[@"displayName"] ?: athlete[@"fullName"] ?: @"";
        if (![player isKindOfClass:[NSString class]] || player.length == 0) {
            continue;
        }
        NSDictionary *from = [item[@"from"] isKindOfClass:[NSDictionary class]] ? item[@"from"] : @{};
        NSDictionary *to = [item[@"to"] isKindOfClass:[NSDictionary class]] ? item[@"to"] : @{};
        NSString *club = [direction isEqualToString:@"IN"] ? from[@"displayName"] : to[@"displayName"];
        NSString *fee = item[@"displayAmount"];
        if (![fee isKindOfClass:[NSString class]] || fee.length == 0) {
            fee = item[@"type"] ?: @"";
        }
        [rows addObject:@{
            @"direction": direction,
            @"player": player,
            @"club": [club isKindOfClass:[NSString class]] ? club : @"",
            @"fee": fee,
            @"date": [self dateText:item[@"date"]]
        }];
    }
    [rows sortUsingComparator:^NSComparisonResult(NSDictionary *left, NSDictionary *right) {
        return [right[@"date"] compare:left[@"date"]];
    }];
    return rows;
}

- (void)finishWithIncoming:(NSArray *)incoming outgoing:(NSArray *)outgoing year:(NSInteger)year {
    self.loading = NO;
    [self.refreshControl endRefreshing];
    self.seasonTitle = [NSString stringWithFormat:@"%ld/%02ld", (long)year, (long)((year + 1) % 100)];

    NSMutableArray *sections = [NSMutableArray array];
    NSArray *incomingRows = [self rowsFromItems:incoming direction:@"IN"];
    NSArray *outgoingRows = [self rowsFromItems:outgoing direction:@"OUT"];
    if (incomingRows.count) {
        [sections addObject:@{@"title": @"IN", @"rows": incomingRows}];
    }
    if (outgoingRows.count) {
        [sections addObject:@{@"title": @"OUT", @"rows": outgoingRows}];
    }
    self.transfers = sections;
    if (sections.count == 0) {
        [self showMessage:@"No transfer data available."];
    } else {
        self.tableView.backgroundView = nil;
    }
    [self.tableView reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return self.transfers.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self.transfers[section][@"rows"] count];
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    NSString *title = self.transfers[section][@"title"];
    return self.seasonTitle.length ? [NSString stringWithFormat:@"%@ · %@", title, self.seasonTitle] : title;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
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
    return 26;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"transfer"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"transfer"];
        cell.backgroundColor = [FTTheme cell];
        cell.contentView.backgroundColor = [FTTheme cell];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.textLabel.font = [FTTheme boldFont:14];
        cell.textLabel.textColor = [FTTheme text];
        cell.detailTextLabel.font = [FTTheme font:11];
        cell.detailTextLabel.textColor = [FTTheme muted];
        cell.detailTextLabel.numberOfLines = 2;
    }
    NSDictionary *transfer = self.transfers[indexPath.section][@"rows"][indexPath.row];
    cell.textLabel.text = transfer[@"player"];
    NSMutableArray *parts = [NSMutableArray array];
    if ([transfer[@"club"] length]) [parts addObject:transfer[@"club"]];
    if ([transfer[@"fee"] length]) [parts addObject:transfer[@"fee"]];
    if ([transfer[@"date"] length]) [parts addObject:transfer[@"date"]];
    cell.detailTextLabel.text = [parts componentsJoinedByString:@" · "];
    return cell;
}

@end
