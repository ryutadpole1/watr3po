#import "FTLineupView.h"
#import "FTTheme.h"
#import "FTImageLoader.h"
#import "FTMatch.h"
#import <QuartzCore/QuartzCore.h>

static NSString *FTPlayerPosition(NSDictionary *player) {
    NSString *position = player[@"position"];
    return [position isKindOfClass:[NSString class]] ? [position uppercaseString] : @"";
}

static NSString *FTPlayerPositionName(NSDictionary *player) {
    NSString *name = player[@"positionName"];
    return [name isKindOfClass:[NSString class]] ? [name uppercaseString] : @"";
}

static NSInteger FTSideRank(NSDictionary *player) {
    NSString *position = FTPlayerPosition(player);
    NSString *name = FTPlayerPositionName(player);
    if ([position hasPrefix:@"L"] || [name rangeOfString:@"LEFT BACK"].location != NSNotFound) {
        return 0;
    }
    if ([position hasPrefix:@"R"] || [name rangeOfString:@"RIGHT BACK"].location != NSNotFound) {
        return 4;
    }
    if ([position hasSuffix:@"-L"] || [position rangeOfString:@"-L"].location != NSNotFound ||
        [name rangeOfString:@"LEFT"].location != NSNotFound) {
        return 1;
    }
    if ([position hasSuffix:@"-R"] || [position rangeOfString:@"-R"].location != NSNotFound ||
        [name rangeOfString:@"RIGHT"].location != NSNotFound) {
        return 3;
    }
    return 2;
}

static NSInteger FTMidRank(NSDictionary *player) {
    NSString *position = FTPlayerPosition(player);
    NSString *name = FTPlayerPositionName(player);
    if ([position rangeOfString:@"DM"].location != NSNotFound ||
        [name rangeOfString:@"DEFENSIVE"].location != NSNotFound) {
        return 0;
    }
    if ([position rangeOfString:@"AM"].location != NSNotFound ||
        [name rangeOfString:@"ATTACKING"].location != NSNotFound) {
        return 2;
    }
    return 1;
}

static NSInteger FTPlace(NSDictionary *player) {
    id place = player[@"place"];
    return [place isKindOfClass:[NSNumber class]] ? [place integerValue] : 0;
}

static NSArray *FTSortedBySide(NSArray *players) {
    return [players sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        NSInteger sideA = FTSideRank(a);
        NSInteger sideB = FTSideRank(b);
        if (sideA != sideB) {
            return sideA < sideB ? NSOrderedAscending : NSOrderedDescending;
        }
        NSInteger placeA = FTPlace(a);
        NSInteger placeB = FTPlace(b);
        if (placeA != placeB) {
            return placeA < placeB ? NSOrderedAscending : NSOrderedDescending;
        }
        return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]];
    }];
}

#pragma mark - Selector

@interface FTLineupSelectorCell ()
@property (nonatomic, strong, readwrite) UISegmentedControl *segments;
@property (nonatomic, copy) void (^onChange)(NSInteger index);
@end

@implementation FTLineupSelectorCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [FTTheme header];
        self.contentView.backgroundColor = [FTTheme header];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        _segments = [[UISegmentedControl alloc] initWithItems:@[@"Home", @"Away"]];
        _segments.segmentedControlStyle = UISegmentedControlStyleBar;
        _segments.tintColor = [FTTheme bar];
        [_segments setTitleTextAttributes:@{UITextAttributeTextColor: [UIColor whiteColor]}
                                 forState:UIControlStateNormal];
        [_segments setTitleTextAttributes:@{UITextAttributeTextColor: [UIColor whiteColor]}
                                 forState:UIControlStateSelected];
        [_segments addTarget:self action:@selector(selectionChanged:) forControlEvents:UIControlEventValueChanged];
        [self.contentView addSubview:_segments];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width;
    self.segments.frame = CGRectMake(14, 7, width - 28, 30);
}

