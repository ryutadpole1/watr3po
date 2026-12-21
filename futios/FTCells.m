#import "FTCells.h"
#import "FTTheme.h"

@interface FTMatchCell ()
@property (nonatomic, strong) UILabel *homeLabel;
@property (nonatomic, strong) UILabel *awayLabel;
@property (nonatomic, strong) UILabel *scoreLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@end

@implementation FTMatchCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [FTTheme cell];
        self.contentView.backgroundColor = [FTTheme cell];
        self.selectionStyle = UITableViewCellSelectionStyleGray;

        _homeLabel = [[UILabel alloc] init];
        _homeLabel.font = [FTTheme boldFont:15];
        _homeLabel.textColor = [FTTheme text];
        _homeLabel.backgroundColor = [UIColor clearColor];
        _homeLabel.adjustsFontSizeToFitWidth = YES;
        _homeLabel.minimumScaleFactor = 0.8;

        _awayLabel = [[UILabel alloc] init];
        _awayLabel.font = [FTTheme font:15];
        _awayLabel.textColor = [FTTheme text];
        _awayLabel.backgroundColor = [UIColor clearColor];
        _awayLabel.adjustsFontSizeToFitWidth = YES;
        _awayLabel.minimumScaleFactor = 0.8;

        _scoreLabel = [[UILabel alloc] init];
        _scoreLabel.font = [FTTheme boldFont:20];
        _scoreLabel.textColor = [FTTheme text];
        _scoreLabel.backgroundColor = [UIColor clearColor];
        _scoreLabel.textAlignment = NSTextAlignmentRight;
        _scoreLabel.adjustsFontSizeToFitWidth = YES;
        _scoreLabel.minimumScaleFactor = 0.7;

        _statusLabel = [[UILabel alloc] init];
        _statusLabel.font = [FTTheme font:10];
        _statusLabel.textColor = [FTTheme muted];
        _statusLabel.backgroundColor = [UIColor clearColor];
        _statusLabel.textAlignment = NSTextAlignmentRight;
        _statusLabel.adjustsFontSizeToFitWidth = YES;
        _statusLabel.minimumScaleFactor = 0.7;

        [self.contentView addSubview:_homeLabel];
        [self.contentView addSubview:_awayLabel];
        [self.contentView addSubview:_scoreLabel];
        [self.contentView addSubview:_statusLabel];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width;
    self.homeLabel.frame = CGRectMake(14, 9, width - 122, 20);
    self.awayLabel.frame = CGRectMake(14, 31, width - 122, 20);
    self.scoreLabel.frame = CGRectMake(width - 106, 7, 92, 27);
    self.statusLabel.frame = CGRectMake(width - 106, 35, 92, 16);
}

- (void)configureWithMatch:(FTMatch *)match {
    self.homeLabel.text = match.home ?: @"";
    self.awayLabel.text = match.away ?: @"";
    if ([match.state isEqualToString:@"pre"]) {
        self.scoreLabel.text = @"-";
    } else {
        self.scoreLabel.text = [NSString stringWithFormat:@"%@ - %@", match.homeScore ?: @"0", match.awayScore ?: @"0"];
    }
    self.statusLabel.text = [match displayStatus];
    self.statusLabel.textColor = match.live ? [FTTheme accent] : [FTTheme muted];
    if (match.live) {
        self.statusLabel.text = [NSString stringWithFormat:@"LIVE  %@", [match displayStatus]];
    }
}

@end

@interface FTStandingCell ()
@property (nonatomic, strong) UILabel *rankLabel;
@property (nonatomic, strong) UILabel *teamLabel;
@property (nonatomic, strong) UILabel *playedLabel;
@property (nonatomic, strong) UILabel *winsLabel;
@property (nonatomic, strong) UILabel *drawsLabel;
@property (nonatomic, strong) UILabel *lossesLabel;
@property (nonatomic, strong) UILabel *gdLabel;
@property (nonatomic, strong) UILabel *pointsLabel;
@end

