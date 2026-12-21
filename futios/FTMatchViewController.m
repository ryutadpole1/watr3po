#import "FTMatchViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTCells.h"
#import "FTFollowStore.h"
#import "FTLineupView.h"
#import "FTPlayerViewController.h"
#import "FTImageLoader.h"

@interface FTMatchViewController ()
@property (nonatomic, strong) FTMatch *match;
@property (nonatomic, strong) UIView *headerView;
@property (nonatomic, strong) UILabel *homeLabel;
@property (nonatomic, strong) UILabel *awayLabel;
@property (nonatomic, strong) UILabel *scoreLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIImageView *homeLogoView;
@property (nonatomic, strong) UIImageView *awayLogoView;
@property (nonatomic, strong) UILabel *homeScorersLabel;
@property (nonatomic, strong) UILabel *awayScorersLabel;
@property (nonatomic, strong) NSArray *homeScorers;
@property (nonatomic, strong) NSArray *awayScorers;
@property (nonatomic, strong) NSArray *events;
@property (nonatomic, strong) NSArray *lineups;
@property (nonatomic, assign) NSInteger selectedLineup;
@property (nonatomic, strong) NSDictionary *sofaPlayers;
@property (nonatomic, assign) BOOL sofaRequested;
@property (nonatomic, strong) NSArray *stats;
@property (nonatomic, strong) NSArray *infoRows;
@property (nonatomic, strong) NSTimer *refreshTimer;
@end

@implementation FTMatchViewController

- (id)initWithMatch:(FTMatch *)match {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _match = match;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Match";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 44;

    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Follow"
                                                                              style:UIBarButtonItemStyleBordered
                                                                             target:self
                                                                             action:@selector(followTapped)];

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [UIColor whiteColor];
    [self.refreshControl addTarget:self action:@selector(load) forControlEvents:UIControlEventValueChanged];

    CGFloat width = self.view.bounds.size.width;
    self.headerView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 132)];
    self.headerView.backgroundColor = [FTTheme cell];

    self.homeLogoView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.homeLogoView.contentMode = UIViewContentModeScaleAspectFit;
    self.homeLogoView.backgroundColor = [UIColor clearColor];
    self.awayLogoView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.awayLogoView.contentMode = UIViewContentModeScaleAspectFit;
    self.awayLogoView.backgroundColor = [UIColor clearColor];

    self.homeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.homeLabel.font = [FTTheme boldFont:13];
    self.homeLabel.textColor = [FTTheme text];
    self.homeLabel.backgroundColor = [UIColor clearColor];
    self.homeLabel.textAlignment = NSTextAlignmentCenter;
    self.homeLabel.numberOfLines = 2;
    self.homeLabel.adjustsFontSizeToFitWidth = YES;
    self.homeLabel.minimumScaleFactor = 0.7;

    self.awayLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.awayLabel.font = [FTTheme boldFont:13];
    self.awayLabel.textColor = [FTTheme text];
    self.awayLabel.backgroundColor = [UIColor clearColor];
    self.awayLabel.textAlignment = NSTextAlignmentCenter;
    self.awayLabel.numberOfLines = 2;
    self.awayLabel.adjustsFontSizeToFitWidth = YES;
    self.awayLabel.minimumScaleFactor = 0.7;

    self.scoreLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.scoreLabel.font = [FTTheme boldFont:30];
    self.scoreLabel.textColor = [FTTheme text];
    self.scoreLabel.backgroundColor = [UIColor clearColor];
    self.scoreLabel.textAlignment = NSTextAlignmentCenter;
    self.scoreLabel.adjustsFontSizeToFitWidth = YES;
    self.scoreLabel.minimumScaleFactor = 0.6;

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.statusLabel.font = [FTTheme font:11];
    self.statusLabel.textColor = [FTTheme muted];
    self.statusLabel.backgroundColor = [UIColor clearColor];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;

    self.homeScorersLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.homeScorersLabel.font = [FTTheme font:11];
    self.homeScorersLabel.textColor = [FTTheme muted];
    self.homeScorersLabel.backgroundColor = [UIColor clearColor];
    self.homeScorersLabel.textAlignment = NSTextAlignmentCenter;
    self.homeScorersLabel.numberOfLines = 0;

    self.awayScorersLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.awayScorersLabel.font = [FTTheme font:11];
    self.awayScorersLabel.textColor = [FTTheme muted];
    self.awayScorersLabel.backgroundColor = [UIColor clearColor];
    self.awayScorersLabel.textAlignment = NSTextAlignmentCenter;
    self.awayScorersLabel.numberOfLines = 0;

    [self.headerView addSubview:self.homeLogoView];
    [self.headerView addSubview:self.awayLogoView];
    [self.headerView addSubview:self.homeLabel];
    [self.headerView addSubview:self.awayLabel];
    [self.headerView addSubview:self.scoreLabel];
    [self.headerView addSubview:self.statusLabel];
    [self.headerView addSubview:self.homeScorersLabel];
    [self.headerView addSubview:self.awayScorersLabel];
    self.tableView.tableHeaderView = self.headerView;

    [self updateHeader];
    [self load];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (!self.refreshTimer) {
        self.refreshTimer = [NSTimer scheduledTimerWithTimeInterval:30.0
                                                             target:self
                                                           selector:@selector(load)
                                                           userInfo:nil
                                                            repeats:YES];
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.refreshTimer invalidate];
    self.refreshTimer = nil;
}

