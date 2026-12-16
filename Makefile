TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e
# Rootless by default; "make package FINALPACKAGE=1 ROOTFUL=1" builds the rootful package.
ifneq ($(ROOTFUL),1)
THEOS_PACKAGE_SCHEME = rootless
endif

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = KeepStatus
KeepStatus_FILES = Tweak.x
KeepStatus_CFLAGS = -fobjc-arc
KeepStatus_FRAMEWORKS = UIKit

include $(THEOS_MAKE_PATH)/tweak.mk

after-install::
	install.exec "aic respring 2>/dev/null || respring 2>/dev/null || sbreload"
