#import <Foundation/Foundation.h>

@interface WROverlay : NSObject

+ (instancetype)sharedOverlay;

- (void)showIdleButton;
- (void)hideIdleButton;
- (void)showStopArea;
- (void)hideStopArea;
- (void)showReviewPanel;
- (void)hideReviewPanel;
- (void)reloadOverlaySetting;
- (void)showToast:(NSString *)text;
- (void)hideToast;

@end
