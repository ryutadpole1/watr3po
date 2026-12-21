#import "FTCompat.h"
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>

static char FTRefreshControlKey;
static char FTRefreshButtonKey;

static id FTRefreshControlGetter(id self, SEL _cmd) {
    return objc_getAssociatedObject(self, &FTRefreshControlKey);
}

static void FTAddRefreshButton(UIViewController *controller) {
    if (objc_getAssociatedObject(controller, &FTRefreshButtonKey)) {
        return;
    }
    SEL loadSelector = NSSelectorFromString(@"load");
    if (![controller respondsToSelector:loadSelector]) {
        return;
    }

    UIBarButtonItem *refresh = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemRefresh
                                                                             target:controller
                                                                             action:loadSelector];
    NSMutableArray *items = [NSMutableArray array];
    if (controller.navigationItem.rightBarButtonItems.count > 0) {
        [items addObjectsFromArray:controller.navigationItem.rightBarButtonItems];
    } else if (controller.navigationItem.rightBarButtonItem) {
        [items addObject:controller.navigationItem.rightBarButtonItem];
    }
    [items insertObject:refresh atIndex:0];
    controller.navigationItem.rightBarButtonItems = items;
    objc_setAssociatedObject(controller, &FTRefreshButtonKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void FTRefreshControlSetter(id self, SEL _cmd, id control) {
    objc_setAssociatedObject(self, &FTRefreshControlKey, control, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([UIRefreshControl class]) {
        return;
    }

    __weak UIViewController *weakController = (UIViewController *)self;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *controller = weakController;
        if (controller) {
            FTAddRefreshButton(controller);
        }
    });
}

static id FTArrayObjectAtIndexedSubscript(id self, SEL _cmd, NSUInteger index) {
    return [self objectAtIndex:index];
}

static void FTMutableArraySetObjectAtIndexedSubscript(id self, SEL _cmd, id object, NSUInteger index) {
    [self replaceObjectAtIndex:index withObject:object];
}

static id FTDictionaryObjectForKeyedSubscript(id self, SEL _cmd, id key) {
    return [self objectForKey:key];
}

static void FTMutableDictionarySetObjectForKeyedSubscript(id self, SEL _cmd, id object, id key) {
    if (object) {
        [self setObject:object forKey:key];
    } else {
        [self removeObjectForKey:key];
    }
}

void FTInstallIOS5Compatibility(void) {
    if (![UITableViewController instancesRespondToSelector:@selector(refreshControl)]) {
        class_addMethod([UITableViewController class], @selector(refreshControl), (IMP)FTRefreshControlGetter, "@@:");
        class_addMethod([UITableViewController class], @selector(setRefreshControl:), (IMP)FTRefreshControlSetter, "v@:@");
    }

    if (![NSArray instancesRespondToSelector:@selector(objectAtIndexedSubscript:)]) {
        class_addMethod([NSArray class], @selector(objectAtIndexedSubscript:), (IMP)FTArrayObjectAtIndexedSubscript, "@@:I");
    }
    if (![NSMutableArray instancesRespondToSelector:@selector(setObject:atIndexedSubscript:)]) {
        class_addMethod([NSMutableArray class], @selector(setObject:atIndexedSubscript:), (IMP)FTMutableArraySetObjectAtIndexedSubscript, "v@:@I");
    }
    if (![NSDictionary instancesRespondToSelector:@selector(objectForKeyedSubscript:)]) {
        class_addMethod([NSDictionary class], @selector(objectForKeyedSubscript:), (IMP)FTDictionaryObjectForKeyedSubscript, "@@:@");
    }
    if (![NSMutableDictionary instancesRespondToSelector:@selector(setObject:forKeyedSubscript:)]) {
        class_addMethod([NSMutableDictionary class], @selector(setObject:forKeyedSubscript:), (IMP)FTMutableDictionarySetObjectForKeyedSubscript, "v@:@@");
    }
}
