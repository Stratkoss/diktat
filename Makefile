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

# A stable certificate keeps the macOS Accessibility grant across rebuilds; ad-hoc ("-") changes every build.
SIGN_CERT := $(shell security find-certificate -c "Apple Development" -p 2>/dev/null | openssl x509 -noout -subject 2>/dev/null | sed -n 's/.*OU *= *\([A-Z0-9]*\).*/\1/p')
SIGN_FLAGS := $(if $(SIGN_CERT),CODE_SIGN_IDENTITY="Apple Development" DEVELOPMENT_TEAM=$(SIGN_CERT),CODE_SIGN_IDENTITY="-")

build-app: xcodegen
	cd App && DEVELOPER_DIR=$(DEVELOPER_DIR_XCODE) xcodebuild -scheme Diktat -configuration Debug -derivedDataPath DerivedData $(SIGN_FLAGS) build

release-app: xcodegen
	cd App && DEVELOPER_DIR=$(DEVELOPER_DIR_XCODE) xcodebuild -scheme Diktat -configuration Release -derivedDataPath DerivedData $(SIGN_FLAGS) build

dmg: release-app ## Release build zabalený do build/Diktat-<verze>.dmg (rozložení okna nastaví Finder)
	scripts/make-dmg.sh

run-app:
	open $(APP_DERIVED_DATA)/Build/Products/Debug/Diktat.app
