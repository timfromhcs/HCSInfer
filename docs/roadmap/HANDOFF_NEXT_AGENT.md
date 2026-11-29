# HCSInfer — Übergabeplan für den nächsten Agenten (Stand 2026-11-29)

Dies ist die **ausführbare Arbeitsliste** nach der S6-Integration. Sie ersetzt nichts, was in `AGENTS.md`, `STATUS.md`,
`IMPLEMENTATION_PLAN.md`, `PLAN_FINAL_STABLE.md` oder `PLAN_V1_STABLE_NEXT.md` steht. Regel: **kein PASS ohne Artefakt,
kein Fake-PASS aus einem Mock, `BLOCKED`/`NOT RUN` bleiben sichtbar.**

## 1. Verifizierter Stand

| Frage | Antwort mit Beleg |
|---|---|
| Branch | Sitzungsbranch `kilo/soft-axiom-kty`; vor der Integration `6fed9ec` (= `main`), danach Fast-Forward auf `344123c` und eigene Commits |
| Main | `main` war `6fed9ec`; die Integration ist ein Fast-Forward, weil `main` ein direkter Vorfahre von `344123c` ist (0 ahead / 33 behind) |
| Andere Branches | `release/v1.1-stable` `0d25e50`: Vorfahre von `main` (7 hinterher, 0 voraus — nichts zu mergen). `ci/linux-bringup` `6bff8df`: Vorfahre von `ci/release-dryrun` `344123c` (beide jetzt integriert) |
| Integration | `git merge --ff-only origin/ci/release-dryrun`: 194 Dateien, +39.130/−441, keine Konflikte, keine Binär-/ModellDateien, keine Secrets in hinzugefügten Zeilen |
| Version | Quelle jetzt **1.1.0-rc.2** (CMake, pyproject, web/package, Doku); **gebaut und veröffentlicht sind weiterhin 1.1.0-rc.1** (Draft mit 8 Assets). rc.2-Binaries gibt es nicht |
| Gehostete CI | `pr-quick-gate` Lauf `46060955656` und `release` Lauf `46060955267`: `success` auf `344123c` (öffentliche GitHub-API, 2026-11-29) |
| Hardware-Gate | `hardware-nightly-release`: Läufe `46253725824` (queued) und `46136285889` (cancelled), **nie erfolgreich** |
| Wer hat was gebaut | Wellen A–G (Guard, Bildqualität, LoRA/Upscale/Merge, Overload, Vault, HCSUDA/`tune`), S0–S5 (Verifikation, E2E, Soak, Paket, Merge), w1-posix / w1-ci / w1-wheels / Wave-2-Agenten 1–3 / w2-linuxci / w2-release / w2-salvage (POSIX-Port, Release-Pipeline, CI, Salvage). Details: `STATUS.md`, `docs/roadmap/SALVAGE.md`, `docs/test-evidence/` |
| Worktrees | In dieser Umgebung existiert nur `/workspace/app`. Die alten `claude/`-Worktrees mit 38 bzw. 6 uncommitteten Dateien lagen auf dem Owner-Rechner: **nicht löschen, nicht bulk-kopieren**, nur dokumentieren |

## 2. Verbindliche Regeln

1. **Branching:** alle Änderungen auf dem Sitzungsbranch; Push nur nach grüner Welle, nie force, nie roh auf `main`.
   Merge nach `main` nur per Merge-Commit/Fast-Forward nach dem finalen Gate. In dieser Cloud-Umgebung ist der
   `GH_TOKEN` ungültig: **kein Push, kein Tag, kein Release-Mutation** ohne Owner-Freigabe.
2. **Build-Test-Fix-Loop pro Änderung:** INSPECT → Akzeptanzkriterien → Baseline → kleinste Änderung → Format/Tidy →
   Configure (frisch bei Optionswechsel) → smallest target → gezielter Test rot→grün → volles CTest → Security/Resource →
   Benchmark → Docs+Evidence → Commit → Push wenn grün.
3. **Bei Rot:** vollständiges Log sichern, Ursache klassifizieren (`code|configuration|dependency|driver|hardware|model|
   environment`), **eine** Hypothese, Rebuild, exakt denselben Test, Regressionen. Maximal 3 Hypothesen, dann
   Minimal-Reproducer. Keine Assertion schwächen, keinen Test löschen, kein Backend abschalten.
4. **Umgebung (Owner-Maschine):** jede Shell lädt `scripts/env-d-e.ps1` (TEMP/TMP/Caches auf D:). C:-Guard grün halten.
   Kein `HF_TOKEN` in Logs, Commits, Prompts oder Evidence — nur als Variablenname. Realmodell-Tests seriell mit
   `D:\HCSScratch\realmodel.lock`, freien RAM vorher loggen, Builds mit `-j4` (21 GB, geteilt mit iGPU).
