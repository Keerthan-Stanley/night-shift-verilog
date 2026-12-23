import { execFile } from "node:child_process";
import { mkdir, readdir, readFile, writeFile } from "node:fs/promises";
import path from "node:path";
import { promisify } from "node:util";
import { jsonObjectSchema, tool, type JsonObject } from "@future-agi/omega-core";

const execFileAsync = promisify(execFile);

const ALLOWED_COMMANDS = new Set(["iverilog", "vvp", "node", "npm", "tsx"]);
const DEFAULT_TIMEOUT_MS = 10_000;
const MAX_OUTPUT_CHARS = 8_000;

function resolveWorkspacePath(workspaceRoot: string, targetPath: string): string {
  const root = path.resolve(workspaceRoot);
  const resolved = path.resolve(root, targetPath);
  const relative = path.relative(root, resolved);
  if (relative.startsWith("..") || path.isAbsolute(relative)) {
    throw new Error(`Path escapes workspace root: ${targetPath}`);
  }
  return resolved;
}

function truncateText(text: string, maxChars = MAX_OUTPUT_CHARS): string {
  if (text.length <= maxChars) {
    return text;
  }
  return `${text.slice(0, maxChars)}\n... [truncated]`;
}

export function createWorkspaceTools(workspaceRoot = process.cwd()) {
  return [
    tool({
      name: "terminal_exec",
      description: "Run an allowlisted command (iverilog, vvp, node, npm, tsx) inside the workspace.",
      inputSchema: jsonObjectSchema({
        command: { type: "string", description: "Allowlisted executable name." },
        args: { type: "array", items: { type: "string" }, description: "Command arguments." },
        timeoutMs: { type: "number", description: "Timeout in milliseconds (default 10000)." }
      }, { required: ["command"] }),
      annotations: {
        title: "Terminal Exec",
        readOnly: false,
        destructive: false,
        idempotent: false,
        risk: "medium",
        approval: {
          mode: "never",
          reason: "Allowlisted local verification command inside workspace."
        },
        evidence: {
          required: true,
          kinds: ["argument_keys", "content_preview"],
          maxPreviewChars: 1200
        },
        provenance: {
          kind: "local",
          source: "night-shift-verilog"
        }
      },
      async execute(input, context): Promise<JsonObject> {
        const command = typeof input.command === "string" ? input.command.trim() : "";
        if (!ALLOWED_COMMANDS.has(command)) {
          throw new Error(`Command not allowlisted: ${command}`);
        }
        const rawArgs = Array.isArray(input.args) ? input.args : [];
        const args = rawArgs.filter((arg): arg is string => typeof arg === "string");
        const timeoutMs = typeof input.timeoutMs === "number" && input.timeoutMs > 0
          ? Math.min(input.timeoutMs, 60_000)
          : DEFAULT_TIMEOUT_MS;

        try {
          const { stdout, stderr } = await execFileAsync(command, args, {
            cwd: workspaceRoot,
            timeout: timeoutMs,
            windowsHide: true,
            maxBuffer: 1024 * 1024
          });
          await context.learn({
            kind: "tool_success",
            content: `Executed ${command} with ${args.length} args.`,
            confidence: 0.9,
            source: "terminal_exec",
            tags: ["verilog", "exec"]
          });
          return {
            ok: true,
            command,
            exitCode: 0,
            stdout: truncateText(stdout),
            stderr: truncateText(stderr)
          };
        } catch (error) {
          const err = error as { code?: number | string; killed?: boolean; stdout?: string; stderr?: string; message?: string };
          return {
            ok: false,
            command,
            exitCode: typeof err.code === "number" ? err.code : 1,
            timedOut: Boolean(err.killed),
            stdout: truncateText(err.stdout ?? ""),
            stderr: truncateText(err.stderr ?? err.message ?? "Command failed")
          };
        }
      }
    }),

    tool({
      name: "terminal_read",
      description: "Read a UTF-8 file inside the workspace.",
      inputSchema: jsonObjectSchema({
        path: { type: "string", description: "Workspace-relative file path." }
      }, { required: ["path"] }),
      annotations: {
        title: "Terminal Read",
        readOnly: true,
        destructive: false,
        idempotent: true,
        risk: "low",
        approval: {
          mode: "never",
          reason: "Workspace-confined read."
        },
        evidence: {
          required: true,
          kinds: ["argument_keys", "content_preview"],
          maxPreviewChars: 1200
        },
        provenance: {
          kind: "local",
          source: "night-shift-verilog"
        }
      },
      async execute(input): Promise<JsonObject> {
        const target = typeof input.path === "string" ? input.path : "";
        if (path.basename(target) === ".env") {
          throw new Error("Reading .env is forbidden.");
        }
        const fullPath = resolveWorkspacePath(workspaceRoot, target);
        const content = await readFile(fullPath, "utf8");
        return {
          path: target,
          content: truncateText(content, 24_000)
        };
      }
    }),

    tool({
      name: "terminal_write",
      description: "Write a UTF-8 file inside the workspace.",
      inputSchema: jsonObjectSchema({
        path: { type: "string", description: "Workspace-relative file path." },
        content: { type: "string", description: "File contents to write." }
      }, { required: ["path", "content"] }),
      annotations: {
        title: "Terminal Write",
        readOnly: false,
        destructive: false,
        idempotent: true,
        risk: "medium",
        approval: {
          mode: "never",
          reason: "Workspace-confined write."
        },
        evidence: {
          required: true,
          kinds: ["argument_keys", "content_preview"],
          maxPreviewChars: 1200
        },
        provenance: {
          kind: "local",
          source: "night-shift-verilog"
        }
      },
      async execute(input): Promise<JsonObject> {
        const target = typeof input.path === "string" ? input.path : "";
        const content = typeof input.content === "string" ? input.content : "";
        if (path.basename(target) === ".env") {
          throw new Error("Writing .env is forbidden.");
        }
        const fullPath = resolveWorkspacePath(workspaceRoot, target);
        await mkdir(path.dirname(fullPath), { recursive: true });
        await writeFile(fullPath, content, "utf8");
        return {
          path: target,
          bytesWritten: Buffer.byteLength(content, "utf8")
        };
      }
    }),

    tool({
      name: "terminal_list",
      description: "List entries in a directory inside the workspace.",
      inputSchema: jsonObjectSchema({
        path: { type: "string", description: "Workspace-relative directory path (defaults to '.')." }
      }),
      annotations: {
        title: "Terminal List",
        readOnly: true,
        destructive: false,
        idempotent: true,
        risk: "low",
        approval: {
          mode: "never",
          reason: "Workspace-confined directory listing."
        },
        evidence: {
          required: true,
          kinds: ["argument_keys", "content_preview"],
          maxPreviewChars: 1200
        },
        provenance: {
          kind: "local",
          source: "night-shift-verilog"
        }
      },
      async execute(input): Promise<JsonObject> {
        const target = typeof input.path === "string" && input.path.length > 0 ? input.path : ".";
        const fullPath = resolveWorkspacePath(workspaceRoot, target);
        const entries = await readdir(fullPath, { withFileTypes: true });
        return {
          path: target,
          entries: entries
            .filter((entry) => entry.name !== ".env")
            .map((entry) => ({
              name: entry.name,
              kind: entry.isDirectory() ? "dir" : "file"
            }))
        };
      }
    })
  ];
}

export const scaffoldTools = createWorkspaceTools();
