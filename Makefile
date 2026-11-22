# Module tests run on the iOS Simulator (the module UI is iOS-only).
# Needs ../pocket-kit next to this repository.
SIM ?= iPhone 17
.PHONY: test

test:
	xcodebuild test -scheme pocket-twenty -destination 'platform=iOS Simulator,name=$(SIM)' -quiet
