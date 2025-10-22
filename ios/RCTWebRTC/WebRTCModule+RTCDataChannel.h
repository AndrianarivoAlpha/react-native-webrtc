#import "DataChannelWrapper.h"
#import "WebRTCModule.h"

@interface RTKRTCDataChannel (React)

@property(nonatomic, strong) NSNumber *peerConnectionId;

@end

@interface WebRTCModule (RTKRTCDataChannel)<DataChannelWrapperDelegate>

- (NSString *)stringForDataChannelState:(RTKRTCDataChannelState)state;

@end
