#import "FTPlayerViewController.h"
#import "FTClient.h"
#import "FTTheme.h"
#import "FTImageLoader.h"
#import "FTMatch.h"
#import <QuartzCore/QuartzCore.h>

typedef enum {
    FTPlayerSectionHeader = 0,
    FTPlayerSectionInfo,
    FTPlayerSectionStats,
    FTPlayerSectionCareer,
    FTPlayerSectionMatches,
    FTPlayerSectionCount
} FTPlayerSection;

@interface FTPlayerHeaderCell : UITableViewCell
@property (nonatomic, strong) UIImageView *faceView;
@property (nonatomic, strong) UILabel *initialsLabel;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, copy) NSString *faceKey;
- (void)configureWithPlayer:(NSDictionary *)player athlete:(NSDictionary *)athlete;
@end

@implementation FTPlayerHeaderCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [FTTheme cell];
        self.contentView.backgroundColor = [FTTheme cell];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        _faceView = [[UIImageView alloc] initWithFrame:CGRectMake(16, 12, 68, 68)];
        _faceView.contentMode = UIViewContentModeScaleAspectFill;
        _faceView.clipsToBounds = YES;
        _faceView.layer.cornerRadius = 34.0;
        _faceView.layer.borderWidth = 1.0;
        _faceView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.25].CGColor;
        _faceView.backgroundColor = [FTTheme header];
        [self.contentView addSubview:_faceView];

        _initialsLabel = [[UILabel alloc] initWithFrame:_faceView.bounds];
        _initialsLabel.backgroundColor = [UIColor clearColor];
        _initialsLabel.textColor = [UIColor whiteColor];
        _initialsLabel.font = [FTTheme boldFont:22];
        _initialsLabel.textAlignment = NSTextAlignmentCenter;
        [_faceView addSubview:_initialsLabel];

        _nameLabel = [[UILabel alloc] initWithFrame:CGRectMake(98, 18, self.contentView.bounds.size.width - 114, 30)];
        _nameLabel.backgroundColor = [UIColor clearColor];
        _nameLabel.textColor = [FTTheme text];
        _nameLabel.font = [FTTheme boldFont:21];
        _nameLabel.adjustsFontSizeToFitWidth = YES;
        _nameLabel.minimumScaleFactor = 0.7;
        [self.contentView addSubview:_nameLabel];

        _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(98, 50, self.contentView.bounds.size.width - 114, 20)];
        _subtitleLabel.backgroundColor = [UIColor clearColor];
        _subtitleLabel.textColor = [FTTheme muted];
        _subtitleLabel.font = [FTTheme font:12];
        [self.contentView addSubview:_subtitleLabel];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width;
    self.faceView.frame = CGRectMake(16, 12, 68, 68);
    self.initialsLabel.frame = self.faceView.bounds;
    self.nameLabel.frame = CGRectMake(98, 18, width - 114, 30);
    self.subtitleLabel.frame = CGRectMake(98, 50, width - 114, 20);
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.faceKey = nil;
    self.faceView.image = nil;
    self.initialsLabel.hidden = NO;
}

