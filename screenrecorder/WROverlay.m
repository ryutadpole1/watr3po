#import "WROverlay.h"
#import "WRScreenRecorder.h"

#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

static NSString *const WRButtonCenterDefaultsKey = @"WRScreenRecorderButtonCenter";

@implementation WROverlay {
    UIWindow *_buttonWindow;
    UIButton *_button;
    UIWindow *_stopWindow;
    UIWindow *_toastWindow;
    UILabel *_toastLabel;
    NSTimer *_toastTimer;
}

+ (instancetype)sharedOverlay {
    static WROverlay *overlay = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        overlay = [[WROverlay alloc] init];
    });
    return overlay;
}

- (void)showIdleButton {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self _buildWindows];
        _buttonWindow.hidden = NO;
    });
}

- (void)hideIdleButton {
    dispatch_async(dispatch_get_main_queue(), ^{
        _buttonWindow.hidden = YES;
    });
}

- (void)showStopArea {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self _buildWindows];
        _stopWindow.hidden = NO;
    });
}

- (void)hideStopArea {
    dispatch_async(dispatch_get_main_queue(), ^{
        _stopWindow.hidden = YES;
    });
}

#pragma mark - Windows

- (void)_buildWindows {
    if (_buttonWindow) {
        return;
    }

    CGRect screen = [UIScreen mainScreen].bounds;

    CGFloat side = 56.0;
    CGPoint center = [self _savedButtonCenterWithDefault:
        CGPointMake(screen.size.width - side / 2.0 - 8.0, 44.0)];
    center.x = MAX(side / 2.0 + 2.0, MIN(screen.size.width - side / 2.0 - 2.0, center.x));
    center.y = MAX(side / 2.0 + 2.0, MIN(screen.size.height - side / 2.0 - 2.0, center.y));

    _buttonWindow = [[UIWindow alloc] initWithFrame:CGRectMake(center.x - side / 2.0,
                                                               center.y - side / 2.0,
                                                               side, side)];
    _buttonWindow.windowLevel = UIWindowLevelAlert + 1;
    _buttonWindow.backgroundColor = [UIColor clearColor];
    _buttonWindow.opaque = NO;
    _buttonWindow.hidden = YES;

    _button = [UIButton buttonWithType:UIButtonTypeCustom];
    _button.frame = _buttonWindow.bounds;
    _button.backgroundColor = [UIColor colorWithRed:0.85 green:0.12 blue:0.12 alpha:0.92];
    _button.layer.cornerRadius = side / 2.0;
    _button.layer.borderWidth = 2.0;
    _button.layer.borderColor = [UIColor whiteColor].CGColor;
    _button.titleLabel.font = [UIFont boldSystemFontOfSize:11.0];
    [_button setTitle:@"REC" forState:UIControlStateNormal];
    [_button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [_button addTarget:self action:@selector(_toggleTapped) forControlEvents:UIControlEventTouchUpInside];
    [_button addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self
                                                                          action:@selector(_buttonPanned:)]];
    [_buttonWindow addSubview:_button];

    _stopWindow = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, screen.size.width, 22.0)];
    _stopWindow.windowLevel = UIWindowLevelStatusBar + 1;
    _stopWindow.backgroundColor = [UIColor clearColor];
    _stopWindow.opaque = NO;
    _stopWindow.hidden = YES;

    UIView *stopView = [[UIView alloc] initWithFrame:_stopWindow.bounds];
    stopView.backgroundColor = [UIColor clearColor];
    [stopView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self
                                                                           action:@selector(_stopTapped)]];
    [_stopWindow addSubview:stopView];

    CGFloat toastWidth = MIN(300.0, screen.size.width - 40.0);
    _toastWindow = [[UIWindow alloc] initWithFrame:CGRectMake((screen.size.width - toastWidth) / 2.0,
                                                              screen.size.height * 0.14,
                                                              toastWidth, 52.0)];
    _toastWindow.windowLevel = UIWindowLevelAlert + 2;
    _toastWindow.backgroundColor = [UIColor clearColor];
    _toastWindow.opaque = NO;
    _toastWindow.hidden = YES;

    UIView *toastBackground = [[UIView alloc] initWithFrame:_toastWindow.bounds];
    toastBackground.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.78];
    toastBackground.layer.cornerRadius = 12.0;
    toastBackground.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;

    _toastLabel = [[UILabel alloc] initWithFrame:CGRectInset(toastBackground.bounds, 12.0, 8.0)];
    _toastLabel.backgroundColor = [UIColor clearColor];
    _toastLabel.textColor = [UIColor whiteColor];
    _toastLabel.font = [UIFont boldSystemFontOfSize:15.0];
    _toastLabel.textAlignment = NSTextAlignmentCenter;
    _toastLabel.numberOfLines = 2;
    _toastLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [toastBackground addSubview:_toastLabel];
    [_toastWindow addSubview:toastBackground];
}

- (CGPoint)_savedButtonCenterWithDefault:(CGPoint)fallback {
    NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:WRButtonCenterDefaultsKey];
    if (saved) {
        return CGPointFromString(saved);
    }
    return fallback;
}

- (void)_buttonPanned:(UIPanGestureRecognizer *)gesture {
    CGPoint translation = [gesture translationInView:_buttonWindow];
    [gesture setTranslation:CGPointZero inView:_buttonWindow];

    CGRect screen = [UIScreen mainScreen].bounds;
    CGFloat half = _buttonWindow.bounds.size.width / 2.0;
    CGPoint center = CGPointMake(_buttonWindow.center.x + translation.x,
                                 _buttonWindow.center.y + translation.y);
    center.x = MAX(half + 2.0, MIN(screen.size.width - half - 2.0, center.x));
    center.y = MAX(half + 2.0, MIN(screen.size.height - half - 2.0, center.y));
    _buttonWindow.center = center;

    if (gesture.state == UIGestureRecognizerStateEnded ||
        gesture.state == UIGestureRecognizerStateCancelled) {
        [[NSUserDefaults standardUserDefaults] setObject:NSStringFromCGPoint(center)
                                                  forKey:WRButtonCenterDefaultsKey];
        [[NSUserDefaults standardUserDefaults] synchronize];
    }
}

- (void)_toggleTapped {
    [[WRScreenRecorder sharedRecorder] toggleRecording];
}

- (void)_stopTapped {
    [[WRScreenRecorder sharedRecorder] stopRecording];
}

#pragma mark - Toast

- (void)showToast:(NSString *)text {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self _buildWindows];

        _toastLabel.text = text;
        _toastWindow.hidden = NO;
        _toastWindow.alpha = 1.0;

        [_toastTimer invalidate];
        _toastTimer = [NSTimer scheduledTimerWithTimeInterval:2.0
                                                       target:self
                                                     selector:@selector(_hideToast:)
                                                     userInfo:nil
                                                      repeats:NO];
    });
}

- (void)hideToast {
    dispatch_async(dispatch_get_main_queue(), ^{
        [_toastTimer invalidate];
        _toastTimer = nil;
        _toastWindow.hidden = YES;
    });
}

- (void)_hideToast:(NSTimer *)timer {
    [UIView animateWithDuration:0.25 animations:^{
        _toastWindow.alpha = 0.0;
    } completion:^(BOOL finished) {
        if (_toastWindow.alpha == 0.0) {
            _toastWindow.hidden = YES;
        }
    }];
}

@end
