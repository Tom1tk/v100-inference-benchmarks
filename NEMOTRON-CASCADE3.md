# Nemotron Cascade-3 30B-A3B (note)

Tested on P100 on 2026-12-20, stock Q4_K_M, layer split: 68.4 / 59.9 t/s at 16k / 96k and ~6 KB of KV per token. The web
bench took **1,347 s against Qwen4's 799 s**, because it generates about 3× more tokens. No uncensored build was in use. Full record:
[P100 NEMOTRON-CASCADE3.md](https://github.com/Tom1tk/p100-inference-benchmarks/blob/main/NEMOTRON-CASCADE3.md).
The GGUF is in `/root/nemotron/stock/` (24.5 GB).

Re-open only if an uncensored build appears and a run shows it's less verbose.