- (void)dealloc {
    [self.refreshTimer invalidate];
}

- (void)updateHeader {
    self.homeLabel.text = self.match.home ?: @"";
    self.awayLabel.text = self.match.away ?: @"";
    self.scoreLabel.text = [self.match.state isEqualToString:@"pre"]
        ? @"-"
        : [NSString stringWithFormat:@"%@ - %@", self.match.homeScore ?: @"0", self.match.awayScore ?: @"0"];
    self.statusLabel.text = [self.match displayStatus];
    self.statusLabel.textColor = self.match.live ? [FTTheme accent] : [FTTheme muted];
    if (self.match.live) {
        self.statusLabel.text = [NSString stringWithFormat:@"LIVE  %@", [self.match displayStatus]];
    }
    self.homeScorersLabel.text = [self.homeScorers componentsJoinedByString:@"\n"];
    self.awayScorersLabel.text = [self.awayScorers componentsJoinedByString:@"\n"];

    CGFloat width = self.view.bounds.size.width;
    CGFloat logoSize = width >= 600 ? 82 : 58;
    CGFloat nameTop = 10 + logoSize + 4;
    CGFloat nameHeight = 34;
    CGFloat scorersTop = nameTop + nameHeight + 2;
    CGFloat lineHeight = 14;
    NSUInteger homeLines = MAX((NSUInteger)1, self.homeScorers.count);
    NSUInteger awayLines = MAX((NSUInteger)1, self.awayScorers.count);
    CGFloat height = scorersTop + MAX(homeLines, awayLines) * lineHeight + 6;
    if (height < 124) {
        height = 124;
    }

    self.headerView.frame = CGRectMake(0, 0, width, height);
    self.homeLogoView.frame = CGRectMake(width / 4 - logoSize / 2, 10, logoSize, logoSize);
    self.awayLogoView.frame = CGRectMake(width * 3 / 4 - logoSize / 2, 10, logoSize, logoSize);
    self.homeLabel.frame = CGRectMake(4, nameTop, width / 2 - 8, nameHeight);
    self.awayLabel.frame = CGRectMake(width / 2, nameTop, width / 2 - 4, nameHeight);
    self.scoreLabel.frame = CGRectMake(width / 2 - 50, 8, 100, 42);
    self.statusLabel.frame = CGRectMake(width / 2 - 50, 50, 100, 16);
    self.homeScorersLabel.frame = CGRectMake(4, scorersTop, width / 2 - 8, homeLines * lineHeight);
    self.awayScorersLabel.frame = CGRectMake(width / 2, scorersTop, width / 2 - 4, awayLines * lineHeight);

    [self loadLogoForImageView:self.homeLogoView url:self.match.homeLogo];
    [self loadLogoForImageView:self.awayLogoView url:self.match.awayLogo];
    self.tableView.tableHeaderView = self.headerView;
}

- (void)loadLogoForImageView:(UIImageView *)imageView url:(NSString *)url {
    imageView.image = [FTImageLoader cachedImageForURL:url];
    if (imageView.image || url.length == 0) {
        return;
    }
    [FTImageLoader loadImageAtURL:url completion:^(UIImage *image) {
        if (image) {
            imageView.image = image;
        }
    }];
}

- (void)load {
    if (self.match.eventId.length == 0) {
        [self.refreshControl endRefreshing];
        return;
    }
    NSString *leagueSlug = self.match.leagueSlug.length ? self.match.leagueSlug : @"all";
    [[FTClient sharedClient] fetchSummaryForEvent:self.match.eventId
                                           league:leagueSlug
                                       completion:^(id json, NSError *error) {
        [self.refreshControl endRefreshing];
        if (error) {
            return;
        }
        [self applySummary:json];
        [self.tableView reloadData];
    }];
}

