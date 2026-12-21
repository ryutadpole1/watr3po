#import "FTAppDelegate.h"
#import "FTTheme.h"
#import "FTScoresViewController.h"
#import "FTLeaguesViewController.h"
#import "FTFollowViewController.h"
#import "FTNewsViewController.h"
#import "FTTVViewController.h"

@implementation FTAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];

    FTScoresViewController *scores = [[FTScoresViewController alloc] init];
    UINavigationController *scoresNav = [[UINavigationController alloc] initWithRootViewController:scores];
    UITabBarItem *scoresItem = [[UITabBarItem alloc] initWithTabBarSystemItem:UITabBarSystemItemSearch tag:0];
    scoresItem.title = @"Scores";
    scoresNav.tabBarItem = scoresItem;

    FTFollowViewController *follow = [[FTFollowViewController alloc] init];
    UINavigationController *followNav = [[UINavigationController alloc] initWithRootViewController:follow];
    UITabBarItem *followItem = [[UITabBarItem alloc] initWithTabBarSystemItem:UITabBarSystemItemFavorites tag:1];
    followItem.title = @"Follow";
    followNav.tabBarItem = followItem;

    FTNewsViewController *news = [[FTNewsViewController alloc] init];
    UINavigationController *newsNav = [[UINavigationController alloc] initWithRootViewController:news];
    UITabBarItem *newsItem = [[UITabBarItem alloc] initWithTabBarSystemItem:UITabBarSystemItemBookmarks tag:2];
    newsItem.title = @"News";
    newsNav.tabBarItem = newsItem;

    FTTVViewController *tv = [[FTTVViewController alloc] init];
    UINavigationController *tvNav = [[UINavigationController alloc] initWithRootViewController:tv];
    UITabBarItem *tvItem = [[UITabBarItem alloc] initWithTabBarSystemItem:UITabBarSystemItemFeatured tag:3];
    tvItem.title = @"TV";
    tvNav.tabBarItem = tvItem;

    FTLeaguesViewController *leagues = [[FTLeaguesViewController alloc] init];
    UINavigationController *leaguesNav = [[UINavigationController alloc] initWithRootViewController:leagues];
    UITabBarItem *leaguesItem = [[UITabBarItem alloc] initWithTabBarSystemItem:UITabBarSystemItemTopRated tag:4];
    leaguesItem.title = @"Tables";
    leaguesNav.tabBarItem = leaguesItem;

    for (UINavigationController *nav in @[scoresNav, followNav, newsNav, tvNav, leaguesNav]) {
        [FTTheme styleNavigationBar:nav.navigationBar];
    }

    UITabBarController *tabs = [[UITabBarController alloc] init];
    tabs.viewControllers = @[scoresNav, followNav, newsNav, tvNav, leaguesNav];
    [FTTheme styleTabBar:tabs.tabBar];

    self.window.rootViewController = tabs;
    self.window.backgroundColor = [FTTheme background];
    [self.window makeKeyAndVisible];
    return YES;
}

@end
