#import "FTTheme.h"

@implementation FTTheme

+ (UIColor *)background {
    return [UIColor colorWithWhite:0.05 alpha:1.0];
}

+ (UIColor *)cell {
    return [UIColor colorWithWhite:0.10 alpha:1.0];
}

+ (UIColor *)header {
    return [UIColor colorWithWhite:0.16 alpha:1.0];
}

+ (UIColor *)separator {
    return [UIColor colorWithWhite:0.22 alpha:1.0];
}

+ (UIColor *)accent {
    return [UIColor colorWithRed:0.0 green:0.78 blue:0.35 alpha:1.0];
}

+ (UIColor *)text {
    return [UIColor whiteColor];
}

+ (UIColor *)muted {
    return [UIColor colorWithWhite:0.68 alpha:1.0];
}

+ (UIFont *)font:(CGFloat)size {
    return [UIFont systemFontOfSize:size];
}

+ (UIFont *)boldFont:(CGFloat)size {
    return [UIFont boldSystemFontOfSize:size];
}

+ (void)styleNavigationBar:(UINavigationBar *)bar {
    bar.barStyle = UIBarStyleBlack;
    bar.translucent = NO;
    bar.tintColor = [self accent];
    bar.titleTextAttributes = @{
        UITextAttributeTextColor: [UIColor whiteColor],
        UITextAttributeFont: [UIFont boldSystemFontOfSize:17]
    };
}

+ (void)styleTabBar:(UITabBar *)bar {
    bar.tintColor = [self accent];
    bar.selectedImageTintColor = [self accent];
}

+ (void)styleTableView:(UITableView *)table {
    table.backgroundColor = [self background];
    table.separatorColor = [self separator];
    table.indicatorStyle = UIScrollViewIndicatorStyleWhite;
}

@end
