#import <Foundation/Foundation.h>

@interface WRScreenRecorder : NSObject

+ (instancetype)sharedRecorder;

- (BOOL)isRecording;
- (BOOL)isBusy;

- (void)startRecording;
- (void)stopRecording;          // stop and save
- (void)stopRecordingForReview; // stop, keep the file, ask Save/Discard
- (void)cancelRecording;        // stop and discard
- (void)saveRecording;          // finalize a reviewed recording
- (void)discardRecording;       // discard a reviewed recording
- (void)toggleRecording;

@end
