#import <Foundation/Foundation.h>
#import <RTKWebRTC/RTCAudioProcessingModule.h>
#import <RTKWebRTC/RTCDefaultAudioProcessingModule.h>
#import <React/RCTEventEmitter.h>

NS_ASSUME_NONNULL_BEGIN

@class WebRTCModule;

@interface CustomAudioProcessingModule : RCTEventEmitter <RTC_OBJC_TYPE(RTCAudioCustomProcessingDelegate), RCTBridgeModule>

@property(nonatomic, assign) RTC_OBJC_TYPE(RTCAudioProcessingConfig) *config;
@property (nonatomic, strong, readonly) WebRTCModule *webRTCModule;

- (instancetype)initWithWebRTCModule:(WebRTCModule *)webRTCModule;

@end

NS_ASSUME_NONNULL_END