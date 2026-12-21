#import "WRScreenRecorder.h"
#import "WROverlay.h"

#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreVideo/CoreVideo.h>
#import <Accelerate/Accelerate.h>
#import <mach/mach.h>
#import <dlfcn.h>
#import <unistd.h>
#import <string.h>

typedef struct __WRIOSurface *WRIOSurfaceRef;

static NSString *const WRPrefsSuite = @"com.wat3ruse.screenrecorder";
static NSString *const WRStateChangedNotification = @"com.wat3ruse.screenrecorder.stateChanged";

static WRIOSurfaceRef (*WRIOSurfaceCreate)(CFDictionaryRef);
static kern_return_t (*WRIOSurfaceLock)(WRIOSurfaceRef, uint32_t, uint32_t *);
static kern_return_t (*WRIOSurfaceUnlock)(WRIOSurfaceRef, uint32_t, uint32_t *);
static void *(*WRIOSurfaceGetBaseAddress)(WRIOSurfaceRef);
static size_t (*WRIOSurfaceGetBytesPerRow)(WRIOSurfaceRef);
static void (*WRCARenderServerRenderDisplay)(mach_port_t, CFStringRef, WRIOSurfaceRef, int, int);

static const int WRFramesPerSecond = 24;

static void WRSetPreference(NSString *key, id value) {
    CFPreferencesSetAppValue((__bridge CFStringRef)key,
                             (__bridge CFPropertyListRef)value,
                             (__bridge CFStringRef)WRPrefsSuite);
    CFPreferencesAppSynchronize((__bridge CFStringRef)WRPrefsSuite);
}

static void WRPostStateChanged(void) {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         (__bridge CFStringRef)WRStateChangedNotification,
                                         NULL, NULL, true);
}

static BOOL WRLoadPrivateSymbols(void) {
    if (WRIOSurfaceCreate && WRCARenderServerRenderDisplay) {
        return YES;
    }

    void *iosurface = dlopen("/System/Library/PrivateFrameworks/IOSurface.framework/IOSurface", RTLD_LAZY);
    if (!iosurface) {
        iosurface = dlopen("/System/Library/Frameworks/IOSurface.framework/IOSurface", RTLD_LAZY);
    }
    if (!iosurface) {
        iosurface = RTLD_DEFAULT;
    }

    WRIOSurfaceCreate = (WRIOSurfaceRef (*)(CFDictionaryRef))dlsym(iosurface, "IOSurfaceCreate");
    WRIOSurfaceLock = (kern_return_t (*)(WRIOSurfaceRef, uint32_t, uint32_t *))dlsym(iosurface, "IOSurfaceLock");
    WRIOSurfaceUnlock = (kern_return_t (*)(WRIOSurfaceRef, uint32_t, uint32_t *))dlsym(iosurface, "IOSurfaceUnlock");
    WRIOSurfaceGetBaseAddress = (void *(*)(WRIOSurfaceRef))dlsym(iosurface, "IOSurfaceGetBaseAddress");
    WRIOSurfaceGetBytesPerRow = (size_t (*)(WRIOSurfaceRef))dlsym(iosurface, "IOSurfaceGetBytesPerRow");

    void *quartzcore = dlopen("/System/Library/Frameworks/QuartzCore.framework/QuartzCore", RTLD_LAZY);
    WRCARenderServerRenderDisplay = (void (*)(mach_port_t, CFStringRef, WRIOSurfaceRef, int, int))
        dlsym(quartzcore ? quartzcore : RTLD_DEFAULT, "CARenderServerRenderDisplay");

    return WRIOSurfaceCreate && WRIOSurfaceLock && WRIOSurfaceUnlock &&
           WRIOSurfaceGetBaseAddress && WRIOSurfaceGetBytesPerRow &&
           WRCARenderServerRenderDisplay;
}

