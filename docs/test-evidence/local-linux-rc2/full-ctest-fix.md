# Full CTest red -> green on POSIX (2026-11-29)

Baseline: `ctest --test-dir build/linux-gcc-release --output-on-failure -j2 --timeout 180` registered 1051 tests;
**1 failure**, `DiffusionComponents.SidecarWithAbsolutePathIsRejected` (exit 8). Full log: `ctest-full-RED.txt`.

## Root cause (test data, not product code)

The test wrote `{"vae": "C:/Windows/notepad.exe"}` and expected `ErrorCode::SecurityViolation`. That string is an
absolute path with a root-name on Windows, but a **relative** path on POSIX (`std::filesystem` has no drive letters
there). `read_sidecar()` in `src/engines/diffusion/diffusion_engine.cpp` correctly checks `rp.is_absolute()` /
`rp.has_root_name()`; on Linux both are false, so the file is looked up under the model directory and the function
returns `NotFound` (code 7) instead of `SecurityViolation` (code 9). The guard behaviour is correct on both platforms;
the test fixture was Windows-only.

## Isolated fix

`tests/integration/diffusion_engine/test_diffusion_engine.cpp` now selects an actually absolute path per platform:
`C:/Windows/notepad.exe` on `_WIN32`, `/etc/passwd` elsewhere. The expectation is unchanged.

```text
cmake --build --preset linux-gcc-release --target hcs_test_diffusion_engine --parallel 2   # 3/3 steps, exit 0
ctest --test-dir build/linux-gcc-release --output-on-failure -R DiffusionComponents       # 5/5 PASS
ctest --test-dir build/linux-gcc-release --output-on-failure -j2 --timeout 180             # full rerun, see ctest-full-GREEN.txt
```

No assertion was weakened, no test deleted, no backend disabled. The full rerun result is recorded in `SUMMARY.md`.
