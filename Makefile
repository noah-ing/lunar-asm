# LM-69   /   Apple Command Line Tools, macOS 11 or newer
# Both CPUs use hand-written .S files. Build each once and combine with lipo.
SHELL := /bin/sh
OUT := build
APP := $(OUT)/Lunar.app
EXE := $(APP)/Contents/MacOS/Lunar
TTY := $(OUT)/LM69-TTY
ASCC := xcrun clang
MINOS := -mmacosx-version-min=11.0
GUI := shell flight keys pen display
CLI := tty flight
INC := $(wildcard code/*.inc)
FWS := -framework AppKit -framework CoreGraphics -lobjc

.PHONY: all play test verify
all: $(EXE) $(TTY)

$(OUT):
	mkdir -p "$@"

$(OUT)/Lunar-%: $(addprefix code/,$(addsuffix _%.S,$(GUI))) $(INC) | $(OUT)
	$(ASCC) -arch $* $(MINOS) $(filter %.S,$^) $(FWS) -o "$@"

$(OUT)/TTY-%: $(addprefix code/,$(addsuffix _%.S,$(CLI))) $(INC) | $(OUT)
	$(ASCC) -arch $* $(MINOS) $(filter %.S,$^) -o "$@"

$(EXE): $(OUT)/Lunar-x86_64 $(OUT)/Lunar-arm64 art/Info.plist art/Lunar.icns
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Resources"
	cp art/Info.plist "$(APP)/Contents/"
	cp art/Lunar.icns "$(APP)/Contents/Resources/"
	xcrun lipo -create $(OUT)/Lunar-x86_64 $(OUT)/Lunar-arm64 -output "$@"
	codesign --force --sign - "$(APP)"

$(TTY): $(OUT)/TTY-x86_64 $(OUT)/TTY-arm64
	xcrun lipo -create $^ -output "$@"
	codesign --force --sign - "$@"

play: $(EXE)
	open "$(APP)"

verify: all
	codesign --verify --strict --all-architectures "$(APP)"
	codesign --verify --strict --all-architectures "$(TTY)"
	xcrun lipo "$(EXE)" -verify_arch x86_64 arm64
	xcrun lipo "$(TTY)" -verify_arch x86_64 arm64

test: verify
	sh test/replay.sh "$(TTY)"
