GO_EASY_ON_ME = 1

ARCHS = armv7

ifeq ($(shell uname -s),Linux)
TARGET = iphone:clang:6.1:6.0
PinterestFix_LDFLAGS = -fuse-ld=$(THEOS)/toolchain/linux/iphone/bin/ld
else
TARGET = iphone:clang:latest:6.0
endif

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = PinterestFix
PinterestFix_FILES = Tweak.x
PinterestFix_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
PinterestFix_FRAMEWORKS = Foundation

include $(THEOS_MAKE_PATH)/tweak.mk