@implementation FTStandingCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [FTTheme cell];
        self.contentView.backgroundColor = [FTTheme cell];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        _rankLabel = [self numericLabel];
        _teamLabel = [[UILabel alloc] init];
        _teamLabel.font = [FTTheme boldFont:12];
        _teamLabel.textColor = [FTTheme text];
        _teamLabel.backgroundColor = [UIColor clearColor];
        _teamLabel.adjustsFontSizeToFitWidth = YES;
        _teamLabel.minimumScaleFactor = 0.7;
        _playedLabel = [self numericLabel];
        _winsLabel = [self numericLabel];
        _drawsLabel = [self numericLabel];
        _lossesLabel = [self numericLabel];
        _gdLabel = [self numericLabel];
        _pointsLabel = [self numericLabel];
        _pointsLabel.font = [FTTheme boldFont:13];
        _pointsLabel.textColor = [FTTheme text];

        for (UILabel *label in @[_rankLabel, _teamLabel, _playedLabel, _winsLabel, _drawsLabel, _lossesLabel, _gdLabel, _pointsLabel]) {
            [self.contentView addSubview:label];
        }
    }
    return self;
}

- (UILabel *)numericLabel {
    UILabel *label = [[UILabel alloc] init];
    label.font = [FTTheme font:12];
    label.textColor = [FTTheme muted];
    label.backgroundColor = [UIColor clearColor];
    label.textAlignment = NSTextAlignmentCenter;
    label.adjustsFontSizeToFitWidth = YES;
    label.minimumScaleFactor = 0.7;
    return label;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width;
    self.rankLabel.frame = CGRectMake(4, 0, 24, self.contentView.bounds.size.height);
    self.teamLabel.frame = CGRectMake(30, 0, width - 30 - 168, self.contentView.bounds.size.height);
    self.playedLabel.frame = CGRectMake(width - 168, 0, 28, self.contentView.bounds.size.height);
    self.winsLabel.frame = CGRectMake(width - 140, 0, 28, self.contentView.bounds.size.height);
    self.drawsLabel.frame = CGRectMake(width - 112, 0, 28, self.contentView.bounds.size.height);
    self.lossesLabel.frame = CGRectMake(width - 84, 0, 28, self.contentView.bounds.size.height);
    self.gdLabel.frame = CGRectMake(width - 56, 0, 28, self.contentView.bounds.size.height);
    self.pointsLabel.frame = CGRectMake(width - 28, 0, 28, self.contentView.bounds.size.height);
}

- (void)configureWithStanding:(FTStanding *)standing {
    [self configureWithStanding:standing highlighted:NO];
}

- (void)configureWithStanding:(FTStanding *)standing highlighted:(BOOL)highlighted {
    self.rankLabel.text = [NSString stringWithFormat:@"%ld", (long)standing.rank];
    self.teamLabel.text = standing.team;
    self.playedLabel.text = standing.played;
    self.winsLabel.text = standing.wins;
    self.drawsLabel.text = standing.draws;
    self.lossesLabel.text = standing.losses;
    self.gdLabel.text = standing.goalDiff;
    self.pointsLabel.text = standing.points;
    self.backgroundColor = highlighted ? [FTTheme header] : [FTTheme cell];
    self.contentView.backgroundColor = highlighted ? [FTTheme header] : [FTTheme cell];
    self.teamLabel.textColor = highlighted ? [FTTheme accent] : [FTTheme text];
    self.pointsLabel.textColor = highlighted ? [FTTheme accent] : [FTTheme text];
}

@end

@interface FTStatCell ()
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *homeLabel;
@property (nonatomic, strong) UILabel *awayLabel;
@end

@implementation FTStatCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [FTTheme cell];
        self.contentView.backgroundColor = [FTTheme cell];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        _nameLabel = [[UILabel alloc] init];
        _nameLabel.font = [FTTheme font:13];
        _nameLabel.textColor = [FTTheme muted];
        _nameLabel.backgroundColor = [UIColor clearColor];

        _homeLabel = [[UILabel alloc] init];
        _homeLabel.font = [FTTheme boldFont:13];
        _homeLabel.textColor = [FTTheme text];
        _homeLabel.backgroundColor = [UIColor clearColor];
        _homeLabel.textAlignment = NSTextAlignmentCenter;

        _awayLabel = [[UILabel alloc] init];
        _awayLabel.font = [FTTheme font:13];
        _awayLabel.textColor = [FTTheme text];
        _awayLabel.backgroundColor = [UIColor clearColor];
        _awayLabel.textAlignment = NSTextAlignmentCenter;

        [self.contentView addSubview:_nameLabel];
        [self.contentView addSubview:_homeLabel];
        [self.contentView addSubview:_awayLabel];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width;
    self.nameLabel.frame = CGRectMake(14, 0, width - 164, self.contentView.bounds.size.height);
    self.homeLabel.frame = CGRectMake(width - 150, 0, 64, self.contentView.bounds.size.height);
    self.awayLabel.frame = CGRectMake(width - 78, 0, 64, self.contentView.bounds.size.height);
}

