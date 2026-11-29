.PHONY: all help test check-network build-app run-app xcodegen

DEVELOPER_DIR_XCODE = /Applications/Xcode.app/Contents/Developer
APP_DERIVED_DATA = App/DerivedData

help:
	@echo "Cíle:"
	@echo "  make test       testy balíčku DiktatCore (swift test)"
	@echo "  make check-network  ověří, že kód nevolá síť mimo stažení modelu"
	@echo "  make xcodegen   vygeneruje App/Diktat.xcodeproj z App/project.yml"
	@echo "  make build-app  sestaví aplikaci (Debug)"
	@echo "  make run-app    spustí sestavenou aplikaci"
	@echo "  make all        test a build-app za sebou"

all: test build-app

test:
	DEVELOPER_DIR=$(DEVELOPER_DIR_XCODE) swift test

check-network:
	scripts/check-no-network.sh

xcodegen:
	brew list xcodegen >/dev/null 2>&1 || brew install xcodegen
	cd App && xcodegen

build-app: xcodegen
	cd App && DEVELOPER_DIR=$(DEVELOPER_DIR_XCODE) xcodebuild -scheme Diktat -configuration Debug -derivedDataPath DerivedData build

run-app:
	open $(APP_DERIVED_DATA)/Build/Products/Debug/Diktat.app
