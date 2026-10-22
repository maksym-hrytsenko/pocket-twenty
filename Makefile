.PHONY: project test build clean

SIM_DESTINATION ?= generic/platform=iOS Simulator

project:
	xcodegen generate

test:
	cd Packages/TwentyKit && swift test

build: project
	xcodebuild -project Twenty.xcodeproj -scheme Twenty -destination '$(SIM_DESTINATION)' -derivedDataPath build/DerivedData build

clean:
	rm -rf build Twenty.xcodeproj Packages/TwentyKit/.build
