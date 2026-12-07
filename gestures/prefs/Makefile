ARCHS = arm64 arm64e
TARGET := iphone:clang:14.5:14.5
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = SimpleGesturesXPrefs
SimpleGesturesXPrefs_FILES = SGXRootListController.m
SimpleGesturesXPrefs_FRAMEWORKS = UIKit
SimpleGesturesXPrefs_PRIVATE_FRAMEWORKS = Preferences
SimpleGesturesXPrefs_INSTALL_PATH = /Library/PreferenceBundles
SimpleGesturesXPrefs_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/bundle.mk
