# Runbook — operating procedure

The procedure for runs on this rig. Follow it in order. §4 is the work queue.

---

## 0. Non-negotiables

1. **Abort at the user's V100 limit** (CLAUDE.md; 80 °C placeholder until it's set). Every driver runs
   `scripts/gpu-monitor.sh` with `ABORT_TEMP`.
2. **Electricity is real money.** Rule zero: does this run change what goes in the serve command? If not, park it here
   with the reason. Short runs, abort early.
3. **Commit and push after every run, pass or fail.**
4. **One lever per run. ≥3 reps for an A/B.**
5. **Don't silently change fixed parameters** ([METHODOLOGY.md](METHODOLOGY.md)); record any deviation in [RUNLOG.md](RUNLOG.md).

---

## 1. Bring-up (once, when the cards arrive)


1. **Host side (user):** install the cards. Check that the host driver is still 580.x and that the container still
   gets `/dev/nvidia*`. In the container, `nvidia-smi` should list 2× Tesla V100.
2. **Limits (user call, before any load):** thermal abort temperature, power cap and fan-controller calibration for
   the V100s. The P100 rules (80 °C abort, 200 W cap, 220 W ceiling) don't carry over automatically. Record them in
   CLAUDE.md and RUNBOOK.md.
3. Record `nvidia-smi -q` (name, memory, PCIe gen/width, clocks, slowdown/shutdown temps) and `nvidia-smi topo -m` in
   HARDWARE.md.
4. **V1 smoke:** `qwen4-v100-vision` start by hand → 17×23 / Canberra prompt, one 16k decode. Check VRAM, temps.
5. **V2:** one short A/B at 16k and 96k (3 reps): `/root/v100-llama.cpp` vs `/root/wisp-v552`, both on build-v100.
   `scripts/run-speed.sh` (`BIN=`, `M=`, `TAG=`) does this. Keep the winner.
6. Then the usual levers, one per run: tensor vs layer split, MTP, ub/b. Finish with the web bench against Q23
   (799 s).


## 2. Preflight (every run)

```bash
nvidia-smi -L                       # expect exactly 2× Tesla V100
nvidia-smi --query-gpu=index,temperature.gpu,power.limit,persistence_mode --format=csv
nvidia-smi --query-compute-apps=pid,used_memory --format=csv   # expect empty: stop any serve unit first (check /slots)
df -h /root
```

Power cap and persistence don't survive a host reboot. Restore them to the values the user set (CLAUDE.md).

## 3. Running

- **Speed:** `TAG=v2-wisp-16k BIN=/root/wisp-v552/build-v100/bin/llama-server M=<gguf> SM=tensor C=131072
  DEPTHS="16000 96000" EXTRA="..." ./scripts/run-speed.sh`. This loads once, runs a smoke prompt, then 3 reps per depth, and writes
  `results/speed/<tag>.csv` and `logs/speed/`.
- **Web bench:** see [WEB_BENCH.md](WEB_BENCH.md) §2. V100 indices start at 10.
- Record each run in the model doc's log, with a one-line verdict.

## 4. Work queue

1. Bring-up (§1), user's limits first.
2. Qwen4 V1 smoke and V2 engine A/B ([QWEN4.md](QWEN4.md)).
3. Qwen4 levers, one per run: tensor vs layer, MTP, `-ub`/`-b`, NVLink if present.
4. Qwen4 web bench against 799 s.
5. Glimmer / Mistral 5 Nano only if the bring-up numbers suggest they could clear the bar.

## Parked by rule zero

_(empty)_