- (void)configureWithSelected:(NSInteger)selected onChange:(void (^)(NSInteger))onChange {
    self.segments.selectedSegmentIndex = MAX(0, MIN(selected, 1));
    self.onChange = onChange;
}

- (void)selectionChanged:(UISegmentedControl *)sender {
    if (self.onChange) {
        self.onChange(sender.selectedSegmentIndex);
    }
}

@end

#pragma mark - Pitch

@interface FTLineupPitchView ()
@property (nonatomic, strong) NSDictionary *team;
@property (nonatomic, strong) NSDictionary *sofaPlayers;
@property (nonatomic, strong) NSMutableArray *hitTargets;
@end

@implementation FTLineupPitchView

- (id)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [FTTheme background];
        self.opaque = YES;
        self.hitTargets = [NSMutableArray array];
    }
    return self;
}

- (void)configureWithTeam:(NSDictionary *)team {
    [self configureWithTeam:team sofaPlayers:nil];
}

- (void)configureWithTeam:(NSDictionary *)team sofaPlayers:(NSDictionary *)sofaPlayers {
    self.team = team;
    self.sofaPlayers = sofaPlayers;
    [self preloadFaces];
    [self setNeedsDisplay];
}

- (NSDictionary *)sofaInfoForPlayer:(NSDictionary *)player {
    if (self.sofaPlayers.count == 0) {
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

- (NSString *)faceURLForPlayer:(NSDictionary *)player {
    NSDictionary *sofa = [self sofaInfoForPlayer:player];
    NSString *url = sofa[@"imageURL"];
    if ([url isKindOfClass:[NSString class]] && url.length) {
        return url;
    }
    url = player[@"headshotURL"];
    return ([url isKindOfClass:[NSString class]] && url.length) ? url : nil;
}

- (void)preloadFaces {
    NSArray *starters = self.team[@"starters"];
    if (![starters isKindOfClass:[NSArray class]]) {
        return;
    }
    for (NSDictionary *player in starters) {
        NSString *url = [self faceURLForPlayer:player];
        if (url.length == 0) {
            continue;
        }
        __weak FTLineupPitchView *weakSelf = self;
        NSString *name = player[@"name"];
        if (![name isKindOfClass:[NSString class]] || name.length == 0) {
            name = player[@"shortName"];
        }
        [FTImageLoader loadPlayerImageForName:name faceURL:url completion:^(UIImage *image) {
            if (image) {
                [weakSelf setNeedsDisplay];
            }
        }];
    }
}

- (void)drawRect:(CGRect)rect {
    CGContextRef context = UIGraphicsGetCurrentContext();
    [self.hitTargets removeAllObjects];
    [[FTTheme background] setFill];
    CGContextFillRect(context, rect);

    NSString *teamName = self.team[@"name"];
    if (![teamName isKindOfClass:[NSString class]] || teamName.length == 0) {
        teamName = @"Lineup";
    }
    NSString *formation = self.team[@"formation"];
    if (![formation isKindOfClass:[NSString class]]) {
        formation = @"";
    }

    [[UIColor whiteColor] set];
    [teamName drawInRect:CGRectMake(12, 7, CGRectGetWidth(rect) - 100, 20)
                withFont:[FTTheme boldFont:13]
           lineBreakMode:NSLineBreakByTruncatingTail
               alignment:NSTextAlignmentLeft];
    [[FTTheme muted] set];
    [formation drawInRect:CGRectMake(CGRectGetWidth(rect) - 82, 8, 70, 18)
                 withFont:[FTTheme boldFont:11]
            lineBreakMode:NSLineBreakByTruncatingTail
                alignment:NSTextAlignmentRight];

    CGRect field = CGRectMake(8, 32, CGRectGetWidth(rect) - 16, CGRectGetHeight(rect) - 40);
    [self drawField:field context:context];

    NSArray *starters = self.team[@"starters"];
    if (![starters isKindOfClass:[NSArray class]] || starters.count == 0) {
        [[UIColor whiteColor] set];
        [@"Lineups not available yet." drawInRect:CGRectMake(field.origin.x + 10, CGRectGetMidY(field) - 8,
                                                           field.size.width - 20, 20)
                                        withFont:[FTTheme font:12]
                                   lineBreakMode:NSLineBreakByTruncatingTail
                                       alignment:NSTextAlignmentCenter];
        return;
    }

    NSMutableArray *keepers = [NSMutableArray array];
    NSMutableArray *defenders = [NSMutableArray array];
    NSMutableArray *midfielders = [NSMutableArray array];
    NSMutableArray *forwards = [NSMutableArray array];
    [self groupPlayers:starters keepers:keepers defenders:defenders midfielders:midfielders forwards:forwards];

    if (keepers.count == 0 && starters.count > 0) {
        [keepers addObject:starters[0]];
    }

    NSArray *lineCounts = [self lineCountsForTeam:self.team
                                       defenders:defenders
                                     midfielders:midfielders
                                         forwards:forwards];
    NSArray *lines = [self buildLinesWithCounts:lineCounts
                                      defenders:defenders
                                    midfielders:midfielders
                                        forwards:forwards];

    CGFloat fieldBottom = CGRectGetMaxY(field);
    CGFloat fieldHeight = field.size.height;
    if (keepers.count > 0) {
        [self drawPlayer:keepers[0]
                     atX:CGRectGetMidX(field)
                       y:fieldBottom - fieldHeight * 0.08
                   field:field];
    }

    NSUInteger lineCount = lines.count;
    for (NSUInteger i = 0; i < lineCount; i++) {
        CGFloat t = lineCount > 1 ? (CGFloat)i / (CGFloat)(lineCount - 1) : 0.5;
        CGFloat y = fieldBottom - fieldHeight * (0.26 + 0.52 * t);
        [self drawLine:lines[i] atY:y field:field];
    }
}

- (void)groupPlayers:(NSArray *)players
             keepers:(NSMutableArray *)keepers
           defenders:(NSMutableArray *)defenders
         midfielders:(NSMutableArray *)midfielders
             forwards:(NSMutableArray *)forwards {
    for (NSDictionary *player in players) {
        if (![player isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSString *position = FTPlayerPosition(player);
        NSString *positionName = FTPlayerPositionName(player);
        if ([position isEqualToString:@"G"] || [position rangeOfString:@"GK"].location != NSNotFound ||
            [positionName rangeOfString:@"GOALKEEPER"].location != NSNotFound) {
            [keepers addObject:player];
        } else if ([positionName rangeOfString:@"DEFENDER"].location != NSNotFound ||
                   [position rangeOfString:@"B"].location != NSNotFound ||
                   [position hasPrefix:@"CD"] || [position hasPrefix:@"SW"]) {
            [defenders addObject:player];
        } else if ([positionName rangeOfString:@"FORWARD"].location != NSNotFound ||
                   [positionName rangeOfString:@"STRIKER"].location != NSNotFound ||
                   [positionName rangeOfString:@"WINGER"].location != NSNotFound ||
                   [position isEqualToString:@"F"] || [position isEqualToString:@"ST"] ||
                   [position isEqualToString:@"CF"] || [position hasPrefix:@"LW"] ||
                   [position hasPrefix:@"RW"]) {
            [forwards addObject:player];
        } else {
            [midfielders addObject:player];
        }
    }

    [keepers sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]];
    }];
    [defenders setArray:FTSortedBySide(defenders)];
    [forwards setArray:FTSortedBySide(forwards)];
    [midfielders setArray:[midfielders sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        NSInteger midA = FTMidRank(a);
        NSInteger midB = FTMidRank(b);
        if (midA != midB) {
            return midA < midB ? NSOrderedAscending : NSOrderedDescending;
        }
        NSInteger sideA = FTSideRank(a);
        NSInteger sideB = FTSideRank(b);
        if (sideA != sideB) {
            return sideA < sideB ? NSOrderedAscending : NSOrderedDescending;
        }
        NSInteger placeA = FTPlace(a);
        NSInteger placeB = FTPlace(b);
        if (placeA != placeB) {
            return placeA < placeB ? NSOrderedAscending : NSOrderedDescending;
        }
        return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]];
    }]];
}

