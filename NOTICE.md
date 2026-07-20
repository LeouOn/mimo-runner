# NOTICE

This project contains setup scripts for running Xiaomi's MiMo-V2.5 (311B MoE)
via the [peng-mimo engine](https://github.com/FiveTechSoft/peng-mimo), a
community fork of the [colibrì disk-streaming engine](https://github.com/JustVugg/colibri).

## Upstream projects — all credit to the original authors

### peng-mimo engine (the actual inference engine)

- **Source**: https://github.com/FiveTechSoft/peng-mimo
- **Author**: FiveTechSoft
- **License**: Apache 2.0
- **Branch referenced by this setup**: `peng`
- **What it does**: adapts colibrì's expert-streaming technique to Xiaomi's
  MiMo-V2.5 architecture (`mimo_v2`). Single-file C engine (`c/mimo.c`),
  zero runtime dependencies, AVX2 int4/int8 kernels.

### colibrì engine (peng-mimo's upstream)

- **Source**: https://github.com/JustVugg/colibri
- **Author**: JustVugg (Vincenzo)
- **License**: Apache 2.0
- **What it does**: the original pure-C MoE inference engine that streams
  routed experts from NVMe into RAM. peng-mimo is a community port of this
  approach to MiMo-V2.5; colibrì itself targets GLM-5.2.

### MiMo-V2.5 model

- **Source**: https://huggingface.co/XiaomiMiMo/MiMo-V2.5
- **Author**: Xiaomi
- **License**: per Xiaomi's terms (see upstream repo)
- **Specs**: 311B total / 15B active MoE, hybrid attention (9 full + 39
  sliding-window-128 layers), 256 experts per MoE layer, top-8 routing.

### Pre-converted colibrì int4 container

- **Source**: https://huggingface.co/fivetech/MiMo-V2.5-colibri-peng-int4
- **Author**: fivetech (FiveTechSoft, same as the engine)
- **License**: Apache 2.0
- **Size**: ~152 GB (or 109 GB zstd-compressed variant)
- **What it is**: MiMo-V2.5 weights converted from FP8 to the colibrì/peng
  int4 container format, ready to stream. Converted using the official
  `tools/convert_fp8_to_int4.py --arch mimo` from the peng-mimo repo.

## What's ours vs upstream

| Path | Origin |
|---|---|
| `setup.ps1` | this project (Windows setup orchestrator) |
| `wsl/setup-peng.sh` | this project (Linux-side installer) |
| `wsl/run-mimo.sh` | this project (daily launcher) |
| `README.md`, `LICENSE`, `NOTICE.md`, `.gitignore` | this project |
| peng-mimo engine source code | FiveTechSoft upstream — not included (cloned by `setup.ps1`) |
| colibrì engine source code | JustVugg upstream — referenced via peng-mimo |
| MiMo-V2.5 model weights | Xiaomi upstream — not included (downloaded by `setup.ps1`) |
| Pre-converted int4 container | fivetech upstream — not included (downloaded by `setup.ps1`) |

**This project does not modify, fork, or repackage any of the upstream work.**
It is purely a setup wrapper: a few hundred lines of PowerShell and bash
that automate what the upstream READMEs describe manually.

## AI assistance disclosure

Some files in this repo were authored with AI assistance
(Sisyphus / GLM 5.2 via OhMyOpenCode). AI-assisted commits are tagged with
`Assisted-by:` in the commit message, following the convention in the
llama.cpp `AGENTS.md`. The human contributor has reviewed and understands
all changes.
