.PHONY: build test run app app-debug run-app install-app reset-permissions clean

APP_NAME = Show & Tell.app
APP = dist/$(APP_NAME)
BUNDLE_ID = dev.showandtell.app
INSTALL_DIR ?= /Applications
INSTALLED = $(INSTALL_DIR)/$(APP_NAME)
CONFIG ?= release
# A stable identity keeps the Accessibility and Screen Recording grants across rebuilds; "-" signs ad hoc.
CODESIGN_IDENTITY ?= $(shell security find-identity -v -p codesigning 2>/dev/null | sed -n 's/.*"\(Apple Development:[^"]*\)".*/\1/p' | head -n 1)
ifeq ($(strip $(CODESIGN_IDENTITY)),)
CODESIGN_IDENTITY := -
endif

build:
	swift build -c $(CONFIG)

test:
	swift test

run:
	swift run ShowAndTell

# Builds, assembles and signs dist/Show & Tell.app.
app:
	@CONFIG="$(CONFIG)" CODESIGN_IDENTITY="$(CODESIGN_IDENTITY)" scripts/build-app.sh

app-debug:
	@$(MAKE) app CONFIG=debug

run-app: app
	open "$(APP)"

# Builds, quits the installed copy (a normal quit, so a recording is saved first), replaces it and opens it.
install-app: app
	@if pgrep -f "$(INSTALLED)/Contents/MacOS/ShowAndTell" >/dev/null; then \
		echo "==> Quitting the running app"; \
		osascript -e 'tell application id "$(BUNDLE_ID)" to quit' || true; \
		for i in $$(seq 1 30); do \
			pgrep -f "$(INSTALLED)/Contents/MacOS/ShowAndTell" >/dev/null || break; sleep 0.5; \
		done; \
		if pgrep -f "$(INSTALLED)/Contents/MacOS/ShowAndTell" >/dev/null; then \
			echo "Show & Tell is still running. Quit it from its menu, then run make install-app again." >&2; exit 1; \
		fi; \
	fi
	@rm -rf "$(INSTALLED)"
	@ditto "$(APP)" "$(INSTALLED)"
	@echo "==> Installed $(INSTALLED)"
	@open "$(INSTALLED)"

# When the shortcut stops working after a change of signature: forget the old grants, then allow them again in the app.
reset-permissions:
	tccutil reset Accessibility $(BUNDLE_ID)
	tccutil reset ScreenCapture $(BUNDLE_ID)

clean:
	swift package clean
	rm -rf dist
