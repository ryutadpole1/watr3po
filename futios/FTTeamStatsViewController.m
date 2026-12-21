#import "FTTeamStatsViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTMatch.h"

@interface FTTeamStatsViewController ()
@property (nonatomic, strong) NSDictionary *team;
@property (nonatomic, strong) NSArray *sections;
@property (nonatomic, assign) NSInteger season;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL retried;
@end

@implementation FTTeamStatsViewController

- (id)initWithTeam:(NSDictionary *)team {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _team = team;
        _sections = @[];
        NSDateComponents *components = [[NSCalendar currentCalendar] components:NSYearCalendarUnit fromDate:[NSDate date]];
        _season = [components year];
    }
    return self;
}

- (NSString *)dataSlug {
    NSString *slug = self.team[@"leagueAbbrev"];
    if (![slug isKindOfClass:[NSString class]] || slug.length == 0) {
        slug = self.team[@"slug"];
    }
    if (![slug isKindOfClass:[NSString class]] || slug.length == 0 || [slug isEqualToString:@"all"]) {
        return ([self.team[@"isNation"] boolValue] || [FTMatch isNationSlug:slug]) ? @"fifa.world" : @"all";
    }
    return slug;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Stats";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 32;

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
    [[FTClient sharedClient] fetchTeamStatisticsForTeam:teamId league:[self dataSlug] season:self.season completion:^(id json, NSError *error) {
        self.loading = NO;
        [self.refreshControl endRefreshing];
        if (error) {
            [self showError:error];
            return;
        }
        [self parseStats:json];
        if (self.sections.count == 0 && !self.retried) {
            self.retried = YES;
            self.season -= 1;
            [self load];
            return;
        }
        [self.tableView reloadData];
    }];
}

- (void)parseStats:(NSDictionary *)json {
    NSDictionary *splits = [json[@"splits"] isKindOfClass:[NSDictionary class]] ? json[@"splits"] : @{};
    NSArray *categories = [splits[@"categories"] isKindOfClass:[NSArray class]] ? splits[@"categories"] : @[];
    NSMutableArray *sections = [NSMutableArray array];
    for (NSDictionary *category in categories) {
        if (![category isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSArray *stats = [category[@"stats"] isKindOfClass:[NSArray class]] ? category[@"stats"] : @[];
        NSMutableArray *rows = [NSMutableArray array];
        for (NSDictionary *stat in stats) {
            if (![stat isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            NSString *name = stat[@"displayName"];
            NSString *value = stat[@"displayValue"];
            if (![name isKindOfClass:[NSString class]] || name.length == 0) {
                continue;
            }
            if (![value isKindOfClass:[NSString class]] || value.length == 0) {
                id raw = stat[@"value"];
                value = [raw isKindOfClass:[NSNumber class]] ? [raw description] : @"";
            }
            [rows addObject:@{@"name": name, @"value": value.length ? value : @"-"}];
        }
        if (rows.count > 0) {
            NSString *title = category[@"displayName"] ?: category[@"name"] ?: @"Stats";
            [sections addObject:@{@"title": title, @"rows": rows}];
        }
    }
    self.sections = sections;
    if (sections.count == 0) {
        UILabel *label = [[UILabel alloc] initWithFrame:self.tableView.bounds];
        label.backgroundColor = [FTTheme background];
        label.textColor = [FTTheme muted];
        label.font = [FTTheme font:14];
        label.textAlignment = NSTextAlignmentCenter;
        label.text = @"No team stats available.";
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
    return self.sections.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self.sections[section][@"rows"] count];
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return self.sections[section][@"title"];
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
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"stat"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"stat"];
        cell.backgroundColor = [FTTheme cell];
        cell.contentView.backgroundColor = [FTTheme cell];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.textLabel.font = [FTTheme font:13];
        cell.textLabel.textColor = [FTTheme muted];
        cell.detailTextLabel.font = [FTTheme boldFont:13];
        cell.detailTextLabel.textColor = [FTTheme text];
    }
    NSDictionary *row = self.sections[indexPath.section][@"rows"][indexPath.row];
    cell.textLabel.text = row[@"name"];
    cell.detailTextLabel.text = row[@"value"];
    return cell;
}

@end
