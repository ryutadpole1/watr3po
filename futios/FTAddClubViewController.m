#import "FTAddClubViewController.h"
#import "FTClient.h"
#import "FTFollowStore.h"
#import "FTTheme.h"

@interface FTAddClubViewController ()
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) NSArray *results;
@property (nonatomic, assign) BOOL hasSearched;
@end

@implementation FTAddClubViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Follow a club";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 50;

    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Cancel"
                                                                            style:UIBarButtonItemStyleBordered
                                                                           target:self
                                                                           action:@selector(cancel)];

    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 44)];
    self.searchBar.placeholder = @"Search clubs (e.g. Arsenal)";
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

        NSMutableArray *teams = [NSMutableArray array];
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
            [teams addObject:@{@"id": teamId, @"name": name, @"slug": slug}];
        }

        [teams sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
            return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]];
        }];
        self.results = teams;
        self.hasSearched = YES;
        [self.tableView reloadData];

        if (teams.count == 0) {
            UILabel *label = [[UILabel alloc] initWithFrame:self.tableView.bounds];
            label.backgroundColor = [FTTheme background];
            label.textColor = [FTTheme muted];
            label.font = [FTTheme font:14];
            label.textAlignment = NSTextAlignmentCenter;
            label.text = @"No clubs found.";
            self.tableView.backgroundView = label;
        } else {
            self.tableView.backgroundView = nil;
        }
    }];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.results.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return self.hasSearched ? @"RESULTS" : @"SEARCH";
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 26)];
    view.backgroundColor = [FTTheme header];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, tableView.bounds.size.width - 28, 26)];
    label.font = [FTTheme boldFont:11];
    label.textColor = [FTTheme muted];
    label.backgroundColor = [UIColor clearColor];
    label.text = self.hasSearched ? @"RESULTS" : @"SEARCH";
    [view addSubview:label];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 26;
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
    NSDictionary *club = self.results[indexPath.row];
    cell.textLabel.text = club[@"name"];
    cell.detailTextLabel.text = club[@"slug"];
    cell.accessoryType = [FTFollowStore isFollowing:club[@"id"]]
        ? UITableViewCellAccessoryCheckmark
        : UITableViewCellAccessoryNone;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *club = self.results[indexPath.row];
    if ([FTFollowStore isFollowing:club[@"id"]]) {
        [FTFollowStore unfollow:club[@"id"]];
    } else {
        [FTFollowStore follow:club];
    }
    [tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
}

@end
