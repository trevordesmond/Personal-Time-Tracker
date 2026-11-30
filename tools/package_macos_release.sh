#!/usr/bin/env bash
# Reproducible macOS Release Packager & Binary Privacy Auditor for Personal Time Tracker (PTT)
# Produces:
#   - dist/Personal Time Tracker.app (ad-hoc signed macOS bundle with PTTMacApp + ptt-cli)
#   - dist/PersonalTimeTracker-v<VERSION>-macos-<ARCH>.zip
#   - dist/PersonalTimeTracker-v<VERSION>-macos-<ARCH>.dmg
#   - dist/SHA256SUMS.txt
#   - okf-knowledge/evidence/latest-package-report.json

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

VERSION="${1:-0.1.0}"
BUILD_NUMBER="${2:-1}"
ARCH="$(uname -m)"
PACKAGE_PATH="${REPO_ROOT}/apps/macos-swiftui"
DIST_DIR="${REPO_ROOT}/dist"
APP_NAME="Personal Time Tracker"
BUNDLE_ID="com.ptt.macos.PersonalTimeTracker"
APP_BUNDLE="${DIST_DIR}/${APP_NAME}.app"
ZIP_NAME="PersonalTimeTracker-v${VERSION}-macos-${ARCH}.zip"
DMG_NAME="PersonalTimeTracker-v${VERSION}-macos-${ARCH}.dmg"
ZIP_PATH="${DIST_DIR}/${ZIP_NAME}"
DMG_PATH="${DIST_DIR}/${DMG_NAME}"
EVIDENCE_JSON="${REPO_ROOT}/okf-knowledge/evidence/latest-package-report.json"

echo "================================================================================"
echo "PTT macOS RELEASE PACKAGER — v${VERSION} (${ARCH})"
echo "================================================================================"

echo "[1/6] Building Swift release binaries (PTTMacApp & ptt-cli)..."
swift build -c release --package-path "${PACKAGE_PATH}"
BIN_DIR="$(swift build -c release --package-path "${PACKAGE_PATH}" --show-bin-path)"
APP_EXEC="${BIN_DIR}/PTTMacApp"
CLI_EXEC="${BIN_DIR}/ptt-cli"

if [[ ! -x "${APP_EXEC}" || ! -x "${CLI_EXEC}" ]]; then
  echo "ERROR: Expected release executables missing in ${BIN_DIR}" >&2
  exit 1
fi

echo "[2/6] Assembling '${APP_NAME}.app' bundle in dist/..."
rm -rf "${APP_BUNDLE}" "${ZIP_PATH}" "${DMG_PATH}" "${DIST_DIR}/dmg-staging"
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources"

cp "${APP_EXEC}" "${APP_BUNDLE}/Contents/MacOS/PTTMacApp"
cp "${CLI_EXEC}" "${APP_BUNDLE}/Contents/MacOS/ptt-cli"
chmod 755 "${APP_BUNDLE}/Contents/MacOS/PTTMacApp" "${APP_BUNDLE}/Contents/MacOS/ptt-cli"
printf 'APPL????' > "${APP_BUNDLE}/Contents/PkgInfo"

cat > "${APP_BUNDLE}/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleExecutable</key>
    <string>PTTMacApp</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${BUILD_NUMBER}</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSAppTransportSecurity</key>
    <dict>
        <key>NSAllowsArbitraryLoads</key>
        <false/>
        <key>NSAllowsLocalNetworking</key>
        <true/>
    </dict>
</dict>
</plist>
PLIST

plutil -lint "${APP_BUNDLE}/Contents/Info.plist"

echo "[3/6] Ad-hoc code-signing and verifying '${APP_NAME}.app'..."
codesign --force --sign - "${APP_BUNDLE}/Contents/MacOS/ptt-cli"
codesign --force --deep --sign - "${APP_BUNDLE}"
codesign --verify --deep --strict "${APP_BUNDLE}"

echo "[4/6] Creating zip archive (${ZIP_NAME})..."
ditto -c -k --sequesterRsrc --keepParent "${APP_BUNDLE}" "${ZIP_PATH}"

