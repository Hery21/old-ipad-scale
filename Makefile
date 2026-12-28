TARGET := iphone:clang:9.3:9.0
ARCHS := armv7
PACKAGE_FORMAT := ipa
FINALPACKAGE := 1
# The SDK's private frameworks have a WebKit without headers, which Theos would find first. We use none of them.
TARGET_PRIVATE_FRAMEWORK_PATH = $(SYSROOT)/System/Library/Frameworks

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = Mole
Mole_FILES = $(wildcard app/Core/*.m app/UI/*.m)
Mole_FRAMEWORKS = AVFoundation CFNetwork CoreGraphics CoreImage QuartzCore Security UIKit
Mole_LIBRARIES = resolv iconv
# Newer clang versions cannot build the iOS 9.3 SDK's modules.
Mole_USE_MODULES = 0
Mole_CFLAGS = -fobjc-arc -Iapp/Core -Iengine -Wall -Wextra -Werror -Wno-unused-parameter
Mole_LDFLAGS = -Lengine/out -lscale_engine -Wl,-dead_strip,-x,-S
ifeq ($(wildcard engine/out/libscale_engine.a),)
$(error The engine is not built: run engine/build.sh first)
endif

include $(THEOS_MAKE_PATH)/application.mk
