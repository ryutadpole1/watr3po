#import <Foundation/Foundation.h>

@interface FTStanding : NSObject

@property (nonatomic, assign) NSInteger rank;
@property (nonatomic, assign) CGFloat rankValue;
@property (nonatomic, copy) NSString *team;
@property (nonatomic, copy) NSString *teamId;
@property (nonatomic, copy) NSString *played;
@property (nonatomic, copy) NSString *wins;
@property (nonatomic, copy) NSString *draws;
@property (nonatomic, copy) NSString *losses;
@property (nonatomic, copy) NSString *goalDiff;
@property (nonatomic, copy) NSString *points;

+ (instancetype)standingFromEntry:(NSDictionary *)entry fallbackRank:(NSInteger)rank;

@end
