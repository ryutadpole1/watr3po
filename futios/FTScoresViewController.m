#import "FTScoresViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTCells.h"
#import "FTMatchViewController.h"
#import "FTFollowStore.h"

@interface FTScoresViewController ()
@property (nonatomic, strong) NSArray *sections;
@property (nonatomic, assign) NSInteger dateOffset;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, strong) NSTimer *refreshTimer;
@property (nonatomic, assign) BOOL errorVisible;
@property (nonatomic, strong) UISegmentedControl *segments;
@property (nonatomic, strong) UILabel *dateLabel;
@property (nonatomic, strong) UIButton *olderButton;
@property (nonatomic, strong) UIButton *newerButton;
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
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 78)];
    header.backgroundColor = [FTTheme background];

    self.segments = [[UISegmentedControl alloc] initWithItems:@[@"Yesterday", @"Today", @"Tomorrow"]];
    self.segments.frame = CGRectMake(10, 6, width - 20, 32);
    self.segments.selectedSegmentIndex = 1;
    self.segments.segmentedControlStyle = UISegmentedControlStyleBar;
    self.segments.tintColor = [FTTheme bar];
    [self.segments setTitleTextAttributes:@{UITextAttributeTextColor: [UIColor whiteColor]} forState:UIControlStateNormal];
    [self.segments setTitleTextAttributes:@{UITextAttributeTextColor: [UIColor whiteColor]} forState:UIControlStateSelected];
    [self.segments addTarget:self action:@selector(dateChanged:) forControlEvents:UIControlEventValueChanged];
    [header addSubview:self.segments];

    UIView *dateBar = [[UIView alloc] initWithFrame:CGRectMake(0, 42, width, 32)];
    dateBar.backgroundColor = [FTTheme header];

    self.olderButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.olderButton.frame = CGRectMake(4, 0, 44, 32);
    self.olderButton.titleLabel.font = [FTTheme boldFont:22];
    [self.olderButton setTitle:@"‹" forState:UIControlStateNormal];
    [self.olderButton setTitleColor:[FTTheme text] forState:UIControlStateNormal];
    [self.olderButton setTitleColor:[FTTheme muted] forState:UIControlStateDisabled];
    self.olderButton.accessibilityLabel = @"Older scores";
    [self.olderButton addTarget:self action:@selector(goOlder) forControlEvents:UIControlEventTouchUpInside];
    [dateBar addSubview:self.olderButton];

    self.newerButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.newerButton.frame = CGRectMake(width - 48, 0, 44, 32);
    self.newerButton.titleLabel.font = [FTTheme boldFont:22];
    [self.newerButton setTitle:@"›" forState:UIControlStateNormal];
    [self.newerButton setTitleColor:[FTTheme text] forState:UIControlStateNormal];
    [self.newerButton setTitleColor:[FTTheme muted] forState:UIControlStateDisabled];
    self.newerButton.accessibilityLabel = @"Newer scores";
    [self.newerButton addTarget:self action:@selector(goNewer) forControlEvents:UIControlEventTouchUpInside];
    [dateBar addSubview:self.newerButton];

    self.dateLabel = [[UILabel alloc] initWithFrame:CGRectMake(50, 0, width - 100, 32)];
    self.dateLabel.backgroundColor = [UIColor clearColor];
    self.dateLabel.textColor = [FTTheme muted];
    self.dateLabel.font = [FTTheme font:12];
    self.dateLabel.textAlignment = NSTextAlignmentCenter;
    [dateBar addSubview:self.dateLabel];
    [header addSubview:dateBar];
    self.tableView.tableHeaderView = header;

    UISwipeGestureRecognizer *swipeOlder = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(swipeOlder:)];
    swipeOlder.direction = UISwipeGestureRecognizerDirectionRight;
    [self.tableView addGestureRecognizer:swipeOlder];

    UISwipeGestureRecognizer *swipeNewer = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(swipeNewer:)];
    swipeNewer.direction = UISwipeGestureRecognizerDirectionLeft;
    [self.tableView addGestureRecognizer:swipeNewer];

    [self updateDateControls];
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
    if (segments.selectedSegmentIndex < 0) {
        return;
    }
    [self changeDateToOffset:segments.selectedSegmentIndex - 1];
}

- (void)goOlder {
    [self changeDateToOffset:self.dateOffset - 1];
}

- (void)goNewer {
    [self changeDateToOffset:self.dateOffset + 1];
}

- (void)swipeOlder:(UISwipeGestureRecognizer *)gesture {
    [self goOlder];
}

