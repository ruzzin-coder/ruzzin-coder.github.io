ARCHS = arm64 arm64e
TARGET := iphone:clang:latest:16.0
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = SimpleProudLock16
SimpleProudLock16_FILES = Tweak.xm
SimpleProudLock16_FRAMEWORKS = UIKit
SimpleProudLock16_CFLAGS = -fobjc-arc -fno-modules

include $(THEOS_MAKE_PATH)/tweak.mk
