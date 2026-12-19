#!/usr/bin/env bash
# LUNA CARE - Flutter Web build script for Vercel.
#
# Vercel runs this from the project root (the folder containing pubspec.yaml).
# It installs a pinned Flutter SDK with git, builds Flutter Web in release
# mode, and leaves the site in build/web (Vercel "Output Directory").
#
# Override the Flutter version with a Vercel environment variable if needed:
#   FLUTTER_VERSION=3.47.9
set -euo pipefail

# Flutter 3.47.x ships Dart 3.13.x, which is what pubspec.yaml (sdk: ^3.13.4)
# and pubspec.lock were generated with. The project was created with 3.47.5
# (see .metadata); 3.47.9 is the last bug-fix release of that same line.
FLUTTER_VERSION="${FLUTTER_VERSION:-3.47.9}"
FLUTTER_REPO="https://github.com/flutter/flutter.git"
REQUIRED_DART="3.13.4"

PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
FLUTTER_HOME="${FLUTTER_HOME:-${HOME:-/tmp}/.luna-care-flutter/${FLUTTER_VERSION}}"

log()  { echo "==> $*"; }
fail() { echo "ERROR: $*" >&2; exit 1; }

cd "${PROJECT_ROOT}"
log "LUNA CARE Vercel build started"
log "Project root: ${PROJECT_ROOT}"
log "Running as: $(id -un 2>/dev/null || echo unknown) (uid $(id -u))"

# --- 0. Locate the Flutter app (folder with pubspec.yaml AND lib/main.dart) --
show_layout() {
  echo "----- Files at ${PROJECT_ROOT} -----" >&2
  ls -la "${PROJECT_ROOT}" >&2 || true
  echo "----- lib/ folder -----" >&2
  ls -la "${PROJECT_ROOT}/lib" >&2 2>/dev/null || echo "(no lib/ folder here)" >&2
  echo "----- Every pubspec.yaml / main.dart found (any letter case) -----" >&2
  find "${PROJECT_ROOT}" -maxdepth 6 \( -path '*/build' -o -path '*/.dart_tool' -o -path '*/.git' \) -prune \
       -o \( -iname pubspec.yaml -o -iname main.dart \) -print >&2 || true
  if git -C "${PROJECT_ROOT}" rev-parse >/dev/null 2>&1; then
    echo "----- Dart files tracked by git -----" >&2
    git -C "${PROJECT_ROOT}" ls-files '*.dart' | head -50 >&2 || true
  fi
  echo "-----------------------------------------------------------------" >&2
}

APP_DIR=""
if [ -f "${PROJECT_ROOT}/pubspec.yaml" ] && [ -f "${PROJECT_ROOT}/lib/main.dart" ]; then
  APP_DIR="${PROJECT_ROOT}"
else
  # Look for a nested Flutter app, e.g. repo/luna_care/pubspec.yaml.
  while IFS= read -r spec; do
    dir="$(dirname "$spec")"
    if [ -f "$dir/lib/main.dart" ]; then APP_DIR="$dir"; break; fi
  done < <(find "${PROJECT_ROOT}" -mindepth 2 -maxdepth 5 \
             \( -path '*/build' -o -path '*/.dart_tool' -o -path '*/.git' \) -prune \
             -o -name pubspec.yaml -print 2>/dev/null | sort)
fi

if [ -z "${APP_DIR}" ]; then
  show_layout
  if [ -f "${PROJECT_ROOT}/pubspec.yaml" ]; then
    fail "pubspec.yaml is in ${PROJECT_ROOT} but lib/main.dart is not. The lib/ folder (with main.dart in lower case) is missing from the uploaded repository - see the file listing above."
  fi
  fail "No folder containing both pubspec.yaml and lib/main.dart was found under ${PROJECT_ROOT}. See the file listing above."
fi
log "Flutter app directory: ${APP_DIR}"
cd "${APP_DIR}"

# --- 1. Tools Flutter needs -----------------------------------------------
# git:   install Flutter + Flutter's own version checks
# curl:  Flutter downloads the Dart SDK with it
# unzip: Flutter extracts the Dart SDK and web engine artifacts with it
# which: used by some Flutter helper scripts
missing=""
for tool in git curl unzip which; do
  command -v "$tool" >/dev/null 2>&1 || missing="$missing $tool"
