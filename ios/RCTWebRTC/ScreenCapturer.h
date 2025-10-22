#import <AVFoundation/AVFoundation.h>
#import <RTKWebRTC/RTCVideoCapturer.h>
#import "CapturerEventsDelegate.h"

NS_ASSUME_NONNULL_BEGIN

@class SocketConnection;

@interface ScreenCapturer : RTKRTCVideoCapturer

@property(nonatomic, weak) id<CapturerEventsDelegate> eventsDelegate;

- (instancetype)initWithDelegate:(__weak id<RTKRTCVideoCapturerDelegate>)delegate;
- (void)startCaptureWithConnection:(nonnull SocketConnection *)connection;
- (void)stopCapture;

@end

NS_ASSUME_NONNULL_END
