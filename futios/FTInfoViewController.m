#import "FTInfoViewController.h"
#import "FTTheme.h"

@implementation FTInfoViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Info";
    self.view.backgroundColor = [FTTheme background];

    UITextView *textView = [[UITextView alloc] initWithFrame:self.view.bounds];
    textView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    textView.backgroundColor = [FTTheme background];
    textView.textColor = [FTTheme text];
    textView.font = [FTTheme font:15];
    textView.editable = NO;
    textView.scrollEnabled = YES;
    textView.dataDetectorTypes = UIDataDetectorTypeLink;
    textView.contentInset = UIEdgeInsetsMake(16, 16, 16, 16);
    textView.text = @"FutiOS 1.5.0\n"
                    @"Unofficial football scores for iOS 6.\n\n"
                    @"Scores, tables, lineups and match details are provided by ESPN. "
                    @"Home and away lineups are shown as separate pitches with formation and bench. "
                    @"Player circles show ESPN/SofaScore faces and SofaScore match ratings, with TheSportsDB fallback photos when those are missing. Tap a player circle or bench row for their profile, season stats, career clubs and recent matches. "
                    @"Follow clubs in the Follow tab to see their next fixtures and recent results; tap Load older results to page back through earlier matches and seasons. "
                    @"shuffle a random league from Follow, catch up in News, "
                    @"and check TV listings in the TV tab. "
                    @"FutiOS is not affiliated with ESPN, FotMob, or any league.\n\n"
                    @"Source: github.com/ryutadpole1/watr3po\n"
                    @"Built with Theos.";
    [self.view addSubview:textView];
}

@end
