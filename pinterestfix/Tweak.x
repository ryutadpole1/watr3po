#import <Foundation/Foundation.h>

static void Wat3ruseUncaughtExceptionHandler(NSException *exception) {
    NSLog(@"[wat3ruse] uncaught %@: %@\n%@",
          exception.name,
          exception.reason,
          [exception.callStackSymbols componentsJoinedByString:@"\n"]);
}

%hook CBLActiveUser
- (id)suggestedInterests {
    @try {
        return %orig;
    } @catch (NSException *exception) {
        NSLog(@"[wat3ruse] suggestedInterests exception %@: %@", exception.name, exception.reason);
        return [NSArray array];
    }
}
%end

%ctor {
    NSSetUncaughtExceptionHandler(&Wat3ruseUncaughtExceptionHandler);
    NSLog(@"[wat3ruse] Pinterest iOS 6 fix 1.0.6 loaded");
}
