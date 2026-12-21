#import "FTLeaguesViewController.h"
#import "FTTheme.h"
#import "FTStandingsViewController.h"

@interface FTLeaguesViewController ()
@property (nonatomic, strong) NSArray *nations;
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

+ (NSArray *)nations {
    return @[
        @{@"name": @"Nations League", @"slug": @"uefa.nations", @"table": @YES},
        @{@"name": @"World Cup", @"slug": @"fifa.world", @"table": @YES},
        @{@"name": @"European Championship", @"slug": @"uefa.euro", @"table": @YES},
        @{@"name": @"Copa América", @"slug": @"conmebol.america", @"table": @YES},
        @{@"name": @"Gold Cup", @"slug": @"concacaf.gold", @"table": @YES},
        @{@"name": @"Concacaf Nations League", @"slug": @"concacaf.nations.league", @"table": @YES},
        @{@"name": @"AFC Asian Cup", @"slug": @"afc.asian.cup", @"table": @YES},
        @{@"name": @"Euro Qualifying", @"slug": @"uefa.euroq", @"table": @YES},
        @{@"name": @"WC Qualifying - UEFA", @"slug": @"fifa.worldq.uefa", @"table": @YES},
        @{@"name": @"WC Qualifying - CONMEBOL", @"slug": @"fifa.worldq.conmebol", @"table": @YES},
        @{@"name": @"WC Qualifying - Concacaf", @"slug": @"fifa.worldq.concacaf", @"table": @YES},
        @{@"name": @"WC Qualifying - AFC", @"slug": @"fifa.worldq.afc", @"table": @YES},
        @{@"name": @"WC Qualifying - CAF", @"slug": @"fifa.worldq.caf", @"table": @YES},
        @{@"name": @"Women's World Cup", @"slug": @"fifa.wwc", @"table": @YES},
        @{@"name": @"Women's Nations League", @"slug": @"uefa.w.nations", @"table": @YES},
        @{@"name": @"International Friendlies", @"slug": @"fifa.friendly", @"table": @NO}
    ];
}

+ (NSArray *)allLeagues {
    return [[self nations] arrayByAddingObjectsFromArray:[self leagues]];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Tables";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 46;
    NSMutableArray *tables = [NSMutableArray array];
    for (NSDictionary *nation in [FTLeaguesViewController nations]) {
        if ([nation[@"table"] boolValue]) {
            [tables addObject:nation];
        }
    }
    self.nations = tables;
    self.leagues = [FTLeaguesViewController leagues];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? self.nations.count : self.leagues.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if ([self tableView:tableView numberOfRowsInSection:section] == 0) {
        return nil;
    }
    return section == 0 ? @"NATIONS" : @"LEAGUES";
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
    return [self tableView:tableView numberOfRowsInSection:section] ? 26 : 0.01;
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
    NSArray *items = indexPath.section == 0 ? self.nations : self.leagues;
    cell.textLabel.text = items[indexPath.row][@"name"];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSArray *items = indexPath.section == 0 ? self.nations : self.leagues;
    FTStandingsViewController *controller = [[FTStandingsViewController alloc] initWithLeague:items[indexPath.row]];
    [self.navigationController pushViewController:controller animated:YES];
}

@end
