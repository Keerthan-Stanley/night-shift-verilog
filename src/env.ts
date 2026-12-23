import { existsSync } from "node:fs";
import path from "node:path";

export const DEFAULT_OMEGA_MODEL = "google:gemini-3.8-flash";
export const DEFAULT_SHIFT_DURATION_MS = 6.5 * 60 * 60 * 1000;
export const DEFAULT_MUTATION_THRESHOLD = 0.5;
export const DEFAULT_SIM_TIMEOUT_MS = 10_000;

export interface ShiftRuntimeConfig {
  readonly model: string;
  readonly apiKey: string | undefined;
  readonly offline: boolean;
  readonly durationMs: number;
  readonly mutationThreshold: number;
  readonly simTimeoutMs: number;
  readonly maxRetries: number;
  readonly paceMs: number;
  readonly maxSweeps: number;
}

export function loadDotEnvIfPresent(workspaceRoot = process.cwd()): void {
  const envPath = path.join(workspaceRoot, ".env");
  if (existsSync(envPath) && typeof process.loadEnvFile === "function") {
    process.loadEnvFile(envPath);
  }
}

export function readShiftConfig(overrides: Partial<ShiftRuntimeConfig> = {}): ShiftRuntimeConfig {
  loadDotEnvIfPresent();
  const model = process.env.OMEGA_MODEL?.trim() || DEFAULT_OMEGA_MODEL;
  const apiKey = process.env.GEMINI_API_KEY?.trim() || undefined;
  const offline = overrides.offline ?? !apiKey;

  const envDurationHours = Number(process.env.SHIFT_DURATION_HOURS);
  const durationMs = overrides.durationMs
    ?? (Number.isFinite(envDurationHours) && envDurationHours > 0
      ? envDurationHours * 60 * 60 * 1000
      : DEFAULT_SHIFT_DURATION_MS);

  const envThreshold = Number(process.env.MUTATION_THRESHOLD);
  const mutationThreshold = overrides.mutationThreshold
    ?? (Number.isFinite(envThreshold) && envThreshold > 0 && envThreshold <= 1
      ? envThreshold
      : DEFAULT_MUTATION_THRESHOLD);

  const envSimTimeout = Number(process.env.SIM_TIMEOUT_MS);
  const simTimeoutMs = overrides.simTimeoutMs
    ?? (Number.isFinite(envSimTimeout) && envSimTimeout > 0
      ? envSimTimeout
      : DEFAULT_SIM_TIMEOUT_MS);

  const maxRetries = overrides.maxRetries ?? 2;
  const paceMs = overrides.paceMs ?? (offline ? 50 : 1500);
  const maxSweeps = overrides.maxSweeps ?? (offline ? 1 : Number.POSITIVE_INFINITY);

  return {
    model,
    apiKey,
    offline,
    durationMs,
    mutationThreshold,
    simTimeoutMs,
    maxRetries,
    paceMs,
    maxSweeps
  };
}
