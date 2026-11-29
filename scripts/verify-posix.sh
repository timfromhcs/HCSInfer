#!/usr/bin/env bash
# Reproducible POSIX verification for HCSInfer: configure -> build -> portable CTest -> web tests.
#
# Every command is logged under $EVIDENCE (default artifacts/verify-posix, ignored by Git).
# This is a model-free gate: real-model, Vulkan-device and Radeon tests are NOT RUN here and
# must never be reported as covered by this script (AGENTS.md 0.4, 16.2).
#
# Usage:
#   scripts/verify-posix.sh                       # linux-gcc-release, 4 jobs
#   PRESET=linux-clang-release scripts/verify-posix.sh
#   JOBS=2 EVIDENCE=artifacts/verify-2 scripts/verify-posix.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PRESET="${PRESET:-linux-gcc-release}"
JOBS="${JOBS:-4}"
EVIDENCE="${EVIDENCE:-$ROOT/artifacts/verify-posix}"
STATUS="$EVIDENCE/status.txt"

cd "$ROOT"
mkdir -p "$EVIDENCE"
: > "$STATUS"

record() { printf '%s\n' "$*" | tee -a "$STATUS"; }

{
  echo "timestamp_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "commit=$(git rev-parse HEAD)"
  echo "preset=$PRESET"
  echo "jobs=$JOBS"
  echo "cmake=$(cmake --version | head -1)"
  echo "cxx=$(c++ --version | head -1)"
  echo "node=$(node --version)"
  echo "npm=$(npm --version)"
} > "$EVIDENCE/environment.txt"

run_logged() {
  local name="$1"; shift
  record "RUN $name: $*"
  if "$@" > "$EVIDENCE/$name.txt" 2>&1; then
    record "PASS $name"
  else
    local rc=$?
    record "FAIL $name (exit $rc); full log: $EVIDENCE/$name.txt"
    record "RESULT=FAIL"
    exit "$rc"
  fi
}

run_logged configure cmake --preset "$PRESET"
run_logged build cmake --build --preset "$PRESET" --parallel "$JOBS"
run_logged ctest ctest --preset "$PRESET" --output-on-failure
run_logged web-npm-test npm --prefix web test

if command -v chromium >/dev/null 2>&1 || command -v google-chrome >/dev/null 2>&1; then
  run_logged web-boot node web/tests/e2e/boot.mjs --evidence "$EVIDENCE/web-boot"
else
  record "SKIP web-boot: no Chromium/Chrome found (NOT RUN)"
fi

record "RESULT=PASS (model-free; real-model/GPU/WebGPU gates NOT RUN)"
