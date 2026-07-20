# mimo-runner

> **Thin setup wrapper around [Xiaomi's MiMo-V2.5](https://huggingface.co/XiaomiMiMo/MiMo-V2.5), the [peng-mimo engine](https://github.com/FiveTechSoft/peng-mimo) by FiveTechSoft, and [JustVugg's colibrì](https://github.com/JustVugg/colibri). All credit for the model, the engine, and the disk-streaming technique belongs to Xiaomi, FiveTechSoft, and JustVugg respectively. This repo contains only setup scripts.**

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Powered by colibrì](https://img.shields.io/badge/Powered%20by-colibrì-9cf)](https://github.com/JustVugg/colibri)
[![Engine: peng-mimo](https://img.shields.io/badge/Engine-peng--mimo-orange)](https://github.com/FiveTechSoft/peng-mimo)

## What this is

A small collection of PowerShell + bash scripts that automate the setup workflow for running Xiaomi's MiMo-V2.5 (311B MoE, 15B active) locally on Windows 11 via WSL2, using the peng-mimo disk-streaming engine. The scripts:

1. Verify WSL2 + Ubuntu are installed (install Ubuntu if missing)
2. Check disk space (need ~170 GB free)
3. Clone and build the peng-mimo engine inside WSL2
4. Optionally download the MiMo-V2.5 colibrì int4 model container (~152 GB)
5. Test that the model loads and generates
6. Install a daily launcher

## What this is NOT

**This project does not write, modify, or repackage the following:**

| Component | Author | Where to find it |
|---|---|---|
| **The peng-mimo engine** (C source that streams MiMo experts from disk) | [FiveTechSoft](https://github.com/FiveTechSoft) | [GitHub: FiveTechSoft/peng-mimo](https://github.com/FiveTechSoft/peng-mimo) |
| **The colibrì engine** (peng-mimo's upstream, by Vincenzo / JustVugg) | [JustVugg](https://github.com/JustVugg) | [GitHub: JustVugg/colibri](https://github.com/JustVugg/colibri) |
| **The MiMo-V2.5 model** (311B MoE weights, trained by Xiaomi) | [Xiaomi](https://huggingface.co/XiaomiMiMo) | [HF: XiaomiMiMo/MiMo-V2.5](https://huggingface.co/XiaomiMiMo/MiMo-V2.5) |
| **The pre-converted colibrì int4 container** | [fivetech](https://huggingface.co/fivetech) | [HF: fivetech/MiMo-V2.5-colibri-peng-int4](https://huggingface.co/fivetech/MiMo-V2.5-colibri-peng-int4) |

**This project DOES NOT include:**
- The peng-mimo engine source (cloned from FiveTechSoft during setup)
- The colibrì engine source (referenced via peng-mimo)
- Model files / weights (downloaded on demand from Hugging Face)
- Any modifications to upstream code

**What we did write:**
- `setup.ps1` — Windows orchestrator that calls into WSL2
- `wsl/setup-peng.sh` — Linux-side installer (clones peng-mimo, builds engine)
- `wsl/run-mimo.sh` — daily launcher for interactive chat
- `README.md`, `LICENSE`, `NOTICE.md`, `.gitignore`

## Requirements

- Windows 11 with WSL2 enabled (`wsl --install`)
- ~170 GB free disk on a fast NVMe (Gen4 preferred; USB4 NVMe enclosure works)
- 32+ GB RAM (60+ GB recommended for warmer expert cache)
- AMD CPU with AVX2 or AVX-512 (Intel works too)
- **No GPU required** — peng-mimo runs on pure CPU + disk streaming

## Quick start

```powershell
git clone https://github.com/<your-handle>/mimo-runner.git
cd mimo-runner
powershell -ExecutionPolicy Bypass -File setup.ps1
# ... answer the prompts (model download is optional during setup) ...
# ... once the model is downloaded, run daily with:
wsl -d Ubuntu-24.04 -- bash ~/run-mimo.sh
```

## What to expect

On a Ryzen 7 PRO 7840U (60 GB RAM, Gen4 NVMe):

| Phase | Throughput | Notes |
|---|---|---|
| **Cold start** | ~0.3 tok/s | disk-bound, every token reads ~4.7 GB of experts |
| **Warm cache** | 0.5-1.0 tok/s | LRU + learning cache pin hot experts in RAM |
| **First model load** | ~20 seconds | dense resident portion (~9 GB) reads into RAM |
| **Full download** | depends on connection | at 0.3 MB/s = 6 days; at 10 MB/s = 4 hours |

For repetitive content (code, formulaic text, structured documents), the expert cache warms quickly because the same vocabulary hits the same experts. After ~500 tokens of warmup, throughput typically stabilizes 2x above cold start.

## When NOT to use this

- **You need >5 tok/s for snappy interaction** — use a smaller dense model (Gemma 4-31B at Q4_K_M gets 1.44 tok/s with much higher availability; see our [bonsai-runner](https://github.com/LeouOn/bonsai-runner) project)
- **Your only disk is a spinning HDD** — random reads at 1 MB/s make this unusable (~0.05 tok/s)
- **You don't want to use WSL2** — the peng-mimo engine requires Linux (or native Linux, no Windows-NTFS path)
- **You want DeepSeek V4 Flash instead** — use [antirez/ds4](https://github.com/antirez/ds4) directly if you have Apple Silicon or CUDA

## Acknowledgments — the people who did the actual work

- **[FiveTechSoft](https://github.com/FiveTechSoft)** — wrote the peng-mimo engine, the MiMo architecture port, the FP8→int4 converter for MiMo, and the pre-converted container. The actual engine code (`c/mimo.c`, ~27K lines) is entirely their work.
- **[Vincenzo / JustVugg](https://github.com/JustVugg)** — wrote colibrì, the original pure-C MoE streaming engine that peng-mimo is forked from. The expert-streaming technique, the LRU cache, the learning cache, and the int4/int8 kernels all originated in colibrì.
- **[Xiaomi MiMo team](https://huggingface.co/XiaomiMiMo)** — trained and released MiMo-V2.5, the 311B MoE model with hybrid attention (full + sliding-window) that this project targets.
- **[fivetech](https://huggingface.co/fivetech)** — same as FiveTechSoft; published the pre-converted int4 container so the community doesn't each have to download 316 GB of FP8 and convert locally.

If peng-mimo works well for you, [star FiveTechSoft's repo](https://github.com/FiveTechSoft/peng-mimo) and [the colibrì upstream](https://github.com/JustVugg/colibri). That's where the real engineering happened.

## License

MIT for our setup scripts. See [NOTICE.md](NOTICE.md) for full upstream attribution. The peng-mimo engine is Apache 2.0 (FiveTechSoft), colibrì is Apache 2.0 (JustVugg), MiMo-V2.5 weights follow Xiaomi's license.

## AI assistance disclosure

Authored with AI assistance (Sisyphus / GLM 5.2 via OhMyOpenCode). The human contributor reviewed and understands every change. AI-assisted commits are tagged with `Assisted-by:` per llama.cpp's AGENTS.md convention.
