# Night Shift Verilog

**Night Shift Verilog** is an autonomous, unattended RTL testbench generation and mutation-verification pipeline built for the **WeMakeDevs Night Shift Hackathon** (Sonar × Future AGI).

Instead of blindly trusting LLM-generated Verilog, it pairs an **Omega** `WriterAgent` (`google:gemini-3.5-flash-lite`) with a deterministic **Icarus Verilog** (`iverilog`/`vvp`) mutation-testing `Verifier` in a self-repairing feedback loop—checkpointing progress atomically so it can survive crashes and run unattended for 6+ hours.

---

## 6-Hour Unattended Shift Results

The full unattended live run executed from **`2026-12-23T19:00:45Z`** to **`2026-12-24T01:00:45Z`** (**360.0 minutes / 6.0 hours**, `Offline: false`):

- **Modules Passed:** `9 / 10` (`24 / 29` mutants killed across passing modules)
- **Needs Human Escalation:** `1 / 10` (`sync_fifo` exhausted 3 attempts and escalated cleanly instead of looping or accepting a weak testbench)
- **Full Logs & Artifacts:**
  - Run log: [`runs/shift.log`](runs/shift.log)
  - Morning report: [`runs/morning-report.md`](runs/morning-report.md)
  - Checkpoint state: [`runs/state.json`](runs/state.json)
  - Generated testbenches: [`testbenches/`](testbenches/)

| Module | Status | Attempts | Mutants Killed / Total | Kill Rate |
|---|---|---|---|---|
| `counter` | passed | 1 | 4 / 4 | **100.0%** |
| `shift_register` | passed | 3 | 4 / 4 | **100.0%** |
| `alu` | passed | 1 | 3 / 4 | 75.0% |
| `sync_fifo` | `needs-human` | 3 | 0 / 0 | 0.0% |
| `edge_detector` | passed | 2 | 3 / 3 | **100.0%** |
| `parity_checker` | passed | 1 | 3 / 4 | 75.0% |
| `mux` | passed | 1 | 1 / 2 | 50.0% |
| `decoder` | passed | 1 | 2 / 3 | 66.7% |
| `pwm_timer` | passed | 1 | 3 / 3 | **100.0%** |
| `seq_detector_fsm` | passed | 2 | 1 / 2 | 50.0% |

---

## How the Agents Work

1. **`WriterAgent` (`src/writer.ts`)** — Runs on `@future-agi/omega-core` (`^1.9.0`) via `runAgent` (`id: "writer-agent"`) and `createProviderFromModel` using `google:gemini-3.5-flash-lite`. Generates Verilog-2001 testbenches (`testbenches/<module>_tb.v`) for the 10 RTL modules in `workload/`. Includes retry handling and an offline fallback template so incomplete or dropped model streams never crash the shift.
2. **`Verifier` (`src/verifier.ts`)** — Deterministically compiles and simulates each testbench using `iverilog` and `vvp`, injects RTL mutations, and checks the kill rate against `MUTATION_THRESHOLD` (`0.5`, `SIM_TIMEOUT_MS=10000`). Compilation errors, simulation mismatches, and surviving mutants feed back into `WriterAgent` for up to 3 attempts (e.g., `shift_register` failed attempt 1 and self-repaired to **100.0%** by attempt 3; `edge_detector` repaired to **100.0%** on attempt 2).
3. **Phase 2 Deterministic Sweeps (`src/shift.ts`)** — Once the Phase 1 module queue completes, the runner enters continuous local `iverilog`/`vvp` re-verification sweeps spaced at least 180 seconds apart until `SHIFT_DURATION_HOURS` is reached, consuming zero additional LLM quota.
4. **Pull-the-Plug Recovery (`src/state.ts`)** — Every module outcome is checkpointed atomically to `runs/state.json`. If the process is killed (`Ctrl+C`, crash, or power loss) and restarted, the runner loads `runs/state.json` and skips already-completed modules instead of starting over.

---

## Tooling & AI Tools Used

- **Tirion (Sonar's coding agent):** Used to plan and scaffold the repository architecture, core modules, `.omega/`, and all six `omega.*.json` configuration files. After Tirion hit provider quota limits (`RESOURCE_EXHAUSTED`) at 5/7 checklist items, the final TypeScript fixes in `src/writer.ts` were completed manually in PowerShell.
- **Omega (`@future-agi/omega-core`, `@future-agi/omega-memory`, `@future-agi/omega-sdk` `^1.9.0`):** Drives the live `WriterAgent` loop inside the headless Node.js/TypeScript runner.
- **SonarQube Cloud:** Connected to `main` via `sonar-project.properties` (Free public plan, Automatic Analysis, excluding `runs/` and `testbenches/`). Baseline scan (`cb8f10d5`): **1.1k LOC**, **0.0% duplications**, **0 open issues**, and **A / A / A** ratings across Security, Reliability, and Maintainability.
  - Project dashboard: [SonarQube Cloud Summary](https://sonarcloud.io/summary/overall?id=Keerthan-Stanley_night-shift-verilog&branch=main)
- **Additional AI tools used besides Tirion:** Google Gemini (runtime model `google:gemini-3.5-flash-lite` via Omega, plus troubleshooting/documentation assistance).

---

## How to Run

### Prerequisites
- Node.js 20+
- Icarus Verilog (`iverilog` and `vvp`) available in `PATH`
- A Gemini API key (for live runs; not required for `--dry-run`)

### 1. Install & Test
```bash
npm install
npm run typecheck
npm test
```

### 2. Run Offline (Dry Run)
```bash
npm run dry-run
```

### 3. Run a Live 6-Hour Shift
Create a `.env` file in the repository root:
```env
GEMINI_API_KEY=your_api_key_here
OMEGA_MODEL=google:gemini-3.5-flash-lite
SHIFT_DURATION_HOURS=6
MUTATION_THRESHOLD=0.5
SIM_TIMEOUT_MS=10000
```

Start the shift:
```bash
npm run shift
```

To test **pull-the-plug recovery**, press `Ctrl+C` mid-run, inspect `runs/state.json`, and re-run `npm run shift` (or `npm run dry-run`). The runner resumes automatically from the last saved checkpoint.

---

## License

MIT — see [`LICENSE`](LICENSE).
