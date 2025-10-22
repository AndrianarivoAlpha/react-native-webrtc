#import "CustomAudioProcessingModule.h"
#import <RTKWebRTC/RTCAudioBuffer.h>
#import "WebRTCModule.h"

@interface CustomAudioProcessingModule () <RTC_OBJC_TYPE(RTCAudioCustomProcessingDelegate)>
@property (nonatomic, strong, readwrite) WebRTCModule *webRTCModule;
@end

@implementation CustomAudioProcessingModule

- (instancetype)initWithWebRTCModule:(WebRTCModule *)webRTCModule {
    self = [super init];
    if (self) {
        self.webRTCModule = webRTCModule;
    }
    return self;
}

- (instancetype)init {
    self = [super init];
    return self;
}

- (RTC_OBJC_TYPE(RTCAudioProcessingConfig) *)config {
    return self.config;
}

- (void)setConfig:(RTC_OBJC_TYPE(RTCAudioProcessingConfig) *)config {
    self.config = config;
}

#pragma mark - RTKRTCAudioCustomProcessingDelegate

static const NSUInteger kMaxSampleLength = 1024;

- (void)audioProcessingInitializeWithSampleRate:(size_t)sampleRateHz channels:(size_t)channels {
    NSLog(@"Audio Processing Initialized with Sample Rate: %zu, Channels: %zu", sampleRateHz, channels);
}

- (void)audioProcessingProcess:(RTC_OBJC_TYPE(RTCAudioBuffer) *)audioBuffer {

    size_t channels = audioBuffer.channels;
    size_t frames = audioBuffer.frames;

    NSMutableArray *normalizedData = [NSMutableArray array];

    for (size_t channel = 0; channel < channels; channel++) {
        float *channelData = [audioBuffer rawBufferForChannel:channel];
        for (size_t frame = 0; frame < frames && normalizedData.count < kMaxSampleLength; frame++) {
            float normalizedSample = channelData[frame] / 32768.0f; // Assuming 16-bit audio
            [normalizedData addObject:@(normalizedSample)];
        }
    }

    // Use NSDictionary to send the value in the event
    NSDictionary *eventBody = @{ @"samples": normalizedData };
    
    // Send normalized data to React Native
    [self.webRTCModule sendEventWithNameSafely:@"audioSamples" body:eventBody];
}

- (void)audioProcessingRelease {
    NSLog(@"Audio Processing Release called");
}

@end
