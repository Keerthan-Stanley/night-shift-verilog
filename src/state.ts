import { readFile, writeFile } from "node:fs/promises";
import path from "node:path";
import { writeFileAtomicSync, readJsonFileOrQuarantine } from "@future-agi/omega-core";
import { existsSync } from "node:fs";

export interface ModuleRecord {
  readonly name: string;
  status: "pending" | "passed" | "needs-human";
  attempts: number;
  mutantsTotal: number;
  mutantsKilled: number;
  killRate: number;
  lastFeedback?: string;
}

export interface ShiftState {
  readonly queue: ModuleRecord[];
  currentIndex: number;
  sweepCount: number;
  startTime: number;
}

export class StateManager {
  private readonly statePath: string;
  private readonly logPath: string;

  constructor(workspaceRoot = process.cwd()) {
    this.statePath = path.join(workspaceRoot, "runs", "state.json");
    this.logPath = path.join(workspaceRoot, "runs", "shift.log");
  }

  async loadState(moduleNames: readonly string[]): Promise<ShiftState> {
    const existing = readJsonFileOrQuarantine(this.statePath) as ShiftState | undefined;
    if (existing && Array.isArray(existing.queue) && existing.queue.length > 0) {
      return existing;
    }

    const queue: ModuleRecord[] = moduleNames.map((name) => ({
      name,
      status: "pending",
      attempts: 0,
      mutantsTotal: 0,
      mutantsKilled: 0,
      killRate: 0
    }));

    const state: ShiftState = {
      queue,
      currentIndex: 0,
      sweepCount: 0,
      startTime: Date.now()
    };

    await this.saveState(state);
    return state;
  }

  async saveState(state: ShiftState): Promise<void> {
    writeFileAtomicSync(this.statePath, JSON.stringify(state, null, 2));
  }

  async appendLog(message: string): Promise<void> {
    const timestamp = new Date().toISOString();
    const line = `[${timestamp}] ${message}\n`;
    await writeFile(this.logPath, line, { flag: "a", encoding: "utf8" });
  }
}