@implementation WRScreenRecorder {
    BOOL _isRecording;
    BOOL _pendingStart;
    BOOL _stopping;
    BOOL _reviewing;
    BOOL _cancelRequested;
    BOOL _askAfterStop;
    NSUInteger _startGeneration;

    WRIOSurfaceRef _surface;
    size_t _captureWidth;
    size_t _captureHeight;
    size_t _captureBytesPerRow;
    size_t _encodeWidth;
    size_t _encodeHeight;

    AVAssetWriter *_writer;
    AVAssetWriterInput *_input;
    AVAssetWriterInputPixelBufferAdaptor *_adaptor;
    NSString *_outputPath;

    CFTimeInterval _startTime;
    CFAbsoluteTime _startedAtWall;
    dispatch_queue_t _captureQueue;
}

+ (instancetype)sharedRecorder {
    static WRScreenRecorder *recorder = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        recorder = [[WRScreenRecorder alloc] init];
    });
    return recorder;
}

- (id)init {
    self = [super init];
    if (self) {
        _captureQueue = dispatch_queue_create("com.wat3ruse.screenrecorder.capture", DISPATCH_QUEUE_SERIAL);
    }
    return self;
}

#pragma mark - State

- (BOOL)isRecording {
    @synchronized (self) {
        return _isRecording || _pendingStart;
    }
}

- (BOOL)isBusy {
    @synchronized (self) {
        return _isRecording || _pendingStart || _reviewing || _writer != nil;
    }
}

- (void)_publishState:(NSString *)state message:(NSString *)message path:(NSString *)path {
    WRSetPreference(@"state", state);
    WRSetPreference(@"message", message ?: @"");
    WRSetPreference(@"startedAt", @(_startedAtWall));
    WRSetPreference(@"lastPath", path ?: @"");
    WRSetPreference(@"updatedAt", @(CFAbsoluteTimeGetCurrent()));
    WRPostStateChanged();
}

- (void)_resetSession {
    @synchronized (self) {
        _isRecording = NO;
        _pendingStart = NO;
        _stopping = NO;
        _reviewing = NO;
        _cancelRequested = NO;
        _askAfterStop = NO;
        _startedAtWall = 0;
    }
    if (_surface) {
        CFRelease(_surface);
        _surface = NULL;
    }
}

#pragma mark - Commands

- (void)toggleRecording {
    BOOL reviewing = NO;
    BOOL recording = NO;
    @synchronized (self) {
        reviewing = _reviewing;
        recording = _isRecording && !_stopping;
    }
    if (reviewing) {
        [self saveRecording];
        return;
    }
    if (recording) {
        [self stopRecording];
        return;
    }
    if (![self isBusy]) {
        [self startRecording];
    }
}

- (void)startRecording {
    NSUInteger generation = 0;
    @synchronized (self) {
        if (_isRecording || _pendingStart || _reviewing || _writer != nil) {
            return;
        }
        _pendingStart = YES;
        _stopping = NO;
        _cancelRequested = NO;
        _askAfterStop = NO;
        _startGeneration++;
        generation = _startGeneration;
    }

    [self _publishState:@"starting" message:nil path:nil];
    [[WROverlay sharedOverlay] hideIdleButton];
    [[WROverlay sharedOverlay] showToast:@"Recording starts in 1 second\nTap the status bar to stop"];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        BOOL proceed = NO;
        @synchronized (self) {
            if (_pendingStart && _startGeneration == generation) {
                _pendingStart = NO;
                proceed = YES;
            }
        }
        if (!proceed) {
            return;
        }
        [[WROverlay sharedOverlay] hideToast];

        if (![self _setup]) {
            [self _publishState:@"error" message:@"Could not start the recorder" path:nil];
            [[WROverlay sharedOverlay] showToast:@"Could not start the recorder"];
            [[WROverlay sharedOverlay] showIdleButton];
            return;
        }

        @synchronized (self) {
            _isRecording = YES;
            _stopping = NO;
            _cancelRequested = NO;
            _askAfterStop = NO;
            _startedAtWall = CFAbsoluteTimeGetCurrent();
        }
        [self _publishState:@"recording" message:nil path:nil];

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [[WROverlay sharedOverlay] showStopArea];
            [self _runCaptureLoop];
        });
    });
}

