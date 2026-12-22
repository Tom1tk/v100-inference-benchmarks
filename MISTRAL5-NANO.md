# Mistral 5 Nano (NemoChonk 95B-A7B)

## Summary

**Status: parked. The V100s are 16 GB each (user, 2026-12-22), so only a 2-bit quant fits in VRAM.** Also parked on P100 (2026-12-19, no runs). Source:
[mistralai/NemoChonk-Nano-95B-A7B-Preview](https://huggingface.co/mistralai/NemoChonk-Nano-95B-A7B-Preview).

| | |
|---|---|
| Type | MoE, 95B total, ~7B active (Qwen4: 35B / 3B active) |
| Shape | 72 layers, dim 3072, 262k vocab, 1M context, DSA sparse attention |
| Quants (unsloth) | UD-IQ2_XXS 26.8, UD-Q2_K_XL 38.3, UD-IQ3_XXS 41.4, UD-Q3_K_XL 49.9, UD-Q4_K_XL ~53 GB; MTP head 3.5-5 GB |
| Uncensored (as of 2026-12-19) | mudler Uncensored APEX 39.5-52.9 GB, plus others; AtomicChat had only the mmproj |

| Cards | Fit |
|---|---|
| 2× 16 GB | Only a 2-bit quant in VRAM. Anything else puts experts in RAM: too slow. Stays parked |
| 2× 32 GB | Uncensored APEX (39.5-52.9 GB) or Q4_K_XL fits in VRAM with room for context. **Worth a look** |

**Speed expectation:** ~2.3× Qwen4's active weights per token, so roughly 35-40 t/s at best on V100 without MTP.
It probably can't pass the "faster than Qwen4" bar. The case for it would be quality, which is the user's call.

## Plan (MN-series, only with 32 GB cards)

- MN0: check engine support for the architecture and DSA in mainline, and re-check for an AtomicChat Uncensored GGUF.
- MN1: smoke plus 16k / 96k, 3 reps. Needs ~40-53 GB of disk; only ~19 GB was free on 2026-12-22.

## Log

- 2026-12-22: carried over.
