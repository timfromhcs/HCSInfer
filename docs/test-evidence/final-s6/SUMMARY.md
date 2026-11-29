# S6 evidence summary — integration and release-state reconciliation (2026-11-29)

## What was inspected

- All local and remote branches; `release/v1.1-stable` is an ancestor of `main`, `ci/linux-bringup` is an ancestor of
  `ci/release-dryrun`, and `main` is a direct ancestor of `ci/release-dryrun` (0 ahead / 33 behind).
- All planning documents: `AGENTS.md` §§0–27, `IMPLEMENTATION_PLAN.md`, `PLAN_FINAL_STABLE.md`,
  `PLAN_V1_STABLE_NEXT.md`, `STATUS.md`, all 14 ADRs, `SALVAGE.md`, release notes.
- All agent waves recorded in git history: A (storage guard / image quality / gallery / baseline), B (LoRA, upscale,
  merge, admission control, vault prefetch, CLI, stress, HCSUDA + `tune`), C (image profiles, upstream GGML Vulkan
  baseline, Real-ESRGAN gated tests), D (audit fixes), S0–S5 (integration, features, E2E, soak, package, final gate),
  w1-posix / w1-ci / w1-wheels / wave-2 agents 1–3 / w2-linuxci / w2-release / w2-salvage (CI and platform line).
- Evidence directories `final-s0` … `final-s5`, `final-v110/*`, `wave-*`, `release-final`; spot-checked CTest logs
  (e.g. `final-s5/ctest-static-cpu.txt` ends with `CTEST_STATIC_CPU_EXIT=0` and 1054 registered tests).

## Results

| Check | Result |
|---|---|
| Fast-forward integration of `origin/ci/release-dryrun` | PASS, no conflicts, 194 files |
| Added files audited for binaries/model weights/secret patterns | PASS, none found |
| Hosted `pr-quick-gate` / `release` on integrated head `344123c` | PASS (runs `46060955656` / `46060955267`) |
| Web `npm test` re-run in this container | PASS, 46/46 |
| Stable `v1.1.0` gate | BLOCKED — CVE-2026-133710, high, GHSA-92hv-w2fh-9w89 |
| Self-hosted hardware gate | NOT RUN — only queued/cancelled runs |
| Windows real-model CTest for rc.2 source | NOT RUN — no MSVC/CMake/Python/models here; earlier same-line runs PASS |
| Push / tag / GitHub release creation | BLOCKED — no valid credentials (GH_TOKEN invalid); no mutation attempted |

## Honesty notes

- The version bump to `1.1.0-rc.2` changes source strings only. Every binary and benchmark number in the repository is
  from `1.1.0-rc.1` or earlier; this is stated in the README, release notes, CHANGELOG, SECURITY, install docs and STATUS.
- A green hosted CI run proves build/unit/contract/package gates on a clean hosted machine. It does **not** prove Vulkan
  or real-model behaviour; those PASS entries are tied to manual runs on the owner's Radeon 680M machine.
- No assertion, test, backend or evidence file was weakened or deleted to obtain a green result.

## Verification run after the documentation changes

```text
node /tmp/kilo2/checklinks.mjs <changed Markdown files>   # checked 75 relative links, 0 broken
node -e '<version consistency check>'                     # sem=1.1.0-rc.2 py=1.1.0rc2 web=1.1.0-rc.2
git diff --check                                          # no whitespace errors
grep for stale "not tagged"/"not yet published" claims    # none in README/CHANGELOG/SECURITY/install/support-matrix
cd web && npm test                                        # tests 46, pass 46, fail 0, duration_ms 497.7
```

These checks are reproducible from `commands.txt`; the link checker is a temporary script outside the repository, and
`tools/check_links.py` remains the project-owned equivalent for Windows/Python environments.
