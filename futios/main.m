#import <UIKit/UIKit.h>
#import "FTAppDelegate.h"
#import "FTCompat.h"

int main(int argc, char *argv[]) {
    @autoreleasepool {
        FTInstallIOS5Compatibility();
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([FTAppDelegate class]));
    }
}
