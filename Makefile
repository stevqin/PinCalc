export CLANG_MODULE_CACHE_PATH := $(CURDIR)/.build/ModuleCache
FLAGS = --disable-sandbox --cache-path .build/cache
APP = PinCalc.app/Contents

.PHONY: app test
app: icons
	swift build $(FLAGS) -c release
	mkdir -p $(APP)/MacOS $(APP)/Resources
	cp .build/IconOutput/AppIcon.icns .build/IconOutput/Assets.car $(APP)/Resources/
	cp Sources/Core/Sounds/*.wav $(APP)/Resources/
	cp "$$(swift build $(FLAGS) -c release --show-bin-path)/PinCalc" $(APP)/MacOS/PinCalc
	cp Info.plist $(APP)/
	codesign --force --sign - PinCalc.app
	touch PinCalc.app

.PHONY: icons
icons:
	mkdir -p .build/IconOutput
	xcrun actool AppIcon.icon --compile .build/IconOutput --platform macosx \
		--minimum-deployment-target 14.0 --app-icon AppIcon \
		--output-partial-info-plist .build/IconOutput/Info.plist

test:
	swift test $(FLAGS)
