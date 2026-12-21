#import <UIKit/UIKit.h>

@interface FTLineupPitchView : UIView
- (void)configureWithTeam:(NSDictionary *)team;
@end

@interface FTLineupSelectorCell : UITableViewCell
@property (nonatomic, strong, readonly) UISegmentedControl *segments;
- (void)configureWithSelected:(NSInteger)selected onChange:(void (^)(NSInteger index))onChange;
@end
