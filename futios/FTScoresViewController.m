#import "FTScoresViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTCells.h"
#import "FTMatchViewController.h"

@interface FTScoresViewController ()
@property (nonatomic, strong) NSArray *sections;
@property (nonatomic, assign) NSInteger dateOffset;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, strong) NSTimer *refreshTimer;
@property (nonatomic, assign) BOOL errorVisible;
@end

@implementation FTScoresViewController

- (id)init {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _dateOffset = 0;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Scores";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 62;

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [UIColor whiteColor];
    [self.refreshControl addTarget:self action:@selector(load) forControlEvents:UIControlEventValueChanged];

    CGFloat width = self.view.bounds.size.width;
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 44)];
    header.backgroundColor = [FTTheme background];
    UISegmentedControl *segments = [[UISegmentedControl alloc] initWithItems:@[@"Yesterday", @"Today", @"Tomorrow"]];
    segments.frame = CGRectMake(10, 6, width - 20, 32);
    segments.selectedSegmentIndex = 1;
    segments.segmentedControlStyle = UISegmentedControlStyleBar;
    segments.tintColor = [FTTheme bar];
    [segments setTitleTextAttributes:@{UITextAttributeTextColor: [UIColor whiteColor]} forState:UIControlStateNormal];
    [segments setTitleTextAttributes:@{UITextAttributeTextColor: [UIColor whiteColor]} forState:UIControlStateSelected];
    [segments addTarget:self action:@selector(dateChanged:) forControlEvents:UIControlEventValueChanged];
    [header addSubview:segments];
    self.tableView.tableHeaderView = header;

    [self load];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (!self.refreshTimer) {
        self.refreshTimer = [NSTimer scheduledTimerWithTimeInterval:30.0
                                                             target:self
                                                           selector:@selector(silentRefresh)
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

- (void)dateChanged:(UISegmentedControl *)segments {
    self.dateOffset = segments.selectedSegmentIndex - 1;
    [self load];
}

- (void)silentRefresh {
    [self load];
}

- (NSString *)dateStringForOffset:(NSInteger)offset {
    NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSGregorianCalendar];
    calendar.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
    NSDateComponents *delta = [[NSDateComponents alloc] init];
    delta.day = offset;
    NSDate *date = [calendar dateByAddingComponents:delta toDate:[NSDate date] options:0];

    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.timeZone = calendar.timeZone;
    formatter.dateFormat = @"yyyyMMdd";
    return [formatter stringFromDate:date];
}

- (void)load {
    if (self.loading) {
        [self.refreshControl endRefreshing];
        return;
    }
    self.loading = YES;

    NSString *date = [self dateStringForOffset:self.dateOffset];
    [[FTClient sharedClient] fetchScoreboardForDate:date completion:^(id json, NSError *error) {
        self.loading = NO;
        [self.refreshControl endRefreshing];
        if (error) {
            [self showError:error];
            return;
        }
        [self buildSectionsFromJSON:json];
        [self.tableView reloadData];
    }];
}

- (void)buildSectionsFromJSON:(NSDictionary *)json {
    NSArray *events = json[@"events"];
    if (![events isKindOfClass:[NSArray class]]) {
        events = @[];
    }

    NSMutableDictionary *byLeague = [NSMutableDictionary dictionary];
    for (NSDictionary *event in events) {
        if (![event isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        FTMatch *match = [FTMatch matchFromEvent:event];
        NSMutableArray *matches = byLeague[match.league];
        if (!matches) {
            matches = [NSMutableArray array];
            byLeague[match.league] = matches;
        }
        [matches addObject:match];
    }

    NSMutableArray *sections = [NSMutableArray array];
    NSArray *leagueNames = [[byLeague allKeys] sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
    for (NSString *league in leagueNames) {
        NSArray *matches = [byLeague[league] sortedArrayUsingComparator:^NSComparisonResult(FTMatch *a, FTMatch *b) {
            if (!a.kickoff) return NSOrderedDescending;
            if (!b.kickoff) return NSOrderedAscending;
            return [a.kickoff compare:b.kickoff];
        }];
        [sections addObject:@{@"league": league, @"matches": matches}];
    }
    self.sections = sections;

    if (sections.count == 0) {
        UILabel *label = [[UILabel alloc] initWithFrame:self.tableView.bounds];
        label.backgroundColor = [FTTheme background];
        label.textColor = [FTTheme muted];
        label.font = [FTTheme font:15];
        label.textAlignment = NSTextAlignmentCenter;
        label.text = @"No matches for this date.";
        self.tableView.backgroundView = label;
    } else {
        self.tableView.backgroundView = nil;
    }
}

- (void)showError:(NSError *)error {
    if (self.errorVisible || self.sections.count > 0) {
        return;
    }
    self.errorVisible = YES;
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"FutiOS"
                                                    message:error.localizedDescription
                                                   delegate:self
                                          cancelButtonTitle:@"OK"
                                          otherButtonTitles:@"Retry", nil];
    alert.tag = 99;
    [alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (alertView.tag == 99) {
        self.errorVisible = NO;
        if (buttonIndex == 1) {
            [self load];
        }
    }
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return self.sections.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self.sections[section][@"matches"] count];
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return [self.sections[section][@"league"] uppercaseString];
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 26)];
    view.backgroundColor = [FTTheme header];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, tableView.bounds.size.width - 28, 26)];
    label.font = [FTTheme boldFont:11];
    label.textColor = [FTTheme muted];
    label.backgroundColor = [UIColor clearColor];
    label.text = [self.sections[section][@"league"] uppercaseString];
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
    FTMatch *match = self.sections[indexPath.section][@"matches"][indexPath.row];
    [cell configureWithMatch:match];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    FTMatch *match = self.sections[indexPath.section][@"matches"][indexPath.row];
    FTMatchViewController *controller = [[FTMatchViewController alloc] initWithMatch:match];
    [self.navigationController pushViewController:controller animated:YES];
}

@end
