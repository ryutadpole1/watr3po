#import "WRRootViewController.h"
#import <QuartzCore/QuartzCore.h>

static NSString *const WRPrefsSuite = @"com.wat3ruse.screenrecorder";
static NSString *const WRStateChanged = @"com.wat3ruse.screenrecorder.stateChanged";
static NSString *const WRStartCommand = @"com.wat3ruse.screenrecorder.command.start";
static NSString *const WRStopCommand = @"com.wat3ruse.screenrecorder.command.stop";
static NSString *const WRCancelCommand = @"com.wat3ruse.screenrecorder.command.cancel";
static NSString *const WROverlayCommand = @"com.wat3ruse.screenrecorder.command.overlayChanged";

static NSString *WRStringPref(NSString *key) {
    CFPreferencesAppSynchronize((__bridge CFStringRef)WRPrefsSuite);
    CFPropertyListRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key,
                                                        (__bridge CFStringRef)WRPrefsSuite);
    if (!value) {
        return nil;
    }
    NSString *result = nil;
    if (CFGetTypeID(value) == CFStringGetTypeID()) {
        result = [(__bridge NSString *)value copy];
    }
    CFRelease(value);
    return result;
}

static double WRDoublePref(NSString *key) {
    CFPreferencesAppSynchronize((__bridge CFStringRef)WRPrefsSuite);
    CFPropertyListRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key,
                                                        (__bridge CFStringRef)WRPrefsSuite);
    if (!value) {
        return 0.0;
    }
    double result = 0.0;
    if (CFGetTypeID(value) == CFNumberGetTypeID()) {
        result = [(__bridge NSNumber *)value doubleValue];
    }
    CFRelease(value);
    return result;
}

static BOOL WRBoolPref(NSString *key, BOOL fallback) {
    CFPreferencesAppSynchronize((__bridge CFStringRef)WRPrefsSuite);
    CFPropertyListRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key,
                                                        (__bridge CFStringRef)WRPrefsSuite);
    if (!value) {
        return fallback;
    }
    BOOL result = fallback;
    if (CFGetTypeID(value) == CFBooleanGetTypeID() || CFGetTypeID(value) == CFNumberGetTypeID()) {
        result = [(__bridge NSNumber *)value boolValue];
    }
    CFRelease(value);
    return result;
}

static void WRSetPref(NSString *key, id value) {
    CFPreferencesSetAppValue((__bridge CFStringRef)key,
                             (__bridge CFPropertyListRef)value,
                             (__bridge CFStringRef)WRPrefsSuite);
    CFPreferencesAppSynchronize((__bridge CFStringRef)WRPrefsSuite);
}

static void WRPost(NSString *name) {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         (__bridge CFStringRef)name,
                                         NULL, NULL, true);
}

static void WRStateChangedCallback(CFNotificationCenterRef center,
                                   void *observer,
                                   CFStringRef name,
                                   const void *object,
                                   CFDictionaryRef userInfo) {
    WRRootViewController *controller = (__bridge WRRootViewController *)observer;
    [controller performSelectorOnMainThread:@selector(reloadState) withObject:nil waitUntilDone:NO];
}

