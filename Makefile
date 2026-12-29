APP := dist/DictaTide.app
VENDOR := vendor/.stamp
IDENTITY ?= -

.PHONY: build run install stop test

build: $(VENDOR)
	swift build -c release
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources/models
	cp Resources/Info.plist $(APP)/Contents/
	cp Resources/AppIcon.icns $(APP)/Contents/Resources/
	ditto Resources/Help $(APP)/Contents/Resources/Help
	cp .build/release/DictaTide $(APP)/Contents/MacOS/
	cp vendor/models/* $(APP)/Contents/Resources/models/
	# The fixed requirement keeps the granted macOS permissions valid after a rebuild.
	codesign --force --sign "$(IDENTITY)" --requirements '=designated => identifier "app.warmvibes.dictatide"' $(APP)

$(VENDOR): scripts/vendor.sh
	./scripts/vendor.sh
	touch $@

run: build stop
	open $(APP)

# Puts the app in the list of applications (Launchpad, Spotlight, Finder) and starts it from there.
install: build stop
	ditto $(APP) /Applications/DictaTide.app
	open /Applications/DictaTide.app

stop:
	@if pgrep -xq DictaTide; then \
		osascript -e 'quit application id "app.warmvibes.dictatide"'; \
		while pgrep -xq DictaTide; do sleep 0.2; done; \
	fi

# Speaks a phrase with a macOS voice and recognizes it.
test: $(VENDOR)
	./scripts/test.sh
