package com.cloudflare.realtimekit.WebRTCModule;

import realtimekit.org.webrtc.Loggable;
import realtimekit.org.webrtc.Logging;
import realtimekit.org.webrtc.VideoDecoderFactory;
import realtimekit.org.webrtc.VideoEncoderFactory;
import realtimekit.org.webrtc.audio.AudioDeviceModule;

public class WebRTCModuleOptions {
    private static WebRTCModuleOptions instance;

    public VideoEncoderFactory videoEncoderFactory;
    public VideoDecoderFactory videoDecoderFactory;
    public AudioDeviceModule audioDeviceModule;
    public Loggable injectableLogger;
    public Logging.Severity loggingSeverity;
    public String fieldTrials;

    public static WebRTCModuleOptions getInstance() {
        if (instance == null) {
            instance = new WebRTCModuleOptions();
        }

        return instance;
    }
}
