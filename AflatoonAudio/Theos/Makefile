TARGET := iphone:clang:latest:15.0
ARCHS = arm64
include $(THEOS)/makefiles/common.mk

LIBRARY_NAME = AflatoonAudioBridge
AflatoonAudioBridge_FILES = AflatoonAudioBridge.m
AflatoonAudioBridge_CFLAGS = -fobjc-arc -Wall -Wextra
AflatoonAudioBridge_FRAMEWORKS = Foundation AVFoundation
AflatoonAudioBridge_INSTALL_PATH = /usr/lib
AflatoonAudioBridge_LDFLAGS += -Wl,-not_for_dyld_shared_cache

include $(THEOS_MAKE_PATH)/library.mk
