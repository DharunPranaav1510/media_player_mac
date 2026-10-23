# Media Player for Mac: build helpers. Requires Xcode (or CLT) and Homebrew.
BREW_PREFIX := $(shell brew --prefix 2>/dev/null || echo /opt/homebrew)
export PKG_CONFIG_PATH := $(BREW_PREFIX)/lib/pkgconfig:$(BREW_PREFIX)/share/pkgconfig:$(PKG_CONFIG_PATH)

.PHONY: deps build release test app run standalone clean

deps:
	brew install mpv pkg-config

build:
	swift build

release:
	swift build -c release

test:
	swift test

app: release
	./scripts/make-app.sh

run: app
	open build/MediaPlayer.app

# Self-contained .app (bundles libmpv + dependencies; needs `brew install dylibbundler`)
standalone: release
	STANDALONE=1 ./scripts/make-app.sh

clean:
	swift package clean
	rm -rf build
