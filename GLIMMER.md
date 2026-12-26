# Muse Glimmer 1.5 30B

## Summary

**Status: maybe.** Closed on P100 (2026-12-19), because it was ~2.6× slower than Qwen4 at decode. Full record:
[P100 GLIMMER.md](https://github.com/Tom1tk/p100-inference-benchmarks/blob/main/GLIMMER.md).

| P100 | Meta INT4 | Uncensored Q4_K_M |
|---|---|---|
| Decode 16k / 96k | 22.4 / 21.4 t/s | same speed class |
| Web bench | — | 1,588 s (Qwen4: 799 s), and Qwen4's site was judged better |

**Will V100 change it?** Not on its own. It's a dense 30B, so decode follows memory bandwidth: 900 vs 732 GB/s suggests
~27 t/s, still far from Qwen4. DFlash was a loss on Pascal; sm_70 might change that, but it would have to give more
than 2×.

**Bar:** uncensored and faster than Qwen4 on this rig.

## Plan (GV-series)

- GV1, only after Qwen4's V6: one 16k arm, 3 reps, of the Uncensored Q4_K_M on mainline, tensor split. If it's under
  half of Qwen4's V100 speed, close it again.
- GV2, only if GV1 is close: DFlash with the INT4 drafter (check that it's v2 first; v1 is excluded).

Weights deleted 2026-12-26 to free disk (user; may retry later). Sources: AtomicChat Uncensored Q4_K_M (16.9 GB), Meta INT4 Q4_K (15.7 GB + mmproj + drafter). Patches and notes are kept in `/root/glimmer/`.
The P100 serve unit is kept for reference as
[scripts/glimmer/glimmer-p100-reference.service](scripts/glimmer/glimmer-p100-reference.service). Don't install it as is.

## Log

- 2026-12-22: carried over.