- (NSArray *)lineCountsForTeam:(NSDictionary *)team
                      defenders:(NSArray *)defenders
                    midfielders:(NSArray *)midfielders
                        forwards:(NSArray *)forwards {
    NSString *formation = team[@"formation"];
    if ([formation isKindOfClass:[NSString class]] && formation.length > 0) {
        NSArray *parts = [formation componentsSeparatedByString:@"-"];
        NSMutableArray *counts = [NSMutableArray array];
        NSInteger sum = 0;
        BOOL valid = YES;
        for (NSString *part in parts) {
            NSInteger value = [part integerValue];
            if (value < 1 || value > 8) {
                valid = NO;
                break;
            }
            [counts addObject:@(value)];
            sum += value;
        }
        if (valid && sum == 10 && counts.count >= 2) {
            return counts;
        }
    }

    NSInteger defCount = (NSInteger)defenders.count;
    NSInteger midCount = (NSInteger)midfielders.count;
    NSInteger fwdCount = (NSInteger)forwards.count;
    NSInteger total = defCount + midCount + fwdCount;
    if (total < 10) {
        midCount += 10 - total;
    } else if (total > 10) {
        NSInteger extra = total - 10;
        NSInteger take = MIN(extra, midCount);
        midCount -= take;
        extra -= take;
        if (extra > 0) {
            fwdCount = MAX(0, fwdCount - extra);
        }
    }
    return @[@(MAX(0, defCount)), @(MAX(0, midCount)), @(MAX(0, fwdCount))];
}

