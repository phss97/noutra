#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VENDOR_DIR="${ROOT_DIR}/Vendor"
LLAMA_TAG="${LLAMA_TAG:-b13084}"
if [[ "${LLAMA_TAG}" == "b13084" ]]; then
  EXPECTED_SHA256="67781e74397b9b93850d48a912c92a0c4ecd3cf039cff6a833cfff529567893e"
else
  EXPECTED_SHA256="${LLAMA_SHA256:?Set LLAMA_SHA256 when overriding LLAMA_TAG}"
fi
ZIP_NAME="llama-${LLAMA_TAG}-xcframework.zip"
DOWNLOAD_URL="https://github.com/ggml-org/llama.cpp/releases/download/${LLAMA_TAG}/${ZIP_NAME}"
TARGET_XCFRAMEWORK="${VENDOR_DIR}/llama.xcframework"

STAMP="${VENDOR_DIR}/llama.sha256"
if [[ -d "${TARGET_XCFRAMEWORK}" && -f "${STAMP}" && "${1:-}" != "--force" ]] &&
    [[ "$(cat "${STAMP}")" == "${EXPECTED_SHA256}" ]]; then
  echo "llama.xcframework already present at ${TARGET_XCFRAMEWORK}"
  exit 0
fi

mkdir -p "${VENDOR_DIR}"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

echo "Downloading ${ZIP_NAME} (${LLAMA_TAG})..."
curl --proto "=https" -fsSL "${DOWNLOAD_URL}" -o "${TMP_DIR}/${ZIP_NAME}"

ACTUAL_SHA256="$(shasum -a 256 "${TMP_DIR}/${ZIP_NAME}" | awk '{print $1}')"
if [[ "${ACTUAL_SHA256}" != "${EXPECTED_SHA256}" ]]; then
  echo "Unexpected checksum for ${ZIP_NAME}." >&2
  exit 1
fi

echo "Extracting xcframework..."
unzip -q "${TMP_DIR}/${ZIP_NAME}" -d "${TMP_DIR}/extracted"

FOUND_XCFRAMEWORK="$(find "${TMP_DIR}/extracted" -maxdepth 3 -name "llama.xcframework" -type d | head -n 1)"
if [[ -z "${FOUND_XCFRAMEWORK}" ]]; then
  echo "Error: llama.xcframework not found inside ${ZIP_NAME}" >&2
  exit 1
fi

rm -rf "${TARGET_XCFRAMEWORK}"
mv "${FOUND_XCFRAMEWORK}" "${TARGET_XCFRAMEWORK}"

echo "${EXPECTED_SHA256}" > "${STAMP}"
echo "Installed ${TARGET_XCFRAMEWORK}"
