#import <AVFoundation/AVFoundation.h>
#import <objc/runtime.h>

#import <React/RCTLog.h>
#import <RTKWebRTC/RTCMediaStream.h>
#if !TARGET_OS_OSX
#import <RTKWebRTC/RTCMTLVideoView.h>
#else
#import <RTKWebRTC/RTCMTLNSVideoView.h>
#endif
#import <RTKWebRTC/RTCCVPixelBuffer.h>
#import <RTKWebRTC/RTCVideoFrame.h>
#import <RTKWebRTC/RTCVideoTrack.h>

#import "RTCVideoViewManager.h"
#import "WebRTCModule.h"

/**
 * In the fashion of
 * https://www.w3.org/TR/html5/embedded-content-0.html#dom-video-videowidth
 * and https://www.w3.org/TR/html5/rendering.html#video-object-fit, resembles
 * the CSS style {@code object-fit}.
 */
typedef NS_ENUM(NSInteger, RTKRTCVideoViewObjectFit) {
    /**
     * The contain value defined by https://www.w3.org/TR/css3-images/#object-fit:
     *
     * The replaced content is sized to maintain its aspect ratio while fitting
     * within the element's content box.
     */
    RTKRTCVideoViewObjectFitContain,
    /**
     * The cover value defined by https://www.w3.org/TR/css3-images/#object-fit:
     *
     * The replaced content is sized to maintain its aspect ratio while filling
     * the element's entire content box.
     */
    RTKRTCVideoViewObjectFitCover
};

/**
 * Implements an equivalent of {@code HTMLVideoElement} i.e. Web's video
 * element.
 */

#if !TARGET_OS_OSX
@interface RTKRTCVideoView : UIView<RTKRTCVideoViewDelegate>
#else
@interface RTKRTCVideoView : NSView<RTKRTCVideoViewDelegate>
#endif

/**
 * The indicator which determines whether this {@code RTKRTCVideoView} is to mirror
 * the video specified by {@link #videoTrack} during its rendering. Typically,
 * applications choose to mirror the front/user-facing camera.
 */
@property(nonatomic) BOOL mirror;

/**
 * In the fashion of
 * https://www.w3.org/TR/html5/embedded-content-0.html#dom-video-videowidth
 * and https://www.w3.org/TR/html5/rendering.html#video-object-fit, resembles
 * the CSS style {@code object-fit}.
 */
@property(nonatomic) RTKRTCVideoViewObjectFit objectFit;

/**
 * The {@link RRTCVideoRenderer} which implements the actual rendering and which
 * fits within this view so that the rendered video preserves the aspect ratio of
 * {@link #_videoSize}.
 */
#if !TARGET_OS_OSX
@property(nonatomic, readonly) __kindof UIView<RTKRTCVideoRenderer> *videoView;
#else
@property(nonatomic, readonly) __kindof NSView<RTKRTCVideoRenderer> *videoView;
#endif

/**
 * The {@link RTKRTCVideoTrack}, if any, which this instance renders.
 */
@property(nonatomic, strong) RTKRTCVideoTrack *videoTrack;

/**
 * Reference to the main WebRTC RN module.
 */
@property(nonatomic, weak) WebRTCModule *module;

@end

@implementation RTKRTCVideoView {
    /**
     * The width and height of the video (frames) rendered by {@link #subview}.
     */
    CGSize _videoSize;
}

@synthesize videoView = _videoView;

/**
 * Tells this view that its window object changed.
 */
- (void)didMoveToWindow {
    // XXX This RTKRTCVideoView strongly retains its videoTrack. The latter strongly
    // retains the former as well though because RTKRTCVideoTrack strongly retains
    // the RTKRTCVideoRenderers added to it. In other words, there is a cycle of
    // strong retainments and, consequently, there is a memory leak. In order to
    // break the cycle, have this RTKRTCVideoView as the RTKRTCVideoRenderer of its
    // videoTrack only while this view resides in a window.
    RTKRTCVideoTrack *videoTrack = self.videoTrack;

    if (_videoTrack) {
        if (self.window) {
            dispatch_async(_module.workerQueue, ^{
                [self->_videoTrack addRenderer:self.videoView];
            });
        } else {
            dispatch_async(_module.workerQueue, ^{
                [self->_videoTrack removeRenderer:self.videoView];
            });
            _videoSize.height = 0;
            _videoSize.width = 0;
#if !TARGET_OS_OSX
            [self setNeedsLayout];
#else
            self.needsLayout = YES;
#endif
        }
    }
}

/**
 * Initializes and returns a newly allocated view object with the specified
 * frame rectangle.
 *
 * @param frame The frame rectangle for the view, measured in points.
 */
