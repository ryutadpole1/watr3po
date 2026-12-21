#import <UIKit/UIKit.h>

@interface FTLineupPitchView : UIView
- (void)configureWithTeam:(NSDictionary *)team;
- (void)configureWithTeam:(NSDictionary *)team sofaPlayers:(NSDictionary *)sofaPlayers;
@end

@interface FTLineupPlayerCell : UITableViewCell
- (void)configureWithPlayer:(NSDictionary *)player sofaInfo:(NSDictionary *)sofaInfo;
@end

@interface FTLineupSelectorCell : UITableViewCell
@property (nonatomic, strong, readonly) UISegmentedControl *segments;
- (void)configureWithSelected:(NSInteger)selected onChange:(void (^)(NSInteger index))onChange;
@end