- (void)configureWithPlayer:(NSDictionary *)player athlete:(NSDictionary *)athlete {
    NSString *name = athlete[@"displayName"];
    if (![name isKindOfClass:[NSString class]] || name.length == 0) {
        name = player[@"name"];
    }
    if (![name isKindOfClass:[NSString class]]) {
        name = @"";
    }
    self.nameLabel.text = name;

    NSMutableArray *parts = [NSMutableArray array];
    id teamObject = athlete[@"team"];
    NSDictionary *team = [teamObject isKindOfClass:[NSDictionary class]] ? teamObject : @{};
    NSString *teamName = team[@"displayName"];
    if (![teamName isKindOfClass:[NSString class]] || teamName.length == 0) {
        teamName = player[@"teamName"];
    }
    if ([teamName isKindOfClass:[NSString class]] && teamName.length) {
        [parts addObject:teamName];
    }
    id positionObject = athlete[@"position"];
    NSDictionary *position = [positionObject isKindOfClass:[NSDictionary class]] ? positionObject : @{};
    NSString *positionName = position[@"displayName"];
    if (![positionName isKindOfClass:[NSString class]] || positionName.length == 0) {
        positionName = player[@"positionName"];
    }
    if ([positionName isKindOfClass:[NSString class]] && positionName.length) {
        [parts addObject:positionName];
    }
    NSString *jersey = athlete[@"jersey"];
    if (![jersey isKindOfClass:[NSString class]] || jersey.length == 0) {
        jersey = player[@"jersey"];
    }
    if ([jersey isKindOfClass:[NSString class]] && jersey.length) {
        [parts addObject:[NSString stringWithFormat:@"#%@", jersey]];
    }
    self.subtitleLabel.text = [parts componentsJoinedByString:@" · "];

    NSArray *words = [name componentsSeparatedByString:@" "];
    NSMutableString *initials = [NSMutableString string];
    for (NSString *word in words) {
        if (word.length > 0 && initials.length < 2) {
            [initials appendString:[[word substringToIndex:1] uppercaseString]];
        }
    }
    self.initialsLabel.text = initials.length ? initials : @"?";

    NSUInteger hash = labs((long)[name hash]);
    CGFloat hue = (CGFloat)(hash % 360) / 360.0;
    self.faceView.backgroundColor = [UIColor colorWithHue:hue saturation:0.42 brightness:0.52 alpha:1.0];

    NSString *faceURL = player[@"sofaImageURL"];
    if (![faceURL isKindOfClass:[NSString class]] || faceURL.length == 0) {
        faceURL = player[@"headshotURL"];
    }
    self.faceKey = name;
    self.faceView.image = nil;
    self.initialsLabel.hidden = NO;
    __weak FTPlayerHeaderCell *weakSelf = self;
    [FTImageLoader loadPlayerImageForName:name faceURL:faceURL completion:^(UIImage *image) {
        FTPlayerHeaderCell *strongSelf = weakSelf;
        if (!strongSelf || ![strongSelf.faceKey isEqualToString:name] || !image) {
            return;
        }
        strongSelf.faceView.image = image;
        strongSelf.initialsLabel.hidden = YES;
    }];
}

@end

@interface FTPlayerViewController ()
@property (nonatomic, strong) NSDictionary *player;
@property (nonatomic, strong) NSDictionary *profile;
@property (nonatomic, strong) NSDictionary *overview;
@property (nonatomic, strong) NSDictionary *bio;
@property (nonatomic, strong) NSDictionary *gamelog;
@property (nonatomic, strong) NSArray *infoRows;
@property (nonatomic, strong) NSArray *statRows;
@property (nonatomic, strong) NSArray *careerRows;
@property (nonatomic, strong) NSArray *matchRows;
@property (nonatomic, assign) BOOL loading;
@end

@implementation FTPlayerViewController

- (id)initWithPlayer:(NSDictionary *)player {
    self = [super initWithStyle:UITableViewStylePlain];
    if (self) {
        _player = player;
        _infoRows = @[];
        _statRows = @[];
        _careerRows = @[];
        _matchRows = @[];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = self.player[@"shortName"] ?: self.player[@"name"] ?: @"Player";
    [FTTheme styleTableView:self.tableView];
    self.tableView.rowHeight = 36;
    self.tableView.separatorColor = [FTTheme header];

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [UIColor whiteColor];
    [self.refreshControl addTarget:self action:@selector(load) forControlEvents:UIControlEventValueChanged];

    [self load];
}

- (void)load {
    NSString *athleteId = self.player[@"athleteId"];
    if (![athleteId isKindOfClass:[NSString class]] || athleteId.length == 0) {
        [self showMessage:@"Player profile is not available for this player."];
        [self.refreshControl endRefreshing];
        return;
    }
    if (self.loading) {
        [self.refreshControl endRefreshing];
        return;
    }
    self.loading = YES;

    dispatch_group_t group = dispatch_group_create();
    dispatch_group_enter(group);
    [[FTClient sharedClient] fetchPlayerProfileForId:athleteId completion:^(id json, NSError *error) {
        if ([json isKindOfClass:[NSDictionary class]]) self.profile = json;
        dispatch_group_leave(group);
    }];
    dispatch_group_enter(group);
    [[FTClient sharedClient] fetchPlayerOverviewForId:athleteId completion:^(id json, NSError *error) {
        if ([json isKindOfClass:[NSDictionary class]]) self.overview = json;
        dispatch_group_leave(group);
    }];
    dispatch_group_enter(group);
    [[FTClient sharedClient] fetchPlayerBioForId:athleteId completion:^(id json, NSError *error) {
        if ([json isKindOfClass:[NSDictionary class]]) self.bio = json;
        dispatch_group_leave(group);
    }];
    dispatch_group_enter(group);
    [[FTClient sharedClient] fetchPlayerGamelogForId:athleteId completion:^(id json, NSError *error) {
        if ([json isKindOfClass:[NSDictionary class]]) self.gamelog = json;
        dispatch_group_leave(group);
    }];

    dispatch_group_notify(group, dispatch_get_main_queue(), ^{
        self.loading = NO;
        [self.refreshControl endRefreshing];
        [self parse];
        [self.tableView reloadData];
        if (!self.profile && !self.overview && !self.bio && !self.gamelog) {
            [self showMessage:@"Could not load this player's profile. Pull down to try again."];
        }
    });
}

- (void)showMessage:(NSString *)text {
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"FutiOS"
                                                    message:text
                                                   delegate:nil
                                          cancelButtonTitle:@"OK"
                                          otherButtonTitles:nil];
    [alert show];
}

