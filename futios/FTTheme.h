#import <UIKit/UIKit.h>

@interface FTTheme : NSObject

+ (UIColor *)background;
+ (UIColor *)cell;
+ (UIColor *)header;
+ (UIColor *)separator;
+ (UIColor *)accent;
+ (UIColor *)bar;
+ (UIColor *)barTint;
+ (UIColor *)text;
+ (UIColor *)muted;
+ (UIFont *)boldFont:(CGFloat)size;
+ (UIFont *)font:(CGFloat)size;

+ (void)styleNavigationBar:(UINavigationBar *)bar;
+ (void)styleTabBar:(UITabBar *)bar;
+ (void)styleTableView:(UITableView *)table;

@end