- (void)configureName:(NSString *)name home:(NSString *)home away:(NSString *)away {
    self.nameLabel.text = name;
    self.homeLabel.text = home;
    self.awayLabel.text = away;
}

@end

@implementation FTStandingsHeaderView

- (id)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [FTTheme header];
        NSArray *titles = @[@"#", @"Team", @"P", @"W", @"D", @"L", @"GD", @"Pts"];
        for (NSString *title in titles) {
            UILabel *label = [[UILabel alloc] init];
            label.text = title;
            label.font = [FTTheme boldFont:10];
            label.textColor = [FTTheme muted];
            label.backgroundColor = [UIColor clearColor];
            label.textAlignment = [title isEqualToString:@"Team"] ? NSTextAlignmentLeft : NSTextAlignmentCenter;
            [self addSubview:label];
        }
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width;
    CGFloat height = self.bounds.size.height;
    NSArray *frames = @[
        [NSValue valueWithCGRect:CGRectMake(4, 0, 24, height)],
        [NSValue valueWithCGRect:CGRectMake(30, 0, width - 30 - 168, height)],
        [NSValue valueWithCGRect:CGRectMake(width - 168, 0, 28, height)],
        [NSValue valueWithCGRect:CGRectMake(width - 140, 0, 28, height)],
        [NSValue valueWithCGRect:CGRectMake(width - 112, 0, 28, height)],
        [NSValue valueWithCGRect:CGRectMake(width - 84, 0, 28, height)],
        [NSValue valueWithCGRect:CGRectMake(width - 56, 0, 28, height)],
        [NSValue valueWithCGRect:CGRectMake(width - 28, 0, 28, height)]
    ];
    NSInteger index = 0;
    for (UIView *view in self.subviews) {
        if ([view isKindOfClass:[UILabel class]]) {
            view.frame = [frames[index] CGRectValue];
            index++;
        }
    }
}

@end

@interface FTNewsCell ()
@property (nonatomic, strong) UILabel *headlineLabel;
@property (nonatomic, strong) UILabel *summaryLabel;
@property (nonatomic, strong) UILabel *metaLabel;
@end

@implementation FTNewsCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [FTTheme cell];
        self.contentView.backgroundColor = [FTTheme cell];
        self.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        UIView *selected = [[UIView alloc] init];
        selected.backgroundColor = [FTTheme header];
        self.selectedBackgroundView = selected;

        _headlineLabel = [[UILabel alloc] init];
        _headlineLabel.font = [FTTheme boldFont:14];
        _headlineLabel.textColor = [FTTheme text];
        _headlineLabel.backgroundColor = [UIColor clearColor];
        _headlineLabel.numberOfLines = 2;

        _summaryLabel = [[UILabel alloc] init];
        _summaryLabel.font = [FTTheme font:11];
        _summaryLabel.textColor = [FTTheme muted];
        _summaryLabel.backgroundColor = [UIColor clearColor];
        _summaryLabel.numberOfLines = 2;

        _metaLabel = [[UILabel alloc] init];
        _metaLabel.font = [FTTheme font:9];
        _metaLabel.textColor = [FTTheme barTint];
        _metaLabel.backgroundColor = [UIColor clearColor];
        _metaLabel.adjustsFontSizeToFitWidth = YES;
        _metaLabel.minimumScaleFactor = 0.8;

        [self.contentView addSubview:_headlineLabel];
        [self.contentView addSubview:_summaryLabel];
        [self.contentView addSubview:_metaLabel];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width;
    self.headlineLabel.frame = CGRectMake(14, 8, width - 44, 38);
    self.summaryLabel.frame = CGRectMake(14, 48, width - 44, 30);
    self.metaLabel.frame = CGRectMake(14, 80, width - 44, 14);
}

- (void)configureWithArticle:(NSDictionary *)article {
    self.headlineLabel.text = article[@"headline"];
    self.summaryLabel.text = article[@"summary"];
    self.metaLabel.text = article[@"meta"];
}

@end
