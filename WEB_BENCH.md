# Phase 5 — agentic web-build benchmark

_Carried over from the P100 repo on 2026-12-22. The method, prompts and scoring are unchanged; the numbers start fresh._

The final phase. Everything before it measures the engine in isolation with
`llama-bench`; this measures whether a model version is actually **usable** for
real one-shot agentic work.

`llama-bench` reports throughput on synthetic fixed-length prompts. It cannot
tell you whether a config completes a multi-step task, how it behaves once the
context fills with tool output, or whether speculative decoding still helps when
the workload is code and JSON rather than prose. That is what this phase is for.

---

## 1. What it does

For each model version, `scripts/run-web-bench.sh`:

1. Starts `llama-server` on that engine/model/split with `--jinja` (required —
   the agent drives the model through tool calls).
2. Starts a recording proxy between the agent and the server.
3. Runs opencode v2 (`opencode run --standalone --auto`, stages 2–3 with `--continue`)
   through the three prompts in [prompts/web-bench.md](prompts/web-bench.md), one
   continuous session, in `/srv/webbench-oc/<label>/site/`.
4. Tears down, copies the site source (no `node_modules`) to `sites/<label>/`,
   summarizes, commits, and pushes.

The harness was pi until 2026-10-15; the user switched it to opencode, the harness
they use for real. The proxy also records the server's `cache_n` per request, and
the summary JSON reports `cached_tokens` and `cache_hit_rate` (H51).

The prompts build an Express site about the model itself: a working page and
systemd service (stage 1), an elaborate restyle with a JS interactive element
(stage 2), and a canvas mini-game in a separate static file (stage 3). They are
written to be completed **one-shot** — a model that stops to ask the operator a
question has failed the stage, and that is a result worth recording.

Stage 3 in particular is the stress test the earlier phases can't provide: a
model that produces plausible-looking but broken game logic, or that mangles the
tool calls needed to write `public/game.js`, will look perfectly healthy in a
`llama-bench` t/s number.

---

## 2. Running one

```bash
cd /root/v100-benchmarks
./scripts/run-web-bench.sh <engine> <model-path> <split-mode> <label> <index> [extra llama-server args...]
```

```bash
# Qwen4 on V100, the P100 Q34 serve flags (CTX defaults to 32768; set it to the serve context)
GGML_CUDA_P2P=1 CTX=131072 RAM_LIMIT=30000000000 ./scripts/run-web-bench.sh wisp \
  /root/qwen4/atomic/Qwen4-35B-A3B-Uncensored-AD-Q4_K_M-no-ple.gguf tensor v5-qwen4-atomic-wisp 10 \
  --ple /root/qwen4/atomic/Qwen4-35B-A3B-Uncensored-AD-ple-Q8_0.gguf -ot per_layer_token_embd=CPU \
  --load-mode none --fit off -ub 1024 -b 2048 -np 1
```

`<index>` must be unique per model version and is the whole port scheme:

| Resource | Port | Example (index 3) |
|---|---|---|
| Website | `4000 + index` | 4003 |
| `llama-server` | `8100 + index` | 8103 |
| Metrics proxy | `8200 + index` | 8203 |

**Sites are left running on purpose.** Each run creates `<label>.service`, so
after the phase every model's site is browsable side by side at 4000, 4001,
4002… That is the point of the offset — the original single-port prompt could
only ever host one at a time. The script refuses to start if any of its three
ports is already bound, which is what catches a reused index.

Keep the registry in §5 current so indices don't get reused.

---

## 3. What gets measured

Per request, captured by the proxy from the `timings` object that all three
engines return:

| Field | Meaning |
|---|---|
| `prompt_n`, `prompt_per_second` | prefill tokens and prefill t/s |
| `predicted_n`, `predicted_per_second` | generated tokens and decode t/s |

Aggregated per stage and for the whole task into:

- **Total task time** — wall clock, all three stages, including tool execution
  and `npm install`. This is the number that answers "is this usable?"
- **Total tokens generated** — sum of `predicted_n`.
- **Prefill t/s** — avg / min / max across requests.
- **Decode t/s** — avg / min / max across requests.

Avg/min/max matter more than the mean alone: decode t/s degrades as the agent's
context fills, so a wide min–max spread means the model slows down exactly when
the task gets hard. A `llama-bench` tg128 number never shows this.

Outputs:

