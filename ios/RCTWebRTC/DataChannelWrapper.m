
#import "DataChannelWrapper.h"

#import <RTKWebRTC/RTCDataChannel.h>

@interface DataChannelWrapper ()<RTKRTCDataChannelDelegate>
@end

@implementation DataChannelWrapper

- (instancetype)initWithChannel:(RTKRTCDataChannel *)channel reactTag:(NSString *)tag {
    self = [super init];
    if (self) {
        _channel = channel;
        _reactTag = tag;

        // Set ourselves as the deletagate.
        _channel.delegate = self;
    }

    return self;
}

- (void)dataChannel:(nonnull RTKRTCDataChannel *)dataChannel didReceiveMessageWithBuffer:(nonnull RTKRTCDataBuffer *)buffer {
    if (_delegate) {
        [_delegate dataChannel:self didReceiveMessageWithBuffer:buffer];
    }
}

- (void)dataChannelDidChangeState:(nonnull RTKRTCDataChannel *)dataChannel {
    if (_delegate) {
        [_delegate dataChannelDidChangeState:self];
    }
}

- (void)dataChannel:(nonnull RTKRTCDataChannel *)dataChannel didChangeBufferedAmount:(uint64_t)amount {
    if (_delegate) {
        [_delegate dataChannel:self didChangeBufferedAmount:amount];
    }
}

@end
