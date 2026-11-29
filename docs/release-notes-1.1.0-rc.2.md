# HCSInfer 1.1.0-rc.2 (release candidate)

Status: **no rc.2 release binaries have been built or published.** A native Linux CPU binary was built from this source
in a Debian 13 container for model-free verification (`HCSInfer 1.1.0-rc.2`, valid `doctor --json`,
[`docs/test-evidence/local-linux-rc2/`](test-evidence/local-linux-rc2/SUMMARY.md)); it is not a release asset and does
not replace the Windows/Vulkan build. Version strings were bumped from
`1.1.0-rc.1` to `1.1.0-rc.2` after integrating the verified CI/platform line; all binaries and PASS numbers quoted here
were produced from `1.1.0-rc.1` or earlier commits. A stable `v1.1.0` tag is **blocked** by
[CVE-2026-133710](https://github.com/advisories/GHSA-92hv-w2fh-9w89) in the pinned llama.cpp revision and by the
owner-gated items below. Publishing, signing and PyPI upload remain owner steps.

Authoritative gate table: [`docs/roadmap/STATUS.md`](roadmap/STATUS.md). Platform support:
[`docs/support-matrix.md`](support-matrix.md). Installation: [`docs/install.md`](install.md).

## What changed since 1.1.0-rc.1

The source tree now contains the complete `ci/release-dryrun` line (33 commits ahead of the old `main`, integrated by
fast-forward with no conflicts). It adds:

- **POSIX CPU port** (`w1-posix`): `pread` file source, `/proc` hardware probes, dynamic Vulkan loader seam; gcc 15 and
  clang 21 build with `-Werror`; portable ctest 962/963 in WSL2 (one environment-caused localhost-relay failure, 9 skips)
  and one real LFM3 CPU generation. Evidence: `docs/test-evidence/final-v110/w1-posix/`.
- **Release pipeline for all platforms** (`w1-ci`, `w2-release`): multi-platform wheels (`wheels.yml`, manual `pypi.yml`),
  deterministic POSIX archives, CycloneDX SBOM with purls, OSV gate with a justified allowlist, LF-ending
  `SHA256SUMS.txt` re-checked inside the workflow. Evidence: `docs/test-evidence/final-v110/w2-release/`.
- **Wave 2 agent merges** (`wave 2 agents 1/2/3`) and their salvage: three red full-suite tests exposed by the `wave-c`
  merge were fixed at the root cause; full CPU CTest **1093/1093** and Vulkan CTest **1135/1135** with real models on the
  Radeon 680M; `tune --suite llm` three-run decision promoted **0 of 79** kernel/bucket pairs (all HCS kernels stay OFF);
  run 3 hit a real `VK_ERROR_DEVICE_LOST`, handled by the recovery path. Evidence:
  `docs/test-evidence/final-v110/w2-salvage/`.
- **Linux CI** (`w2-linuxci`), image-profile and Real-ESRGAN upscale merges, an in-process upstream GGML Vulkan baseline,
  a version-bump script with a test, and CLI/help fixes for platform-specific messages. Evidence:
  `docs/test-evidence/final-v110/w1-ci/`, `docs/test-evidence/wave-c/k1/`.

Documentation corrected in rc.2: the stale “not tagged” wording in `CHANGELOG.md`, README and `SECURITY.md`, the version
spellings in all config files, and the support matrix now distinguishes verified rc.1 binaries from the rc.2 source.

## Gate result (evidence-linked; nothing below is a mock)

| Gate | Result | Evidence / reason |
|---|---|---|
| Hosted `pr-quick-gate` on integrated head `344123c` | **PASS** | public GitHub API run `46060955656`, `completed/success` (queried 2026-11-29) |
| Hosted `release` on `344123c` | **PASS** | public GitHub API run `46060955267`, `completed/success`; produces release-candidate files in dry-run mode |
| Windows CPU CTest with real models, wave-2 salvage commit | **PASS** | `docs/test-evidence/final-v110/w2-salvage/ctest-cpu-final.txt`: 1093/1093, 1406.6 s, serialized with the real-model lock |
| Windows Vulkan CTest with real models on Radeon 680M | **PASS** | `docs/test-evidence/final-v110/w2-salvage/ctest-vulkan.txt`: 1135/1135, 1456.2 s; 1 skip (`e2e_gui_xss`, no browser) |
| Format / clang-tidy after the merges | **PASS** | `format-GREEN3.txt` (308 files), `clang-tidy.txt` (0 diagnostics in 94 TUs) |
| Web demo unit + static security tests, re-run in this workspace | **PASS** | `npm test`: 46/46, 0 failed (Node 24.22.1, npm 11.19.1) |
| Linux x86_64 CPU port | **PARTIAL PASS** | WSL2 gcc/clang builds, portable ctest 962/963, one real generation (`final-v110/w1-posix/`); native Debian 13 GCC 14.2.0 rc.2 build and portable CTest **998/998, 0 failed** in `docs/test-evidence/local-linux-rc2/` (10 environment skips = NOT RUN). No Linux real-model or GPU run. |
| rc.2 Linux CPU binary (not a release asset) | **PASS (model-free)** | `HCSInfer --version` = `1.1.0-rc.2`, valid `doctor --json`; evidence as above. Windows/Vulkan rc.2 binaries still do not exist. |
| Radeon 680M real inference, text/vision/SD1.5/FLUX.3 | **PASS** | S0/S2/S5 and w2-salvage evidence with `HCS_TEST_*`; manual runs on the owner's machine |
| Self-hosted `hardware-nightly-release` | **NOT RUN** | public GitHub API: run `46253725824` queued, `46136285889` cancelled; never completed |
| Full Windows CTest on the rc.2 source tree | **NOT RUN** | no MSVC/CMake/Python and no model files in this container; the version bump is source-only and does not change engine code |
| rc.2 binary package, checksums, SBOM | **NOT RUN** | requires a fresh Windows build; rc.1 asset hashes remain in the existing draft |

## Security

- **BLOCKED (stable tag):** [CVE-2026-133710 / GHSA-92hv-w2fh-9w89](https://github.com/advisories/GHSA-92hv-w2fh-9w89),
  high severity, published 2026-11-20: integer overflow in llama.cpp's `hrm_text` loader (affected `b11003` before
  `b12556`). It is listed as unresolved in `docs/test-evidence/final-v110/w2-release/osv-gate.json`; the fix requires a
  separately verified llama.cpp pin bump (AGENTS.md §7.2) or an explicit owner waiver. Five other OSV findings are
  allowlisted with source-level justifications in `osv-allowlist.json`, expiring 2027-02-28.
- The API remains loopback-only with a bearer token, path guard and request limits; MCP has no shell or unrestricted
  filesystem tool; no prompt/image content is logged.
- Signing, `cargo deny`, a clean-machine VM and a long ASan fuzz campaign remain NOT RUN.

## Known limits carried over from 1.1.0-rc.1

- One machine/OS/GPU verified end to end; binaries unsigned; no other GPU family or driver validated.
- No HCS Vulkan kernel is default-enabled (all slower than upstream GGML Vulkan); no adaptive per-op scheduler.
- Engine loads do not stream through the Model Vault; Stage B cannot be measured without a model larger than RAM and a
  flushed page cache. Physical USB-unplug and true RAM exhaustion are simulated only.
- FLUX.3 uses a substitute encoder/VAE; real merge of two distinct float models, a real trainer run, a real
  `prime-agent` session, real WebGPU inference and Vercel deploy are NOT RUN.
- MCP Streamable HTTP is intentionally absent. Implementing it requires the full 2026-07-28 transport contract
  (POST-only metadata headers, `Origin` validation, no GET stream, no protocol-level sessions), not just a version string.

## Assets

The **rc.1** draft release contains 8 verified assets. Hash prefixes from `docs/test-evidence/final-s5/`:
CPU EXE `e440172c…`, Vulkan EXE `b639bd8e…`, portable ZIP `c156cf85…`; full values are in `SHA256SUMS.txt` in the draft.
No rc.2 asset exists yet. To create one: rebuild static CPU + Vulkan EXEs from the final tree on Windows, run the full
CPU/Vulkan CTest with real models, run `scripts/release-local.ps1`, verify `SHA256SUMS.txt`, then tag `v1.1.0-rc.2` and
prepare a draft release. Publishing and signing require the owner.
