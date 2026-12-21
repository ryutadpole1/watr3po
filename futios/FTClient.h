#import <Foundation/Foundation.h>

typedef void (^FTJSONCompletion)(id json, NSError *error);

@interface FTClient : NSObject

+ (instancetype)sharedClient;

- (void)fetchScoreboardForDate:(NSString *)date completion:(FTJSONCompletion)completion;
- (void)fetchStandingsForLeague:(NSString *)slug completion:(FTJSONCompletion)completion;
- (void)fetchSummaryForEvent:(NSString *)eventId league:(NSString *)slug completion:(FTJSONCompletion)completion;

@end
