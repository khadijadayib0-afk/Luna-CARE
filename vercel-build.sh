#!/bin/sh
set -eu

PROJECT_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
FLUTTER_CACHE="${HOME}/.cache/luna-care-flutter"
FLUTTER_SDK="${FLUTTER_CACHE}/flutter"

echo "==> LUNA CARE deployment script started"
echo "==> Project root: ${PROJECT_ROOT}"
cd "${PROJECT_ROOT}"

if ! command -v flutter >/dev/null 2>&1; then
  echo "==> Flutter is not preinstalled; preparing stable SDK"
  for tool in curl node tar; do
    if ! command -v "$tool" >/dev/null 2>&1; then
      echo "ERROR: Required command '$tool' was not found on PATH: $PATH" >&2
      exit 127
    fi
  done

  mkdir -p "${FLUTTER_CACHE}"
  if [ ! -x "${FLUTTER_SDK}/bin/flutter" ]; then
    TEMP_DIR="$(mktemp -d)"
    trap 'rm -rf "$TEMP_DIR"' 0 HUP INT TERM
    RELEASES_JSON="${TEMP_DIR}/releases_linux.json"
    ARCHIVE_PATH="${TEMP_DIR}/flutter.tar.xz"

    echo "==> Fetching Flutter stable release metadata"
    curl --fail --silent --show-error --location \
      "https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json" \
      --output "${RELEASES_JSON}"

    set -- $(node -e '
      const fs = require("fs");
      const crypto = require("crypto");
      const data = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
      const release = data.releases.find(x => x.channel === "stable" && x.archive && x.sha256);
      if (!release) throw new Error("No stable Flutter SDK release found");
      process.stdout.write(release.archive + " " + release.sha256 + " " + release.version);
    ' "${RELEASES_JSON}")
    ARCHIVE="$1"
    EXPECTED_SHA="$2"
    VERSION="$3"

    echo "==> Downloading Flutter ${VERSION}"
    curl --fail --silent --show-error --location \
      "https://storage.googleapis.com/flutter_infra_release/releases/${ARCHIVE}" \
      --output "${ARCHIVE_PATH}"

    echo "==> Verifying Flutter SDK archive checksum"
    node -e '
      const fs = require("fs");
      const crypto = require("crypto");
      const file = process.argv[1];
      const expected = process.argv[2];
      const actual = crypto.createHash("sha256").update(fs.readFileSync(file)).digest("hex");
      if (actual !== expected) {
        console.error("Flutter SDK checksum mismatch");
        process.exit(1);
      }
    ' "${ARCHIVE_PATH}" "${EXPECTED_SHA}"

    echo "==> Extracting Flutter SDK"
    tar -xJf "${ARCHIVE_PATH}" -C "${FLUTTER_CACHE}"
    rm -rf "${TEMP_DIR}"
    trap - 0 HUP INT TERM
  fi
  export PATH="${FLUTTER_SDK}/bin:${PATH}"
fi

echo "==> Flutter version"
flutter --version
echo "==> Enabling Flutter Web"
flutter config --enable-web
echo "==> Resolving project dependencies"
flutter pub get
echo "==> Building Flutter Web release"
flutter build web --release --base-href /

echo "==> Checking generated deployment files"
test -s "${PROJECT_ROOT}/build/web/index.html"
test -s "${PROJECT_ROOT}/build/web/flutter_bootstrap.js"
test -d "${PROJECT_ROOT}/build/web/assets"
echo "==> SUCCESS: output directory is build/web"
