GO_EASY_ON_ME = 1

ARCHS = armv7 armv7s

ifeq ($(shell uname -s),Linux)
# ld64.lld cannot link armv7 Mach-O, so use a cctools-port ld64 with the 6.1 SDK
# (real .dylib stubs, since ld64 242 does not read .tbd files).
TARGET = iphone:clang:6.1:6.0
WRScreenRecorder_LDFLAGS = -fuse-ld=/opt/cctools/bin/x86_64-apple-darwin11-ld
else
TARGET = iphone:clang:latest:6.0
endif

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = WRScreenRecorder
WRScreenRecorder_FILES = Tweak.x WRScreenRecorder.m WROverlay.m
WRScreenRecorder_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unused-function
WRScreenRecorder_FRAMEWORKS = UIKit Foundation AVFoundation QuartzCore CoreVideo CoreMedia CoreGraphics Accelerate

include $(THEOS_MAKE_PATH)/tweak.mk
