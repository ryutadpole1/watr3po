#import "FTTVViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTMatchViewController.h"

@interface FTTVViewController ()
@property (nonatomic, strong) NSArray *items;
@property (nonatomic, strong) NSArray *matches;
@property (nonatomic, assign) NSInteger dateOffset;
@property (nonatomic, assign) BOOL loading;
@end

@implementation FTTVViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"TV";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 58;

    NSArray *titles = @[@"Yesterday", @"Today", @"Tomorrow"];
    UISegmentedControl *segments = [[UISegmentedControl alloc] initWithItems:titles];
    segments.frame = CGRectMake(10, 8, self.view.bounds.size.width - 20, 30);
    segments.segmentedControlStyle = UISegmentedControlStyleBar;
    segments.selectedSegmentIndex = 1;
    segments.tintColor = [FTTheme bar];
    [segments setTitleTextAttributes:@{UITextAttributeTextColor: [UIColor whiteColor]} forState:UIControlStateNormal];
    [segments setTitleTextAttributes:@{UITextAttributeTextColor: [UIColor whiteColor]} forState:UIControlStateSelected];
    [segments addTarget:self action:@selector(dateChanged:) forControlEvents:UIControlEventValueChanged];

    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 46)];
    header.backgroundColor = [FTTheme header];
    [header addSubview:segments];
    self.tableView.tableHeaderView = header;

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [UIColor whiteColor];
    [self.refreshControl addTarget:self action:@selector(load) forControlEvents:UIControlEventValueChanged];

    UIView *footer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 42)];
    footer.backgroundColor = [FTTheme background];
    UILabel *note = [[UILabel alloc] initWithFrame:CGRectMake(14, 8, self.view.bounds.size.width - 28, 28)];
    note.backgroundColor = [UIColor clearColor];
    note.font = [FTTheme font:9];
    note.textColor = [FTTheme muted];
    note.numberOfLines = 2;
    note.text = @"ESPN provides US TV listings only. Other countries need a separate TV guide.";
    [footer addSubview:note];
    self.tableView.tableFooterView = footer;

    [self load];
}

- (void)dateChanged:(UISegmentedControl *)segments {
    self.dateOffset = (NSInteger)segments.selectedSegmentIndex - 1;
    [self load];
}

- (NSString *)dateString {
    NSDate *date = [NSDate dateWithTimeIntervalSinceNow:self.dateOffset * 86400.0];
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateFormat = @"yyyyMMdd";
    return [formatter stringFromDate:date];
}

- (NSString *)sectionTitle {
    NSArray *names = @[@"YESTERDAY", @"TODAY", @"TOMORROW"];
    return [NSString stringWithFormat:@"TV · %@", names[self.dateOffset + 1]];
}

- (void)load {
    if (self.loading) {
        [self.refreshControl endRefreshing];
        return;
    }
    self.loading = YES;
    [[FTClient sharedClient] fetchScoreboardForDate:[self dateString] completion:^(id json, NSError *error) {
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
    NSMutableArray *items = [NSMutableArray array];
    NSMutableArray *matches = [NSMutableArray array];

    for (NSDictionary *event in events) {
        if (![event isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSDictionary *competition = [event[@"competitions"] isKindOfClass:[NSArray class]] &&
            [event[@"competitions"] count] > 0 &&
            [event[@"competitions"][0] isKindOfClass:[NSDictionary class]]
            ? event[@"competitions"][0] : nil;
        if (!competition) {
            continue;
        }

        NSMutableArray *channels = [NSMutableArray array];
        id broadcastsObject = competition[@"broadcasts"];
        if ([broadcastsObject isKindOfClass:[NSArray class]]) {
            for (NSDictionary *broadcast in broadcastsObject) {
                if (![broadcast isKindOfClass:[NSDictionary class]]) {
                    continue;
                }
                id namesObject = broadcast[@"names"];
                if ([namesObject isKindOfClass:[NSArray class]]) {
                    for (id name in namesObject) {
                        if ([name isKindOfClass:[NSString class]] && [name length] &&
                            ![channels containsObject:name]) {
                            [channels addObject:name];
                        }
                    }
                }
                id mediaObject = broadcast[@"media"];
                if ([mediaObject isKindOfClass:[NSDictionary class]]) {
                    id name = mediaObject[@"name"];
                    if ([name isKindOfClass:[NSString class]] && [name length] &&
                        ![channels containsObject:name]) {
                        [channels addObject:name];
                    }
                }
            }
        }
        if (channels.count == 0) {
            continue;
        }

        FTMatch *match = [FTMatch matchFromEvent:event];
        [matches addObject:match];
        [items addObject:@{
            @"match": match,
            @"channels": [channels componentsJoinedByString:@", "]
        }];
    }

    [matches sortUsingComparator:^NSComparisonResult(FTMatch *a, FTMatch *b) {
        return [a.kickoff compare:b.kickoff];
    }];
    [items sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [((FTMatch *)a[@"match"]).kickoff compare:((FTMatch *)b[@"match"]).kickoff];
    }];
    self.matches = matches;
    self.items = items;

    if (items.count == 0) {
        UILabel *label = [[UILabel alloc] initWithFrame:self.tableView.bounds];
        label.backgroundColor = [FTTheme background];
        label.textColor = [FTTheme muted];
        label.font = [FTTheme font:13];
        label.textAlignment = NSTextAlignmentCenter;
        label.numberOfLines = 3;
        label.text = @"No TV listings for this date.";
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
    return self.items.count;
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
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"tv"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"tv"];
        cell.backgroundColor = [FTTheme cell];
        cell.contentView.backgroundColor = [FTTheme cell];
        cell.textLabel.font = [FTTheme boldFont:13];
        cell.textLabel.textColor = [FTTheme text];
        cell.textLabel.adjustsFontSizeToFitWidth = YES;
        cell.textLabel.minimumScaleFactor = 0.8;
        cell.detailTextLabel.font = [FTTheme font:10];
        cell.detailTextLabel.textColor = [FTTheme muted];
        cell.detailTextLabel.numberOfLines = 2;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        UIView *selected = [[UIView alloc] init];
        selected.backgroundColor = [FTTheme header];
        cell.selectedBackgroundView = selected;
    }

    FTMatch *match = self.items[indexPath.row][@"match"];
    NSString *channels = self.items[indexPath.row][@"channels"];
    cell.textLabel.text = [NSString stringWithFormat:@"%@ vs %@", match.home ?: @"", match.away ?: @""];
    NSString *detail = [NSString stringWithFormat:@"%@ · %@\n%@", match.league ?: @"Soccer", match.dateText ?: @"", channels];
    cell.detailTextLabel.text = detail;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    FTMatch *match = self.items[indexPath.row][@"match"];
    FTMatchViewController *controller = [[FTMatchViewController alloc] initWithMatch:match];
    [self.navigationController pushViewController:controller animated:YES];
}

@end
