# Wave: documentation and CI integrity (2026-11-29)

Scope: reproducible POSIX verification entry point, honest historical-doc banners, one real broken-link fix and a
CI gate that prevents it from recurring. No inference or hardware claim is made in this wave.

| Check | Result | Evidence |
|---|---|---|
| `web/npm test` | PASS | 46/46, 0 fail (Node 24.22.1, npm 11.19.1) |
| Python unit tests with `PYTHONPATH=python/src` | PASS | 5 passed, 1 skipped (the skip requires a real bundled EXE) |
| `tools/check_links.py` | PASS (red -> green) | `docs/test-evidence/M2/image/README.md` used `../../gallery/README.md` from a two-level-deeper directory; corrected to `../../../gallery/README.md`; final run 0 broken links |
| actionlint 1.7.12 on all five workflows | PASS | 0 findings before and after adding the docs step to `pr.yml` |
| Shell/Python syntax | PASS | `bash -n` on all scripts, `python3 -m compileall` on `python/src` and `tools` |
| JSON parse audit | PARTIAL (documented) | three historical evidence files are truncated or contain a trailing shell line; they are listed in `docs/test-evidence/README.md` and deliberately left unchanged |

Changes: `scripts/verify-posix.sh`, `docs/build.md`, `docs/roadmap/PLAN_FINAL_STABLE.md`,
`docs/roadmap/PLAN_V1_STABLE_NEXT.md`, `docs/test-evidence/README.md`,
`docs/test-evidence/M2/image/README.md`, `.github/workflows/pr.yml`.

NOT RUN in this wave: native build/CTest (running separately), Windows/MSVC, Vulkan, real models, release publish.
