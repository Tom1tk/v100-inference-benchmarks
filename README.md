# Dual Tesla V100: serving benchmarks

**Goal:** the best model possible on this rig, served as fast as possible at the best quality the hardware allows,
for real coding work through opencode. The deliverable is one `llama-server` command and the service that runs it.

Successor to:
- [p100-inference-benchmarks](https://github.com/Tom1tk/p100-inference-benchmarks): the same rig on 2× P100, retired
  2026-12-22. Everything here starts from its final serve command.
- The 9070 XT and M1 Pro benchmark repos, which use the same skeleton.

**Status (2026-12-22): waiting for hardware.** The P100s are sold and removed, and two V100s are on the way. The software side is
ready: sm_70 builds and a disabled serve unit. Nothing can be measured until the cards are in and the user has set
their limits. See [HARDWARE.md](HARDWARE.md) and [RUNBOOK.md](RUNBOOK.md) §1.

**Agents: read [CLAUDE.md](CLAUDE.md) and [RUNBOOK.md](RUNBOOK.md) before running anything.**

---

## Models

Each model has its own document: setup, serve command, quality gates and a run journal.

| Model | Document | Runs | State | Best |
|---|---|---|---|---|
| Qwen4-35B-A3B (AtomicChat Uncensored AD-Q4_K_M) | [QWEN4.md](QWEN4.md) | V-series | **Primary**, first up at bring-up | P100 baseline: 72.2 / 55.3 t/s (16k / 96k), web bench 799 s |
| Muse Glimmer 1.5 30B | [GLIMMER.md](GLIMMER.md) | GV-series | Maybe: dense 30B, re-check only if V100 closes the gap | P100: 22.4 / 21.4 t/s, uncensored web bench 1,588 s |
| Mistral 5 Nano (NemoChonk 95B-A7B) | [MISTRAL5-NANO.md](MISTRAL5-NANO.md) | MN-series | Research done 2026-12-26; test after Qwen4, on Strata with native 4-bit (about half the experts in RAM) | none |
| Nemotron Cascade-3 30B-A3B | [NEMOTRON-CASCADE3.md](NEMOTRON-CASCADE3.md) | — | Note only (P100 result) | P100: 68.4 / 59.9 t/s, web bench 1,347 s |

**Replacement bar (user, 2026-12-19):** a model replaces Qwen4 only if it is **uncensored and faster**.

## Status

| Phase | What | State |
|---|---|---|
| 0 | Environment: sm_70 builds, serve unit, docs | **Done 2026-12-22** |
| 1 | Bring-up: cards in, user sets limits, `nvidia-smi -q` / `topo -m` recorded | Waiting for cards |
| 2 | Qwen4 V1 smoke, V2 engine A/B (mainline vs wisp), then levers | — |
| 3 | Web bench against the P100's 799 s | — |
| 4 | Other models, if any can clear the bar | — |

## Serve

Not serving yet. The candidate is `qwen4-v100-vision.service` ([scripts/qwen4/qwen4-v100-vision.service](scripts/qwen4/qwen4-v100-vision.service)):
the P100's final Q34 command on the sm_70 wisp build. It is **disabled at boot**. Start it by hand once the limits are set.

## Documents

| Doc | What |
|---|---|
| [CLAUDE.md](CLAUDE.md) | Hard rules for agents |
| [RUNBOOK.md](RUNBOOK.md) | Procedure: preflight, running, commit, work queue |
| [HARDWARE.md](HARDWARE.md) | Rig, driver/CUDA constraints, builds, open questions |
| [METHODOLOGY.md](METHODOLOGY.md) | Fixed parameters and how numbers are taken |
| [WEB_BENCH.md](WEB_BENCH.md) | The opencode agentic web-build benchmark |
| [RUNLOG.md](RUNLOG.md) | Deviations and incidents |