- (NSArray *)buildLinesWithCounts:(NSArray *)counts
                         defenders:(NSArray *)defenders
                       midfielders:(NSArray *)midfielders
                           forwards:(NSArray *)forwards {
    NSMutableArray *defPool = [defenders mutableCopy];
    NSMutableArray *midPool = [midfielders mutableCopy];
    NSMutableArray *fwdPool = [forwards mutableCopy];
    NSMutableArray *lines = [NSMutableArray array];

    for (NSUInteger i = 0; i < counts.count; i++) {
        NSInteger count = [counts[i] integerValue];
        NSMutableArray *line = [NSMutableArray array];
        NSArray *preference;
        if (i == 0) {
            preference = @[defPool, midPool, fwdPool];
        } else if (i == counts.count - 1) {
            preference = @[fwdPool, midPool, defPool];
        } else {
            preference = @[midPool, fwdPool, defPool];
        }
        for (NSMutableArray *pool in preference) {
            while ((NSInteger)line.count < count && pool.count > 0) {
                [line addObject:pool[0]];
                [pool removeObjectAtIndex:0];
            }
        }
        [lines addObject:FTSortedBySide(line)];
    }
    return lines;
}

- (void)drawLine:(NSArray *)line atY:(CGFloat)y field:(CGRect)field {
    NSUInteger count = line.count;
    if (count == 0) {
        return;
    }
    CGFloat usable = field.size.width - 44;
    for (NSUInteger i = 0; i < count; i++) {
        CGFloat x = count == 1
            ? CGRectGetMidX(field)
            : field.origin.x + 22 + usable * ((CGFloat)i / (CGFloat)(count - 1));
        [self drawPlayer:line[i] atX:x y:y field:field];
    }
}

