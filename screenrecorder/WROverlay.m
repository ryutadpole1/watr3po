#import "WROverlay.h"
#import "WRScreenRecorder.h"

#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

static NSString *const WRButtonCenterDefaultsKey = @"WRScreenRecorderButtonCenter";
static NSString *const WRPrefsSuite = @"com.wat3ruse.screenrecorder";

@interface WROverlay () <UIAlertViewDelegate>
@end

@implementation WROverlay {
    UIWindow *_buttonWindow;
    UIButton *_button;
    UIWindow *_stopWindow;
    UIWindow *_toastWindow;
    UILabel *_toastLabel;
    NSTimer *_toastTimer;

    UIWindow *_reviewWindow;
    UIView *_reviewPanel;
    UILabel *_reviewCountdownLabel;
    NSTimer *_reviewTimer;
    NSInteger _reviewSecondsLeft;
}

+ (instancetype)sharedOverlay {
    static WROverlay *overlay = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        overlay = [[WROverlay alloc] init];
    });
    return overlay;
}

- (BOOL)_overlayEnabled {
    CFPropertyListRef value = CFPreferencesCopyAppValue(CFSTR("overlayEnabled"),
                                                        (__bridge CFStringRef)WRPrefsSuite);
    if (!value) {
        return YES;
    }
    BOOL enabled = [(__bridge NSNumber *)value boolValue];
    CFRelease(value);
    return enabled;
}

- (void)reloadOverlaySetting {
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([self _overlayEnabled]) {
            [self showIdleButton];
        } else {
            _buttonWindow.hidden = YES;
        }
    });
}

- (void)showIdleButton {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (![self _overlayEnabled]) {
            return;
        }
        if ([[WRScreenRecorder sharedRecorder] isBusy]) {
            return;
        }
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

#pragma mark - Review panel

- (void)showReviewPanel {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self _buildWindows];
        _reviewSecondsLeft = 15;
        _reviewCountdownLabel.text = @"Auto-save in 15s";
        _reviewWindow.hidden = NO;
        [_reviewTimer invalidate];
        _reviewTimer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                        target:self
                                                      selector:@selector(_reviewTick:)
                                                      userInfo:nil
                                                       repeats:YES];
    });
}

- (void)hideReviewPanel {
    dispatch_async(dispatch_get_main_queue(), ^{
        [_reviewTimer invalidate];
        _reviewTimer = nil;
        _reviewWindow.hidden = YES;
    });
}

- (void)_reviewTick:(NSTimer *)timer {
    _reviewSecondsLeft--;
    if (_reviewSecondsLeft <= 0) {
        [timer invalidate];
        _reviewTimer = nil;
        [[WRScreenRecorder sharedRecorder] saveRecording];
        return;
    }
    _reviewCountdownLabel.text = [NSString stringWithFormat:@"Auto-save in %ds", _reviewSecondsLeft];
}

- (void)_reviewSaveTapped {
    [[WRScreenRecorder sharedRecorder] saveRecording];
}

- (void)_reviewDiscardTapped {
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Discard recording?"
                                                    message:@"This video will be deleted."
                                                   delegate:self
                                          cancelButtonTitle:@"Keep"
                                          otherButtonTitles:@"Discard", nil];
    [alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (buttonIndex == 1) {
        [[WRScreenRecorder sharedRecorder] discardRecording];
    }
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

    _reviewWindow = [[UIWindow alloc] initWithFrame:screen];
    _reviewWindow.windowLevel = UIWindowLevelAlert + 3;
    _reviewWindow.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.55];
    _reviewWindow.opaque = NO;
    _reviewWindow.hidden = YES;

    CGFloat panelWidth = MIN(320.0, screen.size.width - 40.0);
    CGFloat panelHeight = 226.0;
    _reviewPanel = [[UIView alloc] initWithFrame:CGRectMake((screen.size.width - panelWidth) / 2.0,
                                                            (screen.size.height - panelHeight) / 2.0,
                                                            panelWidth, panelHeight)];
    _reviewPanel.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.98];
    _reviewPanel.layer.cornerRadius = 16.0;
    _reviewPanel.layer.borderWidth = 1.0;
    _reviewPanel.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.15].CGColor;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(16.0, 18.0, panelWidth - 32.0, 26.0)];
    title.backgroundColor = [UIColor clearColor];
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont boldSystemFontOfSize:20.0];
    title.textAlignment = NSTextAlignmentCenter;
    title.text = @"Recording finished";
    [_reviewPanel addSubview:title];

    UILabel *subtitle = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 50.0, panelWidth - 40.0, 40.0)];
    subtitle.backgroundColor = [UIColor clearColor];
    subtitle.textColor = [UIColor colorWithWhite:0.78 alpha:1.0];
    subtitle.font = [UIFont systemFontOfSize:14.0];
    subtitle.textAlignment = NSTextAlignmentCenter;
    subtitle.numberOfLines = 2;
    subtitle.text = @"Save to the Camera Roll or discard this video?";
    [_reviewPanel addSubview:subtitle];

    _reviewCountdownLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 94.0, panelWidth - 40.0, 18.0)];
    _reviewCountdownLabel.backgroundColor = [UIColor clearColor];
    _reviewCountdownLabel.textColor = [UIColor colorWithRed:1.0 green:0.62 blue:0.15 alpha:1.0];
    _reviewCountdownLabel.font = [UIFont systemFontOfSize:13.0];
    _reviewCountdownLabel.textAlignment = NSTextAlignmentCenter;
    _reviewCountdownLabel.text = @"Auto-save in 15s";
    [_reviewPanel addSubview:_reviewCountdownLabel];

    CGFloat buttonY = 132.0;
    CGFloat buttonHeight = 50.0;
    CGFloat buttonWidth = (panelWidth - 52.0) / 2.0;

    UIButton *saveButton = [UIButton buttonWithType:UIButtonTypeCustom];
    saveButton.frame = CGRectMake(18.0, buttonY, buttonWidth, buttonHeight);
    saveButton.backgroundColor = [UIColor colorWithRed:0.13 green:0.65 blue:0.27 alpha:1.0];
    saveButton.layer.cornerRadius = 10.0;
    saveButton.titleLabel.font = [UIFont boldSystemFontOfSize:17.0];
    [saveButton setTitle:@"Save" forState:UIControlStateNormal];
    [saveButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [saveButton addTarget:self action:@selector(_reviewSaveTapped) forControlEvents:UIControlEventTouchUpInside];
    [_reviewPanel addSubview:saveButton];

    UIButton *discardButton = [UIButton buttonWithType:UIButtonTypeCustom];
    discardButton.frame = CGRectMake(34.0 + buttonWidth, buttonY, buttonWidth, buttonHeight);
    discardButton.backgroundColor = [UIColor colorWithRed:0.80 green:0.12 blue:0.12 alpha:1.0];
    discardButton.layer.cornerRadius = 10.0;
    discardButton.titleLabel.font = [UIFont boldSystemFontOfSize:17.0];
    [discardButton setTitle:@"Discard" forState:UIControlStateNormal];
    [discardButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [discardButton addTarget:self action:@selector(_reviewDiscardTapped) forControlEvents:UIControlEventTouchUpInside];
    [_reviewPanel addSubview:discardButton];

    [_reviewWindow addSubview:_reviewPanel];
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
    [[WRScreenRecorder sharedRecorder] stopRecordingForReview];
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
