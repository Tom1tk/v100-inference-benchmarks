# Hardware

## Rig

| | |
|---|---|
| GPUs | 2× Tesla V100, _form factor (PCIe / SXM2) and memory (16 / 32 GB) TBD on arrival_ |
| Previous | 2× Tesla P100 16 GB (sm_60), removed and sold 2026-12-22 |
| Host | Proxmox; this container has 64 GB RAM (host 88 GB), slow HDDs |
| Cooling | _TBD: the P100s were passive cards behind a custom shroud with an Arduino fan controller_ |

`nvidia-smi -q` and `nvidia-smi topo -m` go here at bring-up.

### Environment facts that matter for Volta

| | |
|---|---|
| Driver | 580.178.04 (from the host). **The 580 branch is the last one that supports Volta, so don't upgrade the driver past it.** The container's driver libraries must match the host's version. |
| CUDA toolkit | 12.0. sm_70 is supported. **CUDA 13 drops sm_70, so don't move to it.** |
| Container | 64 GB RAM. The RAM rules are unchanged: serve MemoryMax 40G, builds -j4, nothing served from disk. |
| Disk | 19 GB free on `/` (2026-12-22). Free some before downloading new GGUFs. |


## Builds (2026-12-22)

`scripts/build-v100.sh` builds both trees into `build-v100` with `-DCMAKE_CUDA_ARCHITECTURES=70 -DGGML_CUDA_FA=ON
-DGGML_CUDA_GRAPHS=ON`, at -j4. The build host has no GPU; nvcc doesn't need one.

| Engine (`run-web-bench.sh`) | Tree | Notes |
|---|---|---|
| `mainline` | `/root/v100-llama.cpp` @ `de66854b` | Stock upstream, a worktree of `/root/glimmer-llama.cpp`. It already has both of the P100 patches, so no local patches |
| `wisp` | `/root/wisp-v552` (wispoffates `p100-series-v5.52`) | The P100 serve tree. Its patches are Pascal-gated, so it should behave like upstream `0c602eb6` on sm_70 (to check in V2) |

### What should change on V100 (hypotheses, unmeasured)

- **Bandwidth:** 900 GB/s against the P100's 732 GB/s. Decode is bandwidth-bound, so expect about +20-25 % before
  kernel changes. The earlier estimate was Qwen4 at about 75-80 t/s without MTP (QWEN4.md).
- **dp4a and tensor cores (sm_70).** Quantized matmuls get MMQ instead of the cuBLAS f16 dequant path, and FA gets the
  Volta WMMA path. Prefill should gain much more than decode.
- **Most P100-specific levers are now moot.** The no-dp4a workarounds, the Pascal-gated fork kernels and the 200 W cap
  rationale all came from the P100. Re-check fork vs mainline rather than assuming the fork still wins.
- **`-sm tensor` / NCCL.** The P100 rig failed NCCL init with "CUDA driver is a stub library", which is a container
  library issue, not a GPU one. If it persists, mainline needs `GGML_CUDA_ALLREDUCE=internal`.
- **NVLink**, only if these are SXM2 cards on an NVLink board or bridge. Check with `nvidia-smi topo -m`.


### Open questions for the user

- Which V100s: PCIe or SXM2 (on an adapter)? 16 or 32 GB? The note in QWEN4.md assumed 2× 16 GB.
- Cooling: the same passive setup with the Arduino fan controller?

