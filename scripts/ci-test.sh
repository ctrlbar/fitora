#!/usr/bin/env bash
# Builds Fitora and runs its unit tests on an iOS Simulator.
#
# CI (.github/workflows/ci.yml) runs exactly this script, so you can reproduce
# a CI run locally with:   scripts/ci-test.sh
#
# Optional environment variables:
#   SIMULATOR_NAME   e.g. "iPhone 18 Pro". Default: the first available iPhone
#                    on the newest installed iOS runtime.
#   RESULT_BUNDLE    where to write the .xcresult. Default: build/TestResults.xcresult
set -euo pipefail

cd "$(dirname "$0")/.."

RESULT_BUNDLE="${RESULT_BUNDLE:-build/TestResults.xcresult}"

if [[ -n "${SIMULATOR_NAME:-}" ]]; then
  DESTINATION="platform=iOS Simulator,name=${SIMULATOR_NAME}"
else
  SIMULATOR_ID=$(xcrun simctl list devices available --json | python3 -c '
import json, re, sys

def runtime_version(runtime):
    # "com.apple.CoreSimulator.SimRuntime.iOS-27-3" -> (27, 3)
    return tuple(int(n) for n in re.findall(r"\d+", runtime.split("iOS-")[-1]))

devices = json.load(sys.stdin)["devices"]
ios_runtimes = sorted((r for r in devices if ".iOS-" in r), key=runtime_version, reverse=True)
for runtime in ios_runtimes:
    for device in devices[runtime]:
        if device["name"].startswith("iPhone"):
            print(device["udid"])
            sys.exit(0)
sys.exit("No available iPhone simulator found")
')
  DESTINATION="platform=iOS Simulator,id=${SIMULATOR_ID}"
fi

echo "Xcode:       $(xcodebuild -version | head -1)"
echo "Destination: ${DESTINATION}"

rm -rf "${RESULT_BUNDLE}"

xcodebuild test \
  -project Fitora.xcodeproj \
  -scheme Fitora \
  -destination "${DESTINATION}" \
  -resultBundlePath "${RESULT_BUNDLE}" \
  CODE_SIGNING_ALLOWED=NO
