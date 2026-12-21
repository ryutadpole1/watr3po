#import "FTTeamViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTImageLoader.h"
#import "FTMatch.h"
#import "FTNewsViewController.h"
#import "FTTeamMatchesViewController.h"
#import "FTTeamOverviewViewController.h"
#import "FTTeamTableViewController.h"
#import "FTTeamStatsViewController.h"
#import "FTTeamTransfersViewController.h"
#import "FTTeamSquadViewController.h"
#import "FTTeamTrophiesViewController.h"

@interface FTTeamViewController ()
@property (nonatomic, strong) NSDictionary *club;
@property (nonatomic, strong) NSArray *rows;
@property (nonatomic, strong) UIView *headerView;
@property (nonatomic, strong) UIImageView *crestView;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UILabel *recordLabel;
@property (nonatomic, assign) BOOL loading;
@end

@implementation FTTeamViewController

- (id)initWithClub:(NSDictionary *)club {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _club = club;
        _rows = @[
            @{@"title": @"Overview", @"subtitle": @"Club information and form"},
            @{@"title": @"News", @"subtitle": @"Latest headlines"},
            @{@"title": @"Matches", @"subtitle": @"Fixtures and results"},
            @{@"title": @"Table", @"subtitle": @"League table or Champions League"},
            @{@"title": @"Stats", @"subtitle": @"Season totals"},
            @{@"title": @"Transfers", @"subtitle": @"Players in and out"},
            @{@"title": @"Squad", @"subtitle": @"Players and positions"},
            @{@"title": @"Trophies", @"subtitle": @"Honours and titles"}
        ];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = self.club[@"name"] ?: self.club[@"displayName"] ?: @"Club";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 56;
    [self buildHeader];
    [self load];
}

- (void)buildHeader {
    CGFloat width = self.view.bounds.size.width;
    self.headerView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 112)];
    self.headerView.backgroundColor = [FTTheme header];
    self.headerView.autoresizingMask = UIViewAutoresizingFlexibleWidth;

    self.crestView = [[UIImageView alloc] initWithFrame:CGRectMake(16, 18, 68, 68)];
    self.crestView.contentMode = UIViewContentModeScaleAspectFit;
    self.crestView.backgroundColor = [FTTheme cell];
    [self.headerView addSubview:self.crestView];

    self.nameLabel = [[UILabel alloc] initWithFrame:CGRectMake(96, 18, width - 112, 30)];
    self.nameLabel.backgroundColor = [UIColor clearColor];
    self.nameLabel.textColor = [FTTheme text];
    self.nameLabel.font = [FTTheme boldFont:22];
    self.nameLabel.adjustsFontSizeToFitWidth = YES;
    self.nameLabel.minimumScaleFactor = 0.65;
    [self.headerView addSubview:self.nameLabel];

    self.subtitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(96, 49, width - 112, 20)];
    self.subtitleLabel.backgroundColor = [UIColor clearColor];
    self.subtitleLabel.textColor = [FTTheme muted];
    self.subtitleLabel.font = [FTTheme font:12];
    self.subtitleLabel.adjustsFontSizeToFitWidth = YES;
    self.subtitleLabel.minimumScaleFactor = 0.7;
    [self.headerView addSubview:self.subtitleLabel];

    self.recordLabel = [[UILabel alloc] initWithFrame:CGRectMake(96, 70, width - 112, 20)];
    self.recordLabel.backgroundColor = [UIColor clearColor];
    self.recordLabel.textColor = [FTTheme accent];
    self.recordLabel.font = [FTTheme boldFont:12];
    [self.headerView addSubview:self.recordLabel];

    self.tableView.tableHeaderView = self.headerView;
    [self updateHeader];
}

- (NSString *)crestURL {
    id logosObject = self.club[@"logos"];
    if ([logosObject isKindOfClass:[NSArray class]]) {
        for (NSDictionary *logo in logosObject) {
            if ([logo isKindOfClass:[NSDictionary class]] && [logo[@"href"] isKindOfClass:[NSString class]]) {
                return logo[@"href"];
            }
        }
    }
    id logo = self.club[@"logo"];
    return [logo isKindOfClass:[NSString class]] ? logo : @"";
}