- (instancetype)initWithFrame:(CGRect)frame {
    if (self = [super initWithFrame:frame]) {
#if !TARGET_OS_OSX
        RTKRTCMTLVideoView *subview = [[RTKRTCMTLVideoView alloc] initWithFrame:CGRectZero];
        subview.delegate = self;
        _videoView = subview;
#else
        RTKRTCMTLNSVideoView *subview = [[RTKRTCMTLNSVideoView alloc] initWithFrame:CGRectZero];
        subview.wantsLayer = true;
        subview.delegate = self;
        _videoView = subview;
#endif

        _videoSize.height = 0;
        _videoSize.width = 0;

#if !TARGET_OS_OSX
        self.opaque = NO;
#endif

        [self addSubview:self.videoView];
    }
    return self;
}

/**
 * Lays out the subview of this instance while preserving the aspect ratio of
 * the video it renders.
 */

#if !TARGET_OS_OSX
- (void)layoutSubviews {
#else
- (void)layout {
#endif
#if !TARGET_OS_OSX
    UIView *subview = self.videoView;
#else
    NSView *subview = self.videoView;
#endif
    if (!subview) {
        return;
    }

    CGFloat width = _videoSize.width, height = _videoSize.height;
    CGRect newValue;
    if (width <= 0 || height <= 0) {
        newValue = self.bounds;
    } else if (RTKRTCVideoViewObjectFitCover == self.objectFit) {  // cover
        newValue = self.bounds;
        // Is there a real need to scale subview?
        if (newValue.size.width != width || newValue.size.height != height) {
            CGFloat scaleFactor = MAX(newValue.size.width / width, newValue.size.height / height);
            // Scale both width and height in order to make it obvious that the aspect
            // ratio is preserved.
            width *= scaleFactor;
            height *= scaleFactor;
            newValue.origin.x += (newValue.size.width - width) / 2.0;
            newValue.origin.y += (newValue.size.height - height) / 2.0;
            newValue.size.width = width;
            newValue.size.height = height;
        }
    } else {  // contain
        // The implementation is in accord with
        // https://www.w3.org/TR/html5/embedded-content-0.html#the-video-element:
        //
        // In the absence of style rules to the contrary, video content should be
        // rendered inside the element's playback area such that the video content
        // is shown centered in the playback area at the largest possible size that
        // fits completely within it, with the video content's aspect ratio being
        // preserved. Thus, if the aspect ratio of the playback area does not match
        // the aspect ratio of the video, the video will be shown letterboxed or
        // pillarboxed. Areas of the element's playback area that do not contain the
        // video represent nothing.
        newValue = AVMakeRectWithAspectRatioInsideRect(CGSizeMake(width, height), self.bounds);
    }

    CGRect oldValue = subview.frame;
    if (newValue.origin.x != oldValue.origin.x || newValue.origin.y != oldValue.origin.y ||
        newValue.size.width != oldValue.size.width || newValue.size.height != oldValue.size.height) {
        subview.frame = newValue;
    }

    [subview.layer setAffineTransform:self.mirror ? CGAffineTransformMakeScale(-1.0, 1.0) : CGAffineTransformIdentity];
}

/**
 * Implements the setter of the {@link #mirror} property of this
 * {@code RTKRTCVideoView}.
 *
 * @param mirror The value to set on the {@code mirror} property of this
 * {@code RTKRTCVideoView}.
 */
- (void)setMirror:(BOOL)mirror {
    if (_mirror != mirror) {
        _mirror = mirror;

#if !TARGET_OS_OSX
        [self setNeedsLayout];
#else
        self.needsLayout = YES;
#endif
    }
}

/**
 * Implements the setter of the {@link #objectFit} property of this
 * {@code RTKRTCVideoView}.
 *
 * @param objectFit The value to set on the {@code objectFit} property of this
 * {@code RTKRTCVideoView}.
 */
- (void)setObjectFit:(RTKRTCVideoViewObjectFit)objectFit {
    if (_objectFit != objectFit) {
        _objectFit = objectFit;

#if !TARGET_OS_OSX
        [self setNeedsLayout];
#else
        self.needsLayout = YES;
#endif
    }
}

/**
 * Implements the setter of the {@link #videoTrack} property of this
 * {@code RTKRTCVideoView}.
 *
 * @param videoTrack The value to set on the {@code videoTrack} property of this
 * {@code RTKRTCVideoView}.
 */
- (void)setVideoTrack:(RTKRTCVideoTrack *)videoTrack {
    RTKRTCVideoTrack *oldValue = self.videoTrack;

    if (oldValue != videoTrack) {
        if (oldValue) {
            dispatch_async(_module.workerQueue, ^{
                [oldValue removeRenderer:self.videoView];
            });
            _videoSize.height = 0;
            _videoSize.width = 0;

#if !TARGET_OS_OSX
            [self setNeedsLayout];
#else
            self.needsLayout = YES;
#endif
        }

        _videoTrack = videoTrack;

        // Clear the videoView by rendering a 2x2 blank frame.
        CVPixelBufferRef pixelBuffer;
        CVReturn err = CVPixelBufferCreate(NULL, 2, 2, kCVPixelFormatType_32BGRA, NULL, &pixelBuffer);
        if (err == kCVReturnSuccess) {
            const int kBytesPerPixel = 4;
            CVPixelBufferLockBaseAddress(pixelBuffer, 0);
            int bufferWidth = (int)CVPixelBufferGetWidth(pixelBuffer);
            int bufferHeight = (int)CVPixelBufferGetHeight(pixelBuffer);
            size_t bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer);
            uint8_t *baseAddress = CVPixelBufferGetBaseAddress(pixelBuffer);

            for (int row = 0; row < bufferHeight; row++) {
                uint8_t *pixel = baseAddress + row * bytesPerRow;
                for (int column = 0; column < bufferWidth; column++) {
                    pixel[0] = 0;  // BGRA, Blue value
                    pixel[1] = 0;  // Green value
                    pixel[2] = 0;  // Red value
                    pixel[3] = 0;  // Alpha value
                    pixel += kBytesPerPixel;
                }
            }

            CVPixelBufferUnlockBaseAddress(pixelBuffer, 0);
            int64_t time = (int64_t)(CFAbsoluteTimeGetCurrent() * 1000000000);
            RTKRTCCVPixelBuffer *buffer = [[RTKRTCCVPixelBuffer alloc] initWithPixelBuffer:pixelBuffer];
            RTKRTCVideoFrame *frame = [[[RTKRTCVideoFrame alloc] initWithBuffer:buffer
                                                                 rotation:RTKRTCVideoRotation_0
                                                              timeStampNs:time] newI420VideoFrame];

            [self.videoView renderFrame:frame];

            CVPixelBufferRelease(pixelBuffer);
        }

        // XXX This RTKRTCVideoView strongly retains its videoTrack. The latter
        // strongly retains the former as well though because RTKRTCVideoTrack strongly
        // retains the RTKRTCVideoRenderers added to it. In other words, there is a
        // cycle of strong retainments and, consequently, there is a memory leak. In
        // order to break the cycle, have this RTKRTCVideoView as the RTKRTCVideoRenderer
        // of its videoTrack only while this view resides in a window.
        if (videoTrack && self.window) {
            dispatch_async(_module.workerQueue, ^{
                [videoTrack addRenderer:self.videoView];
            });
        }
    }
}

