#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
PORT="${PORT:-3000}"
[[ "$PORT" =~ ^[0-9]+$ ]] && (( PORT > 0 && PORT < 65536 )) || { echo "PORT must be between 1 and 65535." >&2; exit 1; }

build_dir="$PROJECT_DIR/dist"
if [[ -f package.json ]]; then
  if [[ -f package-lock.json || -f npm-shrinkwrap.json ]]; then
    /usr/bin/time -p npm ci
  else
    /usr/bin/time -p npm install
  fi
  if /usr/bin/time -p node -e 'process.exit(require("./package.json").scripts?.build ? 0 : 1)'; then
    /usr/bin/time -p npm run build
  fi
  for candidate in "$PROJECT_DIR/dist" "$PROJECT_DIR/build" "$PROJECT_DIR/out"; do
    if [[ -f "$candidate/index.html" ]]; then build_dir="$candidate"; break; fi
  done
else
  /usr/bin/time -p mkdir -p "$build_dir"
  /usr/bin/time -p cp "$PROJECT_DIR/index.html" "$build_dir/index.html"
fi
[[ -f "$build_dir/index.html" ]] || { echo "No built static index.html found under the project." >&2; exit 1; }
build_dir="$(cd -- "$build_dir" && pwd)"

metadata_dir="${OPENCODE_WEB_DIR:-/home/runner/work/_temp/omgithub-web}"
/usr/bin/time -p mkdir -p "$metadata_dir"
/usr/bin/time -p node - "$PROJECT_DIR" "$build_dir" "$metadata_dir/deployment-output.json" <<'NODE'
const fs = require('node:fs')
const [project, directory, output] = process.argv.slice(2)
fs.writeFileSync(output, JSON.stringify({ project, directory }, null, 2) + '\n')
NODE

export PORT
printf 'Serving %s on port %s\n' "$build_dir" "$PORT"
exec /usr/bin/time -p python3 -m http.server "$PORT" --bind 0.0.0.0 --directory "$build_dir"
