import test from "node:test";
import assert from "node:assert";
import { StateManager } from "../src/state.js";
import { Verifier, DETERMINISTIC_MUTATORS } from "../src/verifier.js";
import { existsSync, rmSync } from "node:fs";
import path from "node:path";

test("StateManager atomic checkpoint save and load", async () => {
  const testRoot = path.join(process.cwd(), "runs", "test_workspace");
  rmSync(testRoot, { recursive: true, force: true });
  const manager = new StateManager(testRoot);

  const state = await manager.loadState(["counter", "alu"]);
  assert.strictEqual(state.queue.length, 2);
  assert.strictEqual(state.queue[0].name, "counter");
  assert.strictEqual(state.queue[0].status, "pending");

  state.queue[0].status = "passed";
  await manager.saveState(state);

  const reloaded = await manager.loadState(["counter", "alu"]);
  assert.strictEqual(reloaded.queue[0].status, "passed");

  rmSync(testRoot, { recursive: true, force: true });
});

test("Deterministic mutator applies transformations", () => {
  const source = "assign zero = (count == 4'd0);";
  const mutator = DETERMINISTIC_MUTATORS[0];
  const mutated = mutator.transform(source);
  assert.strictEqual(mutated, "assign zero = (count != 4'd0);");
});

test("Verifier detects invalid module compilation or testbench", async () => {
  const verifier = new Verifier(process.cwd(), 5000);
  const result = await verifier.verifyTestbench(
    "workload/counter.v",
    "workload/counter.v", // passing invalid testbench (module itself has no $finish)
    "module counter;",
    "module counter;"
  );
  assert.strictEqual(result.success, false);
});