static NSString *FTInitialsForName(NSString *name) {
    if (![name isKindOfClass:[NSString class]] || name.length == 0) {
        return @"?";
    }
    NSArray *parts = [name componentsSeparatedByString:@" "];
    NSMutableString *initials = [NSMutableString string];
    for (NSString *part in parts) {
        if (part.length > 0 && initials.length < 2) {
            [initials appendString:[[part substringToIndex:1] uppercaseString]];
        }
    }
    if (initials.length == 0) {
        return @"?";
    }
    return initials;
}

static UIColor *FTRatingColor(double value) {
    if (value >= 7.0) {
        return [UIColor colorWithRed:0.08 green:0.68 blue:0.30 alpha:1.0];
    }
    if (value >= 6.0) {
        return [UIColor colorWithRed:0.86 green:0.57 blue:0.08 alpha:1.0];
    }
    return [UIColor colorWithRed:0.68 green:0.20 blue:0.20 alpha:1.0];
}

- (void)drawPlayer:(NSDictionary *)player atX:(CGFloat)x y:(CGFloat)y field:(CGRect)field {
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGFloat radius = 14.0;
    CGRect circle = CGRectMake(x - radius, y - radius, radius * 2, radius * 2);
    CGRect hitTarget = CGRectMake(x - 30, y - radius - 4, 60, radius * 2 + 18);
    [self.hitTargets addObject:@{@"player": player, @"rect": [NSValue valueWithCGRect:hitTarget]}];

    NSDictionary *sofaInfo = [self sofaInfoForPlayer:player];
    NSString *faceURL = [self faceURLForPlayer:player];
    NSString *name = player[@"name"];
    if (![name isKindOfClass:[NSString class]] || name.length == 0) {
        name = player[@"shortName"];
    }
    UIImage *face = [FTImageLoader cachedImageForURL:faceURL];
    if (!face) {
        face = [FTImageLoader cachedImageForName:name];
    }

    if (face) {
        CGContextSaveGState(context);
        CGContextAddEllipseInRect(context, circle);
        CGContextClip(context);
        CGFloat scale = MAX(circle.size.width / face.size.width, circle.size.height / face.size.height);
        CGSize scaled = CGSizeMake(face.size.width * scale, face.size.height * scale);
        CGRect imageRect = CGRectMake(x - scaled.width / 2.0, y - scaled.height / 2.0,
                                      scaled.width, scaled.height);
        [face drawInRect:imageRect];
        CGContextRestoreGState(context);
    } else {
        CGContextSetFillColorWithColor(context, [UIColor colorWithWhite:0.06 alpha:0.94].CGColor);
        CGContextFillEllipseInRect(context, circle);

        NSString *displayName = player[@"shortName"];
        if (![displayName isKindOfClass:[NSString class]] || displayName.length == 0) {
            displayName = player[@"name"];
        }
        NSString *initials = FTInitialsForName(displayName);
        [[UIColor whiteColor] set];
        [initials drawInRect:CGRectMake(x - radius, y - 6, radius * 2, 12)
                    withFont:[FTTheme boldFont:9]
               lineBreakMode:NSLineBreakByClipping
                   alignment:NSTextAlignmentCenter];
    }

    CGContextSetStrokeColorWithColor(context, [UIColor colorWithWhite:1.0 alpha:0.92].CGColor);
    CGContextSetLineWidth(context, 1.5);
    CGContextStrokeEllipseInRect(context, circle);

    NSNumber *rating = sofaInfo[@"rating"];
    if ([rating isKindOfClass:[NSNumber class]]) {
        NSString *ratingText = [NSString stringWithFormat:@"%.1f", [rating doubleValue]];
        UIColor *badgeColor = FTRatingColor([rating doubleValue]);
        CGRect badge = CGRectMake(x + radius - 8, y - radius - 10, 23, 13);
        UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:badge cornerRadius:3.0];
        [badgeColor setFill];
        [path fill];
        [[UIColor whiteColor] set];
        [ratingText drawInRect:CGRectMake(badge.origin.x, badge.origin.y + 1, badge.size.width, 11)
                      withFont:[FTTheme boldFont:8]
                 lineBreakMode:NSLineBreakByClipping
                     alignment:NSTextAlignmentCenter];
    }

    NSString *labelName = player[@"shortName"];
    if (![labelName isKindOfClass:[NSString class]] || labelName.length == 0) {
        labelName = player[@"name"];
    }
    if (![labelName isKindOfClass:[NSString class]]) {
        labelName = @"";
    }
    [[UIColor colorWithWhite:1.0 alpha:0.94] set];
    [labelName drawInRect:CGRectMake(x - 36, y + radius + 1, 72, 10)
            withFont:[FTTheme boldFont:7]
       lineBreakMode:NSLineBreakByTruncatingTail
           alignment:NSTextAlignmentCenter];
}

