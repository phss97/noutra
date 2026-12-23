# Releasing Noutra

The source builds locally without an Apple developer account. A public download needs a separate release build. These steps target Apple Silicon and macOS 26 or later.

## Test locally

Run from the repository root on a Mac with the Swift 6.2 or newer Command Line Tools.

```sh
./scripts/setup-llamacpp.sh
swift test
./scripts/package-dmg.sh --local
```

The local disk image ends in `-local.dmg`. Use it to test the package, and keep it out of GitHub Releases. Check that you can drag Noutra to Applications, grant Accessibility, translate a selection with both shortcuts, and switch models. On upgrades, confirm the login setting, shortcuts and model files survived.

## Build a public DMG

1. Set the marketing version and increment the build number in `scripts/build-app.sh` for each new release. Check the fallback version in `SettingsView.swift`.
2. Install a [Developer ID Application certificate](https://developer.apple.com/support/developer-id/) including the private key on the release Mac. Use `security find-identity -v -p codesigning` to find its full name.
3. Run `xcrun notarytool store-credentials noutra-notary` once and follow the prompts to save a Keychain profile. Keep credentials out of the repository. See [Apple’s notarization guide](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).
4. Build from the clean commit that you plan to tag. The release command submits the DMG to Apple for notarization, staples the ticket, checks Gatekeeper, and writes the checksum and Homebrew cask. It does not upload to GitHub.

```sh
export NOUTRA_SIGN_IDENTITY='Developer ID Application: Your Name (TEAMID)'
export NOUTRA_NOTARY_PROFILE=noutra-notary
export NOUTRA_REPO=phss97/presto
./scripts/package-dmg.sh --release
```

Only distribute the image from a successful release run. It contains no models. If the GitHub repository changes name, update `NOUTRA_REPO` and the README before packaging. The macOS bundle identifier should stay stable.

## Publish a GitHub release

Push the reviewed commits first. The commands below use version 1.3.0 as an example. They create and push a new tag and prepare a [draft GitHub release](https://cli.github.com/manual/gh_release_create).

```sh
version=1.3.0
asset="Noutra-$version-arm64.dmg"
(cd dist && shasum -a 256 -c "$asset.sha256")
git tag -a "v$version" -m "Noutra $version"
git push origin "v$version"
gh release create "v$version" "dist/$asset" "dist/$asset.sha256" \
  --repo "$NOUTRA_REPO" --verify-tag --draft --generate-notes --title "Noutra $version"
```

Review the draft and publish it on GitHub. Test the downloaded file on a second Mac with Gatekeeper enabled. Use the same DMG bytes for Homebrew. A rebuild changes the checksum.

## Publish through a personal Homebrew tap

Use a separate public repository named `phss97/homebrew-tap`. Follow [Homebrew’s tap guide](https://docs.brew.sh/How-to-Create-and-Maintain-a-Tap) to create it once. Clone it next to the app repository. After the release is live, run from the Noutra checkout.

```sh
mkdir -p ../homebrew-tap/Casks
cp dist/noutra.rb ../homebrew-tap/Casks/noutra.rb
git -C ../homebrew-tap add Casks/noutra.rb
git -C ../homebrew-tap commit -m "Update Noutra to $version"
git -C ../homebrew-tap push
```

Test on a Mac without another copy in Applications.

```sh
brew install --cask phss97/tap/noutra
open /Applications/Noutra.app
```

Repeat the cask update for each release. A personal tap is sufficient for this command. The shorter `brew install --cask noutra` on a fresh Mac would require acceptance into [Homebrew’s main cask repository](https://docs.brew.sh/Acceptable-Casks).
