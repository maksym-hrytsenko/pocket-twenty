.PHONY: project test build device clean

SIM_DESTINATION ?= generic/platform=iOS Simulator
# iPhone name or UDID, e.g. make device DEVICE="iPhone Max". Set it in Config/Local.mk to skip typing.
-include Config/Local.mk
DEVICE ?=
DEVICE_APP = build/DerivedData/Build/Products/Debug-iphoneos/Twenty.app

project:
	xcodegen generate

test:
	cd Packages/TwentyKit && swift test

build: project
	xcodebuild -project Twenty.xcodeproj -scheme Twenty -destination '$(SIM_DESTINATION)' -derivedDataPath build/DerivedData build

# Builds, signs (free Apple ID works) and installs on a connected iPhone, then launches the app.
device: project
	@test -n "$(DEVICE)" || (echo 'Set DEVICE="<iPhone name or UDID>"' && exit 1)
	xcodebuild -project Twenty.xcodeproj -scheme Twenty -configuration Debug -destination 'platform=iOS,name=$(DEVICE)' -derivedDataPath build/DerivedData -allowProvisioningUpdates build
	xcrun devicectl device install app --device '$(DEVICE)' $(DEVICE_APP)
	xcrun devicectl device process launch --device '$(DEVICE)' $$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' $(DEVICE_APP)/Info.plist)

clean:
	rm -rf build Twenty.xcodeproj Packages/TwentyKit/.build