5. **Keine Downloads ohne Freigabe** pro Datei (Name, Quelle, Größe, Lizenz). Keine Destillation aus
   Claude/Anthropic-Ausgaben. Kein unüberwachtes Selbstmodifizieren von Binaries/Sicherheitsregeln.

## 3. Blocker in Prioritätsreihenfolge

### P0 — llama.cpp-Pin (Security, blockiert stabiles Tag)

- **Problem:** [CVE-2026-133710 / GHSA-92hv-w2fh-9w89](https://github.com/advisories/GHSA-92hv-w2fh-9w89), high,
  Integer-Overflow im `hrm_text`-Loader. Betroffen `b11003` bis vor `b12556`. `docs/test-evidence/final-v110/w2-release/
  osv-gate.json` listet es als ungelöst; der Pin `d3c3e242c16b8cb…` ist älter.
- **Fix (eigene Kompatibilitäts-Änderung, AGENTS.md §7.2):** llama.cpp auf einen Commit ≥ `b12556` aktualisieren,
  Submodule-Pin + `external/dependency-lock.json` + `THIRD_PARTY_NOTICES.md` aktualisieren, frisch konfigurieren,
  CPU+Vulkan-Build, volles CTest mit echten Modellen, B0/B1 gegen die alte Baseline vergleichen. Danach OSV-Gate erneut
  laufen lassen und das `osv-allowlist.json` entsprechend bereinigen. **Kein Pin-Bump ohne Build/Tests.**
- **Recherche 2026-11-29 (nur lesend, kein Pin-Bump):** GitHub-API `GET /repos/ggml-org/llama.cpp/commits/b12556`
  liefert den Fix-Commit `50518b64c6f2` (`model : hrm : do not compute slot count as uint32_t (#32601)`,
  2026-11-19). Der aktuelle Pin `d3c3e242c16b…` liegt davor; die Advisory API bestätigt `high` für `b11003` vor
  `b12556`. Ein Bump wurde **nicht** vorgenommen: er verlangt eine eigene Kompatibilitätsänderung mit Windows-,
  Vulkan- und Realmodell-Verifikation, die in diesem Container nicht möglich ist. Die model-free Linux-Baseline für
  einen späteren Vergleich steht in `docs/test-evidence/local-linux-rc2/` (998/998 CTest).
- **Akzeptanz:** OSV-Gate 0 ungelöste High/Critical-Findings; CTest grün; Evidence unter `final-v110/security-pin/`.
- **Alternative:** explizite Owner-Entscheidung zum Waiver — dann im Release-Notes als bewusst akzeptiertes Risiko
  dokumentieren, nie stillschweigend.

### P1 — Owner-gated Schritte (blockieren Veröffentlichung, nicht Code)

Draft-Release veröffentlichen, Code-Signing, PyPI-Upload, Clean-Machine-VM, Vercel-Deploy, Self-hosted-Runner-Freigabe,
physischer USB-Abzug. Alle bleiben `BLOCKED`/`NOT RUN`, bis der Owner sie freigibt. `docs/pypi-publishing.md` und
`docs/release-notes-1.1.0-rc.2.md` enthalten die genauen Schritte.

### P2 — rc.2-Binaries und finales Gate

1. Frische statische CPU- und Vulkan-Builds aus dem finalen Baum (`windows-msvc-release-static[_vulkan]`),
   `--version` muss `1.1.0-rc.2` ausgeben.
2. Volles CTest CPU + Vulkan mit `HCS_TEST_*`, seriell, Lock, freier RAM vorher. Erwartete Größenordnung aus der
   Wave-2-Linie: CPU 1093, Vulkan 1135 Tests. Kein Test darf gelöscht oder abgeschaltet werden.
3. Format (clang-format 19.1.5), `static-analysis.ps1 -Scope src -FailOnFindings`, `web/npm test` (46/46),
   `tools/check_links.py`, `scripts/check-version.ps1 -Tag v1.1.0-rc.2`.
4. Paket neu bauen: `scripts/release-local.ps1`, `SHA256SUMS.txt`, SBOM, `twine check`, Wheel-Smoke,
   `restricted-env-check.ps1`. Danach Tag `v1.1.0-rc.2` und neuen Draft vorbereiten (nur mit Owner-Freigabe).
5. `STATUS.md`, `CHANGELOG.md`, README, Support-Matrix und Release-Notes mit den gemessenen Werten aktualisieren.

### P3 — Inhaltliche Lücken (nach grünem rc.2-Gate)

| Thema | Stand | Nächster Schritt |
|---|---|---|
| HCSUDA-Kernel | 0/79 Promotions, alle OFF; 3. `tune`-Lauf hatte Device-Lost | Sauberen 3×-Repeat nach Reboot/Treiber-Reset; nur bei ≥1.05x gegen upstream GGML Vulkan und 3 identischen Läufen promovieren |
| Model Vault Stage B | Engines lesen Dateien selbst; Prefetch nur opt-in | Nur mit Modell > RAM und kontrolliertem Page-Cache messen; sonst BLOCKED lassen. Kein SSD-Staging |
| Merge zweier float-Modelle | nur Self-Merge und quantisierte Paare (BLOCKED) | Same-Architektur-Float-Paar mit Freigabe besorgen, Mergebtes Modell real laden und generieren |
| Echtes Training / `prime-agent` / WebGPU | Pipeline und Policy vorhanden, nichts echt gelaufen | Freigegebene Daten/Modelle/Credentials; Eval vor/nach; kein Qualitätsclaim ohne Held-out-Eval |
| MCP Streamable HTTP | nicht implementiert (bewusst) | Nur mit vollem 2026-07-28-Vertrag: POST-only, `MCP-Protocol-Version`/`Mcp-Method`/`Mcp-Name`, `Origin`-Validierung 403, kein GET-Stream, keine Sessions, SSE pro Request. Sonst Planned lassen |
| Hardware-Gate | nie gelaufen | Self-hosted Runner mit Radeon 680M freigaben; dort echte Vulkan-/HDD-Tests, nicht auf GitHub-hosted |
| Soak/Fuzz | volles Profil 13/13, aber kein langer ASan-Lauf, kein echter USB-Abzug | Langanlauf und echte Fault-Injection nur auf Owner-Maschine; Simulate bleibt Simulation |

## 4. Standardkommandos

```powershell
# Windows (MSVC Developer PowerShell)
. D:\HCSInfer\scripts\env-d-e.ps1
cmake --preset windows-msvc-release-static
cmake --build --preset windows-msvc-release-static --parallel 4
ctest --preset windows-msvc-release-static --output-on-failure
cmake --preset windows-msvc-release-static-vulkan
cmake --build --preset windows-msvc-release-static-vulkan --parallel 4
ctest --preset windows-msvc-release-static-vulkan --output-on-failure
.\scripts\format.ps1
.\scripts\static-analysis.ps1 -Scope src -FailOnFindings
.\scripts\check-version.ps1 -Tag v1.1.0-rc.2
```

```bash
# POSIX (nur CPU; Vulkan auf Linux ist experimentell)
cmake --preset linux-gcc-release && cmake --build --preset linux-gcc-release --parallel 4
cd web && npm test
python tools/check_links.py
```

## 5. Evidenzpflicht pro Welle

`docs/test-evidence/<welle>/` mit `commands.txt` (exakte Kommandos + CWD), `environment.json` (Compiler, CMake,
Generator, Treiber, Modell-Hashes), `ctest-*.txt` (unbearbeitete Logs), `format.txt`, `clang-tidy.txt`, `package.txt`,
`SUMMARY.md`. `STATUS.md` wird **in derselben Änderung** aktualisiert; README nur bei sichtbarer Verhaltensänderung.
Logs vor dem Commit auf Secrets, Prompts, Bilder mit Personen und lokale Pfade prüfen.

## 6. Fallen

- Nicht `git clean -xfd`, `git reset --hard`, `git checkout -- .` oder Force-Push. Alte Worktrees nicht löschen.
- Nicht „1.1.0 stable" sagen, solange P0 offen ist — `v1.1.0` ist `BLOCKED`, nicht `PASS`.
- Grüne gehostete CI beweist **keine** Vulkan- oder Realmodell-Korrektheit; diese Belege kommen von manuellen Läufen
  auf der 680M und sind an bestimmte Commits gebunden.
- CPU- und Vulkan-Läufe nicht miteinander mischen; Cold und Warm nicht vergleichen; N=1 ist nicht „durchschnittlich".
- Ein `--backend vulkan`-Fehler ist ein echter Fehler, kein stiller CPU-Fallback.
- Der Versionsbumper `scripts/bump-version.ps1` aktualisiert keine Prosa; README/SECURITY/install nach dem Bump
  manuell gegenlesen (in S6 erledigt).

## 7. Abschlussbericht (AGENTS.md §23)

```text
HCSInfer engineering report
- Current phase:
- Commit:
- Build status:
- Tests: PASS / FAIL / BLOCKED / NOT RUN
- Real Radeon 680M test: PASS / FAIL / BLOCKED / NOT RUN
- Real text / VLM / diffusion model: PASS / FAIL / BLOCKED / NOT RUN
- API/MCP: PASS / FAIL / BLOCKED / NOT RUN
- Storage/HDD: PASS / FAIL / BLOCKED / NOT RUN
- Security/licence: PASS / FAIL / BLOCKED / NOT RUN
- Performance evidence:
- Known limitations:
- Remaining blockers:
- Exact next action:
```
