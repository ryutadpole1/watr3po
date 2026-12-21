#import "FTTeamTrophiesViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTMatch.h"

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
    [self showMessage:@"Loading trophies…"];
    [self.tableView reloadData];

    NSString *name = self.team[@"displayName"] ?: self.team[@"name"] ?: @"";
    if (name.length == 0) {
        self.loading = NO;
        [self.refreshControl endRefreshing];
        [self showMessage:@"No trophy data available."];
        return;
    }

    [[FTClient sharedClient] fetchSofaTeamForName:name completion:^(id json, NSError *error) {
        if (error || ![json isKindOfClass:[NSDictionary class]]) {
            self.loading = NO;
            [self.refreshControl endRefreshing];
            [self showMessage:[NSString stringWithFormat:@"SofaScore unavailable: %@", error.localizedDescription ?: @"team not found"]];
            [self.tableView reloadData];
            return;
        }
        id teamId = json[@"id"];
        if (!teamId) {
            self.loading = NO;
            [self.refreshControl endRefreshing];
            [self showMessage:@"No trophy data available."];
            [self.tableView reloadData];
            return;
        }
        NSString *identifier = [teamId isKindOfClass:[NSString class]] ? teamId : [teamId description];
        [[FTClient sharedClient] fetchSofaTeamTrophiesForId:identifier completion:^(id trophiesJSON, NSError *trophiesError) {
            self.loading = NO;
            [self.refreshControl endRefreshing];
            if (trophiesError) {
                [self showMessage:[NSString stringWithFormat:@"SofaScore trophies unavailable: %@", trophiesError.localizedDescription]];
                [self.tableView reloadData];
                return;
            }
            NSMutableArray *rows = [NSMutableArray array];
            [self collectTrophies:trophiesJSON group:nil into:rows];
            [self finishWithRows:rows];
        }];
    }];
}

- (NSNumber *)countFromObject:(NSDictionary *)object {
    for (NSString *key in @[@"count", @"titles", @"numberOfTitles", @"won", @"total", @"value", @"wins", @"trophies", @"trophies_won", @"trophiesWon"]) {
        id value = object[key];
        if ([value isKindOfClass:[NSNumber class]]) {
            return value;
        }
        if ([value isKindOfClass:[NSString class]] && [value integerValue] > 0) {
            return @([value integerValue]);
        }
    }
    id seasons = object[@"seasons"];
    if ([seasons isKindOfClass:[NSArray class]]) {
        return @([seasons count]);
    }
    return nil;
}

- (NSString *)nameFromObject:(NSDictionary *)object {
    for (NSString *key in @[@"name", @"title", @"competitionName", @"tournamentName"]) {
        id value = object[key];
        if ([value isKindOfClass:[NSString class]] && [value length] > 0) {
            return value;
        }
    }
    for (NSString *key in @[@"tournament", @"competition", @"uniqueTournament", @"league"]) {
        id nested = object[key];
        if ([nested isKindOfClass:[NSDictionary class]] && [nested[@"name"] isKindOfClass:[NSString class]]) {
            return nested[@"name"];
        }
    }
    return nil;
}

- (NSString *)detailFromObject:(NSDictionary *)object group:(NSString *)group {
    NSMutableArray *parts = [NSMutableArray array];
    if (group.length) {
        [parts addObject:group];
    }
    for (NSString *key in @[@"seasons", @"years", @"editions"]) {
        id seasons = object[key];
        if (![seasons isKindOfClass:[NSArray class]]) {
            continue;
        }
        NSMutableArray *names = [NSMutableArray array];
        for (id season in seasons) {
            if ([season isKindOfClass:[NSString class]]) {
                [names addObject:season];
            } else if ([season isKindOfClass:[NSDictionary class]]) {
                NSString *seasonName = season[@"name"] ?: season[@"year"] ?: season[@"season"];
                if (![seasonName isKindOfClass:[NSString class]]) {
                    id nestedSeason = season[@"season"];
                    seasonName = [nestedSeason isKindOfClass:[NSDictionary class]] ? nestedSeason[@"name"] : nil;
                }
                if ([seasonName isKindOfClass:[NSString class]] && seasonName.length) {
                    [names addObject:seasonName];
                }
            }
        }
        if (names.count) {
            [parts addObject:[names componentsJoinedByString:@", "]];
        }
        break;
    }
    return [parts componentsJoinedByString:@" · "];
}