- (void)touchesEnded:(NSSet *)touches withEvent:(UIEvent *)event {
    CGPoint point = [[touches anyObject] locationInView:self];
    for (NSDictionary *target in [self.hitTargets reverseObjectEnumerator]) {
        CGRect rect = [target[@"rect"] CGRectValue];
        if (CGRectContainsPoint(rect, point)) {
            if (self.onPlayerTap) {
                self.onPlayerTap(target[@"player"]);
            }
            return;
        }
    }
    [super touchesEnded:touches withEvent:event];
}

- (void)drawField:(CGRect)field context:(CGContextRef)context {
    CGContextSaveGState(context);
    CGContextAddRect(context, field);
    CGContextClip(context);

    UIColor *grassA = [UIColor colorWithRed:0.055 green:0.25 blue:0.12 alpha:1.0];
    UIColor *grassB = [UIColor colorWithRed:0.065 green:0.30 blue:0.15 alpha:1.0];
    NSInteger stripes = 10;
    CGFloat stripeHeight = field.size.height / (CGFloat)stripes;
    for (NSInteger i = 0; i < stripes; i++) {
        CGContextSetFillColorWithColor(context, (i % 2 == 0 ? grassA : grassB).CGColor);
        CGContextFillRect(context, CGRectMake(field.origin.x,
                                              field.origin.y + stripeHeight * i,
                                              field.size.width,
                                              stripeHeight + 0.5));
    }
    CGContextRestoreGState(context);

    UIColor *lineColor = [UIColor colorWithWhite:1.0 alpha:0.45];
    CGContextSetStrokeColorWithColor(context, lineColor.CGColor);
    CGContextSetLineWidth(context, 1.0);
    CGContextStrokeRect(context, field);

    CGFloat midX = CGRectGetMidX(field);
    CGFloat midY = CGRectGetMidY(field);
    CGContextMoveToPoint(context, field.origin.x, midY);
    CGContextAddLineToPoint(context, CGRectGetMaxX(field), midY);
    CGContextStrokePath(context);

    CGFloat circleRadius = field.size.width * 0.12;
    CGContextStrokeEllipseInRect(context, CGRectMake(midX - circleRadius, midY - circleRadius,
                                                     circleRadius * 2, circleRadius * 2));
    CGContextSetFillColorWithColor(context, lineColor.CGColor);
    CGContextFillEllipseInRect(context, CGRectMake(midX - 2, midY - 2, 4, 4));

    CGFloat penaltyWidth = field.size.width * 0.56;
    CGFloat penaltyHeight = field.size.height * 0.15;
    CGRect topPenalty = CGRectMake(midX - penaltyWidth / 2, field.origin.y, penaltyWidth, penaltyHeight);
    CGRect bottomPenalty = CGRectMake(midX - penaltyWidth / 2, CGRectGetMaxY(field) - penaltyHeight,
                                      penaltyWidth, penaltyHeight);
    CGContextStrokeRect(context, topPenalty);
    CGContextStrokeRect(context, bottomPenalty);

    CGFloat sixWidth = field.size.width * 0.30;
    CGFloat sixHeight = field.size.height * 0.065;
    CGContextStrokeRect(context, CGRectMake(midX - sixWidth / 2, field.origin.y, sixWidth, sixHeight));
    CGContextStrokeRect(context, CGRectMake(midX - sixWidth / 2, CGRectGetMaxY(field) - sixHeight,
                                            sixWidth, sixHeight));

    CGFloat goalWidth = field.size.width * 0.16;
    CGFloat goalHeight = 4;
    CGContextStrokeRect(context, CGRectMake(midX - goalWidth / 2, field.origin.y - goalHeight,
                                            goalWidth, goalHeight));
    CGContextStrokeRect(context, CGRectMake(midX - goalWidth / 2, CGRectGetMaxY(field),
                                            goalWidth, goalHeight));

    CGContextSetFillColorWithColor(context, lineColor.CGColor);
    CGContextFillEllipseInRect(context, CGRectMake(midX - 2, field.origin.y + penaltyHeight * 0.62, 4, 4));
    CGContextFillEllipseInRect(context, CGRectMake(midX - 2, CGRectGetMaxY(field) - penaltyHeight * 0.62, 4, 4));
}

