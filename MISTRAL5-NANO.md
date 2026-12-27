# Mistral 5 Nano (NemoChonk 95B-A7B)

## Summary

**Status (2026-12-26): worth testing once the cards are up, after Qwen4. Nothing has been run here.** It was parked on
2026-12-22 because only a 2-bit quant fits in 2× 16 GB and experts in RAM were assumed too slow. Hybrid engines have
overturned the second part: a near-identical rig reports **~1,850 t/s prefill and ~91 t/s decode at native 4-bit**.

- **Engine:** Strata's native GGUF engine (`strata-nemochonk`). Stock llama.cpp is the fallback.
- **Quant:** native MXFP4 experts (UD-Q4_K_XL, 53.4 GB). Avoid 2-bit.
- **Against Qwen4:** probably slower on the same engine (~91 vs 117-123 t/s, [QWEN4.md](QWEN4.md)), so it is unlikely to
  meet the "uncensored and faster" bar. The case for it is quality: AA Intelligence Index 35.6 (max effort) vs 24.7.
- **Blockers:** RAM against the 40G cap, and young code.

All speeds and quality figures below are **other people's reports**, mostly single runs with different prompts. Don't
compare rows closely.

| | |
|---|---|
| Source | [mistralai/NemoChonk-Nano-95B-A7B-Preview](https://huggingface.co/mistralai/NemoChonk-Nano-95B-A7B-Preview), Mistral 5 Ecosystem licence |
| Type | MoE, 95.2B total, 6.7B active; 512 experts per MoE block, 10 used per token |
| Shape | 40 blocks (72 sublayers): 32 gated-recurrent, 8 sparse attention; 28 of the blocks are MoE. 1M context |
| Native format | MXFP4 experts, so a "Q4" build keeps the released expert weights |
| Context cost | Small: only 8 blocks have a KV cache |

## Will it fit?

| Build | 2× 16 GB VRAM | Host RAM |
|---|---|---|
| ≤ ~28 GB (IQ2_XXS) | Fits wholly, with context | ~2 GB (token embedding) |
| 31-41 GB (IQ2_XS to IQ3) | Tight, or some experts in RAM | Up to ~15 GB (estimate) |
| **53 GB (native MXFP4)** | About half the experts | ~24 GiB of experts (reported on 2× P100 16 GB), plus overhead |

RAM use depends on the engine: 24 GiB of experts in Scream-NC, 25-32 GB in total for Strata on 20 + 16 GB cards, but
~55 GB for the NInfer fork. **Measure it against the 40G cap on the first load.**

## Quants

| Build | GB | Quality evidence |
|---|---|---|
| **[unsloth](https://huggingface.co/unsloth/NemoChonk-Nano-95B-A7B-Preview-GGUF) UD-Q4_K_XL** | 53.4 | Top-1 98.3 %, KLD 0.0016. Used in the closest-rig report |
| unsloth Q3_K_XL / IQ3_XXS / Q2_K_XL / IQ2_XXS | 49.9 / 41.4 / 38.3 / 26.8 | Top-1 96.3 / 92.2 / 91.3 / 81.8 % |
| [ggml-org](https://huggingface.co/ggml-org/NemoChonk-Nano-95B-A7B-Preview-GGUF) MXFP4 | 53.4 | Native experts |
| **[ISTA GSQ-RCO](https://huggingface.co/ISTA-DASLab/NemoChonk-Nano-95B-A7B-Preview-GSQ-RCO-GGUF) IQ3_XXS** | 37.0 | 99.8 % of the base task average. Best small option |
| ISTA GSQ-RCO IQ2_S / IQ2_XS / IQ2_XXS | 34.1 / 31.1 / 28.1 | 98.7 / 95.0 / 95.8 %. The two smallest drop clearly on agentic tasks (DeepSWE 70.8 → 60.2 or lower) |
| [Strata packs](https://huggingface.co/strata-engine/NemoChonk-Nano-95B-A7B-Preview-Strata) Ultra / Compact | 50.7 / 38.2 | For Strata's pack engine only |

Extras: MTP head Q8 3.5 GB, vision projector 1.8-3.4 GB.

**2-bit warnings:** an independent test had an uncensored IQ2_XXS pass 2 of 4 tasks and loop, while MXFP4 passed 6 of 6.
[llama.cpp #35179](https://github.com/ggml-org/llama.cpp/issues/35179) (open) says IQ2/IQ3 quantizing can damage this model.

### Uncensored

| Build | GB | Notes |
|---|---|---|
| [AtomicChat](https://huggingface.co/AtomicChat/NemoChonk-Nano-95B-A7B-Uncensored-GGUF) MXFP4 / Q4_K_M / Q3_K_M | 53.4 / 59.1 / 47.6 | Same publisher as our Qwen4. Its card says its prompts don't establish that refusals drop |
| **[Heretic](https://huggingface.co/synthetic0x/NemoChonk-Nano-95B-A7B-Heretic-GGUF) MXFP4_MOE** (chosen, downloaded) | 55.2 | Original 4-bit experts untouched, MTP head built in. Author's tests: refusals 18/24 → 0/24, MMLU-Pro 168 unchanged |
| [Heretic](https://huggingface.co/synthetic0x/NemoChonk-Nano-95B-A7B-Heretic-GGUF) Q3_K_M | 49.5 | 0/24 refusals, KLD 0.087. Run on 2× P100 |
| [Abiray GSQ-RCO](https://huggingface.co/Abiray/NemoChonk-Nano-95B-A7B-Preview-Uncensored-GSQ-RCO-GGUF) IQ3_XXS / IQ2_S | 37.2 / 34.3 | ISTA's experts unchanged; claimed KLD 0.013 |
| [NCV1 vector](https://huggingface.co/alesha-pro/Mistral-5-Nano-95B-A7B-Uncensored-Strata) | 0.001 | Runtime switch on unmodified weights, 0/64 refusals claimed. [Volta patch](https://github.com/kungfreddie/strata-ncv1-volta) is for the pack engine, tested on one V100 32 GB |

## Engines

### Strata

[Niko1221/Strata](https://github.com/Niko1221/Strata), MIT, states no telemetry, v0.2.44 on 2026-12-25. Hot experts stay in VRAM and the
rest are computed on the CPU from RAM. [Volta](https://github.com/Niko1221/Strata/blob/main/docs/NVIDIA_V100.md) is
supported through an experimental CUDA 12 build. NVLink is not required. It has **two** Mistral engines:

| Engine | Loads | On cards like ours |
|---|---|---|
| **Native GGUF (`strata-nemochonk`)** | GGUF, including uncensored builds | **Closest rig below.** V100 isn't in its verified-card table, and the best figures used local patches |
| Pack (`ncx`) | `.strata` packs | Weak when the pack doesn't fit two cards: stock 20-49 t/s on A4500 20 GB + V100 16 GB, 53-112 with [patches](https://github.com/Abdelhayali/strata-dualgpu-engine) |

**Closest rig** ([Strata #10424](https://github.com/Niko1221/Strata/issues/10424)): 2× V100 16 GB, 200 W, PCIe Gen3 x16, **no
NVLink**, Xeon E5-2696 v4 (22 cores, AVX2), 62 GiB RAM, UD-Q4_K_XL, MTP depth 2, vision loaded, 262k context configured.

| Prompt | Prefill | Decode |
|---|---|---|
| 4,224 | 1,291 | - |
| 7,755 | 1,854 | 91 (50 tokens only; "varied considerably") |
| 33,605 | 1,880 | - |

That is a patched local build whose exact patches are not published. Before tuning, prefill was 803-1,078. Our CPU is the
same generation with 14 cores (E5-2680 v4), so expect lower decode when experts miss VRAM. Open V100 speed work:
[#11306](https://github.com/Niko1221/Strata/issues/11306), [#11307](https://github.com/Niko1221/Strata/issues/11307),
[#11308](https://github.com/Niko1221/Strata/issues/11308) (pack engine).

### Others

| Engine | Hardware | Decode / prefill | For us |
|---|---|---|---|
| llama.cpp mainline (built here) | 2× V100 SXM2 16 GB | 35 / - (Q4, experts in RAM) | Fallback. Has the model and MTP. Sparse-attention fix [#35176](https://github.com/ggml-org/llama.cpp/pull/35176) is still open; Volta coverage unconfirmed |
| wisp v5.52 fork | - | - | No support for this model |
| [Scream-NC](https://github.com/blackttc55/scream-nc) | 2× P100 PCIe 16 GB | 109-123 / 277-291 | Slow prefill. Uses P2P and AVX-512, which our CPU lacks |
| [NInfer V100 fork](https://github.com/rayced84/ninfer-mistral-2xv100) | 2× V100 SXM2 16 GB | 140 / 924 | No: needs NVLink and ~55 GB RAM |
| [Strata fork, 2× 16 GB RTX](https://github.com/lextraff-sudo/nemochonk-95b-dual-gpu) | 5070 Ti + 5060 Ti | 82 / 2,208 | Shows PCIe-only hybrid works |
| [NInfer TP2](https://github.com/odyssey1794/ninfer-all-nemochonk-tp2), [IKISUGI](https://github.com/kuraneko1/IKISUGI) | 2× V100 **32 GB** | 115 / 2,609 and 103 / 4,499 | Setups assume 32 GB cards |

## Plan (MN-series, after Qwen4's V-series)

| Run | What | Stop if |
|---|---|---|
| MN0 | No GPU: build `strata-nemochonk` for sm_70, find the flags that keep all weights in pinned RAM | It can't avoid reading experts from disk |
| MN1 | Smoke with native MXFP4 + MTP; record RAM, VRAM, P2P and PCIe width | RAM goes over the 40G cap |
| MN2 | 16k / 96k, 3 reps, against the Qwen4 winner | Decode is far below Qwen4 |
| MN3 | Web bench, only if the user wants the quality at that speed | - |

Build: Heretic MXFP4_MOE + BF16 vision projector, in `/root/mistral5/heretic/` (58.6 GB, SHA-256 verified; `fetch.sh` there pins the revision).

## Log

- 2026-12-22: carried over; parked because the cards are 16 GB.
- 2026-12-26: desk research on quants and engines. Un-parked: hybrid engines make native 4-bit plausible on 2× 16 GB PCIe.
- 2026-12-27: Heretic MXFP4_MOE and its vision projector downloaded and verified (user choice). Not loaded in any engine yet.