- (void)stopRecording {
    BOOL pending = NO;
    BOOL reviewing = NO;
    @synchronized (self) {
        if (_pendingStart) {
            _pendingStart = NO;
            _startGeneration++;
            pending = YES;
        } else if (_reviewing && _writer) {
            _reviewing = NO;
            reviewing = YES;
        } else if (_isRecording && !_stopping) {
            _isRecording = NO;
            _stopping = YES;
            _cancelRequested = NO;
            _askAfterStop = NO;
        } else {
            return;
        }
    }

    if (pending) {
        [[WROverlay sharedOverlay] hideToast];
        [self _publishState:@"idle" message:@"Recording cancelled" path:nil];
        [[WROverlay sharedOverlay] showIdleButton];
        return;
    }
    if (reviewing) {
        [[WROverlay sharedOverlay] hideReviewPanel];
        [self _finalizeEncoding];
        return;
    }

    [[WROverlay sharedOverlay] hideStopArea];
    [self _publishState:@"saving" message:nil path:_outputPath];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[WROverlay sharedOverlay] showToast:@"Saving video"];
    });
}

- (void)stopRecordingForReview {
    @synchronized (self) {
        if (!_isRecording || _stopping) {
            return;
        }
        _isRecording = NO;
        _stopping = YES;
        _cancelRequested = NO;
        _askAfterStop = YES;
    }

    [[WROverlay sharedOverlay] hideStopArea];
    [self _publishState:@"stopping" message:nil path:_outputPath];
}

- (void)cancelRecording {
    BOOL pending = NO;
    BOOL reviewing = NO;
    @synchronized (self) {
        if (_pendingStart) {
            _pendingStart = NO;
            _startGeneration++;
            pending = YES;
        } else if (_reviewing && _writer) {
            _reviewing = NO;
            reviewing = YES;
        } else if (_isRecording && !_stopping) {
            _isRecording = NO;
            _stopping = YES;
            _cancelRequested = YES;
            _askAfterStop = NO;
        } else {
            return;
        }
    }

    [[WROverlay sharedOverlay] hideStopArea];
    [[WROverlay sharedOverlay] hideReviewPanel];

    if (pending) {
        [[WROverlay sharedOverlay] hideToast];
        [self _publishState:@"cancelled" message:@"Recording cancelled" path:nil];
        [[WROverlay sharedOverlay] showIdleButton];
        return;
    }
    if (reviewing) {
        [self _cancelEncoding];
        return;
    }

    [self _publishState:@"cancelling" message:nil path:_outputPath];
}

- (void)saveRecording {
    @synchronized (self) {
        if (!_reviewing || !_writer) {
            return;
        }
        _reviewing = NO;
    }
    [[WROverlay sharedOverlay] hideReviewPanel];
    [self _finalizeEncoding];
}

- (void)discardRecording {
    @synchronized (self) {
        if (!_reviewing || !_writer) {
            return;
        }
        _reviewing = NO;
    }
    [[WROverlay sharedOverlay] hideReviewPanel];
    [self _cancelEncoding];
}

#pragma mark - Setup

- (void)_computeCaptureSizes {
    CGRect bounds = [UIScreen mainScreen].bounds;
    CGFloat scale = [UIScreen mainScreen].scale;
    BOOL isPad = ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad);

    // The hardware framebuffer is portrait on iPhone and landscape on iPad.
    CGFloat nativeWidth = (isPad ? bounds.size.height : bounds.size.width) * scale;
    CGFloat nativeHeight = (isPad ? bounds.size.width : bounds.size.height) * scale;

    _captureWidth = ((size_t)nativeWidth) & ~1u;
    _captureHeight = ((size_t)nativeHeight) & ~1u;
    _captureBytesPerRow = _captureWidth * 4;

    _encodeWidth = _captureWidth;
    _encodeHeight = _captureHeight;

    // H.264 level 4.1 tops out at 1920x1080; iPad 3/4 are larger, so encode at half size.
    if (_encodeWidth * _encodeHeight > 1920u * 1080u) {
        _encodeWidth = (_encodeWidth / 2) & ~1u;
        _encodeHeight = (_encodeHeight / 2) & ~1u;
    }
}

