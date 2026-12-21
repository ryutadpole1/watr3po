#import "FTAddClubViewController.h"
#import "FTClient.h"
#import "FTFollowStore.h"
#import "FTMatch.h"
#import "FTTheme.h"

@interface FTAddClubViewController ()
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) NSArray *nations;
@property (nonatomic, strong) NSArray *clubs;
@property (nonatomic, assign) BOOL hasSearched;
@end

@implementation FTAddClubViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Follow a club or nation";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 50;

    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Cancel"
                                                                            style:UIBarButtonItemStyleBordered
                                                                           target:self
                                                                           action:@selector(cancel)];

    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 44)];
    self.searchBar.placeholder = @"Search clubs or nations (e.g. Arsenal, Brazil)";
    self.searchBar.delegate = self;
    self.searchBar.autocorrectionType = UITextAutocorrectionTypeNo;
    self.searchBar.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.tableView.tableHeaderView = self.searchBar;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self.searchBar becomeFirstResponder];
}

- (void)cancel {
    [self.searchBar resignFirstResponder];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (BOOL)isNationSearchItem:(NSDictionary *)item {
    NSString *slug = item[@"defaultLeagueSlug"] ?: item[@"league"];
    if ([FTMatch isNationSlug:slug]) {
        return YES;
    }
    id logosObject = item[@"logos"];
    if ([logosObject isKindOfClass:[NSArray class]]) {
        for (NSDictionary *logo in logosObject) {
            if (![logo isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            id hrefObject = logo[@"href"];
            if ([hrefObject isKindOfClass:[NSString class]] &&
                [hrefObject rangeOfString:@"/countries/"].location != NSNotFound) {
                return YES;
            }
        }
    }
    return NO;
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    NSString *query = [searchBar.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    if (query.length == 0) {
        return;
    }

    [[FTClient sharedClient] searchTeams:query completion:^(id json, NSError *error) {
        if (error) {
            UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"FutiOS"
                                                            message:error.localizedDescription
                                                           delegate:nil
                                                  cancelButtonTitle:@"OK"
                                                  otherButtonTitles:nil];
            [alert show];
            return;
        }

        NSMutableArray *nations = [NSMutableArray array];
        NSMutableArray *clubs = [NSMutableArray array];
        NSMutableSet *seen = [NSMutableSet set];
        for (NSDictionary *item in json[@"items"] ?: @[]) {
            if (![item isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            id typeValue = item[@"type"];
            id sportValue = item[@"sport"];
            if (![typeValue isKindOfClass:[NSString class]] || ![typeValue isEqualToString:@"team"] ||
                ![sportValue isKindOfClass:[NSString class]] || ![sportValue isEqualToString:@"soccer"]) {
                continue;
            }
            NSString *slug = item[@"defaultLeagueSlug"] ?: item[@"league"];
            NSString *teamId = [item[@"id"] description];
            NSString *name = item[@"displayName"];
            if (![slug isKindOfClass:[NSString class]] || slug.length == 0 ||
                ![name isKindOfClass:[NSString class]] || name.length == 0 ||
                teamId.length == 0 || [seen containsObject:teamId]) {
                continue;
            }
            [seen addObject:teamId];
            BOOL nation = [self isNationSearchItem:item];
            NSDictionary *entry = @{@"id": teamId, @"name": name, @"slug": slug, @"isNation": @(nation)};
            [(nation ? nations : clubs) addObject:entry];
        }

        NSComparator nameSort = ^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
            return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]];
        };
        [nations sortUsingComparator:nameSort];
        [clubs sortUsingComparator:nameSort];
        self.nations = nations;
        self.clubs = clubs;
        self.hasSearched = YES;
        [self.tableView reloadData];

        if (nations.count + clubs.count == 0) {
            UILabel *label = [[UILabel alloc] initWithFrame:self.tableView.bounds];
            label.backgroundColor = [FTTheme background];
            label.textColor = [FTTheme muted];
            label.font = [FTTheme font:14];
            label.textAlignment = NSTextAlignmentCenter;
            label.text = @"No clubs or nations found.";
            self.tableView.backgroundView = label;
        } else {
            self.tableView.backgroundView = nil;
        }
    }];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return self.hasSearched ? 2 : 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (!self.hasSearched) {
        return 0;
    }
    return section == 0 ? self.nations.count : self.clubs.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (!self.hasSearched) {
        return @"SEARCH";
    }
    if ([self tableView:tableView numberOfRowsInSection:section] == 0) {
        return nil;
    }
    return section == 0 ? @"NATIONS" : @"CLUBS";
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    NSString *title = [self tableView:tableView titleForHeaderInSection:section];
    if (!title) {
        return nil;
    }
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 26)];
    view.backgroundColor = [FTTheme header];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, tableView.bounds.size.width - 28, 26)];
    label.font = [FTTheme boldFont:11];
    label.textColor = [FTTheme muted];
    label.backgroundColor = [UIColor clearColor];
    label.text = title;
    [view addSubview:label];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return [self tableView:tableView titleForHeaderInSection:section] ? 26 : 0.01;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"result"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"result"];
        cell.backgroundColor = [FTTheme cell];
        cell.contentView.backgroundColor = [FTTheme cell];
        cell.textLabel.font = [FTTheme font:15];
        cell.textLabel.textColor = [FTTheme text];
        cell.detailTextLabel.font = [FTTheme font:11];
        cell.detailTextLabel.textColor = [FTTheme muted];
        UIView *selected = [[UIView alloc] init];
        selected.backgroundColor = [FTTheme header];
        cell.selectedBackgroundView = selected;
    }
    NSArray *items = indexPath.section == 0 ? self.nations : self.clubs;
    NSDictionary *club = items[indexPath.row];
    cell.textLabel.text = club[@"name"];
    cell.detailTextLabel.text = [club[@"isNation"] boolValue] ? @"National team" : club[@"slug"];
    cell.accessoryType = [FTFollowStore isFollowing:club[@"id"]]
        ? UITableViewCellAccessoryCheckmark
        : UITableViewCellAccessoryNone;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSArray *items = indexPath.section == 0 ? self.nations : self.clubs;
    NSDictionary *club = items[indexPath.row];
    if ([FTFollowStore isFollowing:club[@"id"]]) {
        [FTFollowStore unfollow:club[@"id"]];
    } else {
        [FTFollowStore follow:club];
    }
    [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
}

@end
