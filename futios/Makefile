GO_EASY_ON_ME = 1

ARCHS = armv7

ifeq ($(shell uname -s),Linux)
TARGET = iphone:clang:6.1:5.0
FutiOS_LDFLAGS = -fuse-ld=$(THEOS)/toolchain/linux/iphone/bin/ld
else
TARGET = iphone:clang:latest:5.0
endif

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = FutiOS
FutiOS_FILES = main.m FTAppDelegate.m FTCompat.m FTTheme.m FTHTTP.m FTClient.m FTMatch.m FTStanding.m FTCells.m FTLineupView.m FTImageLoader.m FTPlayerViewController.m FTFollowStore.m FTScoresViewController.m FTMatchViewController.m FTLeaguesViewController.m FTStandingsViewController.m FTFollowViewController.m FTAddClubViewController.m FTTeamViewController.m FTTeamMatchesViewController.m FTTeamOverviewViewController.m FTTeamTableViewController.m FTTeamStatsViewController.m FTTeamTransfersViewController.m FTTeamSquadViewController.m FTTeamTrophiesViewController.m FTWiki.m FTRandomLeagueViewController.m FTNationsViewController.m FTNewsViewController.m FTTVViewController.m FTInfoViewController.m
FutiOS_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
FutiOS_FRAMEWORKS = UIKit Foundation CoreGraphics Security QuartzCore
FutiOS_RESOURCE_FILES = Icon.png Icon@2x.png Icon-small.png Icon-small@2x.png Icon-40.png Icon-40@2x.png Icon-60@2x.png Icon-72.png Icon-72@2x.png Icon-76.png Icon-76@2x.png Default.png Default@2x.png Default-568h@2x.png Default-Portrait.png Default-Portrait@2x.png isrg-root-yr.cer isrg-root-x1.cer isrg-root-x2.cer isrg-root-ye.cer usertrust-rsa.cer starfield-g2.cer gts-root-r4.cer globalsign-root-ca.cer

include $(THEOS_MAKE_PATH)/application.mk
