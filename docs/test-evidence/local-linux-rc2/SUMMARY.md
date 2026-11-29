# Native Linux CPU verification of the rc.2 source (2026-11-29)

This is a **model-free** verification performed in a Debian 13 cloud container. It proves that the in-tree version
`1.1.0-rc.2` configures, builds and runs on a native Linux host; it does **not** prove Windows/MSVC, Vulkan, Radeon
680M, real-model inference, packaging or publishing. Those gates remain NOT RUN / BLOCKED in `STATUS.md`.

| Gate | Result | Evidence |
|---|---|---|
| Submodules at pinned commits | PASS | `git submodule update --init --recursive`: llama.cpp `d3c3e242c16b…`, stable-diffusion.cpp `532d2c15c430…`, prime-agent `8980e66f2f07…`; sd.cpp ggml `eeda9ec48fc8…` |
| Configure `linux-gcc-release` | PASS | `artifacts/local-linux/configure.txt` (CMake 3.31.6, Ninja, GCC 14.2.0), exit 0 |
| Build `linux-gcc-release`, `-j4` | PASS | `artifacts/local-linux/build.txt`: **512/512 steps, exit 0**, no compiler errors or warnings in the log |
| Built CLI version | PASS | `./build/linux-gcc-release/bin/HCSInfer --version` -> `HCSInfer 1.1.0-rc.2` |
| `doctor --json` | PASS | `doctor.json`, exit 0, valid JSON (CPU features, memory, OS and device data from the real host; unknown values stay unknown) |
| Portable CTest (`unit|contract|parser|kernel-cpu`) | **PASS** | `ctest-portable.txt`: **998/998 passed, 0 failed**, 64.14 s total; 11 skips = NOT RUN (GPU heap probe without Vulkan, 5 ONNX Runtime real-runtime/model tests without env vars, 5 Windows-only API socket audits), no assertion was weakened |
| Full CTest (all labels, `-j2`, 180 s/test) | **PASS (red -> green)** | `ctest-full-RED.txt`: 1 failure of 1051 (`DiffusionComponents.SidecarWithAbsolutePathIsRejected`, Windows-only absolute-path fixture on POSIX); fixed at the root cause in the test data (see `full-ctest-fix.md`); `ctest-full-GREEN.txt`: **1051/1051 passed, 0 failed**, 49 environment skips = NOT RUN |
| Clang 19 second compiler | **PASS** | `configure-clang.txt`, `build-clang.txt` (512/512, exit 0), `ctest-clang-portable.txt` (**998/998, 0 failed**). 20 compiler warnings, all from upstream stable-diffusion.cpp/thirdparty; 0 in `src/` or `tests/`. Binary prints `1.1.0-rc.2`. |
| `scripts/verify-posix.sh` end-to-end | **PASS** | `verify-posix-status.txt`: all six steps (configure, build, portable CTest, web unit tests, headless web boot) PASS; only model-free gates claimed |
| Web unit tests / headless boot / dist / Python unit + mypy / links / actionlint | PASS | see `docs/test-evidence/wave-doc-ci/SUMMARY.md` |

The build was started at source commit `f6216fe`; the follow-up commit `1f74301` changed only documentation, the CI
workflow and a verification script, with no C/C++ source change. The resulting binary therefore represents the same
engine sources at both commits.

Previous container documentation stated "no rc.2 binaries have been built". That is no longer true for the Linux CPU
preset: the binary above was built from rc.2 source. It is **not** a release asset, and no rc.2 Windows or Vulkan binary
has been produced. `README.md`, `docs/install.md`, `docs/support-matrix.md` and the rc.2 release notes are updated in
the same change that records this evidence.