@implementation WRRootViewController {
    UIScrollView *_scrollView;
    UILabel *_statusLabel;
    UILabel *_elapsedLabel;
    UILabel *_lastLabel;
    UILabel *_respringLabel;
    UIButton *_startButton;
    UIButton *_stopButton;
    UIButton *_cancelButton;
    UISwitch *_overlaySwitch;
    NSTimer *_tickTimer;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.07 alpha:1.0];

    _scrollView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    _scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _scrollView.alwaysBounceVertical = YES;
    _scrollView.showsVerticalScrollIndicator = NO;
    _scrollView.backgroundColor = [UIColor clearColor];
    [self.view addSubview:_scrollView];

    CGFloat width = self.view.bounds.size.width;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 28.0, width - 40.0, 34.0)];
    title.backgroundColor = [UIColor clearColor];
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont boldSystemFontOfSize:28.0];
    title.textAlignment = NSTextAlignmentCenter;
    title.text = @"watcord3r";
    [_scrollView addSubview:title];

    UILabel *subtitle = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 62.0, width - 40.0, 20.0)];
    subtitle.backgroundColor = [UIColor clearColor];
    subtitle.textColor = [UIColor colorWithWhite:0.55 alpha:1.0];
    subtitle.font = [UIFont systemFontOfSize:13.0];
    subtitle.textAlignment = NSTextAlignmentCenter;
    subtitle.text = @"Record the iOS 6 screen to the Camera Roll";
    [_scrollView addSubview:subtitle];

    _statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 92.0, width - 40.0, 40.0)];
    _statusLabel.backgroundColor = [UIColor clearColor];
    _statusLabel.textColor = [UIColor colorWithWhite:0.7 alpha:1.0];
    _statusLabel.font = [UIFont systemFontOfSize:15.0];
    _statusLabel.textAlignment = NSTextAlignmentCenter;
    _statusLabel.numberOfLines = 2;
    _statusLabel.text = @"Ready";
    [_scrollView addSubview:_statusLabel];

    _elapsedLabel = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 134.0, width - 40.0, 52.0)];
    _elapsedLabel.backgroundColor = [UIColor clearColor];
    _elapsedLabel.textColor = [UIColor whiteColor];
    _elapsedLabel.font = [UIFont boldSystemFontOfSize:44.0];
    _elapsedLabel.textAlignment = NSTextAlignmentCenter;
    _elapsedLabel.text = @"00:00";
    [_scrollView addSubview:_elapsedLabel];

    _startButton = [self _buttonWithTitle:@"Start Recording"
                                    color:[UIColor colorWithRed:0.13 green:0.65 blue:0.27 alpha:1.0]];
    _startButton.frame = CGRectMake(30.0, 196.0, width - 60.0, 58.0);
    [_startButton addTarget:self action:@selector(_startTapped) forControlEvents:UIControlEventTouchUpInside];
    [_scrollView addSubview:_startButton];

    CGFloat halfWidth = (width - 70.0) / 2.0;
    _stopButton = [self _buttonWithTitle:@"Stop & Save"
                                   color:[UIColor colorWithRed:0.10 green:0.45 blue:0.85 alpha:1.0]];
    _stopButton.frame = CGRectMake(30.0, 196.0, halfWidth, 58.0);
    [_stopButton addTarget:self action:@selector(_stopTapped) forControlEvents:UIControlEventTouchUpInside];
    [_scrollView addSubview:_stopButton];

    _cancelButton = [self _buttonWithTitle:@"Cancel"
                                     color:[UIColor colorWithRed:0.80 green:0.12 blue:0.12 alpha:1.0]];
    _cancelButton.frame = CGRectMake(40.0 + halfWidth, 196.0, halfWidth, 58.0);
    [_cancelButton addTarget:self action:@selector(_cancelTapped) forControlEvents:UIControlEventTouchUpInside];
    [_scrollView addSubview:_cancelButton];

    UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(24.0, 270.0, width - 48.0, 62.0)];
    hint.backgroundColor = [UIColor clearColor];
    hint.textColor = [UIColor colorWithWhite:0.55 alpha:1.0];
    hint.font = [UIFont systemFontOfSize:13.0];
    hint.numberOfLines = 0;
    hint.text = @"Start recording, then press the Home button. Tap the status bar or reopen this app to stop. Cancel discards the video.";
    [_scrollView addSubview:hint];

    _lastLabel = [[UILabel alloc] initWithFrame:CGRectMake(24.0, 340.0, width - 48.0, 46.0)];
    _lastLabel.backgroundColor = [UIColor clearColor];
    _lastLabel.textColor = [UIColor colorWithWhite:0.48 alpha:1.0];
    _lastLabel.font = [UIFont systemFontOfSize:12.0];
    _lastLabel.numberOfLines = 0;
    _lastLabel.text = @"No recording yet.";
    [_scrollView addSubview:_lastLabel];

    UILabel *overlayLabel = [[UILabel alloc] initWithFrame:CGRectMake(24.0, 398.0, width - 110.0, 30.0)];
    overlayLabel.backgroundColor = [UIColor clearColor];
    overlayLabel.textColor = [UIColor colorWithWhite:0.85 alpha:1.0];
    overlayLabel.font = [UIFont systemFontOfSize:15.0];
    overlayLabel.text = @"Floating REC button";
    [_scrollView addSubview:overlayLabel];

    _overlaySwitch = [[UISwitch alloc] initWithFrame:CGRectMake(width - 78.0, 396.0, 51.0, 31.0)];
    _overlaySwitch.on = YES;
    [_overlaySwitch addTarget:self action:@selector(_overlayChanged) forControlEvents:UIControlEventValueChanged];
    [_scrollView addSubview:_overlaySwitch];

    _respringLabel = [[UILabel alloc] initWithFrame:CGRectMake(24.0, 438.0, width - 48.0, 42.0)];
    _respringLabel.backgroundColor = [UIColor clearColor];
    _respringLabel.textColor = [UIColor colorWithRed:1.0 green:0.35 blue:0.35 alpha:1.0];
    _respringLabel.font = [UIFont systemFontOfSize:13.0];
    _respringLabel.numberOfLines = 0;
    _respringLabel.text = @"Respring SpringBoard after installing to activate the recorder.";
    _respringLabel.hidden = YES;
    [_scrollView addSubview:_respringLabel];

    UILabel *footer = [[UILabel alloc] initWithFrame:CGRectMake(20.0, 492.0, width - 40.0, 20.0)];
    footer.backgroundColor = [UIColor clearColor];
    footer.textColor = [UIColor colorWithWhite:0.35 alpha:1.0];
    footer.font = [UIFont systemFontOfSize:11.0];
    footer.textAlignment = NSTextAlignmentCenter;
    footer.text = @"watcord3r 1.1.0";
    [_scrollView addSubview:footer];

    _scrollView.contentSize = CGSizeMake(width, 528.0);

    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                    (__bridge const void *)self,
                                    WRStateChangedCallback,
                                    (__bridge CFStringRef)WRStateChanged,
                                    NULL,
                                    CFNotificationSuspensionBehaviorDeliverImmediately);
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(reloadState)
                                                 name:UIApplicationDidBecomeActiveNotification
                                               object:nil];

    [self reloadState];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reloadState];
}

