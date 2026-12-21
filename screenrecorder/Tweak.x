#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#import "WROverlay.h"
#import "WRScreenRecorder.h"

%hook SpringBoard

- (void)applicationDidFinishLaunching:(id)application {
    %orig;
    [[WROverlay sharedOverlay] showIdleButton];
}

%end

%ctor {
    @autoreleasepool {
        NSLog(@"[WRScreenRecorder] loaded");
    }
}
