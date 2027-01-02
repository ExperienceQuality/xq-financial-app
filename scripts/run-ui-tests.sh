#!/usr/bin/env bash
# UI tests run only on the physical device IphoneTest. See run-device-ui-tests.sh.
set -euo pipefail

exec "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/run-device-ui-tests.sh" "$@"
