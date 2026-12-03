THEOS_PACKAGE_SCHEME = rootless
TARGET := iphone:clang:latest:16.0
ARCHS = arm64 arm64e
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = HideAppStatusBar
HideAppStatusBar_FILES = Tweak.x
HideAppStatusBar_CFLAGS = -fobjc-arc
HideAppStatusBar_FRAMEWORKS = UIKit

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += HideAppStatusBarPrefs
include $(THEOS_MAKE_PATH)/aggregate.mk
