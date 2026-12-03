TARGET := iphone:clang:latest:15.0
THEOS_PACKAGE_SCHEME = rootless
ARCHS = arm64 arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = HideAppStatusBar

HideAppStatusBar_FILES = Tweak.x
HideAppStatusBar_CFLAGS = -fobjc-arc
HideAppStatusBar_FRAMEWORKS = UIKit

include $(THEOS_MAKE_PATH)/tweak.mk
