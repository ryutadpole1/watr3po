GO_EASY_ON_ME = 1

ARCHS = armv7

ifeq ($(shell uname -s),Linux)
# ld64.lld cannot link armv7 Mach-O; use the cctools-port linker and the 6.1 SDK.
TARGET = iphone:clang:6.1:6.0
WRScreenRecorder_LDFLAGS = -fuse-ld=/opt/cctools/bin/x86_64-apple-darwin11-ld
else
TARGET = iphone:clang:latest:6.0
endif

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = WRScreenRecorder
WRScreenRecorder_FILES = main.m WRAppDelegate.m WRRootViewController.m
WRScreenRecorder_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
WRScreenRecorder_FRAMEWORKS = UIKit Foundation CoreGraphics
WRScreenRecorder_RESOURCE_FILES = Icon.png Icon@2x.png Icon-72.png Icon-72@2x.png

include $(THEOS_MAKE_PATH)/application.mk
