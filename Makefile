# Setup: `make setup` installs npm dependencies and the Playwright WebKit browser
# (npm ci && npx playwright install webkit). `make test` runs it automatically.

VERSION := 0.1.0
APP := build/Hydragram.app

.PHONY: setup build test clean

setup:
	cd web && npm ci && npx playwright install webkit

web/node_modules: web/package-lock.json
	cd web && npm ci
	touch web/node_modules

build: web/node_modules
	cd web && npm run build
	swift build -c release --product Hydragram
	rm -rf build/Hydragram.app
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp "$$(swift build -c release --show-bin-path)/Hydragram" $(APP)/Contents/MacOS/Hydragram
	sed 's/$$(VERSION)/$(VERSION)/g' Resources/Info.plist > $(APP)/Contents/Info.plist
	cp -R web/dist $(APP)/Contents/Resources/web
	cp -R Resources/templates $(APP)/Contents/Resources/templates
	codesign --force --sign - $(APP)

test: setup build
	swift test
	cd web && npx playwright test

clean:
	rm -rf build .build web/dist web/test-results web/playwright-report