@end


#pragma mark - Player row



@interface FTLineupPlayerCell ()
@property (nonatomic, strong) UIImageView *faceView;
@property (nonatomic, strong) UILabel *initialsLabel;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *positionLabel;
@property (nonatomic, strong) UILabel *ratingLabel;
@property (nonatomic, copy) NSString *faceURL;
@property (nonatomic, copy) NSString *faceKey;
@end

@implementation FTLineupPlayerCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [FTTheme cell];
        self.contentView.backgroundColor = [FTTheme cell];
        self.selectionStyle = UITableViewCellSelectionStyleGray;
        self.accessoryType = UITableViewCellAccessoryDisclosureIndicator;

        _faceView = [[UIImageView alloc] initWithFrame:CGRectMake(14, 7, 38, 38)];
        _faceView.contentMode = UIViewContentModeScaleAspectFill;
        _faceView.clipsToBounds = YES;
        _faceView.layer.cornerRadius = 19.0;
        _faceView.layer.borderWidth = 1.0;
        _faceView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.25].CGColor;
        [self.contentView addSubview:_faceView];

        _initialsLabel = [[UILabel alloc] initWithFrame:_faceView.bounds];
        _initialsLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _initialsLabel.backgroundColor = [UIColor clearColor];
        _initialsLabel.textColor = [UIColor whiteColor];
        _initialsLabel.font = [FTTheme boldFont:13];
        _initialsLabel.textAlignment = NSTextAlignmentCenter;
        [_faceView addSubview:_initialsLabel];

        _nameLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _nameLabel.backgroundColor = [UIColor clearColor];
        _nameLabel.textColor = [FTTheme text];
        _nameLabel.font = [FTTheme font:13];
        _nameLabel.adjustsFontSizeToFitWidth = YES;
        _nameLabel.minimumScaleFactor = 0.8;
        [self.contentView addSubview:_nameLabel];

        _positionLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _positionLabel.backgroundColor = [UIColor clearColor];
        _positionLabel.textColor = [FTTheme muted];
        _positionLabel.font = [FTTheme font:10];
        [self.contentView addSubview:_positionLabel];

        _ratingLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _ratingLabel.backgroundColor = [FTTheme header];
        _ratingLabel.textColor = [FTTheme muted];
        _ratingLabel.font = [FTTheme boldFont:12];
        _ratingLabel.textAlignment = NSTextAlignmentCenter;
        _ratingLabel.clipsToBounds = YES;
        _ratingLabel.layer.cornerRadius = 5.0;
        [self.contentView addSubview:_ratingLabel];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width;
    self.faceView.frame = CGRectMake(14, 7, 38, 38);
    self.initialsLabel.frame = self.faceView.bounds;
    self.nameLabel.frame = CGRectMake(60, 7, width - 60 - 88, 19);
    self.positionLabel.frame = CGRectMake(60, 27, width - 60 - 88, 14);
    self.ratingLabel.frame = CGRectMake(width - 80, 13, 42, 24);
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.faceURL = nil;
    self.faceKey = nil;
    self.faceView.image = nil;
    self.initialsLabel.hidden = NO;
}

