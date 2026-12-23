import { mkdir, writeFile } from "node:fs/promises";
import path from "node:path";
import { type ShiftState, StateManager } from "./state.js";
import { Verifier } from "./verifier.js";
import { WriterAgent } from "./writer.js";
import { type ShiftRuntimeConfig } from "./env.js";

const MODULE_NAMES = [
  "counter",
  "shift_register",
  "alu",
  "sync_fifo",
  "edge_detector",
  "parity_checker",
  "mux",
  "decoder",
  "pwm_timer",
  "seq_detector_fsm"
];

export async function runShift(config: ShiftRuntimeConfig, workspaceRoot = process.cwd()): Promise<void> {
  await mkdir(path.join(workspaceRoot, "runs", "work"), { recursive: true });
  await mkdir(path.join(workspaceRoot, "testbenches"), { recursive: true });

  const stateManager = new StateManager(workspaceRoot);
  const state = await stateManager.loadState(MODULE_NAMES);
  const writer = new WriterAgent(config, workspaceRoot);
  const verifier = new Verifier(workspaceRoot, config.simTimeoutMs);

  await stateManager.appendLog(`Starting night shift runner. Model: ${config.model}, Offline: ${config.offline}`);

  const startTime = Date.now();

  // Main Queue Processing Loop
  while (state.currentIndex < state.queue.length) {
    if (Date.now() - startTime >= config.durationMs) {
      await stateManager.appendLog("Shift duration reached during queue processing.");
      break;
    }

    const item = state.queue[state.currentIndex];
    if (item.status === "passed" || item.status === "needs-human") {
      state.currentIndex++;
      continue;
    }

    await stateManager.appendLog(`Processing module: ${item.name} (attempt ${item.attempts + 1})`);
    const modulePath = path.join("workload", `${item.name}.v`);
    const tbPath = path.join("testbenches", `${item.name}_tb.v`);
    const moduleCode = await import("node:fs/promises").then((fs) => fs.readFile(path.join(workspaceRoot, modulePath), "utf8"));

    let verified = false;
    let feedback = item.lastFeedback;

    while (item.attempts < config.maxRetries + 1 && !verified) {
      item.attempts++;
      const tbCode = await writer.generateTestbench(item.name, moduleCode, feedback);
      await writeFile(path.join(workspaceRoot, tbPath), tbCode, "utf8");

      const result = await verifier.verifyTestbench(modulePath, tbPath, moduleCode, tbCode, config.mutationThreshold);
      item.mutantsTotal = result.mutantsTotal;
      item.mutantsKilled = result.mutantsKilled;
      item.killRate = result.killRate;
      item.lastFeedback = result.feedback;

      if (result.success) {
        item.status = "passed";
        verified = true;
        await stateManager.appendLog(`Module ${item.name} PASSED verification. Kill rate: ${(result.killRate * 100).toFixed(1)}%`);
      } else {
        feedback = result.feedback;
        await stateManager.appendLog(`Module ${item.name} verification failed: ${feedback}`);
        // Pacing / backoff on retry
        await new Promise((resolve) => setTimeout(resolve, config.paceMs));
      }
    }

    if (!verified && item.status !== "passed") {
      item.status = "needs-human";
      await stateManager.appendLog(`Module ${item.name} marked NEEDS-HUMAN after max retries.`);
    }

    await stateManager.saveState(state);
    state.currentIndex++;
  }

  // Re-verification Sweeps Loop after queue is complete
  while (Date.now() - startTime < config.durationMs && state.sweepCount < config.maxSweeps) {
    state.sweepCount++;
    await stateManager.appendLog(`Starting re-verification sweep #${state.sweepCount}`);
    for (const item of state.queue) {
      if (item.status === "passed") {
        const modulePath = path.join("workload", `${item.name}.v`);
        const tbPath = path.join("testbenches", `${item.name}_tb.v`);
        const moduleCode = await import("node:fs/promises").then((fs) => fs.readFile(path.join(workspaceRoot, modulePath), "utf8"));
        const tbCode = await import("node:fs/promises").then((fs) => fs.readFile(path.join(workspaceRoot, tbPath), "utf8"));
        const result = await verifier.verifyTestbench(modulePath, tbPath, moduleCode, tbCode, config.mutationThreshold);
        await stateManager.appendLog(`Sweep re-verification for ${item.name}: kill rate ${(result.killRate * 100).toFixed(1)}%`);
      }
    }
    await stateManager.saveState(state);
    if (config.offline) break;
    const remainingMs = config.durationMs - (Date.now() - startTime);
    if (remainingMs <= 0) break;
    const sweepPauseMs = Math.min(remainingMs, Math.max(config.paceMs, 180_000));
    await stateManager.appendLog(`Sweep #${state.sweepCount} complete. Waiting ${Math.round(sweepPauseMs / 1000)}s before next sweep.`);
    await new Promise((resolve) => setTimeout(resolve, sweepPauseMs));
  }

  const runtimeMs = Date.now() - state.startTime;
  await writeMorningReport(workspaceRoot, state, runtimeMs);
  await stateManager.appendLog(`Night shift finished successfully. Total runtime: ${(runtimeMs / 1000).toFixed(1)}s`);
}

async function writeMorningReport(workspaceRoot: string, state: ShiftState, runtimeMs: number): Promise<void> {
  const reportPath = path.join(workspaceRoot, "runs", "morning-report.md");
  const passedCount = state.queue.filter((m) => m.status === "passed").length;
  const humanCount = state.queue.filter((m) => m.status === "needs-human").length;

  const lines = [
    `# Night Shift Verilog - Morning Report`,
    ``,
    `Generated at: ${new Date().toISOString()}`,
    `Total Runtime: ${(runtimeMs / 1000 / 60).toFixed(1)} minutes`,
    `Modules Passed: ${passedCount} / ${state.queue.length}`,
    `Needs Human: ${humanCount} / ${state.queue.length}`,
    ``,
    `## Module Summary`,
    ``,
    `| Module | Status | Attempts | Mutants Killed / Total | Kill Rate |`,
    `|---|---|---|---|---|`
  ];

  for (const m of state.queue) {
    lines.push(`| ${m.name} | ${m.status} | ${m.attempts} | ${m.mutantsKilled} / ${m.mutantsTotal} | ${(m.killRate * 100).toFixed(1)}% |`);
  }

  lines.push(``, `## Notes`, `- All accepted testbenches verified against original simulation and deterministic mutation kill threshold.`);

  await writeFile(reportPath, lines.join("\n"), "utf8");
}