- (void)dealloc {
    [_tickTimer invalidate];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    CFNotificationCenterRemoveObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                       (__bridge const void *)self,
                                       (__bridge CFStringRef)WRStateChanged,
                                       NULL);
}

- (UIButton *)_buttonWithTitle:(NSString *)title color:(UIColor *)color {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.backgroundColor = color;
    button.layer.cornerRadius = 12.0;
    button.titleLabel.font = [UIFont boldSystemFontOfSize:18.0];
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [button setTitleColor:[UIColor colorWithWhite:1.0 alpha:0.55] forState:UIControlStateHighlighted];
    return button;
}

- (void)reloadState {
    NSString *state = WRStringPref(@"state") ?: @"idle";
    double startedAt = WRDoublePref(@"startedAt");
    NSString *message = WRStringPref(@"message") ?: @"";
    NSString *lastPath = WRStringPref(@"lastPath") ?: @"";

    BOOL recording = [state isEqualToString:@"recording"];
    BOOL starting = [state isEqualToString:@"starting"];
    BOOL review = [state isEqualToString:@"review"];
    BOOL finishing = [state isEqualToString:@"saving"] || [state isEqualToString:@"cancelling"];
    BOOL busy = recording || starting || review || finishing || [state isEqualToString:@"stopping"];

    _startButton.hidden = busy;
    _stopButton.hidden = !(recording || review);
    _cancelButton.hidden = !(recording || starting || review);

    [_stopButton setTitle:(review ? @"Save" : @"Stop & Save") forState:UIControlStateNormal];
    [_cancelButton setTitle:(review ? @"Discard" : @"Cancel") forState:UIControlStateNormal];

    if (recording) {
        _statusLabel.text = @"Recording - tap the status bar or Stop to finish";
        _statusLabel.textColor = [UIColor colorWithRed:1.0 green:0.35 blue:0.35 alpha:1.0];
    } else if (starting) {
        _statusLabel.text = @"Starting...";
        _statusLabel.textColor = [UIColor colorWithRed:1.0 green:0.75 blue:0.30 alpha:1.0];
    } else if (review) {
        _statusLabel.text = @"Stopped - Save or Discard";
        _statusLabel.textColor = [UIColor colorWithRed:1.0 green:0.75 blue:0.30 alpha:1.0];
    } else if (finishing) {
        _statusLabel.text = @"Finishing...";
        _statusLabel.textColor = [UIColor colorWithRed:1.0 green:0.75 blue:0.30 alpha:1.0];
    } else if ([state isEqualToString:@"saved"]) {
        _statusLabel.text = message.length ? message : @"Saved";
        _statusLabel.textColor = [UIColor colorWithRed:0.30 green:0.90 blue:0.40 alpha:1.0];
    } else if ([state isEqualToString:@"cancelled"]) {
        _statusLabel.text = message.length ? message : @"Recording discarded";
        _statusLabel.textColor = [UIColor colorWithWhite:0.65 alpha:1.0];
    } else if ([state isEqualToString:@"error"]) {
        _statusLabel.text = message.length ? message : @"Recording failed";
        _statusLabel.textColor = [UIColor colorWithRed:1.0 green:0.30 blue:0.30 alpha:1.0];
    } else {
        _statusLabel.text = @"Ready";
        _statusLabel.textColor = [UIColor colorWithWhite:0.70 alpha:1.0];
    }

    if (recording || starting) {
        [self _startTicking];
    } else {
        [self _stopTicking];
    }
    [self _updateElapsedWithStart:startedAt recording:recording];

    _lastLabel.text = lastPath.length ? [NSString stringWithFormat:@"Last: %@", lastPath]
                                      : @"No recording yet.";
    _respringLabel.hidden = (WRDoublePref(@"tweakLoadedAt") > 0);
    _overlaySwitch.on = WRBoolPref(@"overlayEnabled", YES);
}

