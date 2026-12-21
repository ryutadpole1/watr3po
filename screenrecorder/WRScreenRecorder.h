#import <Foundation/Foundation.h>

@interface WRScreenRecorder : NSObject

+ (instancetype)sharedRecorder;

- (BOOL)isRecording;
- (void)startRecording;
- (void)stopRecording;
- (void)toggleRecording;

@end
