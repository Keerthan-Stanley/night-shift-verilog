# Night Shift Verilog

An autonomous, crash-safe software engineering worker designed for overnight Verilog verification shifts. It pairs **Agent 1 (Writer)**, which generates self-checking Verilog-2001 testbenches, with **Agent 2 (Verifier)**, which performs deterministic Icarus Verilog (`iverilog` & `vvp`) simulation and mutation testing (killing >= 50% of mutants).

## Setup

```bash
npm install
```

## Run

### Offline Dry Run (No API Key needed)
```bash
npm run dry-run
```

### Full Shift
```bash
npm start
```

### Typecheck & Unit Tests
```bash
npm run typecheck
npm test
npm run check:scaffold
```

## Pull-the-Plug Test (Checkpoint Resume)
1. Start the dry run or shift: `npm run dry-run`
2. Kill the process mid-run (`Ctrl+C` or task kill).
3. Restart `npm run dry-run` — state is atomically persisted to `runs/state.json`, and completed modules are automatically skipped while interrupted modules resume instantly.
