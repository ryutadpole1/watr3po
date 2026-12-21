#import "FTFollowViewController.h"
#import "FTTheme.h"
#import "FTFollowStore.h"
#import "FTMatch.h"
#import "FTAddClubViewController.h"
#import "FTTeamViewController.h"
#import "FTRandomLeagueViewController.h"
#import "FTInfoViewController.h"
#import "FTNationsViewController.h"

@interface FTFollowViewController ()
@property (nonatomic, strong) NSArray *clubs;
@end

@implementation FTFollowViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Follow";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 48;

    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd
                                                                                          target:self
                                                                                          action:@selector(addClub)];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.clubs = [FTFollowStore clubs];
    [self.tableView reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 3;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) {
        return MAX((NSInteger)1, (NSInteger)self.clubs.count);
    }
    return section == 1 ? 2 : 1;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"FOLLOWING";
    if (section == 1) return @"DISCOVER";
    return @"ABOUT";
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 26)];
    view.backgroundColor = [FTTheme header];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, tableView.bounds.size.width - 28, 26)];
    label.font = [FTTheme boldFont:11];
    label.textColor = [FTTheme muted];
    label.backgroundColor = [UIColor clearColor];
    label.text = section == 0 ? @"FOLLOWING" : (section == 1 ? @"DISCOVER" : @"ABOUT");
    [view addSubview:label];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 26;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0 && self.clubs.count == 0) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"empty"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"empty"];
            cell.backgroundColor = [FTTheme cell];
            cell.contentView.backgroundColor = [FTTheme cell];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            cell.textLabel.font = [FTTheme font:13];
            cell.textLabel.textColor = [FTTheme muted];
            cell.textLabel.text = @"No clubs or nations yet — tap + to add.";
        }
        return cell;
    }

    if (indexPath.section == 0) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"club"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"club"];
            cell.backgroundColor = [FTTheme cell];
            cell.contentView.backgroundColor = [FTTheme cell];
            cell.textLabel.font = [FTTheme font:15];
            cell.textLabel.textColor = [FTTheme text];
            cell.detailTextLabel.font = [FTTheme font:11];
            cell.detailTextLabel.textColor = [FTTheme muted];
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            UIView *selected = [[UIView alloc] init];
            selected.backgroundColor = [FTTheme header];
            cell.selectedBackgroundView = selected;
        }
        NSDictionary *club = self.clubs[indexPath.row];
        cell.textLabel.text = club[@"name"];
        BOOL nation = [club[@"isNation"] boolValue] || [FTMatch isNationSlug:club[@"slug"]];
        cell.detailTextLabel.text = nation ? @"National team" : (club[@"slug"] ?: @"");
        return cell;
    }

    if (indexPath.section == 2) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"about"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"about"];
            cell.backgroundColor = [FTTheme cell];
            cell.contentView.backgroundColor = [FTTheme cell];
            cell.textLabel.font = [FTTheme font:15];
            cell.textLabel.textColor = [FTTheme text];
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            UIView *selected = [[UIView alloc] init];
            selected.backgroundColor = [FTTheme header];
            cell.selectedBackgroundView = selected;
        }
        cell.textLabel.text = @"About FutiOS";
        return cell;
    }

    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"discover"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"discover"];
        cell.backgroundColor = [FTTheme cell];
        cell.contentView.backgroundColor = [FTTheme cell];
        cell.textLabel.font = [FTTheme font:15];
        cell.textLabel.textColor = [FTTheme text];
        cell.detailTextLabel.font = [FTTheme font:11];
        cell.detailTextLabel.textColor = [FTTheme muted];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        UIView *selected = [[UIView alloc] init];
        selected.backgroundColor = [FTTheme header];
        cell.selectedBackgroundView = selected;
    }
    if (indexPath.row == 0) {
        cell.textLabel.text = @"Random league matches";
        cell.detailTextLabel.text = @"Shuffle a league and date";
    } else {
        cell.textLabel.text = @"Nations";
        cell.detailTextLabel.text = @"International competitions and friendlies";
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 0) {
        if (self.clubs.count == 0) {
            [self addClub];
            return;
        }
        FTTeamViewController *controller = [[FTTeamViewController alloc] initWithClub:self.clubs[indexPath.row]];
        [self.navigationController pushViewController:controller animated:YES];
        return;
    }
    if (indexPath.section == 2) {
        FTInfoViewController *controller = [[FTInfoViewController alloc] init];
        [self.navigationController pushViewController:controller animated:YES];
        return;
    }
    if (indexPath.row == 1) {
        FTNationsViewController *controller = [[FTNationsViewController alloc] init];
        [self.navigationController pushViewController:controller animated:YES];
        return;
    }
    FTRandomLeagueViewController *controller = [[FTRandomLeagueViewController alloc] init];
    [self.navigationController pushViewController:controller animated:YES];
}

- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath {
    return indexPath.section == 0 && self.clubs.count > 0;
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete && indexPath.section == 0) {
        [FTFollowStore unfollow:self.clubs[indexPath.row][@"id"]];
        self.clubs = [FTFollowStore clubs];
        [tableView reloadData];
    }
}

- (void)addClub {
    FTAddClubViewController *controller = [[FTAddClubViewController alloc] init];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:controller];
    [FTTheme styleNavigationBar:nav.navigationBar];
    [self presentViewController:nav animated:YES completion:nil];
}

@end
