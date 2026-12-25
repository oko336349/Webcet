#import <Foundation/Foundation.h>
#import <AVFoundation/AVFoundation.h>

typedef void (*AAudioEventCallback)(const char *eventName, const char *detail);

static AAudioEventCallback gCallback = NULL;

__attribute__((visibility("default")))
const char *AflatoonAudioVersion(void) {
    return "1.0.0";
}

__attribute__((visibility("default")))
void AflatoonAudioSetEventCallback(AAudioEventCallback callback) {
    gCallback = callback;
}

__attribute__((visibility("default")))
int AflatoonAudioConfigureVoiceSession(void) {
    @autoreleasepool {
        AVAudioSession *session = [AVAudioSession sharedInstance];
        NSError *error = nil;
        BOOL ok = [session setCategory:AVAudioSessionCategoryPlayAndRecord
                                  mode:AVAudioSessionModeVoiceChat
                               options:AVAudioSessionCategoryOptionAllowBluetooth |
                                       AVAudioSessionCategoryOptionDefaultToSpeaker
                                 error:&error];
        if (ok) ok = [session setPreferredSampleRate:48000 error:&error];
        if (ok) ok = [session setActive:YES error:&error];
        if (gCallback) {
            gCallback(ok ? "audio-session-ready" : "audio-session-error",
                      error ? error.localizedDescription.UTF8String : "");
        }
        return ok ? 0 : (int)(error.code ?: -1);
    }
}

__attribute__((visibility("default")))
void AflatoonAudioDeactivateVoiceSession(void) {
    @autoreleasepool {
        NSError *error = nil;
        [[AVAudioSession sharedInstance] setActive:NO
                                      withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation
                                            error:&error];
        if (gCallback && error) gCallback("audio-session-error", error.localizedDescription.UTF8String);
    }
}
