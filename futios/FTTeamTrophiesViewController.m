#import "FTTeamTrophiesViewController.h"
#import "FTTheme.h"
#import "FTMatch.h"
#import "FTWiki.h"

@interface FTTeamTrophiesViewController ()
@property (nonatomic, strong) NSDictionary *team;
@property (nonatomic, strong) NSArray *trophies;
@property (nonatomic, assign) BOOL loading;
@end

@implementation FTTeamTrophiesViewController

- (id)initWithTeam:(NSDictionary *)team {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _team = team;
        _trophies = @[];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Trophies";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 64;

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [UIColor whiteColor];
    [self.refreshControl addTarget:self action:@selector(load) forControlEvents:UIControlEventValueChanged];

    [self load];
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
    self.loading = YES;
    NSString *name = self.team[@"displayName"] ?: self.team[@"name"] ?: @"";
    BOOL nation = [self.team[@"isNation"] boolValue] || [FTMatch isNationSlug:self.team[@"slug"]];
    NSString *query = nation ? [NSString stringWithFormat:@"%@ national football team", name]
                             : [NSString stringWithFormat:@"%@ football club", name];

    [FTWiki searchPage:query completion:^(NSString *pageTitle, NSError *error) {
        if (pageTitle.length == 0) {
            [FTWiki searchPage:name completion:^(NSString *fallbackTitle, NSError *fallbackError) {
                if (fallbackTitle.length == 0) {
                    self.loading = NO;
                    [self.refreshControl endRefreshing];
                    [self showMessage:@"No trophy data available."];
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
        NSDictionary *chosen = nil;
        for (NSDictionary *section in sections) {
            if (![section isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            NSString *line = section[@"line"];
            if (![line isKindOfClass:[NSString class]]) {
                continue;
            }
            NSString *lower = [line lowercaseString];
            if ([lower rangeOfString:@"honour"].location != NSNotFound ||
                [lower rangeOfString:@"honor"].location != NSNotFound ||
                [lower rangeOfString:@"troph"].location != NSNotFound ||
                [lower rangeOfString:@"achievement"].location != NSNotFound) {
                chosen = section;
                break;
            }
        }
        if (!chosen) {
            self.loading = NO;
            [self.refreshControl endRefreshing];
            [self showMessage:@"No trophy data available."];
            [self.tableView reloadData];
            return;
        }

        NSInteger index = [chosen[@"index"] integerValue];
        [FTWiki wikitextForPage:pageTitle section:index completion:^(NSString *wikitext, NSError *sectionError) {
            self.loading = NO;
            [self.refreshControl endRefreshing];
            NSArray *rows = [FTWiki tableRowsFromWikitext:wikitext];
            NSMutableArray *trophies = [NSMutableArray array];
            for (NSArray *cells in rows) {
                if (cells.count < 2) {
                    continue;
                }
                NSString *name = cells[0];
                NSString *countCell = cells[1];
                NSString *detail = cells.count > 2 ? cells[2] : countCell;
                if (name.length == 0 || countCell.length == 0) {
                    continue;
                }
                NSString *lower = [name lowercaseString];
                if ([lower rangeOfString:@"competition"].location != NSNotFound ||
                    [lower rangeOfString:@"titles"].location != NSNotFound) {
                    continue;
                }
                NSInteger count = 1;
                BOOL numericCount = countCell.length <= 3 &&
                    [countCell rangeOfString:@","].location == NSNotFound &&
                    [countCell rangeOfString:@"–"].location == NSNotFound &&
                    [countCell rangeOfString:@"-"].location == NSNotFound;
                if (numericCount) {
                    count = [countCell integerValue];
                } else if ([countCell rangeOfString:@","].location != NSNotFound) {
                    count = [[countCell componentsSeparatedByString:@","] count];
                }
                if (count <= 0) {
                    continue;
                }
                [trophies addObject:@{@"name": name, @"detail": detail, @"count": @(count)}];
            }

            if (trophies.count == 0) {
                NSString *currentName = nil;
                for (NSString *rawLine in [wikitext componentsSeparatedByString:@"\n"]) {
                    NSString *line = [rawLine stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
                    if ([line hasPrefix:@"*"] && ![line hasPrefix:@"**"]) {
                        currentName = [FTWiki plainText:[line substringFromIndex:1]];
                        NSInteger headingCount = [self countInText:currentName];
                        if (headingCount > 0) {
                            [trophies addObject:@{@"name": currentName, @"detail": @"", @"count": @(headingCount)}];
                            currentName = nil;
                        }
                    } else if ([line hasPrefix:@"**"] && currentName.length > 0) {
                        NSString *text = [FTWiki plainText:[line substringFromIndex:2]];
                        NSString *lower = [text lowercaseString];
                        if ([lower rangeOfString:@"champion"].location != NSNotFound ||
                            [lower rangeOfString:@"winner"].location != NSNotFound) {
                            NSInteger count = [self countInText:text];
                            if (count <= 0) {
                                count = 1;
                            }
                            NSString *detail = @"";
                            NSRange colon = [text rangeOfString:@":"];
                            if (colon.location != NSNotFound) {
                                detail = [[text substringFromIndex:colon.location + 1] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
                            }
                            [trophies addObject:@{@"name": currentName, @"detail": detail, @"count": @(count)}];
                            currentName = nil;
                        }
                    }
                }
            }

            self.trophies = trophies;
            if (trophies.count == 0) {
                [self showMessage:@"No trophy data available."];
            } else {
                self.tableView.backgroundView = nil;
            }
            [self.tableView reloadData];
        }];
    }];
}

- (NSInteger)countInText:(NSString *)text {
    NSError *error = nil;
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"\\((\\d+)\\)" options:0 error:&error];
    NSTextCheckingResult *match = [regex firstMatchInString:text options:0 range:NSMakeRange(0, text.length)];
    if (!match || match.numberOfRanges < 2) {
        return 0;
    }
    return [[text substringWithRange:[match rangeAtIndex:1]] integerValue];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.trophies.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return @"HONOURS";
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 26)];
    view.backgroundColor = [FTTheme header];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, tableView.bounds.size.width - 28, 26)];
    label.font = [FTTheme boldFont:11];
    label.textColor = [FTTheme muted];
    label.backgroundColor = [UIColor clearColor];
    label.text = @"HONOURS";
    [view addSubview:label];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 26;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"trophy"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"trophy"];
        cell.backgroundColor = [FTTheme cell];
        cell.contentView.backgroundColor = [FTTheme cell];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.textLabel.font = [FTTheme boldFont:14];
        cell.textLabel.textColor = [FTTheme text];
        cell.detailTextLabel.font = [FTTheme font:11];
        cell.detailTextLabel.textColor = [FTTheme muted];
        cell.detailTextLabel.numberOfLines = 2;
    }
    NSDictionary *trophy = self.trophies[indexPath.row];
    NSInteger count = [trophy[@"count"] integerValue];
    cell.textLabel.text = count > 1 ? [NSString stringWithFormat:@"%@  ×%ld", trophy[@"name"], (long)count] : trophy[@"name"];
    cell.detailTextLabel.text = trophy[@"detail"];
    return cell;
}

@end
