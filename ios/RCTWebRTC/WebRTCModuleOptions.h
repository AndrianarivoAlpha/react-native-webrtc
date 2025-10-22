#import <Foundation/Foundation.h>
#import <RTKWebRTC/RTKWebRTC.h>

NS_ASSUME_NONNULL_BEGIN

@interface WebRTCModuleOptions : NSObject

@property(nonatomic, strong, nullable) id<RTKRTCVideoDecoderFactory> videoDecoderFactory;
@property(nonatomic, strong, nullable) id<RTKRTCVideoEncoderFactory> videoEncoderFactory;
@property(nonatomic, strong, nullable) id<RTKRTCAudioDevice> audioDevice;
@property(nonatomic, strong, nullable) NSDictionary *fieldTrials;
@property(nonatomic, assign) RTKRTCLoggingSeverity loggingSeverity;

#pragma mark - This class is a singleton

+ (instancetype _Nonnull)sharedInstance;

@end

NS_ASSUME_NONNULL_END
