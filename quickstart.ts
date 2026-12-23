#!/usr/bin/env node
import { readShiftConfig } from "./src/env.js";
import { runShift } from "./src/shift.js";

async function main() {
  const isOffline = process.argv.includes("--dry-run") || process.argv.includes("--offline");
  const config = readShiftConfig({ offline: isOffline });
  console.log(`[Night Shift Verilog] Starting shift runner. Model: ${config.model}, Offline: ${config.offline}`);
  await runShift(config);
  console.log("[Night Shift Verilog] Shift completed successfully. Morning report generated in runs/morning-report.md.");
}

main().catch((err) => {
  console.error("[Night Shift Verilog] Fatal error:", err);
  process.exit(1);
});
