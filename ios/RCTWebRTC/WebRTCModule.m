#if !TARGET_OS_OSX
#import <UIKit/UIKit.h>
#endif

#import <React/RCTBridge.h>
#import <React/RCTEventDispatcher.h>
#import <React/RCTLog.h>
#import <React/RCTUtils.h>
#import <AVFoundation/AVFoundation.h>

#import "WebRTCModule+RTCPeerConnection.h"
#import "WebRTCModule.h"
#import "WebRTCModuleOptions.h"
#import "CustomAudioProcessingModule.h"
#import <RTKWebRTC/RTCDefaultAudioProcessingModule.h>

@interface WebRTCModule ()
@property(nonatomic, strong) CustomAudioProcessingModule *customAudioModule;
@end

@implementation WebRTCModule
{
    bool hasListeners;
}

+ (BOOL)requiresMainQueueSetup {
    return NO;
}

- (void)dealloc {
    [_localTracks removeAllObjects];
    _localTracks = nil;
    [_localStreams removeAllObjects];
    _localStreams = nil;

    for (NSNumber *peerConnectionId in _peerConnections) {
        RTKRTCPeerConnection *peerConnection = _peerConnections[peerConnectionId];
        peerConnection.delegate = nil;
        [peerConnection close];
    }
    [_peerConnections removeAllObjects];

    _peerConnectionFactory = nil;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        WebRTCModuleOptions *options = [WebRTCModuleOptions sharedInstance];
        id<RTKRTCAudioDevice> audioDevice = options.audioDevice;
        id<RTKRTCVideoDecoderFactory> decoderFactory = options.videoDecoderFactory;
        id<RTKRTCVideoEncoderFactory> encoderFactory = options.videoEncoderFactory;
        NSDictionary *fieldTrials = options.fieldTrials;
        RTKRTCLoggingSeverity loggingSeverity = options.loggingSeverity;

        // Initialize field trials.
        if (fieldTrials == nil) {
            // Fix for dual-sim connectivity:
            // https://bugs.chromium.org/p/webrtc/issues/detail?id=10966
            fieldTrials = @{kRTCFieldTrialUseNWPathMonitor : kRTCFieldTrialEnabledValue};
        }
        RTKRTCInitFieldTrialDictionary(fieldTrials);

        // Initialize logging.
        RTKRTCSetMinDebugLogLevel(loggingSeverity);

        if (encoderFactory == nil) {
            encoderFactory = [[RTKRTCDefaultVideoEncoderFactory alloc] init];
        }
        if (decoderFactory == nil) {
            decoderFactory = [[RTKRTCDefaultVideoDecoderFactory alloc] init];
        }
        _encoderFactory = encoderFactory;
        _decoderFactory = decoderFactory;

        RCTLogInfo(@"Using video encoder factory: %@", NSStringFromClass([encoderFactory class]));
        RCTLogInfo(@"Using video decoder factory: %@", NSStringFromClass([decoderFactory class]));

        // Configure AVAudioSession
        AVAudioSession *audioSession = [AVAudioSession sharedInstance];
        NSError *error = nil;
        [audioSession setCategory:AVAudioSessionCategoryPlayAndRecord
                      withOptions:AVAudioSessionCategoryOptionAllowBluetooth |
                                  AVAudioSessionCategoryOptionDuckOthers
                            error:&error];
        if (error) {
            RCTLogError(@"Failed to set audio session category: %@", error);
        }
        
        [audioSession setMode:AVAudioSessionModeVoiceChat error:&error];
        if (error) {
            RCTLogError(@"Failed to set audio session mode: %@", error);
        }
        
        [audioSession setActive:YES error:&error];
        if (error) {
            RCTLogError(@"Failed to activate audio session: %@", error);
        }

        self.customAudioModule = [[CustomAudioProcessingModule alloc] initWithWebRTCModule:self];
        RTKRTCDefaultAudioProcessingModule *audioProcessingModule = [[RTKRTCDefaultAudioProcessingModule alloc] initWithConfig:nil capturePostProcessingDelegate:self.customAudioModule renderPreProcessingDelegate:nil];
        _peerConnectionFactory = [[RTKRTCPeerConnectionFactory alloc] initWithBypassVoiceProcessing:NO
                                                                        encoderFactory:encoderFactory
                                                                           decoderFactory:decoderFactory
                                                                              audioProcessingModule:audioProcessingModule];

        _peerConnections = [NSMutableDictionary new];
        _localStreams = [NSMutableDictionary new];
        _localTracks = [NSMutableDictionary new];

        dispatch_queue_attr_t attributes =
            dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_USER_INITIATED, -1);
        _workerQueue = dispatch_queue_create("WebRTCModule.queue", attributes);
    }

    return self;
}

- (RTKRTCMediaStream *)streamForReactTag:(NSString *)reactTag {
    RTKRTCMediaStream *stream = _localStreams[reactTag];
    if (!stream) {
        for (NSNumber *peerConnectionId in _peerConnections) {
            RTKRTCPeerConnection *peerConnection = _peerConnections[peerConnectionId];
            stream = peerConnection.remoteStreams[reactTag];
            if (stream) {
                break;
            }
        }
    }
    return stream;
}

RCT_EXPORT_MODULE();

- (dispatch_queue_t)methodQueue {
    return _workerQueue;
}

- (NSArray<NSString *> *)supportedEvents {
    return @[
        kEventPeerConnectionSignalingStateChanged,
        kEventPeerConnectionStateChanged,
        kEventPeerConnectionOnRenegotiationNeeded,
        kEventPeerConnectionIceConnectionChanged,
        kEventPeerConnectionIceGatheringChanged,
        kEventPeerConnectionGotICECandidate,
        kEventPeerConnectionDidOpenDataChannel,
        kEventDataChannelDidChangeBufferedAmount,
        kEventDataChannelStateChanged,
        kEventDataChannelReceiveMessage,
        kEventMediaStreamTrackMuteChanged,
        kEventMediaStreamTrackEnded,
        kEventPeerConnectionOnRemoveTrack,
        kEventPeerConnectionOnTrack,
        kEventAudioSamples
    ];
}

// MARK: - RCTEventEmitter Lifecycle Methods

// Will be called when this module's first listener is added.
-(void)startObserving {
    hasListeners = YES;
}

// Will be called when this module's last listener is removed, or on dealloc.
-(void)stopObserving {
    hasListeners = NO;
}

// MARK: - Bridge State Validation
- (BOOL)canSendEvents {
    return self.bridge != nil;
}

- (void)sendEventWithNameSafely:(NSString *)eventName body:(id)body {
    if (hasListeners && [self canSendEvents]) { // Only send events if anyone is listening
        [self sendEventWithName:eventName body:body];
    }
}

@end