- (void)_startTicking {
    if (_tickTimer) {
        return;
    }
    _tickTimer = [NSTimer scheduledTimerWithTimeInterval:0.5
                                                  target:self
                                                selector:@selector(_tick:)
                                                userInfo:nil
                                                 repeats:YES];
}

- (void)_stopTicking {
    [_tickTimer invalidate];
    _tickTimer = nil;
}

- (void)_tick:(NSTimer *)timer {
    [self reloadState];
}

- (void)_updateElapsedWithStart:(double)startedAt recording:(BOOL)recording {
    if (!recording || startedAt <= 0) {
        _elapsedLabel.text = @"00:00";
        return;
    }
    NSTimeInterval elapsed = CFAbsoluteTimeGetCurrent() - startedAt;
    if (elapsed < 0) {
        elapsed = 0;
    }
    int minutes = (int)(elapsed / 60.0);
    int seconds = (int)elapsed % 60;
    _elapsedLabel.text = [NSString stringWithFormat:@"%02d:%02d", minutes, seconds];
}

- (void)_startTapped {
    if (WRDoublePref(@"tweakLoadedAt") <= 0) {
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Respring required"
                                                        message:@"Respring SpringBoard after installing so MobileSubstrate loads the recorder."
                                                       delegate:nil
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
        [alert show];
        return;
    }
    WRPost(WRStartCommand);
    _statusLabel.text = @"Starting...";
    _statusLabel.textColor = [UIColor colorWithRed:1.0 green:0.75 blue:0.30 alpha:1.0];
    [self performSelector:@selector(reloadState) withObject:nil afterDelay:1.5];
}

- (void)_stopTapped {
    WRPost(WRStopCommand);
    _statusLabel.text = @"Finishing...";
    _statusLabel.textColor = [UIColor colorWithRed:1.0 green:0.75 blue:0.30 alpha:1.0];
    [self performSelector:@selector(reloadState) withObject:nil afterDelay:0.6];
}

- (void)_cancelTapped {
    if ([WRStringPref(@"state") isEqualToString:@"review"]) {
        WRPost(WRCancelCommand);
        _statusLabel.text = @"Discarding...";
        _statusLabel.textColor = [UIColor colorWithWhite:0.65 alpha:1.0];
        [self performSelector:@selector(reloadState) withObject:nil afterDelay:0.6];
        return;
    }
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Discard recording?"
                                                    message:@"The video will not be saved."
                                                   delegate:self
                                          cancelButtonTitle:@"Keep"
                                          otherButtonTitles:@"Discard", nil];
    alert.tag = 1;
    [alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (alertView.tag == 1 && buttonIndex == 1) {
        WRPost(WRCancelCommand);
        _statusLabel.text = @"Discarding...";
        _statusLabel.textColor = [UIColor colorWithWhite:0.65 alpha:1.0];
        [self performSelector:@selector(reloadState) withObject:nil afterDelay:0.6];
    }
}

- (void)_overlayChanged {
    WRSetPref(@"overlayEnabled", @(_overlaySwitch.on));
    WRPost(WROverlayCommand);
}

@end
