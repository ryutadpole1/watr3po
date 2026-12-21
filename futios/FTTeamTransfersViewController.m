#import "FTTeamTransfersViewController.h"
#import "FTTheme.h"
#import "FTMatch.h"
#import "FTWiki.h"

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
    NSInteger year = [self seasonStart];
    self.seasonTitle = [NSString stringWithFormat:@"%ld/%02ld", (long)year, (long)((year + 1) % 100)];
    NSString *name = self.team[@"displayName"] ?: self.team[@"name"] ?: @"";
    NSString *query = [NSString stringWithFormat:@"%ld–%ld %@ season", (long)year, (long)(year + 1), name];

    [FTWiki searchPage:query completion:^(NSString *pageTitle, NSError *error) {
        if (pageTitle.length == 0) {
            NSString *fallback = [NSString stringWithFormat:@"%ld-%ld %@ season", (long)year, (long)(year + 1), name];
            [FTWiki searchPage:fallback completion:^(NSString *fallbackTitle, NSError *fallbackError) {
                if (fallbackTitle.length == 0) {
                    self.loading = NO;
                    [self.refreshControl endRefreshing];
                    [self showMessage:@"No transfer data available."];
                    [self.tableView reloadData];
                    return;
                }
                [self loadPage:fallbackTitle];
            }];
            return;
        }
        [self loadPage:pageTitle];
    }];
}

- (void)loadPage:(NSString *)pageTitle {
    [FTWiki sectionsForPage:pageTitle completion:^(NSArray *sections, NSError *error) {
        NSMutableArray *specific = [NSMutableArray array];
        NSMutableArray *generic = [NSMutableArray array];
        for (NSDictionary *section in sections) {
            if (![section isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            NSString *line = section[@"line"];
            if (![line isKindOfClass:[NSString class]]) {
                continue;
            }
            NSString *lower = [line lowercaseString];
            if ([lower rangeOfString:@"transfer"].location == NSNotFound) {
                continue;
            }
            NSDictionary *entry = @{@"index": section[@"index"] ?: @0};
            if ([lower rangeOfString:@"transfers in"].location != NSNotFound) {
                [specific addObject:@{@"index": entry[@"index"], @"direction": @"IN"}];
            } else if ([lower rangeOfString:@"transfers out"].location != NSNotFound) {
                [specific addObject:@{@"index": entry[@"index"], @"direction": @"OUT"}];
            } else {
                NSString *direction = [lower rangeOfString:@"out"].location != NSNotFound ? @"OUT" : @"IN";
                [generic addObject:@{@"index": entry[@"index"], @"direction": direction}];
            }
        }
        NSArray *wanted = specific.count > 0 ? specific : generic;

        if (wanted.count == 0) {
            self.loading = NO;
            [self.refreshControl endRefreshing];
            [self showMessage:@"No transfer data available for this season."];
            [self.tableView reloadData];
            return;
        }

        dispatch_group_t group = dispatch_group_create();
        NSMutableArray *found = [NSMutableArray array];
        for (NSDictionary *section in wanted) {
            dispatch_group_enter(group);
            NSInteger index = [section[@"index"] integerValue];
            NSString *direction = section[@"direction"];
            [FTWiki wikitextForPage:pageTitle section:index completion:^(NSString *wikitext, NSError *sectionError) {
                if (wikitext.length > 0) {
                    NSArray *rows = [FTWiki tableRowsFromWikitext:wikitext];
                    for (NSArray *cells in rows) {
                        if (cells.count < 5) {
                            continue;
                        }
                        NSString *player = cells[3];
                        if (player.length == 0 || [[player lowercaseString] rangeOfString:@"player"].location != NSNotFound) {
                            continue;
                        }
                        NSString *club = cells[4];
                        NSString *fee = cells.count > 5 ? cells[5] : @"";
                        NSString *date = cells[0];
                        [found addObject:@{
                            @"direction": direction,
                            @"player": player,
                            @"club": club,
                            @"fee": fee,
                            @"date": date
                        }];
                    }
                }
                dispatch_group_leave(group);
            }];
        }
        dispatch_group_notify(group, dispatch_get_main_queue(), ^{
            self.loading = NO;
            [self.refreshControl endRefreshing];
            NSMutableArray *incoming = [NSMutableArray array];
            NSMutableArray *outgoing = [NSMutableArray array];
            for (NSDictionary *transfer in found) {
                if ([transfer[@"direction"] isEqualToString:@"OUT"]) {
                    [outgoing addObject:transfer];
                } else {
                    [incoming addObject:transfer];
                }
            }
            NSMutableArray *items = [NSMutableArray array];
            if (incoming.count) {
                [items addObject:@{@"title": @"IN", @"rows": incoming}];
            }
            if (outgoing.count) {
                [items addObject:@{@"title": @"OUT", @"rows": outgoing}];
            }
            self.transfers = items;
            if (items.count == 0) {
                [self showMessage:@"No transfer data available for this season."];
            } else {
                self.tableView.backgroundView = nil;
            }
            [self.tableView reloadData];
        });
    }];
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
