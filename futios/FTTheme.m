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

+ (UIColor *)bar {
    return [UIColor colorWithWhite:0.30 alpha:1.0];
}

+ (UIColor *)barTint {
    return [UIColor colorWithWhite:0.80 alpha:1.0];
}

+ (UIColor *)text {
    return [UIColor whiteColor];
}

+ (UIImage *)imageWithColor:(UIColor *)color {
    CGRect rect = CGRectMake(0, 0, 1, 1);
    UIGraphicsBeginImageContext(rect.size);
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGContextSetFillColorWithColor(context, color.CGColor);
    CGContextFillRect(context, rect);
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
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
    bar.tintColor = nil;
    [bar setBackgroundImage:[self imageWithColor:[self bar]] forBarMetrics:UIBarMetricsDefault];
    bar.titleTextAttributes = @{
        UITextAttributeTextColor: [UIColor whiteColor],
        UITextAttributeFont: [UIFont boldSystemFontOfSize:17]
    };
}

+ (void)styleTabBar:(UITabBar *)bar {
    bar.backgroundImage = [self imageWithColor:[self bar]];
    bar.tintColor = [UIColor whiteColor];
    bar.selectedImageTintColor = [UIColor whiteColor];
}

+ (void)styleTableView:(UITableView *)table {
    table.backgroundColor = [self background];
    table.separatorColor = [self separator];
    table.indicatorStyle = UIScrollViewIndicatorStyleWhite;
}

@end
