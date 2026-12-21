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
    textView.text = @"FutiOS 1.0.0\n"
                    @"Unofficial football scores for iOS 6.\n\n"
                    @"Scores, tables and match details are provided by ESPN. "
                    @"FutiOS is not affiliated with ESPN, FotMob, or any league.\n\n"
                    @"Source: github.com/ryutadpole1/watr3po\n"
                    @"Built with Theos.";
    [self.view addSubview:textView];
}

@end
