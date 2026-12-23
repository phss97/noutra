#!/bin/bash
# Build the checked-out source, install the verified bundle, and open its settings.
set -euo pipefail
unset CDPATH

usage() {
  echo "Usage: ./install.sh [--no-open] [--dir DIRECTORY]"
  echo "Default destination is /Applications. Choose an existing writable folder."
}

destination=/Applications
launch=1
while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-open) launch=0 ;;
    --dir)
      if [[ -z "${2:-}" || "$2" == -* ]]; then usage >&2; exit 2; fi
      destination="$2"
      shift
      ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
  shift
done

if [[ "$(uname -s)" != Darwin ]] || (( $(sw_vers -productVersion | cut -d. -f1) < 26 )); then
  echo "Noutra requires macOS 26 or later." >&2
  exit 1
fi
if [[ "$EUID" -eq 0 ]]; then
  echo "Run this as your own user without sudo." >&2
  exit 1
fi
if [[ ! -d "$destination" || ! -w "$destination" ]]; then
  echo "Cannot install in $destination. Choose an existing writable folder with --dir." >&2
  exit 1
fi
destination="$(cd "$destination" && pwd -P)"
if ! xcode-select -p >/dev/null 2>&1; then
  echo "Run xcode-select --install, finish installing Apple's Command Line Tools, then try again." >&2
  exit 1
fi
swift_version="$(swift --version | sed -nE 's/.*Swift version ([0-9]+\.[0-9]+).*/\1/p')" || swift_version=""
sdk_version="$(xcrun --sdk macosx --show-sdk-version)" || sdk_version=""
if [[ -z "$swift_version" || -z "$sdk_version" ]] ||
   (( ${swift_version%.*} < 6 || (${swift_version%.*} == 6 && ${swift_version#*.} < 2) || ${sdk_version%%.*} < 26 )); then
  echo "Update Xcode or its Command Line Tools to get Swift 6.2+ and the macOS 26 SDK or later." >&2
  exit 1
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
"$root/scripts/build-app.sh" --install "$destination"

if [[ "$launch" -eq 1 ]]; then
  open "$destination/Noutra.app"
else
  echo "Open $destination/Noutra.app when you are ready."
fi
echo "In Noutra settings, allow Accessibility and choose a translation model."
