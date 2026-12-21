#import "FTTeamSquadViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTMatch.h"
#import "FTPlayerViewController.h"

@interface FTTeamSquadViewController ()
@property (nonatomic, strong) NSDictionary *team;
@property (nonatomic, strong) NSArray *groups;
@property (nonatomic, assign) BOOL loading;
@end

@implementation FTTeamSquadViewController

- (id)initWithTeam:(NSDictionary *)team {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _team = team;
        _groups = @[];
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
    self.title = @"Squad";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 54;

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
    [[FTClient sharedClient] fetchTeamRosterForTeam:teamId league:[self dataSlug] completion:^(id json, NSError *error) {
        self.loading = NO;
        [self.refreshControl endRefreshing];
        if (error) {
            [self showError:error];
            return;
        }
        [self parseRoster:json];
        [self.tableView reloadData];
    }];
}

- (void)parseRoster:(NSDictionary *)json {
    NSArray *positionGroups = [json[@"positionGroups"] isKindOfClass:[NSArray class]] ? json[@"positionGroups"] : @[];
    NSMutableArray *groups = [NSMutableArray array];
    for (NSDictionary *group in positionGroups) {
        if (![group isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSArray *athletes = [group[@"athletes"] isKindOfClass:[NSArray class]] ? group[@"athletes"] : @[];
        if (athletes.count == 0) {
            continue;
        }
        NSString *title = group[@"displayName"] ?: @"Players";
        [groups addObject:@{@"title": title, @"players": athletes}];
    }
    self.groups = groups;
    if (groups.count == 0) {
        UILabel *label = [[UILabel alloc] initWithFrame:self.tableView.bounds];
        label.backgroundColor = [FTTheme background];
        label.textColor = [FTTheme muted];
        label.font = [FTTheme font:14];
        label.textAlignment = NSTextAlignmentCenter;
        label.text = @"No squad available.";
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
    return self.groups.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [self.groups[section][@"players"] count];
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return self.groups[section][@"title"];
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
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"player"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"player"];
        cell.backgroundColor = [FTTheme cell];
        cell.contentView.backgroundColor = [FTTheme cell];
        cell.textLabel.font = [FTTheme boldFont:14];
        cell.textLabel.textColor = [FTTheme text];
        cell.detailTextLabel.font = [FTTheme font:11];
        cell.detailTextLabel.textColor = [FTTheme muted];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    NSDictionary *athlete = self.groups[indexPath.section][@"players"][indexPath.row];
    NSString *name = athlete[@"displayName"] ?: athlete[@"fullName"] ?: athlete[@"shortName"] ?: @"";
    NSDictionary *position = [athlete[@"position"] isKindOfClass:[NSDictionary class]] ? athlete[@"position"] : @{};
    NSString *positionName = position[@"displayName"] ?: @"";
    NSString *jersey = athlete[@"jersey"];
    NSMutableArray *parts = [NSMutableArray array];
    if ([jersey isKindOfClass:[NSString class]] && jersey.length) {
        [parts addObject:[NSString stringWithFormat:@"#%@", jersey]];
    }
    if (positionName.length) {
        [parts addObject:positionName];
    }
    id age = athlete[@"age"];
    if ([age isKindOfClass:[NSNumber class]]) {
        [parts addObject:[NSString stringWithFormat:@"%@ years", age]];
    }
    cell.textLabel.text = name;
    cell.detailTextLabel.text = [parts componentsJoinedByString:@" · "];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *athlete = self.groups[indexPath.section][@"players"][indexPath.row];
    NSDictionary *position = [athlete[@"position"] isKindOfClass:[NSDictionary class]] ? athlete[@"position"] : @{};
    NSMutableDictionary *player = [NSMutableDictionary dictionary];
    player[@"athleteId"] = athlete[@"id"] ?: @"";
    player[@"name"] = athlete[@"displayName"] ?: @"";
    player[@"shortName"] = athlete[@"shortName"] ?: athlete[@"displayName"] ?: @"";
    player[@"teamName"] = self.team[@"displayName"] ?: @"";
    player[@"positionName"] = position[@"displayName"] ?: @"";
    player[@"jersey"] = athlete[@"jersey"] ?: @"";
    FTPlayerViewController *controller = [[FTPlayerViewController alloc] initWithPlayer:player];
    [self.navigationController pushViewController:controller animated:YES];
}

@end
