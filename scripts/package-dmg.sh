#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
mode="${1:---local}"
if [[ $# -gt 1 || ( "$mode" != "--local" && "$mode" != "--release" ) ]]; then
  echo "Usage: $0 [--local | --release]" >&2
  exit 1
fi

# Only explicit release builds submit software to Apple's notary service.
if [[ "$mode" == --release ]]; then
  if [[ "${NOUTRA_SIGN_IDENTITY:-}" != "Developer ID Application: "* || -z "${NOUTRA_NOTARY_PROFILE:-}" ]]; then
    echo "Set NOUTRA_SIGN_IDENTITY to a Developer ID Application identity and NOUTRA_NOTARY_PROFILE to a keychain profile." >&2
    exit 1
  fi
  if [[ "$(uname -m)" != arm64 ]]; then
    echo "Build the Apple Silicon release on arm64." >&2
    exit 1
  fi
fi

./scripts/build-app.sh
app="dist/Noutra.app"
version="$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")"
arch="$(lipo -archs "$app/Contents/MacOS/Noutra")"
name="Noutra-$version-$arch"
if [[ "$mode" == --local ]]; then
  name="$name-local"
fi
if [[ -d "$app/Contents/Resources/Models" ]]; then
  echo "Refusing to package model weights." >&2
  exit 1
fi
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/image"
ditto "$app" "$work/image/Noutra.app"
ln -s /Applications "$work/image/Applications"
dmg="$work/$name.dmg"
hdiutil create -quiet -volname Noutra -srcfolder "$work/image" -format UDZO -fs HFS+ "$dmg"
if [[ "$mode" == --release ]]; then
  codesign --sign "$NOUTRA_SIGN_IDENTITY" --timestamp "$dmg"
  xcrun notarytool submit "$dmg" --keychain-profile "$NOUTRA_NOTARY_PROFILE" --wait
  xcrun stapler staple "$dmg"
  xcrun stapler validate "$dmg"
  spctl --assess --type open --context context:primary-signature --verbose "$dmg"
fi
hdiutil verify -quiet "$dmg"
mv "$dmg" "dist/$name.dmg"
(cd dist && shasum -a 256 "$name.dmg" > "$name.dmg.sha256")
echo "Created dist/$name.dmg and dist/$name.dmg.sha256"
if [[ "$mode" == --release ]]; then
  ./scripts/render-cask.sh "dist/$name.dmg" > dist/noutra.rb
  echo "Generated dist/noutra.rb for your Homebrew tap."
else
  echo "Local preview only. Use --release for signed and notarized distribution."
fi
