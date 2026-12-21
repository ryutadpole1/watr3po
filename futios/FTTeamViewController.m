#import "FTTeamViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTCells.h"
#import "FTMatchViewController.h"

@interface FTTeamViewController ()
@property (nonatomic, strong) NSDictionary *club;
@property (nonatomic, strong) NSArray *matches;
@property (nonatomic, assign) BOOL loading;
@end

@implementation FTTeamViewController

- (id)initWithClub:(NSDictionary *)club {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _club = club;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = self.club[@"name"] ?: @"Club";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 62;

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
    [[FTClient sharedClient] fetchTeamScheduleForTeam:self.club[@"id"]
                                              league:self.club[@"slug"]
                                          completion:^(id json, NSError *error) {
        self.loading = NO;
        [self.refreshControl endRefreshing];
        if (error) {
            [self showError:error];
            return;
        }
        [self parseSchedule:json];
        [self.tableView reloadData];
    }];
}

- (void)parseSchedule:(NSDictionary *)json {
    id eventsObject = json[@"events"];
    NSArray *events = [eventsObject isKindOfClass:[NSArray class]] ? eventsObject : @[];
    NSDate *now = [NSDate date];
    NSMutableArray *upcoming = [NSMutableArray array];

    for (NSDictionary *event in events) {
        if (![event isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        FTMatch *match = [FTMatch matchFromEvent:event];
        if (!match.kickoff) {
            continue;
        }
        if ([match.kickoff timeIntervalSinceDate:now] < -3600) {
            continue;
        }
        [upcoming addObject:match];
    }

    [upcoming sortUsingComparator:^NSComparisonResult(FTMatch *a, FTMatch *b) {
        return [a.kickoff compare:b.kickoff];
    }];
    self.matches = [upcoming subarrayWithRange:NSMakeRange(0, MIN((NSUInteger)15, upcoming.count))];

    if (self.matches.count == 0) {
        UILabel *label = [[UILabel alloc] initWithFrame:self.tableView.bounds];
        label.backgroundColor = [FTTheme background];
        label.textColor = [FTTheme muted];
        label.font = [FTTheme font:14];
        label.textAlignment = NSTextAlignmentCenter;
        label.text = @"No upcoming matches.";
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
    return self.matches.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return @"UPCOMING";
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 26)];
    view.backgroundColor = [FTTheme header];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, tableView.bounds.size.width - 28, 26)];
    label.font = [FTTheme boldFont:11];
    label.textColor = [FTTheme muted];
    label.backgroundColor = [UIColor clearColor];
    label.text = @"UPCOMING";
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
