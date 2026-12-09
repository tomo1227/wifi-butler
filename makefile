.DEFAULT_GOAL := build

CONFIGURATION ?= debug
SWIFT_PATHS ?= Package.swift Sources Tests
APP := .build/WiFiButler.app
SIGN_IDENTITY ?= -
export SIGN_IDENTITY NOTARY_PROFILE

.PHONY: build app-bundle notarize test run lint complex format fmt apm_ci apm_audit

build: app-bundle
	codesign --force --sign "$$SIGN_IDENTITY" "$(APP)"

app-bundle:
	swift build --configuration $(CONFIGURATION)
	mkdir -p "$(APP)/Contents/MacOS"
	cp Resources/Info.plist "$(APP)/Contents/Info.plist"
	cp "$$(swift build --configuration $(CONFIGURATION) --show-bin-path)/WiFiButler" "$(APP)/Contents/MacOS/WiFiButler"

notarize:
	@set -eu; \
	case "$$SIGN_IDENTITY" in \
		"Developer ID Application: "*) ;; \
		*) echo "Set SIGN_IDENTITY to the full Developer ID Application identity name." >&2; exit 1 ;; \
	esac; \
	if [ -z "$${NOTARY_PROFILE:-}" ]; then \
		echo "Set NOTARY_PROFILE to a notarytool keychain profile." >&2; exit 1; \
	fi; \
	mkdir -p .build; \
	work=$$(mktemp -d .build/notarize.XXXXXXXX); \
	trap 'rm -rf -- "$$work"' EXIT; \
	trap 'exit 1' HUP INT TERM; \
	app="$$work/WiFiButler.app"; \
	$(MAKE) app-bundle CONFIGURATION=release APP="$$app"; \
	codesign --force --sign "$$SIGN_IDENTITY" --options runtime --timestamp "$$app"; \
	codesign --verify --strict --verbose=2 "$$app"; \
	ditto -c -k --keepParent "$$app" "$$work/submission.zip"; \
	if ! xcrun notarytool submit "$$work/submission.zip" --keychain-profile "$$NOTARY_PROFILE" \
		--wait --output-format json > "$$work/result.json"; then \
		cat "$$work/result.json"; exit 1; \
	fi; \
	cat "$$work/result.json"; \
	status=$$(plutil -extract status raw -expect string -o - "$$work/result.json"); \
	if [ "$$status" != Accepted ]; then \
		echo "Notarization status: $$status. See notarytool log for the submission ID above." >&2; exit 1; \
	fi; \
	xcrun stapler staple "$$app"; \
	xcrun stapler validate "$$app"; \
	syspolicy_check distribution "$$app"; \
	ditto -c -k --keepParent "$$app" "$$work/WiFiButler.zip"; \
	mv -f "$$work/WiFiButler.zip" .build/WiFiButler.zip; \
	echo "Notarized distribution: .build/WiFiButler.zip"

test:
	swift test

run: build
	open "$(APP)"

lint:
	xcrun swift-format lint --strict --recursive $(SWIFT_PATHS)

complex:
	swiftlint lint --config .swiftlint.yml $(SWIFT_PATHS)

fmt format:
	xcrun swift-format format --in-place --recursive $(SWIFT_PATHS)

apm_ci:
	apm install --policy ./apm-policy.yml --frozen

apm_audit:
	apm audit --ci --policy ./apm-policy.yml
