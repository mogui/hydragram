# Setup: `make setup` installs npm dependencies and the Playwright WebKit browser
# (npm ci && npx playwright install webkit). `make test` runs it automatically.

VERSION := 0.1.0
APP := build/Hydragram.app

.PHONY: setup build test clean release

setup:
	cd web && npm ci && npx playwright install webkit

web/node_modules: web/package-lock.json
	cd web && npm ci
	touch web/node_modules

build: web/node_modules
	cd web && npm run build
	swift build -c release --product Hydragram
	swift build -c release --product infoplist
	rm -rf build/Hydragram.app
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp "$$(swift build -c release --show-bin-path)/Hydragram" $(APP)/Contents/MacOS/Hydragram
	sed 's/$$(VERSION)/$(VERSION)/g' Resources/Info.plist > $(APP)/Contents/Info.plist
	"$$(swift build -c release --show-bin-path)/infoplist" $(APP)/Contents/Info.plist
	cp -R web/dist $(APP)/Contents/Resources/web
	cp -R Resources/templates $(APP)/Contents/Resources/templates
	cp Resources/AppIcon.icns $(APP)/Contents/Resources/AppIcon.icns
	cp -R Resources/en.lproj Resources/it.lproj $(APP)/Contents/Resources/
	codesign --force --sign - $(APP)

test: setup build
	swift test
	plutil -extract CFBundleDocumentTypes xml1 -o - $(APP)/Contents/Info.plist | grep -q io.github.mogui.hydragram.mermaid
	plutil -extract UTImportedTypeDeclarations xml1 -o - $(APP)/Contents/Info.plist | grep -q '<string>dot</string>'
	cd web && npx playwright test

# Developer ID signing, notarization and stapling. Needs SIGN_IDENTITY and a
# notarytool login (APPLE_ID, APPLE_TEAM_ID, APPLE_APP_PASSWORD) in the env.
ZIP := build/Hydragram-$(VERSION).zip

release: build
	@test -n "$$SIGN_IDENTITY" || { echo "SIGN_IDENTITY non impostato"; exit 1; }
	codesign --force --options runtime --timestamp --sign "$$SIGN_IDENTITY" $(APP)
	codesign --verify --strict $(APP)
	rm -f $(ZIP)
	ditto -c -k --keepParent $(APP) $(ZIP)
	xcrun notarytool submit $(ZIP) --wait \
		--apple-id "$$APPLE_ID" --team-id "$$APPLE_TEAM_ID" --password "$$APPLE_APP_PASSWORD"
	xcrun stapler staple $(APP)
	rm -f $(ZIP)
	ditto -c -k --keepParent $(APP) $(ZIP)

clean:
	rm -rf build .build web/dist web/test-results web/playwright-report