- (BOOL)_createSurface {
    NSDictionary *properties = @{
        @"IOSurfaceIsGlobal": @YES,
        @"IOSurfaceBytesPerElement": @4,
        @"IOSurfaceBytesPerRow": @(_captureBytesPerRow),
        @"IOSurfaceWidth": @(_captureWidth),
        @"IOSurfaceHeight": @(_captureHeight),
        @"IOSurfacePixelFormat": @(0x42475241), // 'BGRA', matching kCVPixelFormatType_32BGRA
        @"IOSurfaceAllocSize": @(_captureBytesPerRow * _captureHeight)
    };
    _surface = WRIOSurfaceCreate((__bridge CFDictionaryRef)properties);
    if (!_surface) {
        NSLog(@"[WRScreenRecorder] IOSurfaceCreate failed (%zux%zu)", _captureWidth, _captureHeight);
        return NO;
    }
    return YES;
}

- (NSInteger)_bitrate {
    double pixels = (double)_encodeWidth * (double)_encodeHeight;
    return (pixels > 1280.0 * 720.0) ? 6000000 : 4000000;
}

- (NSDictionary *)_outputSettingsWithProfile:(NSString *)profile {
    NSDictionary *compression = @{
        AVVideoAverageBitRateKey: @([self _bitrate]),
        AVVideoMaxKeyFrameIntervalKey: @(WRFramesPerSecond * 2),
        AVVideoProfileLevelKey: profile
    };
    return @{
        AVVideoCodecKey: AVVideoCodecH264,
        AVVideoWidthKey: @(_encodeWidth),
        AVVideoHeightKey: @(_encodeHeight),
        AVVideoCompressionPropertiesKey: compression
    };
}

- (NSString *)_outputDirectory {
    NSArray *candidates = @[
        @"/var/mobile/Media/DCIM/100APPLE",
        @"/var/mobile/Library/WRScreenRecorder",
        @"/tmp/WRScreenRecorder"
    ];
    NSFileManager *fileManager = [NSFileManager defaultManager];
    for (NSString *directory in candidates) {
        if (![fileManager fileExistsAtPath:directory]) {
            [fileManager createDirectoryAtPath:directory
                   withIntermediateDirectories:YES
                                    attributes:@{NSFilePosixPermissions: @0755}
                                         error:NULL];
        }
        if (access([directory fileSystemRepresentation], W_OK) == 0) {
            return directory;
        }
    }
    return NSTemporaryDirectory();
}

- (BOOL)_setupWriter {
    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSString *directory = [self _outputDirectory];

    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    [formatter setDateFormat:@"yyyy-MM-dd_HH-mm-ss"];
    NSString *name = [NSString stringWithFormat:@"WR-%@.mp4", [formatter stringFromDate:[NSDate date]]];
    _outputPath = [directory stringByAppendingPathComponent:name];
    [fileManager removeItemAtPath:_outputPath error:NULL];

    NSError *error = nil;
    _writer = [[AVAssetWriter alloc] initWithURL:[NSURL fileURLWithPath:_outputPath]
                                        fileType:AVFileTypeMPEG4
                                           error:&error];
    if (!_writer) {
        NSLog(@"[WRScreenRecorder] AVAssetWriter failed: %@", error);
        return NO;
    }

    NSDictionary *settings = [self _outputSettingsWithProfile:AVVideoProfileLevelH264Main31];
    if (![_writer canApplyOutputSettings:settings forMediaType:AVMediaTypeVideo]) {
        settings = [self _outputSettingsWithProfile:AVVideoProfileLevelH264Baseline30];
    }
    if (![_writer canApplyOutputSettings:settings forMediaType:AVMediaTypeVideo]) {
        NSLog(@"[WRScreenRecorder] no usable H.264 output settings");
        return NO;
    }

    _input = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeVideo outputSettings:settings];
    _input.expectsMediaDataInRealTime = YES;
    _input.mediaTimeScale = 600;
    if (![_writer canAddInput:_input]) {
        return NO;
    }
    [_writer addInput:_input];

    _adaptor = [AVAssetWriterInputPixelBufferAdaptor
        assetWriterInputPixelBufferAdaptorWithAssetWriterInput:_input
                                     sourcePixelBufferAttributes:@{
        (__bridge id)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA),
        (__bridge id)kCVPixelBufferWidthKey: @(_encodeWidth),
        (__bridge id)kCVPixelBufferHeightKey: @(_encodeHeight)
    }];

    if (![_writer startWriting]) {
        NSLog(@"[WRScreenRecorder] startWriting failed: %@", _writer.error);
        return NO;
    }
    [_writer startSessionAtSourceTime:kCMTimeZero];

    if (!_adaptor.pixelBufferPool) {
        NSLog(@"[WRScreenRecorder] pixel buffer pool unavailable");
        return NO;
    }
    return YES;
}