- (void)updateHeader {
    NSString *name = self.club[@"displayName"] ?: self.club[@"name"] ?: @"";
    self.nameLabel.text = name;
    NSString *standing = self.club[@"standingSummary"];
    BOOL nation = [self.club[@"isNation"] boolValue] || [FTMatch isNationSlug:self.club[@"slug"]];
    if ([standing isKindOfClass:[NSString class]] && standing.length) {
        self.subtitleLabel.text = standing;
    } else {
        self.subtitleLabel.text = nation ? @"National team" : @"Club profile";
    }
    NSString *record = self.club[@"recordSummary"];
    self.recordLabel.text = [record isKindOfClass:[NSString class]] ? record : @"";

    NSString *url = [self crestURL];
    if (url.length) {
        UIImage *cached = [FTImageLoader cachedImageForURL:url];
        if (cached) {
            self.crestView.image = cached;
        } else {
            [FTImageLoader loadImageAtURL:url completion:^(UIImage *image) {
                if (image) {
                    self.crestView.image = image;
                }
            }];
        }
    }
}

- (NSString *)dataSlug {
    NSString *slug = self.club[@"leagueAbbrev"];
    if (![slug isKindOfClass:[NSString class]] || slug.length == 0) {
        slug = self.club[@"slug"];
    }
    if (![slug isKindOfClass:[NSString class]] || slug.length == 0 || [slug isEqualToString:@"all"]) {
        return ([self.club[@"isNation"] boolValue] || [FTMatch isNationSlug:slug]) ? @"fifa.world" : @"all";
    }
    return slug;
}

- (void)load {
    if (self.loading) {
        return;
    }
    self.loading = YES;
    NSString *teamId = self.club[@"id"];
    if (![teamId isKindOfClass:[NSString class]]) {
        teamId = [teamId description];
    }
    [[FTClient sharedClient] fetchTeamForTeam:teamId league:[self dataSlug] completion:^(id json, NSError *error) {
        self.loading = NO;
        if ([json isKindOfClass:[NSDictionary class]] && [json[@"team"] isKindOfClass:[NSDictionary class]]) {
            NSMutableDictionary *merged = [self.club mutableCopy];
            NSMutableDictionary *team = [json[@"team"] mutableCopy];
            [team removeObjectForKey:@"slug"];
            [merged addEntriesFromDictionary:team];
            self.club = merged;
            self.title = self.club[@"displayName"] ?: self.club[@"name"] ?: @"Club";
            [self updateHeader];
        }
    }];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.rows.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return @"CLUB PROFILE";
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, tableView.bounds.size.width, 26)];
    view.backgroundColor = [FTTheme header];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, tableView.bounds.size.width - 28, 26)];
    label.font = [FTTheme boldFont:11];
    label.textColor = [FTTheme muted];
    label.backgroundColor = [UIColor clearColor];
    label.text = @"CLUB PROFILE";
    [view addSubview:label];
    return view;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 26;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"profileRow"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"profileRow"];
        cell.backgroundColor = [FTTheme cell];
        cell.contentView.backgroundColor = [FTTheme cell];
        cell.textLabel.font = [FTTheme boldFont:15];
        cell.textLabel.textColor = [FTTheme text];
        cell.detailTextLabel.font = [FTTheme font:11];
        cell.detailTextLabel.textColor = [FTTheme muted];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    NSDictionary *row = self.rows[indexPath.row];
    cell.textLabel.text = row[@"title"];
    cell.detailTextLabel.text = row[@"subtitle"];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    UIViewController *controller = nil;
    switch (indexPath.row) {
        case 0:
            controller = [[FTTeamOverviewViewController alloc] initWithTeam:self.club];
            break;
        case 1:
            controller = [[FTNewsViewController alloc] initWithTeam:self.club];
            break;
        case 2:
            controller = [[FTTeamMatchesViewController alloc] initWithClub:self.club];
            break;
        case 3:
            controller = [[FTTeamTableViewController alloc] initWithTeam:self.club];
            break;
        case 4:
            controller = [[FTTeamStatsViewController alloc] initWithTeam:self.club];
            break;
        case 5:
            controller = [[FTTeamTransfersViewController alloc] initWithTeam:self.club];
            break;
        case 6:
            controller = [[FTTeamSquadViewController alloc] initWithTeam:self.club];
            break;
        case 7:
            controller = [[FTTeamTrophiesViewController alloc] initWithTeam:self.club];
            break;
        default:
            break;
    }
    if (controller) {
        [self.navigationController pushViewController:controller animated:YES];
    }
}

@end
