#import "CaptureController.h"
#import "WebRTCModule.h"

@interface WebRTCModule (RTKRTCMediaStream)
- (RTKRTCVideoTrack *)createVideoTrackWithCaptureController:
(CaptureController * (^)(RTKRTCVideoSource *))captureControllerCreator;
- (NSArray *)createMediaStream:(NSArray<RTKRTCMediaStreamTrack *> *)tracks;
@end