- (void)swipeNewer:(UISwipeGestureRecognizer *)gesture {
    [self goNewer];
}

- (void)changeDateToOffset:(NSInteger)offset {
    if (self.loading || offset == self.dateOffset || offset < -3650 || offset > 7) {
        return;
    }
    self.dateOffset = offset;
    self.sections = @[];
    self.tableView.backgroundView = nil;
    [self.tableView reloadData];
    [self updateDateControls];
    [self load];
}

- (void)updateDateControls {
    NSInteger segmentIndex = self.dateOffset + 1;
    self.segments.selectedSegmentIndex = (segmentIndex >= 0 && segmentIndex <= 2) ? segmentIndex : -1;
    self.dateLabel.text = [self dateLabelForOffset:self.dateOffset];
    self.olderButton.enabled = self.dateOffset > -3650;
    self.newerButton.enabled = self.dateOffset < 7;
}

- (NSDate *)dateForOffset:(NSInteger)offset {
    NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSGregorianCalendar];
    calendar.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
    NSDateComponents *delta = [[NSDateComponents alloc] init];
    delta.day = offset;
    return [calendar dateByAddingComponents:delta toDate:[NSDate date] options:0];
}

- (NSString *)dateLabelForOffset:(NSInteger)offset {
    NSDate *date = [self dateForOffset:offset];
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
    formatter.dateFormat = @"EEE, MMM d";
    NSString *day = [formatter stringFromDate:date];
    if (offset == -1) return [@"Yesterday · " stringByAppendingString:day];
    if (offset == 0) return [@"Today · " stringByAppendingString:day];
    if (offset == 1) return [@"Tomorrow · " stringByAppendingString:day];
    return day;
}

- (void)silentRefresh {
    [self load];
}

- (NSString *)dateStringForOffset:(NSInteger)offset {
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
    formatter.dateFormat = @"yyyyMMdd";
    return [formatter stringFromDate:[self dateForOffset:offset]];
}

- (void)load {
    if (self.loading) {
        [self.refreshControl endRefreshing];
        return;
    }
    self.loading = YES;
    [self updateDateControls];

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
        [self updateDateControls];
    }];
}

- (void)buildSectionsFromJSON:(NSDictionary *)json {
    NSArray *events = json[@"events"];
    if (![events isKindOfClass:[NSArray class]]) {
        events = @[];
    }

    NSMutableSet *followedIds = [NSMutableSet set];
    for (NSDictionary *club in [FTFollowStore clubs]) {
        id clubId = club[@"id"];
        if ([clubId isKindOfClass:[NSString class]] && [clubId length] > 0) {
            [followedIds addObject:clubId];
        }
    }

    NSMutableArray *followingMatches = [NSMutableArray array];
    NSMutableArray *nationMatches = [NSMutableArray array];
    NSMutableDictionary *byLeague = [NSMutableDictionary dictionary];
    for (NSDictionary *event in events) {
        if (![event isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        FTMatch *match = [FTMatch matchFromEvent:event];
        BOOL followed = (match.homeId.length && [followedIds containsObject:match.homeId]) ||
                        (match.awayId.length && [followedIds containsObject:match.awayId]);
        if (followed) {
            [followingMatches addObject:match];
        } else if (match.nationMatch) {
            [nationMatches addObject:match];
        } else {
            NSMutableArray *matches = byLeague[match.league];
            if (!matches) {
                matches = [NSMutableArray array];
                byLeague[match.league] = matches;
            }
            [matches addObject:match];
        }
    }

    NSComparator kickoffSort = ^NSComparisonResult(FTMatch *a, FTMatch *b) {
        if (!a.kickoff) return NSOrderedDescending;
        if (!b.kickoff) return NSOrderedAscending;
        return [a.kickoff compare:b.kickoff];
    };

    NSMutableArray *sections = [NSMutableArray array];
    if (followingMatches.count > 0) {
        [sections addObject:@{@"league": @"FOLLOWING",
                              @"matches": [followingMatches sortedArrayUsingComparator:kickoffSort]}];
    }
    if (nationMatches.count > 0) {
        [sections addObject:@{@"league": @"NATIONS",
                              @"matches": [nationMatches sortedArrayUsingComparator:kickoffSort]}];
    }

    NSArray *leagueNames = [[byLeague allKeys] sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
    for (NSString *league in leagueNames) {
        NSArray *matches = [byLeague[league] sortedArrayUsingComparator:kickoffSort];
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
