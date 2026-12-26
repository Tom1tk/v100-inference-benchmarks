# Qwen4-35B-A3B

## Summary

**What this is.** The primary model, carried over from the P100 rig. AtomicChat Uncensored edit, AD-Q4_K_M, with a
Q8_0 per-layer-embedding engram in pinned RAM.

**Status (2026-12-22): ready to start, waiting for cards.** Full P100 history (Q1-Q34) is in the
[P100 repo's QWEN4.md](https://github.com/Tom1tk/p100-inference-benchmarks/blob/main/QWEN4.md).

### Baseline to beat (P100, 200 W)

| | Value | P100 run |
|---|---|---|
| Decode at 16k / 96k | **72.2 / 55.3 t/s** | Q28 |
| Prefill at 16k / 96k | 1,133 / 1,062 t/s | Q28 |
| Opencode web bench | **799 s**, 3/3 stages, 62.0 t/s average decode | Q23 |
| Max context | 128k with vision, 200k text only (2× 16 GB) | Q25, Q24 |
| Quality (fork vs mainline) | KLD 0.0099, gate 0.018 | Q18 |

### Candidate serve command

`qwen4-v100-vision.service`, disabled ([scripts/qwen4/](scripts/qwen4/qwen4-v100-vision.service)):

```
GGML_CUDA_P2P=1 CUDA_DEVICE_ORDER=PCI_BUS_ID \
/root/wisp-v552/build-v100/bin/llama-server \
  -m /root/qwen4/atomic/Qwen4-35B-A3B-Uncensored-AD-Q4_K_M-no-ple.gguf \
  --ple /root/qwen4/atomic/Qwen4-35B-A3B-Uncensored-AD-ple-Q8_0.gguf \
  -ot per_layer_token_embd=CPU --load-mode none --lazy-mode off --fit off \
  -sm tensor -ngl 999 -fa on -ub 1024 -b 2048 \
  -c 131072 -kvu -np 1 -ctxcp 4 -sps 0.9 --cache-ram 8192 \
  --mmproj /root/qwen4/atomic/mmproj-Qwen4-35B-A3B-F16.gguf \
  --jinja --host 0.0.0.0 --port 8080
```

## Plan (V-series)

| Run | What | Decides |
|---|---|---|
| V1 | Smoke: this command, 17×23 / Canberra, one 16k decode | Does it load and run |
| V2 | Mainline vs wisp, both sm_70, 16k + 96k, 3 reps | Engine. The wisp patches are Pascal-gated, so mainline may match it |
| V2b | Strata vs the V2 winner, same prompts, 3 reps | Whether Strata becomes the main engine (below) |
| V3 | Tensor vs layer split on the winner (`GGML_CUDA_ALLREDUCE=internal` on mainline if NCCL fails) | Split |
| V4 | MTP on vs off | A loss on P100 (-10 to -18 %); dp4a may change that |
| V5 | `-ub` 1024 vs 2048 | Prefill |
| V6 | Web bench, index 10 | Real-use time against 799 s |

**Settled on P100, don't re-test without a reason:** quantized KV (rejected, Q26), Q4_0 experts (rejected, Q32),
`--cache-ram 8192` (Q33), Q8_0 engram via `--ple` (Q34).

## Strata candidate (reports, not run here)

[Strata](https://github.com/Niko1221/Strata) has a [community result](https://github.com/Niko1221/Strata/blob/main/docs/bench-results/2026-12-03-qwen4-35b-a3b-2x-v100-mtp/README.md)
on almost this rig: 2× V100 PCIe 16 GB, 200 W, Gen3 x16, Xeon E5-2690 v4, driver 580, UD-Q4_K_M, 256k context.

| | Strata, 2× V100, MTP on / off | Our P100 baseline (wisp) |
|---|---|---|
| Decode, short chat | 116.8 / 101.7 | - |
| Decode, agent session (up to 15k) | 122.6 / 96.7 | 72.2 at 16k |
| Prefill at 16k | 3,794 / 4,083 | 1,133 |

Not a like-for-like win: different cards, censored weights, temperature 0, 2 runs, no quality check, nothing at 96k.
llama.cpp on V100 is still unmeasured. To check before V2b:

- Strata lists [AtomicChat Uncensored v6](https://github.com/Niko1221/Strata/blob/main/docs/QWEN4_35B.md) builds, but pairs
  Q4_K_M with a Q5_1 word table, not our Q8_0 engram. See if ours can be passed with `--ple-gguf`.
- It uses int8 KV. Quantized KV was rejected on P100 (Q26); fp16 is available.
- DFlash2 is not offered on V100 by default. One user got it working by config: 119 → 128 t/s on a single card, IQ3_XXS.
- Run a KLD check before trusting any speed.

## Log

- 2026-12-22: doc opened. Files on disk in `/root/qwen4/atomic/`, both sm_70 builds done (wisp needed a small compile fix, see HARDWARE.md); untested without a GPU.
- 2026-12-26: added Strata as a candidate engine (V2b), from published reports.