done
if [ -n "$missing" ]; then
  log "Installing missing tools:$missing"
  if command -v dnf >/dev/null 2>&1; then
    dnf install -y $missing || fail "Could not install:$missing"
  elif command -v yum >/dev/null 2>&1; then
    yum install -y $missing || fail "Could not install:$missing"
  else
    fail "Missing required tools:$missing (no dnf/yum available to install them)"
  fi
fi

# --- 2. Fix the cause of the earlier exit code 128 --------------------------
# Flutter runs `git` inside its own SDK folder on every start. If that folder
# is owned by a different user than the one running the build, git refuses
# with "fatal: detected dubious ownership" and exits 128, which Flutter's
# launcher passes straight through. Trust the SDK folder explicitly.
git config --global --add safe.directory '*' || true

# Quieter, non-interactive Flutter in CI.
export CI=true
export FLUTTER_SUPPRESS_ANALYTICS=true
export PUB_CACHE="${PUB_CACHE:-${HOME:-/tmp}/.pub-cache}"

# --- 3. Install the pinned Flutter SDK --------------------------------------
if [ ! -x "${FLUTTER_HOME}/bin/flutter" ]; then
  log "Installing Flutter ${FLUTTER_VERSION} into ${FLUTTER_HOME}"
  rm -rf "${FLUTTER_HOME}"
  mkdir -p "$(dirname "${FLUTTER_HOME}")"
  git clone --depth 1 --branch "${FLUTTER_VERSION}" "${FLUTTER_REPO}" "${FLUTTER_HOME}" \
    || fail "git clone of Flutter ${FLUTTER_VERSION} failed"
else
  log "Reusing Flutter SDK at ${FLUTTER_HOME}"
fi
export PATH="${FLUTTER_HOME}/bin:${PATH}"

flutter config --no-analytics >/dev/null 2>&1 || true
log "Flutter version"
flutter --version

# --- 4. Check the Dart SDK satisfies pubspec.yaml (sdk: ^3.13.4) ------------
DART_VERSION="$(dart --version 2>&1 | sed -n 's/.*Dart SDK version: \([0-9][0-9.]*\).*/\1/p')"
log "Dart SDK: ${DART_VERSION:-unknown} (project requires >= ${REQUIRED_DART} < 4.0.0)"
if [ -n "${DART_VERSION}" ]; then
  lowest="$(printf '%s\n%s\n' "${REQUIRED_DART}" "${DART_VERSION}" | sort -V | head -n1)"
  [ "${lowest}" = "${REQUIRED_DART}" ] \
    || fail "Dart ${DART_VERSION} is older than ${REQUIRED_DART}. Set FLUTTER_VERSION to a newer 3.47.x/3.50.x release."
fi

# --- 5. Build ---------------------------------------------------------------
log "Enabling Flutter Web"
flutter config --enable-web

log "Resolving dependencies (pubspec.lock)"
flutter pub get

log "Building Flutter Web (release)"
flutter build web --release --base-href /

# --- 6. Verify output -------------------------------------------------------
log "Checking build/web"
for f in index.html flutter_bootstrap.js main.dart.js; do
  [ -s "build/web/$f" ] || fail "build/web/$f is missing - Flutter build did not produce a complete site"
done
[ -d build/web/assets ] || fail "build/web/assets is missing"
grep -q 'luna-care-9aa2c' build/web/main.dart.js \
  || echo "WARNING: Firebase project id not found in main.dart.js" >&2

# Vercel's Output Directory is build/web relative to the Root Directory.
# If the app was in a subfolder, copy its output there.
if [ "${APP_DIR}" != "${PROJECT_ROOT}" ]; then
  log "Copying ${APP_DIR}/build/web to ${PROJECT_ROOT}/build/web"
  rm -rf "${PROJECT_ROOT}/build/web"
  mkdir -p "${PROJECT_ROOT}/build"
  cp -R "${APP_DIR}/build/web" "${PROJECT_ROOT}/build/web"
fi
log "SUCCESS: Flutter Web output is in ${PROJECT_ROOT}/build/web"
