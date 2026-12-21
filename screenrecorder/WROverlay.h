#import <Foundation/Foundation.h>

@interface WROverlay : NSObject

+ (instancetype)sharedOverlay;

- (void)showStopArea;
- (void)hideStopArea;
- (void)showReviewPanel;
- (void)hideReviewPanel;
- (void)showToast:(NSString *)text;
- (void)hideToast;

@end
