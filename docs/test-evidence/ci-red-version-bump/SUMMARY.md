# CI red -> green: `version_bump_script` (2026-11-29)

## Red (hosted)

`pr-quick-gate` run `46292706225` on `main` `f6216fe`: jobs `build + ctest (windows-msvc-release)`,
`(windows-msvc-debug)` and `(windows-msvc-release-static)` all failed on the single test
`version_bump_script` (test 1086 of 1093). Identical three checks failed in all three jobs:

```text
FAIL: README historic v1.0.0-rc.1 untouched
FAIL: README shields.io badge updated
FAIL: badge spells -rc.2 with a doubled dash
```

Job log evidence was fetched read-only from the GitHub Actions API with the existing git credential helper
(no new credential, no secret printed).

## Root cause

The S6 README rewrite changed the shields.io badge label from `version-1.1.0--rc.2-` to
`source-1.1.0--rc.2-` and dropped the historic `v1.0.0-rc.1` mention. `scripts/bump-version.ps1` and its
integration test intentionally require the `version-<semver>[--<suffix>]-` badge spelling and a preserved historic
tag; the script itself was correct. No test assertion was changed.

## Reproduction and fix (local, exact same test)

PowerShell 7.7.0 was installed from the official PowerShell release (`v7.7.0`, linux-x64 tarball) into
`/tmp/kilo2/pwsh` for the test, which is Windows-only in CTest and therefore not registered on Linux.

```text
# RED, before the change (exit 1)
TMPDIR=/tmp/kilo2 /tmp/kilo2/pwsh/pwsh -NoProfile -ExecutionPolicy Bypass \
  -File tests/integration/version_bump/test-bump-version.ps1
  -> 3 check(s) failed (the three lines above)

# GREEN, after the change (exit 0)
same command -> bump-version test PASS (18/18 checks)
```

Change: README badge label `source-` -> `version-` and one sentence restoring the historic `v1.0.0-rc.1` tag in the
Install section. `scripts/check-version.ps1 -Tag v1.1.0-rc.2` on the real tree reports `VERSION CONSISTENT`.

NOT RUN locally: the hosted Windows jobs that originally failed. They will be re-run by the PR gate; until then this
is a local red->green reproduction of the exact failing test, not a claim that hosted CI is green.
