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
    textView.text = @"FutiOS 1.5.6\n"
                    @"Unofficial football scores for iOS 6.\n\n"
                    @"Scores, tables, lineups and match details are provided by ESPN. "
                    @"Home and away lineups are shown as separate pitches with formation and bench. "
                    @"Player circles and profiles use SofaScore photos and SofaScore match ratings, with fallback photos only when SofaScore has no image. Tap a player circle or bench row for their profile, season stats, career clubs and recent matches. "
                    @"Each match shows both club crests, the club names, the score in the middle and the goalscorers under each club. "
                    @"Tap any followed club or nation for a full profile: Overview, News, Matches, Table, Stats, Transfers, Squad and Trophies. The Table screen switches between the club's own league and the Champions League. "
                    @"Follow national teams from the + button. Nation matches are grouped at the top of Scores, followed clubs are pinned first, and the Tables tab has a Nations section. Lineups load for matches in every league, not only the main mapped leagues. Use the arrows under Yesterday/Today/Tomorrow, or swipe right, to go back a day. Older scores load only when you go past yesterday. Follow clubs in the Follow tab to see their next fixtures and recent results; tap Load older results to page back through earlier matches and seasons. "
                    @"Shuffle a random league from Follow, catch up in News, "
                    @"and check TV listings in the TV tab. "
                    @"FutiOS is not affiliated with ESPN, FotMob, or any league.\n\n"
                    @"Source: github.com/ryutadpole1/watr3po\n"
                    @"Built with Theos.";
    [self.view addSubview:textView];
}

@end