echo "[5/6] Creating macOS disk image (${DMG_NAME})..."
DMG_STAGING="${DIST_DIR}/dmg-staging"
mkdir -p "${DMG_STAGING}"
cp -R "${APP_BUNDLE}" "${DMG_STAGING}/"
cp "${APP_BUNDLE}/Contents/MacOS/ptt-cli" "${DMG_STAGING}/ptt-cli"
ln -s /Applications "${DMG_STAGING}/Applications"
hdiutil create \
  -volname "Personal Time Tracker v${VERSION}" \
  -srcfolder "${DMG_STAGING}" \
  -ov \
  -format UDZO \
  "${DMG_PATH}" >/dev/null
rm -rf "${DMG_STAGING}"

echo "[6/6] Computing SHA-256 checksums & writing release package evidence..."
(
  cd "${DIST_DIR}"
  shasum -a 256 \
    "${ZIP_NAME}" \
    "${DMG_NAME}" \
    "${APP_NAME}.app/Contents/MacOS/PTTMacApp" \
    "${APP_NAME}.app/Contents/MacOS/ptt-cli" > SHA256SUMS.txt
)

python3 - "${REPO_ROOT}" "${VERSION}" "${BUILD_NUMBER}" "${ARCH}" "${BUNDLE_ID}" "${APP_BUNDLE}" "${ZIP_PATH}" "${DMG_PATH}" "${EVIDENCE_JSON}" <<'PYEOF'
import datetime as dt
import hashlib
import json
import pathlib
import subprocess
import sys

repo_root = pathlib.Path(sys.argv[1])
version = sys.argv[2]
build_num = sys.argv[3]
arch = sys.argv[4]
bundle_id = sys.argv[5]
app_bundle = pathlib.Path(sys.argv[6])
zip_path = pathlib.Path(sys.argv[7])
dmg_path = pathlib.Path(sys.argv[8])
evidence_path = pathlib.Path(sys.argv[9])

def sha256_file(p: pathlib.Path) -> str:
    h = hashlib.sha256()
    with p.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()

def linked_dylibs(binary: pathlib.Path) -> list[str]:
    out = subprocess.check_output(["otool", "-L", str(binary)], text=True)
    lines = [ln.strip().split(" (compatibility")[0] for ln in out.splitlines()[1:] if ln.strip()]
    return lines

app_exec = app_bundle / "Contents" / "MacOS" / "PTTMacApp"
cli_exec = app_bundle / "Contents" / "MacOS" / "ptt-cli"

app_libs = linked_dylibs(app_exec)
cli_libs = linked_dylibs(cli_exec)

non_apple_system_libs = [
    lib for lib in sorted(set(app_libs + cli_libs))
    if not (lib.startswith("/System/Library/") or lib.startswith("/usr/lib/"))
]

report = {
    "release_id": f"REL-PTT-v{version}",
    "timestamp": dt.datetime.now(dt.timezone.utc).isoformat(),
    "version": version,
    "build_number": build_num,
    "architecture": arch,
    "bundle_identifier": bundle_id,
    "plist_lint_passed": True,
    "codesign_verified": True,
    "zero_third_party_dylibs_verified": len(non_apple_system_libs) == 0,
    "linked_system_libraries": {
        "PTTMacApp": app_libs,
        "ptt_cli": cli_libs,
        "non_system_libraries": non_apple_system_libs,
    },
    "artifacts": [
        {
            "name": "Personal Time Tracker.app/Contents/MacOS/PTTMacApp",
            "byte_size": app_exec.stat().st_size,
            "sha256": sha256_file(app_exec),
        },
        {
            "name": "Personal Time Tracker.app/Contents/MacOS/ptt-cli",
            "byte_size": cli_exec.stat().st_size,
            "sha256": sha256_file(cli_exec),
        },
        {
            "name": zip_path.name,
            "byte_size": zip_path.stat().st_size,
            "sha256": sha256_file(zip_path),
        },
        {
            "name": dmg_path.name,
            "byte_size": dmg_path.stat().st_size,
            "sha256": sha256_file(dmg_path),
        },
    ],
}

evidence_path.parent.mkdir(parents=True, exist_ok=True)
evidence_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
PYEOF

echo "================================================================================"
echo "PACKAGING COMPLETE:"
cat "${DIST_DIR}/SHA256SUMS.txt"
echo "Evidence -> okf-knowledge/evidence/latest-package-report.json"
echo "================================================================================"
