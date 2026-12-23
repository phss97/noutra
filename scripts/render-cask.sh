#!/usr/bin/env bash
set -euo pipefail
dmg="${1:?Supply the path to Noutra-X.Y.Z-arm64.dmg}"
repo="${NOUTRA_REPO:-phss97/presto}"
if [[ ! -f "$dmg" || ! "${dmg##*/}" =~ ^Noutra-([0-9]+\.[0-9]+\.[0-9]+)-arm64\.dmg$ ]]; then
  echo "Expected a versioned Apple Silicon release DMG." >&2
  exit 1
fi
version="${BASH_REMATCH[1]}"
if [[ ! "$repo" =~ ^[a-zA-Z0-9_.-]+/[a-zA-Z0-9_.-]+$ ]]; then
  echo "Expected NOUTRA_REPO=owner/repository." >&2
  exit 1
fi
sha="$(shasum -a 256 "$dmg" | awk '{print $1}')"
cat <<RUBY
cask "noutra" do
  version "$version"
  sha256 "$sha"

  url "https://github.com/$repo/releases/download/v#{version}/Noutra-#{version}-arm64.dmg"
  name "Noutra"
  desc "Translate selected text on device with a keyboard shortcut"
  homepage "https://github.com/$repo"

  depends_on arch: :arm64
  depends_on macos: :tahoe

  app "Noutra.app"
end
RUBY
