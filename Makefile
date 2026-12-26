BINARY_NAME := che-latex-mcp
VERSION := $(shell grep -E 'version: "' Sources/che-latex-mcp/LatexMCPApp.swift | head -1 | sed -E 's/.*"([^"]+)".*/\1/')

ARTIFACT := release-artifacts/$(BINARY_NAME)
UNIVERSAL := -c release --arch arm64 --arch x86_64

.PHONY: build release release-universal check-artifact install install-signed sign notarize release-signed release-github clean test help

help:
	@echo "che-latex-mcp Makefile targets:"
	@echo "  build           — dev build (debug)"
	@echo "  release         — release build (single arch)"
	@echo "  release-universal — universal release build (arm64 + x86_64)"
	@echo "  check-artifact  — look for paths of this machine and missing libraries in release-artifacts/"
	@echo "  install         — local install with ad-hoc signing (~/bin/$(BINARY_NAME))"
	@echo "  install-signed  — local install with Developer ID (no notarization)"
	@echo "  sign            — codesign universal binary with Developer ID"
	@echo "  notarize        — submit signed binary to Apple notarytool"
	@echo "  release-signed  — full release pipeline: universal → sign → notarize → release-artifacts/"
	@echo "  release-github  — upload release-artifacts/ to GitHub Release v$(VERSION)"
	@echo "  clean           — swift package clean + remove release artifacts"
	@echo "  test            — swift test"
	@echo ""
	@echo "Current version (from LatexMCPApp.swift): $(VERSION)"

build:
	swift build

release:
	swift build -c release

# Universal binary (arm64 + x86_64) for distribution, in release-artifacts/, without the paths of this machine and
# without a real signature. SWIFT_FLAGS goes to `swift build`, for example `-j 2`.
release-universal:
	swift build $(UNIVERSAL) $(SWIFT_FLAGS)
	@mkdir -p release-artifacts
	rm -f $(ARTIFACT) $(ARTIFACT).sha256
	cp "$$(swift build $(UNIVERSAL) --show-bin-path)/$(BINARY_NAME)" $(ARTIFACT)
	scripts/build-paths.sh remove $(ARTIFACT)
	@$(MAKE) --no-print-directory check-artifact

# What has to be true of a binary before it is signed or published.
check-artifact:
	@case "$$(lipo -archs $(ARTIFACT))" in \
		"arm64 x86_64"|"x86_64 arm64") echo "  ✓ arm64 and x86_64" ;; \
		*) echo "❌ $(ARTIFACT) is not a universal binary"; exit 1 ;; \
	esac
	scripts/build-paths.sh check $(ARTIFACT)
	@libraries="$$(otool -arch all -L $(ARTIFACT))" || exit 1; \
	if echo "$$libraries" | grep -v ', weak)' | grep -E '@rpath/|libswiftCompatibilitySpan'; then \
		echo "❌ $(ARTIFACT) needs a library that older versions of macOS do not have"; \
		exit 1; \
	fi
	@echo "  ✓ no library is needed that macOS does not have"

# Local dev install with ad-hoc signing. Fast iteration.
install: release
	rm -f ~/bin/$(BINARY_NAME)
	cp .build/release/$(BINARY_NAME) ~/bin/$(BINARY_NAME)
	chmod +x ~/bin/$(BINARY_NAME)
	codesign --force --sign - ~/bin/$(BINARY_NAME)
	@echo "✓ Installed ~/bin/$(BINARY_NAME) (ad-hoc signed — dev only)"

# Local install with Developer ID (no notarization). Suitable for dev iteration
# on machines that need real signature (e.g. macOS 26 TCC dialogs).
install-signed: release
	@: $${DEVELOPER_ID:?DEVELOPER_ID not set. See CLAUDE.md Apple Developer section}
	rm -f ~/bin/$(BINARY_NAME)
	cp .build/release/$(BINARY_NAME) ~/bin/$(BINARY_NAME)
	chmod +x ~/bin/$(BINARY_NAME)
	codesign --force --sign "$$DEVELOPER_ID" --options runtime --timestamp ~/bin/$(BINARY_NAME)
	@echo "✓ Installed ~/bin/$(BINARY_NAME) (Developer ID signed, NOT notarized)"

