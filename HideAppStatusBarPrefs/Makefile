THEOS_PACKAGE_SCHEME = rootless
TARGET := iphone:clang:latest:16.0
ARCHS = arm64 arm64e

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = HideAppStatusBarPrefs
HideAppStatusBarPrefs_FILES = HideAppStatusBarRootListController.m
HideAppStatusBarPrefs_FRAMEWORKS = UIKit
HideAppStatusBarPrefs_PRIVATE_FRAMEWORKS = Preferences
HideAppStatusBarPrefs_INSTALL_PATH = /Library/PreferenceBundles
HideAppStatusBarPrefs_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/bundle.mk
