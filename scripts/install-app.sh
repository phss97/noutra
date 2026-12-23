#!/usr/bin/env bash
# Install a verified local build. Keep a zipped backup so Launch Services sees only one app.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source_app="$root/dist/Noutra.app"
target_dir="$(cd "${1:-/Applications}" && pwd -P)"
target="$target_dir/Noutra.app"
previous="$target_dir/Presto.app"
bundle_id="$(plutil -extract CFBundleIdentifier raw "$source_app/Contents/Info.plist")"
codesign --verify --deep --strict "$source_app"
if [[ "$source_app" -ef "$target" ]]; then
  echo "Choose an install directory outside dist." >&2
  exit 1
fi

# Leave unrelated apps and symlinks alone, even when their names match.
for app in "$target" "$previous"; do
  if [[ -e "$app" || -L "$app" ]]; then
    if [[ -L "$app" || "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" != "$bundle_id" ]]; then
      echo "Refusing to replace an unrelated app at $app." >&2
      exit 1
    fi
  fi
done

stage="$(mktemp -d "$target_dir/.noutra-install.XXXXXXXX")"
cleanup() {
  local result=$?
  if [[ "$result" != 0 ]]; then
    if [[ -e "$stage/old.app" && ! -e "$target" ]]; then mv "$stage/old.app" "$target"; fi
    if [[ -e "$stage/legacy.app" && ! -e "$previous" ]]; then mv "$stage/legacy.app" "$previous"; fi
  fi
  rm -rf "$stage"
}
trap cleanup EXIT
ditto "$source_app" "$stage/Noutra.app"
codesign --verify --deep --strict "$stage/Noutra.app"
if [[ -d "$previous" ]]; then
  backups="$HOME/Library/Application Support/Noutra/Backups"
  mkdir -p "$backups"
  backup="$backups/Presto-$(date +%Y%m%d-%H%M%S)-$$.zip"
  ditto -c -k --keepParent "$previous" "$backup"
  unzip -tq "$backup"
  echo "Presto backup: $backup"
fi

for app in "$previous" "$target"; do
  [[ -d "$app" ]] || continue
  binary="$app/Contents/MacOS/$(plutil -extract CFBundleExecutable raw "$app/Contents/Info.plist")"
  while read -r pid; do
    [[ -n "$pid" ]] || continue
    kill -TERM "$pid"
    for ((i=0; i<50; i++)); do
      kill -0 "$pid" 2>/dev/null || break
      sleep 0.1
    done
    if kill -0 "$pid" 2>/dev/null; then
      echo "Could not close $app." >&2
      exit 1
    fi
  done < <(ps -U "$(id -un)" -o pid=,comm= | awk -v path="$binary" '{pid=$1; sub(/^[[:space:]]*[0-9]+[[:space:]]+/, ""); if ($0==path) print pid}')
done

if [[ -d "$previous" ]]; then mv "$previous" "$stage/legacy.app"; fi
if [[ -d "$target" ]]; then mv "$target" "$stage/old.app"; fi
mv "$stage/Noutra.app" "$target"
echo "Installed $target"
