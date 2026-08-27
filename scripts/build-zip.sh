#!/usr/bin/env bash
# Build a clean, Odoo-installable ZIP of the payment_ecartpay module.
#
# Output: dist/payment_ecartpay-<version>.zip (version is read from the manifest).
# Excludes: __pycache__, *.pyc, .DS_Store, .git/, repo-level docs (README, LICENSE, .gitignore).
# Includes: the tests/ folder by default (set INCLUDE_TESTS=0 to exclude it).
#
# Usage:
#   ./scripts/build-zip.sh              # build with tests
#   INCLUDE_TESTS=0 ./scripts/build-zip.sh   # build without tests

set -euo pipefail

MODULE="payment_ecartpay"
INCLUDE_TESTS="${INCLUDE_TESTS:-1}"

# Resolve the repo root regardless of where the script is invoked from.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
MODULE_DIR="${REPO_ROOT}/${MODULE}"
DIST_DIR="${REPO_ROOT}/dist"

if [[ ! -f "${MODULE_DIR}/__manifest__.py" ]]; then
    echo "error: ${MODULE_DIR}/__manifest__.py not found" >&2
    exit 1
fi

# Read version from the manifest ('version': 'X.Y.Z.A.B').
VERSION="$(grep "'version'" "${MODULE_DIR}/__manifest__.py" | sed -E "s/.*'([^']+)'.*/\1/")"
if [[ -z "${VERSION}" ]]; then
    echo "error: could not read version from manifest" >&2
    exit 1
fi

echo "==> Cleaning caches under ${MODULE_DIR}"
find "${MODULE_DIR}" -type d -name '__pycache__' -exec rm -rf {} + 2>/dev/null || true
find "${MODULE_DIR}" -type f \( -name '*.pyc' -o -name '.DS_Store' \) -delete 2>/dev/null || true

mkdir -p "${DIST_DIR}"
OUT="${DIST_DIR}/${MODULE}-${VERSION}.zip"
rm -f "${OUT}"

EXCLUDES=(
    '*/__pycache__/*'
    '*.pyc'
    '*/.DS_Store'
    '*/.git/*'
)
if [[ "${INCLUDE_TESTS}" == "0" ]]; then
    EXCLUDES+=("${MODULE}/tests/*")
fi

echo "==> Building ${OUT}"
(cd "${REPO_ROOT}" && zip -qr "${OUT}" "${MODULE}" -x "${EXCLUDES[@]}")

SIZE="$(du -h "${OUT}" | cut -f1)"
echo "==> Done: ${OUT} (${SIZE})"