#pragma mark - RTKRTCVideoViewDelegate methods

/**
 * Notifies this {@link RTKRTCVideoViewDelegate} that a specific
 * {@link RTKRTCVideoRenderer} had the size of the video (frames) it renders
 * changed.
 *
 * @param videoView The {@code RTKRTCVideoRenderer} which had the size of the video
 * (frames) it renders changed to the specified size.
 * @param size The new size of the video (frames) to be rendered by the
 * specified {@code videoView}.
 */
    - (void)videoView:(id<RTKRTCVideoRenderer>)videoView didChangeVideoSize:(CGSize)size {
    if (videoView == self.videoView) {
        _videoSize = size;

#if !TARGET_OS_OSX
        [self setNeedsLayout];
#else
        self.needsLayout = YES;
#endif
    }
}

@end

@implementation RTKRTCVideoViewManager

RCT_EXPORT_MODULE()

#if !TARGET_OS_OSX
- (UIView *)view {
#else
- (NSView *)view {
#endif
    RTKRTCVideoView *v = [[RTKRTCVideoView alloc] init];
    v.module = [self.bridge moduleForName:@"WebRTCModule"];
#if !TARGET_OS_OSX
    v.clipsToBounds = YES;
#endif
    return v;
}

- (dispatch_queue_t)methodQueue {
    return dispatch_get_main_queue();
}

RCT_EXPORT_VIEW_PROPERTY(mirror, BOOL)

/**
 * In the fashion of
 * https://www.w3.org/TR/html5/embedded-content-0.html#dom-video-videowidth
 * and https://www.w3.org/TR/html5/rendering.html#video-object-fit, resembles
 * the CSS style {@code object-fit}.
 */
RCT_CUSTOM_VIEW_PROPERTY(objectFit, NSString *, RTKRTCVideoView) {
    NSString *s = [RCTConvert NSString:json];
    RTKRTCVideoViewObjectFit e =
        (s && [s isEqualToString:@"cover"]) ? RTKRTCVideoViewObjectFitCover : RTKRTCVideoViewObjectFitContain;

    view.objectFit = e;
}

RCT_CUSTOM_VIEW_PROPERTY(streamURL, NSString *, RTKRTCVideoView) {
    if (!json) {
        view.videoTrack = nil;
        return;
    }

    NSString *streamReactTag = (NSString *)json;
    WebRTCModule *module = view.module;

    dispatch_async(module.workerQueue, ^{
        RTKRTCMediaStream *stream = [module streamForReactTag:streamReactTag];
        NSArray *videoTracks = stream ? stream.videoTracks : @[];
        RTKRTCVideoTrack *videoTrack = [videoTracks firstObject];
        if (!videoTrack) {
            RCTLogWarn(@"No video stream for react tag: %@", streamReactTag);
        } else {
            dispatch_async(dispatch_get_main_queue(), ^{
                view.videoTrack = videoTrack;
            });
        }
    });
}

+ (BOOL)requiresMainQueueSetup {
    return NO;
}

@end
