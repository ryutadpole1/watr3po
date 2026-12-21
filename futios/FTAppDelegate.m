#import "FTAppDelegate.h"
#import "FTTheme.h"
#import "FTScoresViewController.h"
#import "FTLeaguesViewController.h"
#import "FTInfoViewController.h"

@implementation FTAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];

    FTScoresViewController *scores = [[FTScoresViewController alloc] init];
    UINavigationController *scoresNav = [[UINavigationController alloc] initWithRootViewController:scores];
    UITabBarItem *scoresItem = [[UITabBarItem alloc] initWithTabBarSystemItem:UITabBarSystemItemSearch tag:0];
    scoresItem.title = @"Scores";
    scoresNav.tabBarItem = scoresItem;

    FTLeaguesViewController *leagues = [[FTLeaguesViewController alloc] init];
    UINavigationController *leaguesNav = [[UINavigationController alloc] initWithRootViewController:leagues];
    UITabBarItem *leaguesItem = [[UITabBarItem alloc] initWithTabBarSystemItem:UITabBarSystemItemTopRated tag:1];
    leaguesItem.title = @"Tables";
    leaguesNav.tabBarItem = leaguesItem;

    FTInfoViewController *info = [[FTInfoViewController alloc] init];
    UINavigationController *infoNav = [[UINavigationController alloc] initWithRootViewController:info];
    UITabBarItem *infoItem = [[UITabBarItem alloc] initWithTabBarSystemItem:UITabBarSystemItemMore tag:2];
    infoItem.title = @"Info";
    infoNav.tabBarItem = infoItem;

    for (UINavigationController *nav in @[scoresNav, leaguesNav, infoNav]) {
        [FTTheme styleNavigationBar:nav.navigationBar];
    }

    UITabBarController *tabs = [[UITabBarController alloc] init];
    tabs.viewControllers = @[scoresNav, leaguesNav, infoNav];
    [FTTheme styleTabBar:tabs.tabBar];

    self.window.rootViewController = tabs;
    self.window.backgroundColor = [FTTheme background];
    [self.window makeKeyAndVisible];
    return YES;
}

@end
