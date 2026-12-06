ARCHS = arm64 arm64e
TARGET := iphone:clang:14.5:14.5
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = SimpleGesturesX
SimpleGesturesX_FILES = Tweak.xm
SimpleGesturesX_FRAMEWORKS = UIKit
SimpleGesturesX_CFLAGS = -fobjc-arc -fno-modules

include $(THEOS_MAKE_PATH)/tweak.mk
