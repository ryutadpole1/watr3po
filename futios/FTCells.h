#import <UIKit/UIKit.h>
#import "FTMatch.h"
#import "FTStanding.h"

@interface FTMatchCell : UITableViewCell
- (void)configureWithMatch:(FTMatch *)match;
@end

@interface FTStandingCell : UITableViewCell
- (void)configureWithStanding:(FTStanding *)standing;
- (void)configureWithStanding:(FTStanding *)standing highlighted:(BOOL)highlighted;
@end

@interface FTStatCell : UITableViewCell
- (void)configureName:(NSString *)name home:(NSString *)home away:(NSString *)away;
@end

@interface FTStandingsHeaderView : UIView
@end

@interface FTNewsCell : UITableViewCell
- (void)configureWithArticle:(NSDictionary *)article;
@end
