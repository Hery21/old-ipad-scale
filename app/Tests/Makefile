# The core's tests, on this PC: GNUstep runs plain Foundation code. No ARC, blocks or subscripts there; see docs/plan.md.
CLANG   := $(if $(THEOS),$(THEOS)/toolchain/linux/iphone/bin/clang,clang)
SOURCES := $(wildcard *.m ../Core/*.m)
FLAGS   := -target x86_64-unknown-linux-gnu -fobjc-runtime=gcc \
           $(filter-out -MMD -MP,$(shell gnustep-config --objc-flags)) \
           -isystem $(shell gcc -print-file-name=include) -I.. -I../../Core -Wall -Wextra -Werror -Wno-unused-parameter

.PHONY: test
test: build/tests
	$<

# gcc links, because Theos's clang would pick up Apple's linker.
build/tests: $(SOURCES) $(wildcard *.h ../Core/*.h) Makefile
	@rm -rf build && mkdir build
	cd build && $(CLANG) $(FLAGS) -c $(addprefix ../,$(SOURCES))
	gcc build/*.o $(shell gnustep-config --base-libs) -o $@