- (BOOL)_setup {
    if (!WRLoadPrivateSymbols()) {
        NSLog(@"[WRScreenRecorder] required private symbols are unavailable");
        return NO;
    }
    [self _computeCaptureSizes];
    if (![self _createSurface]) {
        return NO;
    }
    if (![self _setupWriter]) {
        [self _teardown];
        return NO;
    }
    return YES;
}

- (void)_teardown {
    if (_writer && _writer.status == AVAssetWriterStatusWriting) {
        [_writer cancelWriting];
    }
    if (_surface) {
        CFRelease(_surface);
        _surface = NULL;
    }
    _writer = nil;
    _input = nil;
    _adaptor = nil;
    _outputPath = nil;
}

#pragma mark - Capture

- (void)_runCaptureLoop {
    _startTime = CACurrentMediaTime();
    dispatch_async(_captureQueue, ^{
        useconds_t frameDelay = (useconds_t)(1000000.0 / (double)WRFramesPerSecond);

        while ([self _shouldCapture]) {
            @autoreleasepool {
                if (!_input.readyForMoreMediaData) {
                    usleep(2000);
                    continue;
                }

                CFTimeInterval now = CACurrentMediaTime();

                CVPixelBufferRef pixelBuffer = NULL;
                CVReturn result = CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault,
                                                                    _adaptor.pixelBufferPool,
                                                                    &pixelBuffer);
                if (result != kCVReturnSuccess || !pixelBuffer) {
                    usleep(2000);
                    continue;
                }

                if (WRIOSurfaceLock(_surface, 0, NULL) != KERN_SUCCESS) {
                    CVPixelBufferRelease(pixelBuffer);
                    usleep(2000);
                    continue;
                }
                WRCARenderServerRenderDisplay(0, CFSTR("LCD"), _surface, 0, 0);
                [self _copySurfaceToPixelBuffer:pixelBuffer];
                WRIOSurfaceUnlock(_surface, 0, NULL);

                CMTime presentationTime = CMTimeMakeWithSeconds(now - _startTime, 600);
                if (![_adaptor appendPixelBuffer:pixelBuffer withPresentationTime:presentationTime]) {
                    NSLog(@"[WRScreenRecorder] append failed: %@", _writer.error);
                    CVPixelBufferRelease(pixelBuffer);
                    break;
                }
                CVPixelBufferRelease(pixelBuffer);
            }
            usleep(frameDelay);
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            [self _captureStopped];
        });
    });
}

- (BOOL)_shouldCapture {
    @synchronized (self) {
        return _isRecording;
    }
}

- (void)_copySurfaceToPixelBuffer:(CVPixelBufferRef)pixelBuffer {
    uint8_t *source = (uint8_t *)WRIOSurfaceGetBaseAddress(_surface);
    size_t sourceBytesPerRow = WRIOSurfaceGetBytesPerRow(_surface);

    CVPixelBufferLockBaseAddress(pixelBuffer, 0);
    uint8_t *destination = (uint8_t *)CVPixelBufferGetBaseAddress(pixelBuffer);
    size_t destinationBytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer);
    if (!source || !destination) {
        CVPixelBufferUnlockBaseAddress(pixelBuffer, 0);
        return;
    }

    if (_captureWidth == _encodeWidth && _captureHeight == _encodeHeight) {
        if (sourceBytesPerRow == destinationBytesPerRow) {
            memcpy(destination, source, destinationBytesPerRow * _encodeHeight);
        } else {
            for (size_t row = 0; row < _encodeHeight; row++) {
                memcpy(destination + row * destinationBytesPerRow,
                       source + row * sourceBytesPerRow,
                       _encodeWidth * 4);
            }
        }
    } else {
        vImage_Buffer sourceBuffer = { source, _captureHeight, _captureWidth, sourceBytesPerRow };
        vImage_Buffer destinationBuffer = { destination, _encodeHeight, _encodeWidth, destinationBytesPerRow };
        vImageScale_ARGB8888(&sourceBuffer, &destinationBuffer, NULL, kvImageNoFlags);
    }

    CVPixelBufferUnlockBaseAddress(pixelBuffer, 0);
}