- (void)collectTrophies:(id)object group:(NSString *)group into:(NSMutableArray *)rows {
    if ([object isKindOfClass:[NSArray class]]) {
        for (id item in object) {
            [self collectTrophies:item group:group into:rows];
        }
        return;
    }
    if (![object isKindOfClass:[NSDictionary class]]) {
        return;
    }
    NSDictionary *dictionary = object;

    id nested = dictionary[@"trophies"];
    if ([nested isKindOfClass:[NSArray class]] || [nested isKindOfClass:[NSDictionary class]]) {
        NSString *nestedGroup = [self nameFromObject:dictionary] ?: group;
        [self collectTrophies:nested group:nestedGroup into:rows];
        return;
    }

    for (NSString *key in @[@"achievements", @"items", @"data", @"competitions", @"honours", @"honors"]) {
        id items = dictionary[key];
        if ([items isKindOfClass:[NSArray class]]) {
            [self collectTrophies:items group:group into:rows];
            return;
        }
    }

    NSString *name = [self nameFromObject:dictionary];
    NSNumber *count = [self countFromObject:dictionary];
    if (name.length && count && [count integerValue] > 0) {
        [rows addObject:@{
            @"name": name,
            @"count": count,
            @"detail": [self detailFromObject:dictionary group:group]
        }];
        return;
    }

    for (NSString *key in @[@"team", @"response"]) {
        id nestedTeam = dictionary[key];
        if ([nestedTeam isKindOfClass:[NSDictionary class]]) {
            [self collectTrophies:nestedTeam group:group into:rows];
            return;
        }
    }
    if (name.length) {
        return;
    }

    for (NSString *key in dictionary) {
        id value = dictionary[key];
        if ([value isKindOfClass:[NSNumber class]] && [key length] > 0) {
            [rows addObject:@{@"name": key, @"count": value, @"detail": group ?: @""}];
        } else if ([value isKindOfClass:[NSArray class]] && [key isEqualToString:@"trophies"] == NO) {
            [self collectTrophies:value group:key into:rows];
        }
    }
}

- (void)finishWithRows:(NSArray *)rows {
    NSMutableDictionary *merged = [NSMutableDictionary dictionary];
    for (NSDictionary *row in rows) {
        NSString *name = row[@"name"];
        if (![name isKindOfClass:[NSString class]] || name.length == 0) {
            continue;
        }
        NSString *lower = [name lowercaseString];
        if ([lower isEqualToString:@"trophies"] || [lower isEqualToString:@"honours"] || [lower isEqualToString:@"honors"]) {
            continue;
        }
        NSDictionary *existing = merged[name];
        if (existing) {
            NSInteger count = [existing[@"count"] integerValue] + [row[@"count"] integerValue];
            merged[name] = @{@"name": name, @"count": @(count), @"detail": existing[@"detail"] ?: row[@"detail"] ?: @""};
        } else {
            merged[name] = row;
        }
    }
    NSArray *trophies = [[merged allValues] sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *left, NSDictionary *right) {
        NSInteger leftCount = [left[@"count"] integerValue];
        NSInteger rightCount = [right[@"count"] integerValue];
        if (leftCount != rightCount) {
            return leftCount > rightCount ? NSOrderedAscending : NSOrderedDescending;
        }
        return [left[@"name"] compare:right[@"name"]];
    }];
    self.trophies = trophies;
    if (trophies.count == 0) {
        [self showMessage:@"No trophy data available."];
    } else {
        self.tableView.backgroundView = nil;
    }
    [self.tableView reloadData];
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
