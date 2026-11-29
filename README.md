<div align="center">

# HCSInfer

**One local app for chat, image understanding and image generation. No cloud account, no hosted inference, no content telemetry.**

[![CI: hosted gate green on 344123c](https://img.shields.io/badge/CI-hosted%20green%20(344123c)-brightgreen)](https://github.com/timfromhcs/HCSInfer/actions/workflows/pr.yml)
![Source version](https://img.shields.io/badge/version-1.1.0--rc.2-orange)
![Published binaries](https://img.shields.io/badge/binaries-1.1.0--rc.1-orange)
![License](https://img.shields.io/badge/license-MIT-green)

![HCS Studio, chat tab](docs/screenshots/studio-chat-light.png)

</div>

HCSInfer puts [llama.cpp](https://github.com/ggml-org/llama.cpp) (text, vision) and
[stable-diffusion.cpp](https://github.com/leejet/stable-diffusion.cpp) (image generation) behind one control plane: a
model registry, a job queue with cancellation, a memory budget, an OpenAI-style HTTP API, an MCP stdio server, a CLI and
an embedded local web UI (HCS Studio). It runs on the CPU or through Vulkan on a supported iGPU. The Windows build ships
as two static EXEs (CPU-only, plus a Vulkan build that loads the system `vulkan-1.dll`), a Python wheel and a portable
ZIP; Linux/macOS CPU builds and wheels are produced by the release pipeline.

> **Status: 1.1.0-rc.2 source, release candidate — not a stable release.** The source tree has been bumped to rc.2 after
> integrating the CI/platform wave; **no rc.2 release binaries have been produced**. A native Linux CPU rc.2 binary was
> built from this source in a Debian container for model-free verification only — it is not a release asset. All Windows,
> Vulkan and real-model PASS results quoted below were measured
> on **1.1.0-rc.1** binaries or earlier commits of the verified line, on one machine (Ryzen 7 7735HS, Radeon 680M,
> Windows 11). A stable `v1.1.0` tag is blocked by a high-severity vulnerability in the pinned llama.cpp revision
> ([CVE-2026-133710](https://github.com/advisories/GHSA-92hv-w2fh-9w89)) and by the owner-gated items in
> [Limitations and blockers](#limitations-and-blockers). Every claim is backed by a file under [`docs/test-evidence/`](docs/test-evidence/README.md);
> gates without evidence are `NOT RUN` or `BLOCKED`, never PASS.

**Contents:** [Install](#install) · [Quick start](#quick-start) · [Feature matrix](#feature-matrix) ·
[Requirements and support](#requirements-and-support) · [Models and licences](#models-and-licences) ·
[CLI, API and MCP](#cli-api-and-mcp) · [Benchmarks](#benchmarks) · [Architecture](#architecture) ·
[Troubleshooting](#troubleshooting) · [Security and privacy](#security-and-privacy) ·
[Limitations and blockers](#limitations-and-blockers) · [Build from source](#build-from-source) ·
[Roadmap and handoff](#roadmap-and-handoff) · [Contributing](#contributing) · [Licence](#licence)

## Install

The earlier `v1.0.0-rc.1` tag remains in Git history; the current published tag is `v1.1.0-rc.1`.
The tag `v1.1.0-rc.1` is pushed and its hosted `release` workflow produced a **draft** pre-release (not public, no PyPI
upload), with 8 verified assets. The files below are the **rc.1** artifacts; their SHA-256 hashes are in
`SHA256SUMS.txt` in the draft. The rc.2 source needs a fresh Windows build before new assets can exist — see
[`docs/release-notes-1.1.0-rc.2.md`](docs/release-notes-1.1.0-rc.2.md).

| You want | File | How |
|---|---|---|
| CPU program, one static EXE | `HCSInfer.exe` | run it; imports Windows system DLLs only (clean-machine run still NOT RUN) |
| Same with GPU support | `HCSInfer-vulkan.exe` | run it; needs the `vulkan-1.dll` installed by your AMD/OEM graphics driver |
| Everything with licences, SBOM, checksums | `HCSInfer-1.1.0-rc.1-windows-msvc-release-static-portable.zip` | unzip, then `HCSInfer.exe doctor` |
| Use it from Python | `hcsinfer-1.1.0rc1-py3-none-<platform>.whl` | `pip install <wheel>` (bundles the EXE where available) |
| Browser demo | `hcs-studio-web-dist.zip` | static files, see [`web/README.md`](web/README.md) |
| Linux x86_64 / aarch64, macOS arm64 | `HCSInfer-<version>-<os>-<arch>.tar.gz` | CI-built; Linux CPU is portably tested, Linux Vulkan and macOS are **experimental** — see [`docs/support-matrix.md`](docs/support-matrix.md) |

Models are **never** included. See [Models and licences](#models-and-licences). Details:
[`docs/install.md`](docs/install.md), [`docs/packaging.md`](docs/packaging.md).

## Quick start

```powershell
.\HCSInfer.exe doctor                                              # CPU, RAM, GPU, Vulkan, drives; unknown = "unknown"
.\HCSInfer.exe chat --model E:\models\model.gguf --prompt "Hello" --backend cpu
.\HCSInfer.exe serve --model-root E:\models                        # http://127.0.0.1:8765; token printed on stderr
```

On a Linux x86_64 CPU build: `./HCSInfer doctor --json` and `./HCSInfer serve --model-root /path/to/models`.

Open the URL printed by `serve` to use **HCS Studio** (chat, vision, image studio, models, performance, settings). On the
GPU build use `--backend vulkan`; an explicit Vulkan request fails loudly rather than silently falling back to CPU.

| Chat with safe Markdown | Performance (dark) |
|---|---|
| ![Chat](docs/screenshots/studio-chat-light.png) | ![Performance](docs/screenshots/studio-performance-dark.png) |

| Models and memory split | Image Studio (4-step smoke render, not a quality example) |
|---|---|
| ![Models](docs/screenshots/studio-models-light.png) | ![Image Studio](docs/screenshots/studio-image-light.png) |

Real 512px image examples, with prompt, seed, model hash, time and an honest quality note, are in
[`docs/gallery/`](docs/gallery/README.md). The screenshots are real captures of `HCSInfer serve` with the real
LFM3-Omni-2B Q8_0 and SD 1.5 Q8_0 models ([`docs/gui.md`](docs/gui.md)).

## Feature matrix

**Implemented** = works with evidence · **Experimental** = works in the tested cases, API/behaviour may change ·
**Planned** = not built (stub reports `Unsupported`, exit 10 / HTTP 501) · **Unsupported** = deliberately rejected.

| Area | State | Notes |
|---|---|---|
| `doctor [--json]` hardware report | Implemented | CPU features, RAM, OS, GPU adapters, Vulkan devices/heaps, drives; unknown values print `unknown` |
| Text chat on CPU / Vulkan | Implemented | llama.cpp; qwen3-0.6b Q4_K_M and LFM3-Omni-2B Q8_0 tested on one 680M |
| OpenAI-style tool calls | Experimental | one call per turn; `tool_choice: required`/named function answers 501 |
| Vision (image in, text out) | Experimental | one image per single-turn request; SmolVLM2-500M and LFM3-Omni-2B; no video/audio |
| Image generation and image-to-image | Experimental | SD 1.5 Q8_0 (CPU/Vulkan) and FLUX.3 Klein (Vulkan; minutes per image, substitute encoder/VAE); `url`, `mask`, `multipart` rejected |
| Model registry, lifecycle, job queue, cancellation, memory budget, approved-root guard | Implemented | one resident model, one active job |
| Image LoRA library | Experimental | real LCM-LoRA SD1.5 render measured; family mismatch is a structured error; [`docs/lora.md`](docs/lora.md) |
| 4K upscale (`upscale: "4k"`, `--upscale 4k`) | Experimental, OFF | optional user-supplied ONNX Runtime + Real-ESRGAN; real 512→3840 run measured; [`docs/upscale.md`](docs/upscale.md) |
| `HCSInfer merge` (linear, SLERP, TIES, DARE, LoRA-into-base) | Experimental | CLI only, float safetensors/GGUF, streaming; no HTTP/MCP route; [`docs/merge.md`](docs/merge.md) |
| HTTP API (`/v1/*`, `/hcs/v1/*`) and MCP stdio | Experimental | loopback + bearer token; MCP exercised by a scripted client, not a third-party client; [`docs/api.md`](docs/api.md), [`docs/mcp.md`](docs/mcp.md) |
| MCP Streamable HTTP | Planned | out of scope; the 2026-07-28 transport requires POST-only metadata headers, `Origin` validation and no GET stream/session — none implemented |
| HCS Studio (embedded UI) | Experimental | Chat, Vision, Image Studio, Models, Performance, Settings; Agent and Train tabs labelled Planned |
| `benchmark --suite quick\|full`, `cache stats\|clear` | Implemented | machine-readable JSON with provenance |
| `models load\|unload\|status`, `tune` | Implemented (build-gated) | HTTP clients of a running `serve`; `tune` needs `HCS_ENABLE_VULKAN_KERNELS=ON` |
| Overload protection (`/hcs/v1/shed`, admission control, watchdog) | Experimental | 429/503 + `Retry-After`, kill switch tested with injected pressure; [`docs/overload-protection.md`](docs/overload-protection.md) |
| Model Vault prefetch and HCSMODEL container | Experimental | opt-in `serve --vault-prefetch`; engines open model files themselves; HCSMODEL not in the engine path |
| HCSUDA Vulkan kernels and `tune` (8 kernels) | Experimental, all OFF | correct on the 680M but **0 promoted** against upstream GGML Vulkan; not in the engines; [`docs/vulkan-kernels.md`](docs/vulkan-kernels.md) |
| HCS Train / HCS Agent (logic, policy, process supervisor) | Implemented (logic) | no real trainer run and no real `prime-agent` session yet |
| HCS Studio Web (`web/`, WebGPU/WASM, no server) | Experimental | shell/browser boot proven; real WebGPU inference NOT RUN; Vercel deploy owner-gated |
| Windows CPU / Vulkan builds | Supported on one machine | static CPU EXE imports system DLLs only; Vulkan EXE adds `vulkan-1.dll`; unsigned, clean-machine NOT RUN |
| Linux x86_64 CPU build | Experimental / CI-built | gcc 15 + clang 21 `-Werror`; portable ctest 962/963 in WSL2; one real CPU generation; no Linux GPU run |
| Linux Vulkan, Linux aarch64, macOS arm64 | Experimental | built or preset-only; no real-hardware run; no Metal |
| Other GPUs, ROCm, further custom kernels | Unsupported | not built or tested |

## Requirements and support

- **Run:** Windows 11 x64. GPU acceleration needs a driver providing Vulkan (verified: AMD 32.0.21043.12001, Vulkan
  1.4.315). HCSInfer never bundles or replaces the graphics driver. Linux x86_64 CPU builds are experimental.
- **Memory:** the Radeon 680M shares system RAM; the Vulkan heap is not extra memory. Verified with ~21 GB RAM; a 4B
  FLUX.3 render used nearly all of it.
- **Build:** Visual Studio 2022 (C++ workload), CMake ≥ 3.25, Ninja, Git; Vulkan SDK for the Vulkan build (build time
  only). See [`docs/build.md`](docs/build.md).
- This is a **tested configuration list, not a compatibility promise**. Exact hardware, driver and model hashes:
  [`docs/support-matrix.md`](docs/support-matrix.md), [`docs/hardware-support.md`](docs/hardware-support.md).

## Models and licences

Weights are never part of this repository or the executables; you are responsible for each model's licence. Two licences
in the tested set are restrictive: LFM3-Omni (LFM Open License v1.0, revenue threshold) and FLUX.3 Klein (FLUX Kommunity,
non-commercial unless qualifying). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md),
[`docs/licence-audit.md`](docs/licence-audit.md) and [`docs/supported-models.md`](docs/supported-models.md).

1. Put the files in a folder you control (an external drive is fine). A vision model needs `mmproj*.gguf` in the **same**
   folder; FLUX.3 Klein needs its text encoder and VAE (`--llm`, `--vae` or `<model>.components.json`).
2. `HCSInfer models scan E:\models` validates headers read-only; `HCSInfer models list` shows what was found.
3. API, MCP and GUI load only files inside an approved root (`--model-root` or `model_roots` in `settings.json`).

## CLI, API and MCP

```powershell
$exe = '.\HCSInfer.exe'
& $exe --help
& $exe doctor --json
& $exe chat --model E:\models\model.gguf --prompt "Hello" --backend cpu
& $exe vision --model E:\models\vlm.gguf --image .\photo.png --prompt "Describe this image"
& $exe image generate --model E:\models\sd15-q8_0.gguf --prompt "a red apple on a plain table" `
   --width 512 --height 512 --steps 20 --backend cpu --json
& $exe benchmark --suite quick --model E:\models\model.gguf --backend cpu --export bench.json
& $exe cache stats --json
```

**HTTP API:** loopback only, random bearer token printed on stderr (or `--token` / `HCS_API_TOKEN`).

```powershell
& $exe serve --model-root E:\models
curl.exe http://127.0.0.1:8765/hcs/v1/health                       # no auth
curl.exe -H "Authorization: Bearer <token>" -H "Content-Type: application/json" `
  -d '{"model":"<id>","messages":[{"role":"user","content":"Hello"}],"max_tokens":32}' `
  http://127.0.0.1:8765/v1/chat/completions
```

**MCP (stdio):** `{ "command": "C:\\path\\to\\HCSInfer.exe", "args": ["mcp", "stdio", "--model-root", "E:\\models"] }`.
Only a scripted stdio client has been run against it. Routes, options and exit codes: [`docs/api.md`](docs/api.md);
tools and protocol versions: [`docs/mcp.md`](docs/mcp.md). Python: `from hcsinfer import Client, Server`
([`python/README.md`](python/README.md)).

## Benchmarks

Medians of repeated iterations measured with earlier static EXEs (embedded commit `cca2c68+dirty`, not byte-identical to
the shipped rc.1 binaries, which were rebuilt afterwards). Machine: Windows 11, Ryzen 7 7735HS, Radeon 680M, ~21 GB RAM,
models on a USB drive. Same model/quantisation per row; thermals were not measured; FLUX.3 is a single provisional sample.

| Workload | CPU | Vulkan |
|---|---|---|
| qwen3-0.6b Q4_K_M, decode tokens/s | 60.7 | 119.4 |
| qwen3-0.6b Q4_K_M, warm TTFT ms (~200-token prompt) | 444 | 156 |
| LFM3-Omni-2B Q8_0, decode tokens/s | 18.1 | 34.5 |
| LFM3-Omni-2B Q8_0, warm TTFT ms (~220-token prompt) | 3,070 | 393 |
| SD 1.5 Q8_0 512x512, 20 steps, wall seconds | 249 (n=2) | 48 (n=5) |
| FLUX.3 Klein 512x512, `fast` preset (6 steps), wall seconds | 508 (n=1) | 566 (n=1) |
| Vision, LFM3-Omni + mmproj, 512x512 image, TTFT ms | 5,898 | 810 |

A later controlled B0/B1 run with the same LFM3 hash measured Vulkan at **1.90x decode / 8.27x TTFT** versus CPU
(S2 evidence). Cold reads from the model drive ran at 38–63 MiB/s. Cold and warm are never compared. Methodology, all
tables, charts and NOT RUN items: [`docs/benchmarks.md`](docs/benchmarks.md); raw JSON in
`docs/test-evidence/benchmarks/`.

## Architecture

```mermaid
flowchart TB
    subgraph Front["Front ends (never call llama_* / sd_* directly)"]
        CLI["CLI"]
        GUI["HCS Studio (embedded web UI)"]
        API["HTTP API (loopback, bearer token)"]
        MCP["MCP stdio"]
    end
    subgraph CP["Control plane"]
        REG["Model registry + lifecycle"]
        JOBS["Job queue + cancellation"]
        MEM["Memory budget + admission control"]
        GUARD["Approved-root path guard"]
    end
    subgraph ENG["Engine adapters"]
        TXT["Text + vision adapter"]
        IMG["Diffusion adapter"]
    end
    subgraph UP["Pinned upstream"]
        LL["llama.cpp + libmtmd"]
        SD["stable-diffusion.cpp"]
        GG["GGML (one shared copy)"]
    end
    BK["CPU / Vulkan backends"]
    Front --> CP --> ENG
    TXT --> LL --> GG
    IMG --> SD --> GG
    GG --> BK
    VAULT["Model Vault (opt-in prefetch) + HCSMODEL (experimental)"] -.-> CP
```

[`docs/architecture.md`](docs/architecture.md) and the [ADRs](docs/decisions/README.md) explain each choice (one shared
GGML, loopback-only API, static CRT, GUI toolkit, benchmark methodology).

## Troubleshooting

| Symptom | What to do |
|---|---|
| `--backend vulkan` fails | run `HCSInfer doctor`; install/repair the AMD/OEM driver; use `HCSInfer-vulkan.exe` or `--backend cpu` |
| Out of memory on load | unload the previous model, use a smaller quantisation, lower context or resolution |
| "model unsupported" (exit 10) | deliberate `Unsupported` error, not a crash; [`docs/supported-models.md`](docs/supported-models.md) |
| `401` / `403` from the API | send the token printed by `serve` as `Authorization: Bearer ...`; `Host` must be loopback |
| `501` for a vision request | the model has no `mmproj*.gguf` in its folder |
| FLUX.3 asks for `--llm` / `--vae` | multi-file model, see [`docs/supported-models.md`](docs/supported-models.md) |
| Slow first load from USB | the tested drive reads ~40–65 MiB/s; a second run is warm; never compare cold with warm |
| SmartScreen warns about the EXE | binaries are unsigned (no certificate); verify `SHA256SUMS.txt` |
| `tune` says "not available in this build" | needs `-DHCS_ENABLE_VULKAN_KERNELS=ON` |
| `models load` says no server (exit 8) | start `HCSInfer serve` first and pass `--port`/`--token` (or `HCS_API_TOKEN`) |

## Security and privacy

- The API binds to `127.0.0.1`, requires a bearer token, validates `Host` and `Origin`, and caps body size, JSON depth,
  image size and concurrency. LAN exposure is explicit opt-in (`--lan`) and still needs the token.
- Every file path goes through an approved-root guard (`..`, symlink/junction escape, reserved Windows device names).
  There is no shell or arbitrary-file tool in MCP or the API.
- No prompts, completions or images are logged; no content telemetry; no run-time network access except explicit model
  downloads. The browser demo contacts only `huggingface.co` and one pinned CDN script.
- Dependencies are pinned to exact commits; a CycloneDX SBOM and SHA-256 checksums are generated per package.
- **Known security blocker:** the pinned llama.cpp revision is affected by
  [CVE-2026-133710 / GHSA-92hv-w2fh-9w89](https://github.com/advisories/GHSA-92hv-w2fh-9w89) (high, integer overflow in
  the `hrm_text` loader). A separate, verified pin bump is required before a stable tag; waiving it needs an explicit
  owner decision. See [`docs/release-notes-1.1.0-rc.2.md`](docs/release-notes-1.1.0-rc.2.md).

Reporting and scope: [`SECURITY.md`](SECURITY.md). Audit notes: `docs/test-evidence/M10/security-audit.md`.

## Limitations and blockers

The authoritative, evidence-linked list is [`docs/roadmap/STATUS.md`](docs/roadmap/STATUS.md). The ones that matter:

- One machine, one OS and one GPU verified end to end. EXEs are unsigned and never ran on a clean Windows install.
  The self-hosted `hardware-nightly-release` workflow has never completed; real-GPU evidence comes from manual runs.
- One resident model, one active job; vision takes one image per turn; FLUX.3 uses a substitute text encoder/VAE and is
  slow; hot paths of the Model Vault are not in the engine load path.
- No HCS Vulkan kernel is default-enabled (all measured slower than upstream GGML Vulkan). No adaptive scheduler.
- MCP Streamable HTTP is not implemented; a real third-party MCP client was not used.
- **BLOCKED:** stable tag while CVE-2026-133710 is unresolved in the pinned llama.cpp; distinct-float-model merge pair;
  clean 3× `tune` repeat (a device-lost interrupted run 3); controlled storage-bound Model Vault Stage B comparison.
- **NOT RUN:** real WebGPU inference, real `prime-agent` session, real trainer run, physical USB unplug, signing, a clean
  Windows VM, Vercel deploy, long ASan fuzz campaign, thermal measurements.

## Build from source

```powershell
git clone --recurse-submodules https://github.com/timfromhcs/HCSInfer.git ; cd HCSInfer
.\scripts\build.ps1 -Preset windows-msvc-release -RunTests            # CPU build + tests
.\scripts\build.ps1 -Preset windows-msvc-release-vulkan               # Vulkan build (needs the Vulkan SDK)
.\scripts\build.ps1 -Preset windows-msvc-release-static               # static CPU EXE
.\scripts\release-local.ps1                                           # EXEs, ZIP, wheel, sdist, SBOM, checksums
python tools\check_links.py                                           # documentation link check
```

On Linux: `cmake --preset linux-gcc-release && cmake --build --preset linux-gcc-release`, or one reproducible loop with
`scripts/verify-posix.sh` (configure, build, portable CTest, web tests and, if Chromium is installed, the headless boot
check; see [`docs/build.md`](docs/build.md)). The rc.2 source was built this way on native Debian 13 with GCC 14.2.0:
`HCSInfer --version` prints `HCSInfer 1.1.0-rc.2` and `doctor --json` returns valid JSON
([`docs/test-evidence/local-linux-rc2/`](docs/test-evidence/local-linux-rc2/SUMMARY.md)). This proves the CPU source
build, not Windows, Vulkan, real-model inference or release packaging.
Tests needing real models skip (and report NOT RUN) unless `HCS_TEST_GGUF`, `HCS_TEST_VLM` + `HCS_TEST_MMPROJ` or
`HCS_TEST_DIFFUSION_MODEL` point at one. `HF_TOKEN` is only ever used as an environment variable name; it is never
logged or committed.

## Roadmap and handoff

- Current state and gate table: [`docs/roadmap/STATUS.md`](docs/roadmap/STATUS.md).
- Plans: [`docs/roadmap/IMPLEMENTATION_PLAN.md`](docs/roadmap/IMPLEMENTATION_PLAN.md),
  [`docs/roadmap/PLAN_FINAL_STABLE.md`](docs/roadmap/PLAN_FINAL_STABLE.md),
  [`docs/roadmap/PLAN_V1_STABLE_NEXT.md`](docs/roadmap/PLAN_V1_STABLE_NEXT.md).
- **Next agent: start at [`docs/roadmap/HANDOFF_NEXT_AGENT.md`](docs/roadmap/HANDOFF_NEXT_AGENT.md)** — exact branch
  policy, ordered blockers, commands and evidence paths.
- Salvaged/leftover worktree notes: [`docs/roadmap/SALVAGE.md`](docs/roadmap/SALVAGE.md).

## Contributing

Read [`CONTRIBUTING.md`](CONTRIBUTING.md) and [`AGENTS.md`](AGENTS.md) (the binding engineering specification). Small
changes with tests and evidence; never weaken a test to get green; no fake features; pinned dependencies. History:
[`CHANGELOG.md`](CHANGELOG.md); release notes: [`docs/release-notes-1.1.0-rc.2.md`](docs/release-notes-1.1.0-rc.2.md).

## Licence

MIT, see [`LICENSE`](LICENSE). Third-party components and their licences:
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
