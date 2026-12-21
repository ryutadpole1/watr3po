#import "FTLeaguesViewController.h"
#import "FTTheme.h"
#import "FTStandingsViewController.h"

@interface FTLeaguesViewController ()
@property (nonatomic, strong) NSArray *leagues;
@end

@implementation FTLeaguesViewController

+ (NSArray *)leagues {
    return @[
        @{@"name": @"Premier League", @"slug": @"eng.1"},
        @{@"name": @"LaLiga", @"slug": @"esp.1"},
        @{@"name": @"Serie A", @"slug": @"ita.1"},
        @{@"name": @"Bundesliga", @"slug": @"ger.1"},
        @{@"name": @"Ligue 1", @"slug": @"fra.1"},
        @{@"name": @"Champions League", @"slug": @"uefa.champions"},
        @{@"name": @"MLS", @"slug": @"usa.1"},
        @{@"name": @"Liga MX", @"slug": @"mex.1"},
        @{@"name": @"Eredivisie", @"slug": @"ned.1"},
        @{@"name": @"Primeira Liga", @"slug": @"por.1"},
        @{@"name": @"Super Lig", @"slug": @"tur.1"},
        @{@"name": @"Brasileirao", @"slug": @"bra.1"}
    ];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Tables";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 46;
    self.leagues = [FTLeaguesViewController leagues];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.leagues.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return @"LEAGUES";
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 26)];
    view.backgroundColor = [FTTheme header];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, tableView.bounds.size.width - 28, 26)];
    label.font = [FTTheme boldFont:11];
    label.textColor = [FTTheme muted];
    label.backgroundColor = [UIColor clearColor];
    label.text = @"LEAGUES";
    [view addSubview:label];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 26;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"league"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"league"];
        cell.backgroundColor = [FTTheme cell];
        cell.contentView.backgroundColor = [FTTheme cell];
        cell.textLabel.font = [FTTheme font:15];
        cell.textLabel.textColor = [FTTheme text];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        UIView *selected = [[UIView alloc] init];
        selected.backgroundColor = [FTTheme header];
        cell.selectedBackgroundView = selected;
    }
    cell.textLabel.text = self.leagues[indexPath.row][@"name"];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    FTStandingsViewController *controller = [[FTStandingsViewController alloc] initWithLeague:self.leagues[indexPath.row]];
    [self.navigationController pushViewController:controller animated:YES];
}

@end