| Path | Content |
|---|---|
| `results/web/<label>.jsonl` | one record per request — the raw evidence |
| `results/web/<label>.json` | per-stage and overall summary |
| `results/web-bench.csv` | one row per run, machine-readable aggregate |
| `sites/<label>/` | the generated site — quality evidence, reviewed by hand |
| `logs/<label>.server.log` | server stderr, including acceptance-rate lines |
| `logs/<label>.agent.log` | full agent transcript |
| `logs/<label>.temps.log` | GPU telemetry |

### Why a proxy and not the server log

All three engines emit the same `timings` object in their OpenAI-compatible
responses — verified in `tools/server/server-task.cpp` for `pflash`/`buun` and
`examples/server/server-task.cpp` for `ik`. Their **log** formats differ. The
proxy is the one collector that works unchanged across all three, and it gives
per-request granularity that a summary log line cannot.

The proxy relays SSE chunks as they arrive rather than buffering, so it does not
distort the latency it is measuring.

---

## 4. Scoring quality

Throughput is only half the point. After each run, open the site and record in
the model doc:

| Check | Pass condition |
|---|---|
| Stage 1 | Site serves on its port; `<label>.service` is active |
| Stage 2 | Restyle applied; the JS interactive element actually works |
| Stage 3 | Game present, `public/game.js` loaded via `<script src>`, hook falls/reels on hold-release, fish are catchable, score increments |
| One-shot | Did the model complete each stage without asking a question? |
| Tool calls | Any malformed tool calls in `logs/<label>.agent.log`? |

Record the failure mode, not just pass/fail — "produced a game that never
increments the score" and "mangled every `write` call" are very different
verdicts about a config.

---

## 5. Port registry

Update this table when a run claims an index. Never reuse one.

| Index | Site port | Label | Engine / model / split | Status |
|---|---|---|---|---|
| 0-6 | 4000-4006 | (P100 repo) | Taken by the P100 repo's sites, which still run on this box | History, see the P100 repo's WEB_BENCH.md |

V100 runs start at index **10**. The P100 reference to beat is `p5-qwen4-atomic` (Q23): **799 s**, 3/3 stages,
62.0 t/s average decode.


---

## 6. Prerequisites

- opencode v2 at `/root/.opencode/bin/opencode` (v2.0.13 at time of writing; override with `OPENCODE=`).
- Verified against a mock server on 2026-10-15, so these are facts, not guesses:
  - **stdin must be closed** (`</dev/null`). `opencode run` reads a piped stdin and hangs on an open one.
  - **The agent's cwd must be outside `/root`.** opencode walks up from cwd and adds
    `/root/.claude/skills` to the system prompt. From `/srv` it lists only its two built-in skills.
  - Provider schema (v2): `providers.<id>.{package: "@ai-sdk/openai-compatible", settings: {baseURL, apiKey}}`.
    A model `capabilities` block, and `false` for `headerTimeout`/`chunkTimeout`, are rejected and
    silently drop the whole provider ("Model unavailable").
  - The first turn makes an extra title-generation request (about 2k tokens, no tools) on the same
    model. Later `--continue` turns don't; their system prompt is byte-identical, with history appended.
- Node.js and `npm` available to the agent, plus sudo (the prompt supplies the
  password) for `systemctl`.
- Since 2026-12-07 the stages run on the operator's opencode background service, without `--standalone` or an isolated HOME,
  so a run shows up live in any opencode TUI opened in `/srv/webbench-oc/<label>/site`. The `webbench` provider is a project
  config at `/srv/webbench-oc/<label>/opencode.json`, and `~/.config/opencode` is not edited. The project config denies all skills except the built-in `opencode` and `report`, and the script restarts the service before stage 1 (it caches project config). With that, the request matches the isolated setup apart from the session ID and path (mock diff, 2026-12-07). Runs before this date used an
  isolated HOME/XDG tree under `/srv/webbench-oc/<label>/home/`.

### Tunables

| Env var | Default | When to change |
|---|---|---|
| `CTX` | `32768` | Drop to `16384` if the server OOMs on load. Agentic transcripts fill context fast, so don't go lower without noting it |
| `STAGE_TIMEOUT` | `3600` | Raise for slow configs. Exit code 124 from a stage means this was hit |
| `LOAD_TIMEOUT` | `900` | Raise under heavy disk contention |

A stage that hits `STAGE_TIMEOUT` is recorded as `FAILED(stageN)` and still
committed. **That is a legitimate result** — "could not finish the task in an
hour" is exactly the usability signal this phase exists to capture.
