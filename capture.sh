#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

: "${CAPTURE_URL:?Set CAPTURE_URL to the preview URL}"
: "${CAPTURE_DIR:?Set CAPTURE_DIR for screenshots}"
[[ "$CAPTURE_URL" == http://* || "$CAPTURE_URL" == https://* ]] || { echo 'CAPTURE_URL must be an HTTP(S) URL.' >&2; exit 1; }

runtime="$HOME/.local/share/omgithub-playwright"
linux_json="$runtime/linux.json"
playwright_package="$runtime/node_modules/playwright/package.json"
[[ -f "$playwright_package" && -f "$linux_json" ]] || { echo 'Playwright browser runtime is unavailable.' >&2; exit 75; }

/usr/bin/time -p mkdir -p "$CAPTURE_DIR"
/usr/bin/time -p bash -n "$PROJECT_DIR/capture.sh"
/usr/bin/time -p node --check "$PROJECT_DIR/.capture.cjs"
/usr/bin/time -p node "$PROJECT_DIR/.capture.cjs" "$CAPTURE_URL" "$CAPTURE_DIR" "$runtime" "$linux_json"