- (void)applySummary:(NSDictionary *)json {
    id headerObject = json[@"header"];
    NSDictionary *header = [headerObject isKindOfClass:[NSDictionary class]] ? headerObject : @{};
    id competitionsObject = header[@"competitions"];
    NSArray *competitions = [competitionsObject isKindOfClass:[NSArray class]] ? competitionsObject : @[];
    NSDictionary *competition = (competitions.count > 0 && [competitions[0] isKindOfClass:[NSDictionary class]]) ? competitions[0] : nil;

    id statusObject = competition[@"status"];
    NSDictionary *status = [statusObject isKindOfClass:[NSDictionary class]] ? statusObject : @{};
    id typeObject = status[@"type"];
    NSDictionary *statusType = [typeObject isKindOfClass:[NSDictionary class]] ? typeObject : @{};
    id stateObject = statusType[@"state"];
    if ([stateObject isKindOfClass:[NSString class]]) {
        self.match.state = stateObject;
    }
    id shortDetail = statusType[@"shortDetail"];
    id detail = statusType[@"detail"];
    if ([shortDetail isKindOfClass:[NSString class]]) {
        self.match.status = shortDetail;
    } else if ([detail isKindOfClass:[NSString class]]) {
        self.match.status = detail;
    }
    self.match.live = [self.match.state isEqualToString:@"in"];

    id competitorsObject = competition[@"competitors"];
    NSArray *competitors = [competitorsObject isKindOfClass:[NSArray class]] ? competitorsObject : @[];
    for (NSDictionary *competitor in competitors) {
        if (![competitor isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        id sideObject = competitor[@"homeAway"];
        NSString *side = [sideObject isKindOfClass:[NSString class]] ? sideObject : @"";
        id teamObject = competitor[@"team"];
        NSDictionary *team = [teamObject isKindOfClass:[NSDictionary class]] ? teamObject : @{};
        id nameObject = team[@"displayName"] ?: team[@"name"];
        NSString *name = [nameObject isKindOfClass:[NSString class]] ? nameObject : @"";
        id teamIdObject = team[@"id"];
        NSString *teamId = [teamIdObject isKindOfClass:[NSString class]] || [teamIdObject isKindOfClass:[NSNumber class]]
            ? [teamIdObject description] : @"";
        id scoreObject = competitor[@"score"];
        NSString *score = @"0";
        if ([scoreObject isKindOfClass:[NSDictionary class]]) {
            id display = scoreObject[@"displayValue"] ?: scoreObject[@"value"];
            score = [display isKindOfClass:[NSString class]] || [display isKindOfClass:[NSNumber class]]
                ? [display description] : @"0";
        } else if ([scoreObject isKindOfClass:[NSString class]] || [scoreObject isKindOfClass:[NSNumber class]]) {
            score = [scoreObject description];
        }
        NSString *logo = [FTMatch logoURLForTeam:team];
        if ([side isEqualToString:@"home"]) {
            if (name.length) self.match.home = name;
            if (teamId.length) self.match.homeId = teamId;
            if (score) self.match.homeScore = score;
            if (logo.length) self.match.homeLogo = logo;
        } else if ([side isEqualToString:@"away"]) {
            if (name.length) self.match.away = name;
            if (teamId.length) self.match.awayId = teamId;
            if (score) self.match.awayScore = score;
            if (logo.length) self.match.awayLogo = logo;
        }
    }

    NSDictionary *scorers = [self parseScorers:json];
    self.homeScorers = scorers[@"home"];
    self.awayScorers = scorers[@"away"];
    [self updateHeader];

    self.events = [self parseEvents:json];
    NSInteger previousLineup = self.selectedLineup;
    self.lineups = [self parseLineups:json];
    self.selectedLineup = (self.lineups.count > 0 && previousLineup < (NSInteger)self.lineups.count)
        ? previousLineup : 0;

    if (self.lineups.count > 0 && !self.sofaRequested) {
        self.sofaRequested = YES;
        __weak FTMatchViewController *weakSelf = self;
        [[FTClient sharedClient] fetchSofaScoreLineupForMatch:self.match completion:^(id json, NSError *error) {
            if ([json isKindOfClass:[NSDictionary class]] && [json count] > 0) {
                weakSelf.sofaPlayers = json;
                [weakSelf.tableView reloadSections:[NSIndexSet indexSetWithIndex:1]
                                 withRowAnimation:UITableViewRowAnimationNone];
            }
        }];
    }

    NSMutableArray *stats = [NSMutableArray array];
    id boxscoreObject = json[@"boxscore"];
    NSDictionary *boxscore = [boxscoreObject isKindOfClass:[NSDictionary class]] ? boxscoreObject : @{};
    id teamsObject = boxscore[@"teams"];
    NSArray *teams = [teamsObject isKindOfClass:[NSArray class]] ? teamsObject : @[];
    if (teams.count >= 2) {
        NSDictionary *first = teams[0];
        id firstTeamObject = first[@"team"];
        NSDictionary *firstTeam = [firstTeamObject isKindOfClass:[NSDictionary class]] ? firstTeamObject : @{};
        BOOL firstIsHome = [[firstTeam[@"displayName"] description] isEqualToString:self.match.home];
        NSDictionary *homeTeam = firstIsHome ? teams[0] : teams[1];
        NSDictionary *awayTeam = firstIsHome ? teams[1] : teams[0];

        NSMutableDictionary *homeStats = [NSMutableDictionary dictionary];
        id homeStatisticsObject = homeTeam[@"statistics"];
        NSArray *homeStatistics = [homeStatisticsObject isKindOfClass:[NSArray class]] ? homeStatisticsObject : @[];
        for (NSDictionary *stat in homeStatistics) {
            if (![stat isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            NSString *key = stat[@"name"];
            if (key) {
                homeStats[key] = [stat[@"displayValue"] description] ?: @"";
            }
        }
        NSMutableDictionary *awayStats = [NSMutableDictionary dictionary];
        id awayStatisticsObject = awayTeam[@"statistics"];
        NSArray *awayStatistics = [awayStatisticsObject isKindOfClass:[NSArray class]] ? awayStatisticsObject : @[];
        for (NSDictionary *stat in awayStatistics) {
            if (![stat isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            NSString *key = stat[@"name"];
            if (key) {
                awayStats[key] = [stat[@"displayValue"] description] ?: @"";
            }
        }

        NSDictionary *labels = @{
            @"possession": @"Possession",
            @"totalShots": @"Shots",
            @"shotsSummary": @"Shots",
            @"shotsOnTarget": @"On target",
            @"foulsCommitted": @"Fouls",
            @"corners": @"Corners",
            @"offsides": @"Offsides",
            @"yellowCards": @"Yellow cards",
            @"redCards": @"Red cards",
            @"saves": @"Saves",
            @"totalPasses": @"Passes",
            @"passingAccuracy": @"Pass accuracy"
        };
        NSArray *order = @[@"possession", @"shotsSummary", @"totalShots", @"shotsOnTarget", @"foulsCommitted",
                           @"corners", @"offsides", @"yellowCards", @"redCards", @"saves",
                           @"totalPasses", @"passingAccuracy"];
        NSMutableSet *seen = [NSMutableSet set];
        for (NSString *key in order) {
            if ([seen containsObject:key]) {
                continue;
            }
            NSString *homeValue = homeStats[key];
            NSString *awayValue = awayStats[key];
            if (homeValue.length == 0 && awayValue.length == 0) {
                continue;
            }
            [seen addObject:key];
            [stats addObject:@{@"name": labels[key] ?: key, @"home": homeValue ?: @"-", @"away": awayValue ?: @"-"}];
        }
    }
    self.stats = stats;

    NSMutableArray *info = [NSMutableArray array];
    if (self.match.league.length) {
        [info addObject:@{@"label": @"Competition", @"value": self.match.league}];
    }
    id gameInfoObject = json[@"gameInfo"];
    NSDictionary *gameInfo = [gameInfoObject isKindOfClass:[NSDictionary class]] ? gameInfoObject : @{};
    id venueObject = gameInfo[@"venue"];
    NSDictionary *venueDict = [venueObject isKindOfClass:[NSDictionary class]] ? venueObject : @{};
    NSString *venue = venueDict[@"fullName"];
    if ([venue isKindOfClass:[NSString class]] && venue.length) {
        [info addObject:@{@"label": @"Venue", @"value": venue}];
    }
    id attendance = gameInfo[@"attendance"];
    if (attendance) {
        [info addObject:@{@"label": @"Attendance", @"value": [attendance description]}];
    }
    NSMutableArray *tvNames = [NSMutableArray array];
    id broadcastsObject = json[@"broadcasts"];
    if ([broadcastsObject isKindOfClass:[NSArray class]]) {
        for (NSDictionary *broadcast in broadcastsObject) {
            if (![broadcast isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            id mediaObject = broadcast[@"media"];
            if ([mediaObject isKindOfClass:[NSDictionary class]]) {
                id name = mediaObject[@"name"];
                if ([name isKindOfClass:[NSString class]] && [name length] && ![tvNames containsObject:name]) {
                    [tvNames addObject:name];
                }
            }
            id namesObject = broadcast[@"names"];
            if ([namesObject isKindOfClass:[NSArray class]]) {
                for (id name in namesObject) {
                    if ([name isKindOfClass:[NSString class]] && [name length] && ![tvNames containsObject:name]) {
                        [tvNames addObject:name];
                    }
                }
            }
        }
    }
    if (tvNames.count > 0) {
        [info addObject:@{@"label": @"TV (US)", @"value": [tvNames componentsJoinedByString:@", "]}];
    }
    if (self.match.dateText.length) {
        [info addObject:@{@"label": @"Kickoff", @"value": self.match.dateText}];
    }
    self.infoRows = info;
}

- (NSDictionary *)parseScorers:(NSDictionary *)json {
    NSMutableArray *home = [NSMutableArray array];
    NSMutableArray *away = [NSMutableArray array];
    id keyEventsObject = json[@"keyEvents"];
    NSArray *keyEvents = [keyEventsObject isKindOfClass:[NSArray class]] ? keyEventsObject : @[];

    for (NSDictionary *event in keyEvents) {
        if (![event isKindOfClass:[NSDictionary class]] || ![event[@"scoringPlay"] boolValue]) {
            continue;
        }
        id eventTypeObject = event[@"type"];
        NSDictionary *eventType = [eventTypeObject isKindOfClass:[NSDictionary class]] ? eventTypeObject : @{};
        NSString *typeKey = [eventType[@"type"] isKindOfClass:[NSString class]] ? eventType[@"type"] : @"";

        id participantsObject = event[@"participants"];
        NSArray *participants = [participantsObject isKindOfClass:[NSArray class]] ? participantsObject : @[];
        if (participants.count == 0 || ![participants[0] isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        id athleteObject = participants[0][@"athlete"];
        NSDictionary *athlete = [athleteObject isKindOfClass:[NSDictionary class]] ? athleteObject : @{};
        NSString *scorer = [athlete[@"displayName"] isKindOfClass:[NSString class]] ? athlete[@"displayName"] : @"";
        if (scorer.length == 0) {
            continue;
        }
        if (scorer.length > 16) {
            NSArray *words = [scorer componentsSeparatedByString:@" "];
            if (words.count > 1 && [[words lastObject] length] > 1) {
                scorer = [words lastObject];
            }
        }

        id teamObject = event[@"team"];
        NSDictionary *team = [teamObject isKindOfClass:[NSDictionary class]] ? teamObject : @{};
        NSString *teamId = [team[@"id"] isKindOfClass:[NSString class]] || [team[@"id"] isKindOfClass:[NSNumber class]]
            ? [team[@"id"] description] : @"";
        BOOL isHome = teamId.length && self.match.homeId.length && [teamId isEqualToString:self.match.homeId];
        BOOL isAway = teamId.length && self.match.awayId.length && [teamId isEqualToString:self.match.awayId];
        if (!isHome && !isAway) {
            isHome = [FTMatch name:team[@"displayName"] matchesName:self.match.home];
            isAway = !isHome && [FTMatch name:team[@"displayName"] matchesName:self.match.away];
        }
        if (!isHome && !isAway) {
            continue;
        }

        id clockObject = event[@"clock"];
        NSDictionary *clock = [clockObject isKindOfClass:[NSDictionary class]] ? clockObject : @{};
        NSString *minute = [clock[@"displayValue"] isKindOfClass:[NSString class]] ? clock[@"displayValue"] : @"";
        NSString *suffix = @"";
        if ([typeKey rangeOfString:@"own-goal"].location != NSNotFound) {
            suffix = @" (OG)";
        } else if ([typeKey rangeOfString:@"penalty"].location != NSNotFound) {
            suffix = @" (pen)";
        }
        NSString *line = minute.length
            ? [NSString stringWithFormat:@"%@ %@%@", scorer, minute, suffix]
            : [NSString stringWithFormat:@"%@%@", scorer, suffix];
        [(isHome ? home : away) addObject:line];
    }
    return @{@"home": home, @"away": away};
}

- (NSArray *)parseEvents:(NSDictionary *)json {
    NSMutableArray *events = [NSMutableArray array];
    id keyEventsObject = json[@"keyEvents"];
    NSArray *keyEvents = [keyEventsObject isKindOfClass:[NSArray class]] ? keyEventsObject : @[];

    for (NSDictionary *event in keyEvents) {
        if (![event isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        id eventTypeObject = event[@"type"];
        NSDictionary *eventType = [eventTypeObject isKindOfClass:[NSDictionary class]] ? eventTypeObject : @{};
        NSString *typeKey = [eventType[@"type"] isKindOfClass:[NSString class]] ? eventType[@"type"] : @"";
        NSString *typeText = [eventType[@"text"] isKindOfClass:[NSString class]] ? eventType[@"text"] : @"";
        BOOL scoring = [event[@"scoringPlay"] boolValue];
        BOOL interesting = scoring ||
            [typeKey rangeOfString:@"card"].location != NSNotFound ||
            [typeKey isEqualToString:@"substitution"] ||
            [typeKey isEqualToString:@"own-goal"] ||
            [typeKey isEqualToString:@"penalty"] ||
            [typeKey isEqualToString:@"goal"];
        if (!interesting) {
            continue;
        }
        NSString *text = event[@"text"] ?: event[@"shortText"];
        if (![text isKindOfClass:[NSString class]] || text.length == 0) {
            continue;
        }
        id clockObject = event[@"clock"];
        NSDictionary *clock = [clockObject isKindOfClass:[NSDictionary class]] ? clockObject : @{};
        NSString *clockText = clock[@"displayValue"] ?: @"";
        [events addObject:@{@"text": text, @"clock": clockText, @"type": typeText, @"message": @NO}];
    }

    if (events.count == 0) {
        id commentaryObject = json[@"commentary"];
        NSArray *commentary = [commentaryObject isKindOfClass:[NSArray class]] ? commentaryObject : @[];
        for (NSDictionary *entry in commentary) {
            if (![entry isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            NSString *text = entry[@"text"];
            if (![text isKindOfClass:[NSString class]]) {
                continue;
            }
            if ([text rangeOfString:@"Goal!"].location == NSNotFound &&
                [text rangeOfString:@"Own Goal"].location == NSNotFound) {
                continue;
            }
            id timeObject = entry[@"time"];
            NSDictionary *time = [timeObject isKindOfClass:[NSDictionary class]] ? timeObject : @{};
            [events addObject:@{@"text": text, @"clock": time[@"displayValue"] ?: @"", @"type": @"Goal", @"message": @NO}];
        }
    }

    if (events.count == 0) {
        [events addObject:@{@"text": @"No events yet.", @"clock": @"", @"type": @"", @"message": @YES}];
    }
    return events;
}

- (NSArray *)parseLineups:(NSDictionary *)json {
    NSMutableArray *lineups = [NSMutableArray array];
    id rostersObject = json[@"rosters"];
    NSArray *rosters = [rostersObject isKindOfClass:[NSArray class]] ? rostersObject : @[];

    for (NSDictionary *teamRoster in rosters) {
        if (![teamRoster isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        id teamObject = teamRoster[@"team"];
        NSDictionary *team = [teamObject isKindOfClass:[NSDictionary class]] ? teamObject : @{};
        id teamNameObject = team[@"displayName"];
        NSString *teamName = [teamNameObject isKindOfClass:[NSString class]] ? teamNameObject : @"";
        id formationObject = teamRoster[@"formation"];
        NSString *formation = [formationObject isKindOfClass:[NSString class]] ? formationObject : @"";

        id rosterObject = teamRoster[@"roster"];
        NSArray *players = [rosterObject isKindOfClass:[NSArray class]] ? rosterObject : @[];
        if (players.count == 0) {
            continue;
        }

        NSMutableArray *starters = [NSMutableArray array];
        NSMutableArray *subs = [NSMutableArray array];
        for (NSDictionary *player in players) {
            if (![player isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            id athleteObject = player[@"athlete"];
            NSDictionary *athlete = [athleteObject isKindOfClass:[NSDictionary class]] ? athleteObject : @{};
            id nameObject = athlete[@"displayName"];
            NSString *name = [nameObject isKindOfClass:[NSString class]] ? nameObject : @"";
            if (name.length == 0) {
                continue;
            }
            id shortNameObject = athlete[@"shortName"];
            NSString *shortName = [shortNameObject isKindOfClass:[NSString class]] ? shortNameObject : name;
            if (shortName.length == 0) {
                shortName = name;
            }
            id lastNameObject = athlete[@"lastName"];
            NSString *lastName = [lastNameObject isKindOfClass:[NSString class]] ? lastNameObject : @"";

            id athleteIdObject = athlete[@"id"];
            NSString *athleteId = [athleteIdObject isKindOfClass:[NSString class]] || [athleteIdObject isKindOfClass:[NSNumber class]]
                ? [athleteIdObject description] : @"";
            NSString *headshotURL = nil;
            id headshotObject = athlete[@"headshot"];
            if ([headshotObject isKindOfClass:[NSDictionary class]]) {
                id href = headshotObject[@"href"];
                if ([href isKindOfClass:[NSString class]]) {
                    headshotURL = href;
                }
            }
            if (!headshotURL && athleteId.length > 0) {
                headshotURL = [NSString stringWithFormat:@"https://a.espncdn.com/i/headshots/soccer/players/full/%@.png", athleteId];
            }

            id jerseyObject = player[@"jersey"];
            NSString *jersey = [jerseyObject isKindOfClass:[NSString class]] || [jerseyObject isKindOfClass:[NSNumber class]]
                ? [jerseyObject description] : @"";

            id positionObject = player[@"position"];
            NSString *position = @"";
            NSString *positionName = @"";
            if ([positionObject isKindOfClass:[NSDictionary class]]) {
                id abbreviation = positionObject[@"abbreviation"];
                id displayName = positionObject[@"displayName"];
                if ([abbreviation isKindOfClass:[NSString class]]) {
                    position = abbreviation;
                }
                if ([displayName isKindOfClass:[NSString class]]) {
                    positionName = displayName;
                }
            } else if ([positionObject isKindOfClass:[NSString class]]) {
                position = positionObject;
            }

            NSInteger place = [player[@"formationPlace"] integerValue];
            NSDictionary *entry = @{
                @"name": name,
                @"shortName": shortName,
                @"lastName": lastName,
                @"athleteId": athleteId,
                @"teamId": [team[@"id"] description] ?: @"",
                @"teamName": teamName,
                @"leagueSlug": self.match.leagueSlug.length ? self.match.leagueSlug : @"all",
                @"headshotURL": headshotURL ?: @"",
                @"jersey": jersey,
                @"position": position,
                @"positionName": positionName,
                @"place": @(place)
            };
            if ([player[@"starter"] boolValue]) {
                [starters addObject:entry];
            } else {
                [subs addObject:entry];
            }
        }

        if (starters.count == 0) {
            continue;
        }
        [lineups addObject:@{
            @"name": teamName,
            @"id": [team[@"id"] description] ?: @"",
            @"leagueSlug": self.match.leagueSlug.length ? self.match.leagueSlug : @"all",
            @"formation": formation,
            @"starters": starters,
            @"subs": subs
        }];
    }
    return lineups;
}

- (void)followTapped {
    if (self.match.homeId.length == 0 || self.match.awayId.length == 0) {
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"FutiOS"
                                                        message:@"This club cannot be followed yet."
                                                       delegate:nil
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
        [alert show];
        return;
    }
    UIActionSheet *sheet = [[UIActionSheet alloc] initWithTitle:@"Follow a club"
                                                       delegate:self
                                              cancelButtonTitle:@"Cancel"
                                         destructiveButtonTitle:nil
                                              otherButtonTitles:self.match.home ?: @"Home", self.match.away ?: @"Away", nil];
    [sheet showInView:self.view];
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (buttonIndex != 0 && buttonIndex != 1) {
        return;
    }
    BOOL home = buttonIndex == 0;
    NSString *clubId = home ? self.match.homeId : self.match.awayId;
    NSString *clubName = home ? self.match.home : self.match.away;
    if ([FTFollowStore isFollowing:clubId]) {
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"FutiOS"
                                                        message:[NSString stringWithFormat:@"Already following %@.", clubName]
                                                       delegate:nil
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
        [alert show];
        return;
    }
    [FTFollowStore follow:@{@"id": clubId, @"name": clubName ?: @"Club", @"slug": self.match.leagueSlug ?: @""}];
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Following"
                                                    message:[NSString stringWithFormat:@"%@ added to Follow.", clubName]
                                                   delegate:nil
                                          cancelButtonTitle:@"OK"
                                          otherButtonTitles:nil];
    [alert show];
}

- (NSDictionary *)selectedLineupTeam {
    if (self.lineups.count == 0) {
        return nil;
    }
    if (self.selectedLineup < 0 || self.selectedLineup >= (NSInteger)self.lineups.count) {
        self.selectedLineup = 0;
    }
    return self.lineups[self.selectedLineup];
}

- (NSDictionary *)sofaInfoForPlayer:(NSDictionary *)player {
    if (self.sofaPlayers.count == 0 || ![player isKindOfClass:[NSDictionary class]]) {
        return nil;
    }
    NSArray *candidates = @[player[@"name"] ?: @"", player[@"shortName"] ?: @"", player[@"lastName"] ?: @""];
    for (NSString *candidate in candidates) {
        NSString *key = [FTMatch normalizedName:candidate];
        if (key.length && self.sofaPlayers[key]) {
            return self.sofaPlayers[key];
        }
    }
    NSString *name = player[@"name"];
    if ([name isKindOfClass:[NSString class]]) {
        NSArray *parts = [name componentsSeparatedByString:@" "];
        if (parts.count > 1) {
            NSString *key = [FTMatch normalizedName:parts.lastObject];
            if (key.length && self.sofaPlayers[key]) {
                return self.sofaPlayers[key];
            }
        }
    }
    return nil;
}

- (NSString *)lineupSideForTeam:(NSDictionary *)team {
    NSString *name = team[@"name"];
    return [FTMatch name:name matchesName:self.match.home] ? @"HOME" : @"AWAY";
}

- (NSDictionary *)lineupRowInfoForRow:(NSInteger)row {
    NSInteger cursor = 0;
    for (NSUInteger i = 0; i < self.lineups.count; i++) {
        NSDictionary *team = self.lineups[i];
        if (![team isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSString *side = [self lineupSideForTeam:team];
        if (row == cursor) {
            return @{@"type": @"team", @"team": team, @"side": side};
        }
        cursor++;
        if (row == cursor) {
            return @{@"type": @"pitch", @"team": team, @"side": side};
        }
        cursor++;
        NSArray *subs = team[@"subs"];
        if (subs.count > 0) {
            if (row == cursor) {
                return @{@"type": @"subheader", @"team": team, @"side": side};
            }
            cursor++;
            if (row >= cursor && row < cursor + (NSInteger)subs.count) {
                return @{@"type": @"sub", @"team": team, @"side": side,
                         @"player": subs[row - cursor]};
            }
            cursor += (NSInteger)subs.count;
        }
    }
    return nil;
}

- (NSInteger)lineupRowCount {
    if (self.lineups.count == 0) {
        return 1;
    }
    NSInteger rows = 0;
    for (NSDictionary *team in self.lineups) {
        if (![team isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        rows += 2;
        NSArray *subs = team[@"subs"];
        if (subs.count > 0) {
            rows += 1 + (NSInteger)subs.count;
        }
    }
    return rows;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 4;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return self.events.count;
    if (section == 1) return [self lineupRowCount];
    if (section == 2) return self.stats.count;
    return self.infoRows.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"EVENTS";
    if (section == 1) return @"LINEUPS";
    if (section == 2) return self.stats.count ? @"STATS" : nil;
    return self.infoRows.count ? @"INFO" : nil;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    if ([self tableView:tableView numberOfRowsInSection:section] == 0) {
        return nil;
    }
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
    return [self tableView:tableView numberOfRowsInSection:section] ? 26 : 0.01;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        NSDictionary *event = self.events[indexPath.row];
        if ([event[@"message"] boolValue]) {
            return 40;
        }
        CGSize size = [event[@"text"] sizeWithFont:[FTTheme font:13]
                                constrainedToSize:CGSizeMake(tableView.bounds.size.width - 28, CGFLOAT_MAX)
                                    lineBreakMode:NSLineBreakByWordWrapping];
        return MAX(48, size.height + 26);
    }
    if (indexPath.section == 1) {
        if (self.lineups.count == 0) return 40;
        NSDictionary *info = [self lineupRowInfoForRow:indexPath.row];
        NSString *type = info[@"type"];
        if ([type isEqualToString:@"team"]) return 30;
        if ([type isEqualToString:@"pitch"]) return 430;
        if ([type isEqualToString:@"subheader"]) return 22;
        if ([type isEqualToString:@"sub"]) return 52;
        return 40;
    }
    if (indexPath.section == 2) return 30;
    return 34;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        NSDictionary *event = self.events[indexPath.row];
        if ([event[@"message"] boolValue]) {
            UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"eventMessage"];
            if (!cell) {
                cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"eventMessage"];
                cell.backgroundColor = [FTTheme cell];
                cell.contentView.backgroundColor = [FTTheme cell];
                cell.selectionStyle = UITableViewCellSelectionStyleNone;
                cell.textLabel.font = [FTTheme font:13];
                cell.textLabel.textColor = [FTTheme muted];
            }
            cell.textLabel.text = event[@"text"];
            return cell;
        }

        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"event"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"event"];
            cell.backgroundColor = [FTTheme cell];
            cell.contentView.backgroundColor = [FTTheme cell];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            cell.textLabel.numberOfLines = 3;
            cell.textLabel.font = [FTTheme font:13];
            cell.textLabel.textColor = [FTTheme text];
            cell.detailTextLabel.font = [FTTheme font:10];
            cell.detailTextLabel.textColor = [FTTheme muted];
        }
        cell.textLabel.text = event[@"text"];
        NSString *detail = [NSString stringWithFormat:@"%@ %@", event[@"clock"], event[@"type"]];
        cell.detailTextLabel.text = [detail stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        return cell;
    }

    if (indexPath.section == 1) {
        if (self.lineups.count == 0) {
            UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"lineupMessage"];
            if (!cell) {
                cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"lineupMessage"];
                cell.backgroundColor = [FTTheme cell];
                cell.contentView.backgroundColor = [FTTheme cell];
                cell.selectionStyle = UITableViewCellSelectionStyleNone;
                cell.textLabel.font = [FTTheme font:12];
                cell.textLabel.textColor = [FTTheme muted];
            }
            cell.textLabel.text = @"Lineups not available yet.";
            return cell;
        }

        NSDictionary *info = [self lineupRowInfoForRow:indexPath.row];
        NSString *type = info[@"type"];
        NSDictionary *team = info[@"team"];
        NSString *side = info[@"side"];

        if ([type isEqualToString:@"team"]) {
            UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"lineupTeamHeader"];
            if (!cell) {
                cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"lineupTeamHeader"];
                cell.backgroundColor = [FTTheme header];
                cell.contentView.backgroundColor = [FTTheme header];
                cell.selectionStyle = UITableViewCellSelectionStyleNone;
                cell.textLabel.font = [FTTheme boldFont:12];
                cell.textLabel.textColor = [UIColor whiteColor];
            }
            NSString *teamName = team[@"name"] ?: @"";
            NSString *formation = team[@"formation"] ?: @"";
            cell.textLabel.text = [NSString stringWithFormat:@"%@ · %@   %@", side, teamName, formation];
            return cell;
        }

        if ([type isEqualToString:@"pitch"]) {
            UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"lineupPitch"];
            if (!cell) {
                cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"lineupPitch"];
                cell.backgroundColor = [FTTheme background];
                cell.contentView.backgroundColor = [FTTheme background];
                cell.selectionStyle = UITableViewCellSelectionStyleNone;
                FTLineupPitchView *pitch = [[FTLineupPitchView alloc] initWithFrame:cell.contentView.bounds];
                pitch.tag = 77;
                pitch.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
                [cell.contentView addSubview:pitch];
            }
            FTLineupPitchView *pitch = (FTLineupPitchView *)[cell.contentView viewWithTag:77];
            pitch.frame = cell.contentView.bounds;
            [pitch configureWithTeam:team sofaPlayers:self.sofaPlayers];
            __weak FTMatchViewController *weakSelf = self;
            pitch.onPlayerTap = ^(NSDictionary *player) {
                [weakSelf openPlayer:player];
            };
            return cell;
        }

        if ([type isEqualToString:@"subheader"]) {
            UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"lineupSubheader"];
            if (!cell) {
                cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"lineupSubheader"];
                cell.backgroundColor = [FTTheme cell];
                cell.contentView.backgroundColor = [FTTheme cell];
                cell.selectionStyle = UITableViewCellSelectionStyleNone;
                cell.textLabel.font = [FTTheme boldFont:10];
                cell.textLabel.textColor = [FTTheme muted];
            }
            cell.textLabel.text = @"SUBSTITUTES";
            return cell;
        }

        NSDictionary *player = info[@"player"];
        FTLineupPlayerCell *cell = [tableView dequeueReusableCellWithIdentifier:@"lineupFace"];
        if (!cell) {
            cell = [[FTLineupPlayerCell alloc] initWithStyle:UITableViewCellStyleDefault
                                             reuseIdentifier:@"lineupFace"];
        }
        [cell configureWithPlayer:player sofaInfo:[self sofaInfoForPlayer:player]];
        return cell;
    }

    if (indexPath.section == 2) {
        FTStatCell *cell = [tableView dequeueReusableCellWithIdentifier:@"stat"];
        if (!cell) {
            cell = [[FTStatCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"stat"];
        }
        NSDictionary *row = self.stats[indexPath.row];
        [cell configureName:row[@"name"] home:row[@"home"] away:row[@"away"]];
        return cell;
    }

    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"info"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"info"];
        cell.backgroundColor = [FTTheme cell];
        cell.contentView.backgroundColor = [FTTheme cell];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.textLabel.font = [FTTheme font:12];
        cell.textLabel.textColor = [FTTheme muted];
        cell.detailTextLabel.font = [FTTheme font:12];
        cell.detailTextLabel.textColor = [FTTheme text];
    }
    NSDictionary *row = self.infoRows[indexPath.row];
    cell.textLabel.text = row[@"label"];
    cell.detailTextLabel.text = row[@"value"];
    return cell;
}


- (NSString *)sofaImageURLForPlayer:(NSDictionary *)player {
    NSDictionary *sofa = [self sofaInfoForPlayer:player];
    NSString *url = sofa[@"imageURL"];
    if ([url isKindOfClass:[NSString class]] && url.length) {
        return url;
    }
    id playerId = sofa[@"playerId"];
    if ([playerId isKindOfClass:[NSNumber class]] || [playerId isKindOfClass:[NSString class]]) {
        return [NSString stringWithFormat:@"https://img.sofascore.com/api/v1/player/%@/image",
                [playerId description]];
    }
    return nil;
}

- (void)openPlayer:(NSDictionary *)player {
    NSString *athleteId = player[@"athleteId"];
    if (![athleteId isKindOfClass:[NSString class]] || athleteId.length == 0) {
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"FutiOS"
                                                        message:@"This player does not have a profile yet."
                                                       delegate:nil
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
        [alert show];
        return;
    }
    NSMutableDictionary *profilePlayer = [player mutableCopy];
    NSString *sofaImageURL = [self sofaImageURLForPlayer:player];
    if (sofaImageURL.length) {
        profilePlayer[@"sofaImageURL"] = sofaImageURL;
    }
    FTPlayerViewController *controller = [[FTPlayerViewController alloc] initWithPlayer:profilePlayer];
    [self.navigationController pushViewController:controller animated:YES];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section != 1 || self.lineups.count == 0) {
        return;
    }
    NSDictionary *info = [self lineupRowInfoForRow:indexPath.row];
    if ([info[@"type"] isEqualToString:@"sub"]) {
        [self openPlayer:info[@"player"]];
    }
}

@end
