#import <React/RCTConvert.h>
#import <RTKWebRTC/RTCConfiguration.h>
#import <RTKWebRTC/RTCDataChannelConfiguration.h>
#import <RTKWebRTC/RTCIceCandidate.h>
#import <RTKWebRTC/RTCIceServer.h>
#import <RTKWebRTC/RTCSessionDescription.h>

@interface RCTConvert (WebRTC)

+ (RTKRTCIceCandidate *)RTKRTCIceCandidate:(id)json;
+ (RTKRTCSessionDescription *)RTKRTCSessionDescription:(id)json;
+ (RTKRTCIceServer *)RTKRTCIceServer:(id)json;
+ (RTKRTCDataChannelConfiguration *)RTKRTCDataChannelConfiguration:(id)json;
+ (RTKRTCConfiguration *)RTKRTCConfiguration:(id)json;

@end
