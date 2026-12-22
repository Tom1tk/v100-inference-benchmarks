# CLAUDE.md

Benchmark repo for serving the best model possible on a dual Tesla V100 rig, fastest at the best quality.
Successor to the P100 repo (`/root/p100-benchmarks`, history only since 2026-12-22).
**Read [RUNBOOK.md](RUNBOOK.md) before running anything.** This file only restates the rules that must never be
re-derived from context.

## Hard limits

1. **No GPU load until the user has set the V100 limits.** The abort temperature, power cap and fan settings are the
   user's call at bring-up (RUNBOOK §1). Until they are recorded here, the placeholder is **abort at 80 °C** (the P100
   value) and no power-cap changes.
   - Abort temperature: _TBD (user); proposed 80 °C_
   - Power cap: _TBD (user); proposed 200 W_
2. **Every run costs the user real electricity.** Rule zero for every arm: **"do we really need to test this?"** Use
   short runs, never re-measure a settled lever, abort early, and build skip conditions into drivers. Hypothesis
   A/Bs use at least 3 reps; REPS=10 is only for a final report.
3. **Commit and push after every run, pass or fail.**
4. **One lever per run.**

## Scope

- **Qwen4-35B-A3B is the primary model** ([QWEN4.md](QWEN4.md)). A model replaces it only if it is **uncensored and
  faster** (user, 2026-12-19). One doc per model.
- Both cards. No single-card arms (P100 rule, 2026-10-17; re-confirm with the user if the V100s change that).
- **PFlash is closed. DFlash v1 is excluded**; DFlash2 (v2) is in scope.
- **Never put weights or the engram on disk** (slow HDDs): `--load-mode none`, VRAM or pinned RAM only.
- RAM: the container has 64 GB; the serve unit runs with MemoryMax=40G and MemorySwapMax=0; builds use -j4 at most.
- **This repo is public.** Never commit personal or private data.
- Commits are authored as Tom1tk only, with no co-author or session trailers.
- Downloads are single stream, capped at 10 MB/s.

## Gotchas

- **Driver 580.x is the last branch with Volta; CUDA 13 drops sm_70.** Don't upgrade either (HARDWARE.md).
- GPU services never auto-start at boot. Start them by hand, check `/slots` before stopping, and stop them before any benchmark.
- Never edit a `.sh` file while a background job is executing it.
- `pgrep -f`/`pkill -f` match the caller's own command line; use PIDs.
- Model loads take minutes with no output. That is not a hang.
