#!/usr/bin/env bash
# UI tests run only on the dedicated physical device "IphoneTest".
# No other device and no Simulator is used. If IphoneTest is not connected, fail.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET_DEVICE_NAME="IphoneTest"
TEAM_ID="${DEVELOPMENT_TEAM:-T99X93V7Y2}"
RESULT_DIRECTORY="${ROOT}/build/ui-test-results"
RESULT_BUNDLE="${RESULT_DIRECTORY}/finance-ui-tests-device-$(date +%Y%m%d-%H%M%S).xcresult"

# Exact, case-insensitive name match against online devices only ("== Devices ==").
# Prints the hardware UDID of IphoneTest, or nothing if it is not connected.
# The awk reads all input (no early exit) so xctrace is never cut off by SIGPIPE.
DEVICE_ID="$(xcrun xctrace list devices 2>/dev/null | awk -v target="${TARGET_DEVICE_NAME}" '
  BEGIN { section = ""; found = 0 }
  /^== Devices ==$/ { section = "online"; next }
  /^== / { section = ""; next }
  section == "online" && match($0, /\(([0-9A-Fa-f]{8}-[0-9A-Fa-f]{16})\)[ \t]*$/) {
    udid = substr($0, RSTART + 1, RLENGTH - 2)
    name = $0
    sub(/ \([^)]*\) \([^)]*\)[ \t]*$/, "", name)
    if (!found && tolower(name) == tolower(target)) {
      print udid
      found = 1
    }
  }
')" || true

if [[ -z "${DEVICE_ID}" ]]; then
  echo "error: device '${TARGET_DEVICE_NAME}' is not connected. UI tests run only on it." >&2
  echo "Connect, unlock, and trust '${TARGET_DEVICE_NAME}', then retry." >&2
  exit 1
fi

echo "Using dedicated physical device: ${TARGET_DEVICE_NAME} (${DEVICE_ID})"
echo "Using DEVELOPMENT_TEAM: ${TEAM_ID}"

mkdir -p "${RESULT_DIRECTORY}"
"${ROOT}/scripts/generate-project.sh"

xcodebuild \
  -quiet \
  -project "${ROOT}/ios-xq-finance-app.xcodeproj" \
  -scheme ios-xq-finance-app-ui-tests \
  -destination "platform=iOS,id=${DEVICE_ID}" \
  "DEVELOPMENT_TEAM=${TEAM_ID}" \
  -allowProvisioningUpdates \
  -resultBundlePath "${RESULT_BUNDLE}" \
  test

echo "UI-test result: ${RESULT_BUNDLE}"