- (void)configureWithPlayer:(NSDictionary *)player sofaInfo:(NSDictionary *)sofaInfo {
    NSString *name = player[@"shortName"];
    if (![name isKindOfClass:[NSString class]] || name.length == 0) {
        name = player[@"name"];
    }
    if (![name isKindOfClass:[NSString class]]) {
        name = @"";
    }
    self.nameLabel.text = name;

    NSString *position = player[@"position"];
    NSString *positionName = player[@"positionName"];
    if ([positionName isKindOfClass:[NSString class]] && positionName.length) {
        position = positionName;
    }
    if (![position isKindOfClass:[NSString class]]) {
        position = @"";
    }
    NSString *jersey = player[@"jersey"];
    if ([jersey isKindOfClass:[NSString class]] && jersey.length) {
        position = [NSString stringWithFormat:@"#%@ · %@", jersey, position];
    }
    self.positionLabel.text = position;

    NSArray *parts = [name componentsSeparatedByString:@" "];
    NSMutableString *initials = [NSMutableString string];
    for (NSString *part in parts) {
        if (part.length > 0 && initials.length < 2) {
            [initials appendString:[[part substringToIndex:1] uppercaseString]];
        }
    }
    if (initials.length == 0) {
        initials = [@"?" mutableCopy];
    }
    self.initialsLabel.text = initials;

    NSUInteger hash = labs((long)[name hash]);
    CGFloat hue = (CGFloat)(hash % 360) / 360.0;
    self.faceView.backgroundColor = [UIColor colorWithHue:hue saturation:0.42 brightness:0.52 alpha:1.0];

    NSNumber *rating = sofaInfo[@"rating"];
    if ([rating isKindOfClass:[NSNumber class]]) {
        self.ratingLabel.text = [NSString stringWithFormat:@"%.1f", [rating doubleValue]];
        CGFloat value = [rating doubleValue];
        UIColor *color = value >= 7.0
            ? [UIColor colorWithRed:0.05 green:0.62 blue:0.28 alpha:1.0]
            : (value >= 6.0
                ? [UIColor colorWithRed:0.82 green:0.55 blue:0.08 alpha:1.0]
                : [UIColor colorWithRed:0.62 green:0.18 blue:0.18 alpha:1.0]);
        self.ratingLabel.backgroundColor = [color colorWithAlphaComponent:0.32];
        self.ratingLabel.textColor = color;
    } else {
        self.ratingLabel.text = @"–";
        self.ratingLabel.backgroundColor = [FTTheme header];
        self.ratingLabel.textColor = [FTTheme muted];
    }

    NSString *faceURL = sofaInfo[@"imageURL"];
    if (![faceURL isKindOfClass:[NSString class]] || faceURL.length == 0) {
        faceURL = player[@"headshotURL"];
    }
    if (![faceURL isKindOfClass:[NSString class]]) {
        faceURL = nil;
    }
    self.faceURL = faceURL;
    self.faceKey = name;
    self.faceView.image = nil;
    self.initialsLabel.hidden = NO;
    if (faceURL.length > 0) {
        __weak FTLineupPlayerCell *weakSelf = self;
        [FTImageLoader loadPlayerImageForName:name faceURL:faceURL completion:^(UIImage *image) {
            FTLineupPlayerCell *strongSelf = weakSelf;
            if (!strongSelf || ![strongSelf.faceKey isEqualToString:name]) {
                return;
            }
            if (image) {
                strongSelf.faceView.image = image;
                strongSelf.initialsLabel.hidden = YES;
            }
        }];
    }
}

@end