#pragma mark - Finish

- (void)_captureStopped {
    if (_surface) {
        CFRelease(_surface);
        _surface = NULL;
    }

    BOOL cancel = NO;
    BOOL review = NO;
    @synchronized (self) {
        cancel = _cancelRequested;
        review = _askAfterStop;
        _stopping = NO;
    }

    if (cancel) {
        [self _cancelEncoding];
        return;
    }
    if (review) {
        @synchronized (self) {
            _reviewing = YES;
        }
        [self _publishState:@"review" message:@"Save or discard this recording" path:_outputPath];
        [[WROverlay sharedOverlay] showReviewPanel];
        return;
    }
    [self _finalizeEncoding];
}

- (void)_finalizeEncoding {
    AVAssetWriter *writer = nil;
    AVAssetWriterInput *input = nil;
    NSString *path = nil;
    @synchronized (self) {
        writer = _writer;
        input = _input;
        path = _outputPath;
        _writer = nil;
        _input = nil;
        _adaptor = nil;
        _outputPath = nil;
        _reviewing = NO;
    }

    if (!writer) {
        [self _resetSession];
        return;
    }

    [self _publishState:@"saving" message:nil path:path];
    [input markAsFinished];
    [writer finishWritingWithCompletionHandler:^{
        dispatch_async(dispatch_get_main_queue(), ^{
            if (writer.status == AVAssetWriterStatusCompleted) {
                [self _publishState:@"saved" message:@"Saved to Camera Roll" path:path];
                UISaveVideoAtPathToSavedPhotosAlbum(path, self,
                    @selector(video:didFinishSavingWithError:contextInfo:), NULL);
            } else {
                NSLog(@"[WRScreenRecorder] writing failed: %@", writer.error);
                [self _publishState:@"error" message:@"Recording failed" path:path];
                [[WROverlay sharedOverlay] showToast:@"Recording failed"];
                [[WROverlay sharedOverlay] showIdleButton];
            }
            [self _resetSession];
        });
    }];
}

- (void)_cancelEncoding {
    AVAssetWriter *writer = nil;
    NSString *path = nil;
    @synchronized (self) {
        writer = _writer;
        path = _outputPath;
        _writer = nil;
        _input = nil;
        _adaptor = nil;
        _outputPath = nil;
        _reviewing = NO;
    }

    if (writer && writer.status == AVAssetWriterStatusWriting) {
        [writer cancelWriting];
    }
    if (path) {
        [[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
    }

    [self _publishState:@"cancelled" message:@"Recording discarded" path:nil];
    [[WROverlay sharedOverlay] hideReviewPanel];
    [[WROverlay sharedOverlay] showIdleButton];
    [self _resetSession];
}

- (void)video:(NSString *)videoPath didFinishSavingWithError:(NSError *)error contextInfo:(void *)contextInfo {
    if (error) {
        NSLog(@"[WRScreenRecorder] Camera Roll import failed: %@", error);
        NSString *directory = [videoPath stringByDeletingLastPathComponent];
        [self _publishState:@"saved" message:[NSString stringWithFormat:@"Saved to %@", directory] path:videoPath];
        [[WROverlay sharedOverlay] showToast:[NSString stringWithFormat:@"Saved to %@", directory]];
    } else {
        [self _publishState:@"saved" message:@"Saved to Camera Roll" path:videoPath];
        [[WROverlay sharedOverlay] showToast:@"Saved to Camera Roll"];
    }
    [[WROverlay sharedOverlay] showIdleButton];
}

@end
