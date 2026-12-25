#pragma once
#ifdef __cplusplus
extern "C" {
#endif
typedef void (*AAudioEventCallback)(const char *eventName, const char *detail);
const char *AflatoonAudioVersion(void);
void AflatoonAudioSetEventCallback(AAudioEventCallback callback);
int AflatoonAudioConfigureVoiceSession(void);
void AflatoonAudioDeactivateVoiceSession(void);
#ifdef __cplusplus
}
#endif