- (NSString *)displayValueForStat:(NSDictionary *)stat {
    id displayValue = stat[@"displayValue"];
    if ([displayValue isKindOfClass:[NSString class]] && [displayValue length]) {
        return displayValue;
    }
    id value = stat[@"value"];
    if ([value isKindOfClass:[NSNumber class]]) {
        double number = [value doubleValue];
        if (number == floor(number)) {
            return [NSString stringWithFormat:@"%.0f", number];
        }
        return [NSString stringWithFormat:@"%.2f", number];
    }
    return @"–";
}

- (void)parse {
    NSDictionary *athlete = self.profile[@"athlete"];
    if (![athlete isKindOfClass:[NSDictionary class]]) {
        athlete = @{};
    }

    NSMutableArray *info = [NSMutableArray array];
    void (^addInfo)(NSString *, id) = ^(NSString *label, id value) {
        NSString *text = nil;
        if ([value isKindOfClass:[NSString class]]) {
            text = value;
        } else if ([value isKindOfClass:[NSNumber class]]) {
            text = [value description];
        }
        if (text.length) {
            [info addObject:@{@"label": label, @"value": text}];
        }
    };
    id teamObject = athlete[@"team"];
    NSDictionary *team = [teamObject isKindOfClass:[NSDictionary class]] ? teamObject : @{};
    addInfo(@"Team", team[@"displayName"]);
    id positionObject = athlete[@"position"];
    NSDictionary *position = [positionObject isKindOfClass:[NSDictionary class]] ? positionObject : @{};
    addInfo(@"Position", position[@"displayName"]);
    addInfo(@"Jersey", athlete[@"jersey"]);
    addInfo(@"Age", athlete[@"age"]);
    addInfo(@"Date of birth", athlete[@"displayDOB"]);
    addInfo(@"Height", athlete[@"displayHeight"]);
    addInfo(@"Weight", athlete[@"displayWeight"]);
    addInfo(@"Nationality", athlete[@"citizenship"]);
    self.infoRows = info;

    NSMutableArray *stats = [NSMutableArray array];
    id summaryObject = athlete[@"statsSummary"];
    NSDictionary *summary = [summaryObject isKindOfClass:[NSDictionary class]] ? summaryObject : @{};
    NSArray *summaryStats = summary[@"statistics"];
    if ([summaryStats isKindOfClass:[NSArray class]]) {
        for (NSDictionary *stat in summaryStats) {
            if (![stat isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            NSString *label = stat[@"displayName"];
            if (![label isKindOfClass:[NSString class]] || label.length == 0) {
                label = stat[@"shortDisplayName"];
            }
            NSString *value = [self displayValueForStat:stat];
            if (label.length && value.length) {
                [stats addObject:@{@"label": label, @"value": value}];
            }
        }
    }
    if (stats.count == 0) {
        id statisticsObject = self.overview[@"statistics"];
        NSDictionary *statistics = [statisticsObject isKindOfClass:[NSDictionary class]] ? statisticsObject : @{};
        NSArray *labels = statistics[@"labels"];
        NSArray *displayNames = statistics[@"displayNames"];
        NSArray *splits = statistics[@"splits"];
        id splitObject = ([splits isKindOfClass:[NSArray class]] && splits.count) ? splits[0] : nil;
        NSDictionary *split = [splitObject isKindOfClass:[NSDictionary class]] ? splitObject : @{};
        NSArray *values = split[@"stats"];
        if ([values isKindOfClass:[NSArray class]]) {
            for (NSUInteger i = 0; i < values.count; i++) {
                NSString *label = (i < displayNames.count) ? displayNames[i] : (i < labels.count ? labels[i] : nil);
                id value = values[i];
                if ([label isKindOfClass:[NSString class]] && label.length) {
                    [stats addObject:@{@"label": label, @"value": [value description] ?: @"–"}];
                }
            }
        }
    }
    self.statRows = stats;

    NSMutableArray *career = [NSMutableArray array];
    NSArray *history = self.bio[@"teamHistory"];
    if ([history isKindOfClass:[NSArray class]]) {
        for (NSDictionary *club in history) {
            if (![club isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            NSString *name = club[@"displayName"];
            NSString *seasons = club[@"seasons"];
            if ([name isKindOfClass:[NSString class]] && name.length) {
                [career addObject:@{@"name": name, @"seasons": [seasons isKindOfClass:[NSString class]] ? seasons : @""}];
            }
        }
    }
    self.careerRows = career;

    NSMutableArray *matches = [NSMutableArray array];
    id eventsObject = self.gamelog[@"events"];
    NSDictionary *events = [eventsObject isKindOfClass:[NSDictionary class]] ? eventsObject : @{};
    NSArray *seasonTypes = self.gamelog[@"seasonTypes"];
    NSMutableSet *seen = [NSMutableSet set];
    if ([seasonTypes isKindOfClass:[NSArray class]]) {
        for (id seasonTypeObject in seasonTypes) {
            if (![seasonTypeObject isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            NSDictionary *seasonType = seasonTypeObject;
            NSArray *categories = seasonType[@"categories"];
            if (![categories isKindOfClass:[NSArray class]]) {
                continue;
            }
            for (id categoryObject in categories) {
                if (![categoryObject isKindOfClass:[NSDictionary class]]) {
                    continue;
                }
                NSDictionary *category = categoryObject;
                NSArray *categoryEvents = category[@"events"];
                if (![categoryEvents isKindOfClass:[NSArray class]]) {
                    continue;
                }
                for (id categoryEventObject in categoryEvents) {
                    if (![categoryEventObject isKindOfClass:[NSDictionary class]]) {
                        continue;
                    }
                    NSDictionary *categoryEvent = categoryEventObject;
                    NSString *eventId = [categoryEvent[@"eventId"] description];
                    NSDictionary *event = eventId ? events[eventId] : nil;
                    if (![event isKindOfClass:[NSDictionary class]] || [seen containsObject:eventId]) {
                        continue;
                    }
                    [seen addObject:eventId];
                    id opponentObject = event[@"opponent"];
                    NSDictionary *opponentInfo = [opponentObject isKindOfClass:[NSDictionary class]] ? opponentObject : @{};
                    NSString *opponent = opponentInfo[@"displayName"];
                    NSString *score = event[@"score"];
                    NSString *result = event[@"gameResult"];
                    NSString *date = event[@"gameDate"];
                    NSString *league = event[@"leagueAbbreviation"];
                    if (![opponent isKindOfClass:[NSString class]] || opponent.length == 0) {
                        continue;
                    }
                    id atVsObject = event[@"atVs"];
                    NSString *atVs = ([atVsObject isKindOfClass:[NSString class]] && [atVsObject isEqualToString:@"@"]) ? @"at" : @"vs";
                    NSString *title = [NSString stringWithFormat:@"%@ %@ %@ %@",
                                       [result isKindOfClass:[NSString class]] ? result : @"",
                                       [score isKindOfClass:[NSString class]] ? score : @"",
                                       atVs, opponent];
                    NSMutableArray *parts = [NSMutableArray array];
                    NSString *dateText = [self shortDate:date];
                    if (dateText.length) [parts addObject:dateText];
                    if ([league isKindOfClass:[NSString class]] && league.length) [parts addObject:league];
                    [matches addObject:@{
                        @"title": [title stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]],
                        @"detail": [parts componentsJoinedByString:@" · "],
                        @"date": [date isKindOfClass:[NSString class]] ? date : @""
                    }];
                }
            }
        }
    }
    [matches sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [b[@"date"] compare:a[@"date"]];
    }];
    if (matches.count > 12) {
        matches = [[matches subarrayWithRange:NSMakeRange(0, 12)] mutableCopy];
    }
    self.matchRows = matches;

    self.tableView.backgroundView = nil;
}

- (NSString *)shortDate:(NSString *)dateString {
    if (![dateString isKindOfClass:[NSString class]] || dateString.length == 0) {
        return @"";
    }
    NSDateFormatter *parser = [[NSDateFormatter alloc] init];
    parser.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
    parser.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
    parser.dateFormat = @"yyyy-MM-dd";
    NSDate *date = [parser dateFromString:[dateString substringToIndex:MIN((NSUInteger)10, dateString.length)]];
    if (!date) {
        return @"";
    }
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.dateFormat = @"d MMM yyyy";
    return [formatter stringFromDate:date];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return FTPlayerSectionCount;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == FTPlayerSectionHeader) return 1;
    if (section == FTPlayerSectionInfo) return self.infoRows.count;
    if (section == FTPlayerSectionStats) return self.statRows.count;
    if (section == FTPlayerSectionCareer) return self.careerRows.count;
    return self.matchRows.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == FTPlayerSectionInfo) return self.infoRows.count ? @"INFO" : nil;
    if (section == FTPlayerSectionStats) return self.statRows.count ? @"STATS" : nil;
    if (section == FTPlayerSectionCareer) return self.careerRows.count ? @"CAREER" : nil;
    if (section == FTPlayerSectionMatches) return self.matchRows.count ? @"RECENT MATCHES" : nil;
    return nil;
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

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == FTPlayerSectionHeader) return 92;
    if (indexPath.section == FTPlayerSectionCareer) return 50;
    if (indexPath.section == FTPlayerSectionMatches) return 56;
    return 34;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == FTPlayerSectionHeader) {
        FTPlayerHeaderCell *cell = [tableView dequeueReusableCellWithIdentifier:@"playerHeader"];
        if (!cell) {
            cell = [[FTPlayerHeaderCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"playerHeader"];
        }
        NSDictionary *athlete = self.profile[@"athlete"];
        if (![athlete isKindOfClass:[NSDictionary class]]) {
            athlete = @{};
        }
        [cell configureWithPlayer:self.player athlete:athlete];
        return cell;
    }

    if (indexPath.section == FTPlayerSectionInfo) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"playerInfo"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"playerInfo"];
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

    if (indexPath.section == FTPlayerSectionStats) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"playerStat"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"playerStat"];
            cell.backgroundColor = [FTTheme cell];
            cell.contentView.backgroundColor = [FTTheme cell];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            cell.textLabel.font = [FTTheme font:12];
            cell.textLabel.textColor = [FTTheme text];
            cell.detailTextLabel.font = [FTTheme boldFont:12];
            cell.detailTextLabel.textColor = [FTTheme accent];
        }
        NSDictionary *row = self.statRows[indexPath.row];
        cell.textLabel.text = row[@"label"];
        cell.detailTextLabel.text = row[@"value"];
        return cell;
    }

    if (indexPath.section == FTPlayerSectionCareer) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"playerCareer"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"playerCareer"];
            cell.backgroundColor = [FTTheme cell];
            cell.contentView.backgroundColor = [FTTheme cell];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            cell.textLabel.font = [FTTheme font:13];
            cell.textLabel.textColor = [FTTheme text];
            cell.detailTextLabel.font = [FTTheme font:10];
            cell.detailTextLabel.textColor = [FTTheme muted];
        }
        NSDictionary *row = self.careerRows[indexPath.row];
        cell.textLabel.text = row[@"name"];
        cell.detailTextLabel.text = row[@"seasons"];
        return cell;
    }

    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"playerMatch"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"playerMatch"];
        cell.backgroundColor = [FTTheme cell];
        cell.contentView.backgroundColor = [FTTheme cell];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.textLabel.font = [FTTheme font:12];
        cell.textLabel.textColor = [FTTheme text];
        cell.detailTextLabel.font = [FTTheme font:10];
        cell.detailTextLabel.textColor = [FTTheme muted];
    }
    NSDictionary *row = self.matchRows[indexPath.row];
    cell.textLabel.text = row[@"title"];
    cell.detailTextLabel.text = row[@"detail"];
    return cell;
}

@end