# Codesign the universal binary with Developer ID + hardened runtime.
sign: release-universal
	@: $${DEVELOPER_ID:?DEVELOPER_ID not set. See CLAUDE.md Apple Developer section}
	codesign --force --sign "$$DEVELOPER_ID" --options runtime --timestamp $(ARTIFACT)
	@$(MAKE) --no-print-directory check-artifact
	@echo "✓ Signed $(ARTIFACT) with Developer ID"

# Notarize signed binary via xcrun notarytool.
# Apple round-trip ~2-10 min.
notarize: sign
	@: $${NOTARY_PROFILE:?NOTARY_PROFILE not set. See CLAUDE.md Apple Developer section}
	@ZIP_PATH="$$(mktemp -d)/$(BINARY_NAME)-$(VERSION).zip"; \
	ditto -c -k --keepParent $(ARTIFACT) "$$ZIP_PATH" && \
	echo "Submitting to Apple notarytool (this can take 2-10 minutes)..." && \
	xcrun notarytool submit "$$ZIP_PATH" --keychain-profile "$$NOTARY_PROFILE" --wait | tee release-artifacts/notarization.log && \
	grep -q 'status: Accepted' release-artifacts/notarization.log
	@echo "✓ Notarization complete"

# Full distribution release: universal build → checks → sign → notarize → checksum.
# Resulting binary at release-artifacts/$(BINARY_NAME) is ready to upload to GitHub Release.
release-signed: notarize
	cd release-artifacts && shasum -a 256 $(BINARY_NAME) > $(BINARY_NAME).sha256
	@echo ""
	@echo "✓ Release artifact ready: $(ARTIFACT) and $(ARTIFACT).sha256"
	@echo ""
	@echo "Next steps:"
	@echo "    1. git tag v$(VERSION) && git push origin v$(VERSION)"
	@echo "    2. make release-github     # uploads to GitHub Release"
	@echo "    3. update the LaTeX plugin of the marketplace"

# Upload release-artifacts/ to GitHub Release v$(VERSION).
# Requires gh CLI configured.
release-github:
	@if [ ! -f "release-artifacts/$(BINARY_NAME)" ]; then \
		echo "❌ release-artifacts/$(BINARY_NAME) not found. Run 'make release-signed' first."; \
		exit 1; \
	fi
	@if ! git rev-parse "v$(VERSION)" >/dev/null 2>&1; then \
		echo "❌ Tag v$(VERSION) does not exist. Run 'git tag v$(VERSION) && git push origin v$(VERSION)' first."; \
		exit 1; \
	fi
	@# The notes are the part of CHANGELOG.md on this version.
	awk '/^## \[/ { found = index($$0, "[$(VERSION)]") } found && !/^## \[/' CHANGELOG.md > release-artifacts/notes.md
	@[ -s release-artifacts/notes.md ] || { echo "❌ CHANGELOG.md has no section [$(VERSION)]"; exit 1; }
	gh release create "v$(VERSION)" \
		release-artifacts/$(BINARY_NAME) \
		release-artifacts/$(BINARY_NAME).sha256 \
		--title "v$(VERSION)" \
		--notes-file release-artifacts/notes.md || \
	gh release upload "v$(VERSION)" \
		release-artifacts/$(BINARY_NAME) \
		release-artifacts/$(BINARY_NAME).sha256 \
		--clobber
	@echo "✓ Uploaded to https://github.com/PsychQuant/che-latex-mcp/releases/tag/v$(VERSION)"

test:
	swift test

clean:
	swift package clean
	rm -rf release-artifacts
