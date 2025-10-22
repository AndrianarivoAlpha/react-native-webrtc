
#import <RTKWebRTC/RTCPeerConnection.h>
#import "WebRTCModule.h"

@interface RTKRTCPeerConnection (VideoTrackAdapter)

@property(nonatomic, strong) NSMutableDictionary<NSString *, id> *videoTrackAdapters;

- (void)addVideoTrackAdapter:(RTKRTCVideoTrack *)track;
- (void)removeVideoTrackAdapter:(RTKRTCVideoTrack *)track;

@end
