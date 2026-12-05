ARCHS = arm64 arm64e
TARGET = iphone:clang:16.5:13.0

include $(THEOS)/makefiles/common.mk

LIBRARY_NAME = ZakaKey

ZakaKey_FILES = ZakaKey.m ZakaKeyUI.m ZakaKeyAccount.m
ZakaKey_FRAMEWORKS = UIKit Foundation QuartzCore
ZakaKey_CFLAGS = -fobjc-arc -DZAKAKEY_URL='"https://raw.githubusercontent.com/USER/REPO/main/docs/data/keys.json"'

include $(THEOS_MAKE_PATH)/library.mk
