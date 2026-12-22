# Methodology

Carried over from the P100 repo so V100 numbers compare directly against the P100 baseline.

| Parameter | Value |
|---|---|
| Speed driver | `scripts/run-speed.sh`: server-based, one load, smoke prompt then depth arms |
| Depths | 16k and 96k prompt tokens (`prompts/h26-100k-prompt.txt`, truncated by tokenizer) |
| Decode | 3 reps per arm; report the mean, quote per-rep values |
| Prefill | Server `timings.prompt_per_second` on a cold prompt (no cache hit) |
| Quality gate | KLD against the BF16/Q8 reference for any quant or kernel change that isn't bit-identical |
| Real use | opencode web bench ([WEB_BENCH.md](WEB_BENCH.md)): 3 stages, total wall time, average decode, cache hits |
| Telemetry | `scripts/gpu-monitor.sh`: temperature, power and utilization per card every 2-5 s, with an abort at `ABORT_TEMP` |

The P100 baseline to compare against is Qwen4 AtomicChat AD-Q4_K_M at 200 W: 72.2 t/s decode at 16k, 55.3 at 96k, 1,133 t/s
prefill, and a 799 s web bench.
