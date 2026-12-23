import { execFile } from "node:child_process";
import { mkdir, writeFile } from "node:fs/promises";
import path from "node:path";
import { promisify } from "node:util";

const execFileAsync = promisify(execFile);

export interface MutantSpec {
  readonly id: string;
  readonly description: string;
  readonly transform: (src: string) => string;
}

export const DETERMINISTIC_MUTATORS: readonly MutantSpec[] = [
  {
    id: "eq_neq",
    description: "Flip == to !=",
    transform: (src) => src.replace(/==/g, "!=")
  },
  {
    id: "add_sub",
    description: "Swap + and -",
    transform: (src) => src.replace(/\+/g, "__TEMP_PLUS__").replace(/-/g, "+").replace(/__TEMP_PLUS__/g, "-")
  },
  {
    id: "invert_cond",
    description: "Invert if condition negation or check",
    transform: (src) => src.replace(/if\s*\(/g, "if (!(") + src.replace(/if\s*\(!\((.*?)\)\)/g, "if ($1)") // simplified replacement
  },
  {
    id: "change_constant",
    description: "Change binary/decimal constants",
    transform: (src) => src.replace(/1'b1/g, "1'b0").replace(/3'd0/g, "3'd7")
  }
];

export interface VerifyResult {
  readonly success: boolean;
  readonly compilePassed: boolean;
  readonly originalPassed: boolean;
  readonly mutantsTotal: number;
  readonly mutantsKilled: number;
  readonly killRate: number;
  readonly feedback: string;
}

export class Verifier {
  constructor(private readonly workspaceRoot = process.cwd(), private readonly timeoutMs = 10_000) {}

  async runSimulation(modulePath: string, tbPath: string, outBinary: string): Promise<{ ok: boolean; passed: boolean; output: string }> {
    const fullModule = path.resolve(this.workspaceRoot, modulePath);
    const fullTb = path.resolve(this.workspaceRoot, tbPath);
    const fullBin = path.resolve(this.workspaceRoot, outBinary);

    try {
      // Compile with iverilog
      await execFileAsync("iverilog", ["-g2001", "-o", fullBin, fullModule, fullTb], {
        cwd: this.workspaceRoot,
        timeout: this.timeoutMs,
        windowsHide: true
      });
    } catch (err: unknown) {
      const error = err as { stderr?: string; message?: string };
      return { ok: false, passed: false, output: error.stderr ?? error.message ?? "Compile failed" };
    }

    try {
      // Run with vvp
      const { stdout, stderr } = await execFileAsync("vvp", [fullBin], {
        cwd: this.workspaceRoot,
        timeout: this.timeoutMs,
        windowsHide: true
      });
      const combined = `${stdout}\n${stderr}`;
      const passed = combined.includes("PASS") && !combined.includes("FAIL");
      return { ok: true, passed, output: combined };
    } catch (err: unknown) {
      const error = err as { stderr?: string; stdout?: string; message?: string; killed?: boolean };
      const msg = error.killed ? "Simulation timed out" : (error.stderr ?? error.stdout ?? error.message ?? "Simulation failed");
      return { ok: true, passed: false, output: msg };
    }
  }

  async verifyTestbench(modulePath: string, tbPath: string, moduleCode: string, tbCode: string, minKillRate = 0.5): Promise<VerifyResult> {
    const tempDir = path.join(this.workspaceRoot, "runs", "work");
    await mkdir(tempDir, { recursive: true });
    const timestamp = Date.now();
    const binPath = path.join("runs", "work", `sim_${timestamp}.vvp`);

    // 1. Check original compilation and execution
    const origResult = await this.runSimulation(modulePath, tbPath, binPath);
    if (!origResult.ok || !origResult.passed) {
      return {
        success: false,
        compilePassed: origResult.ok,
        originalPassed: origResult.passed,
        mutantsTotal: 0,
        mutantsKilled: 0,
        killRate: 0,
        feedback: `Original testbench failed or failed to compile. Output:\n${origResult.output}`
      };
    }

    // 2. Generate and test mutants
    let killedCount = 0;
    let testedCount = 0;
    const feedbackLines: string[] = [];

    for (let i = 0; i < DETERMINISTIC_MUTATORS.length; i++) {
      const mutator = DETERMINISTIC_MUTATORS[i];
      const mutantCode = mutator.transform(moduleCode);
      if (mutantCode === moduleCode) {
        continue; // Mutator did not change code
      }

      testedCount++;
      const mutantModPath = path.join("runs", "work", `mutant_${timestamp}_${i}.v`);
      const mutantBinPath = path.join("runs", "work", `mutant_${timestamp}_${i}.vvp`);
      await writeFile(path.join(this.workspaceRoot, mutantModPath), mutantCode, "utf8");

      const mutResult = await this.runSimulation(mutantModPath, tbPath, mutantBinPath);
      // A mutant is killed if compilation fails or if the testbench fails (reports FAIL or doesn't pass)
      const killed = !mutResult.ok || !mutResult.passed;
      if (killed) {
        killedCount++;
      } else {
        feedbackLines.push(`Mutant ${mutator.id} survived (testbench still passed on mutant).`);
      }
    }

    const killRate = testedCount > 0 ? killedCount / testedCount : 1.0;
    const success = killRate >= minKillRate;

    return {
      success,
      compilePassed: true,
      originalPassed: true,
      mutantsTotal: testedCount,
      mutantsKilled: killedCount,
      killRate,
      feedback: success ? "Mutation verification passed." : `Mutation kill rate ${(killRate * 100).toFixed(1)}% is below threshold ${(minKillRate * 100).toFixed(1)}%. Surviving mutants:\n${feedbackLines.join("\n")}`
    };
  }
}
