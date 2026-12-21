#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#import "WROverlay.h"
#import "WRScreenRecorder.h"

static NSString *const WRPrefsSuite = @"com.wat3ruse.screenrecorder";

static NSString *const WRStartCommand = @"com.wat3ruse.screenrecorder.command.start";
static NSString *const WRStopCommand = @"com.wat3ruse.screenrecorder.command.stop";
static NSString *const WRCancelCommand = @"com.wat3ruse.screenrecorder.command.cancel";
static NSString *const WRToggleCommand = @"com.wat3ruse.screenrecorder.command.toggle";
static NSString *const WROverlayCommand = @"com.wat3ruse.screenrecorder.command.overlayChanged";

static void WRCommandCallback(CFNotificationCenterRef center,
                               void *observer,
                               CFStringRef name,
                               const void *object,
                               CFDictionaryRef userInfo) {
    NSString *command = (__bridge NSString *)name;
    dispatch_async(dispatch_get_main_queue(), ^{
        WRScreenRecorder *recorder = [WRScreenRecorder sharedRecorder];
        if ([command isEqualToString:WRStartCommand]) {
            [recorder startRecording];
        } else if ([command isEqualToString:WRStopCommand]) {
            [recorder stopRecording];
        } else if ([command isEqualToString:WRCancelCommand]) {
            [recorder cancelRecording];
        } else if ([command isEqualToString:WRToggleCommand]) {
            [recorder toggleRecording];
        } else if ([command isEqualToString:WROverlayCommand]) {
            [[WROverlay sharedOverlay] reloadOverlaySetting];
        }
    });
}

static void WRRegisterCommands(void) {
    CFNotificationCenterRef center = CFNotificationCenterGetDarwinNotifyCenter();
    NSArray *names = @[WRStartCommand, WRStopCommand, WRCancelCommand, WRToggleCommand, WROverlayCommand];
    for (NSString *name in names) {
        CFNotificationCenterAddObserver(center,
                                        NULL,
                                        WRCommandCallback,
                                        (__bridge CFStringRef)name,
                                        NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);
    }
}

%hook SpringBoard

- (void)applicationDidFinishLaunching:(id)application {
    %orig;
    [[WROverlay sharedOverlay] showIdleButton];
}

%end

%ctor {
    @autoreleasepool {
        CFPreferencesSetAppValue(CFSTR("tweakLoadedAt"),
                                 (__bridge CFPropertyListRef)@(CFAbsoluteTimeGetCurrent()),
                                 (__bridge CFStringRef)WRPrefsSuite);
        CFPreferencesAppSynchronize((__bridge CFStringRef)WRPrefsSuite);
        WRRegisterCommands();
        NSLog(@"[WRScreenRecorder] loaded");
    }
}
