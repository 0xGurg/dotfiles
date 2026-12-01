import { Plugin } from "@opencode/plugin"
import { spawn } from "node:child_process"

// RTK OpenCode plugin — rewrites commands to use rtk for token savings.
// Requires: rtk >= 0.23.0 in PATH.
//
// This is a thin delegating plugin: all rewrite logic lives in `rtk rewrite`,
// which is the single source of truth (src/discover/registry.rs).
// To add or change rewrite rules, edit the Rust registry — not this file.
//
// V2 plugin entrypoint (ported from the V1 `@opencode-ai/plugin` shape).
//
// Exit-code contract of `rtk rewrite` (verified against rtk 0.51.0):
//   3 → rewritten command printed on stdout (help text claims 0; actual is 3)
//   1 → no RTK equivalent, no output
// Anything else, plus timeout/signal/spawn-error/overflow, fails closed and
// the original command is used unchanged.

const DEFAULT_TIMEOUT_MS = 10_000
const MAX_TIMEOUT_MS = 60_000
// Rewritten commands are single argv lines; 8 KiB is far above any real
// rewrite and bounds how much we buffer from a misbehaving binary.
const MAX_STDOUT_BYTES = 8 * 1024

// Verified success codes for `rtk rewrite` (see contract above).
const REWRITE_SUCCESS_CODES: ReadonlySet<number> = new Set([0, 3])

interface RunResult {
  /** Clean exit: no spawn error, no signal, no timeout, stdout under cap. */
  ok: boolean
  code: number | null
  stdout: string
}

// Spawn without a shell: the command string is passed as a single argv entry,
// never interpolated, and stdout/stderr are never echoed to the console.
// A run is only `ok` if the process exited on its own, was not signaled or
// timed out, and stdout stayed within MAX_STDOUT_BYTES — partial or oversized
// output is never trusted by the caller.
function run(file: string, args: string[], timeoutMs: number): Promise<RunResult> {
  return new Promise((resolve) => {
    let settled = false
    let errored = false
    let timedOut = false
    let overflow = false
    const done = (result: RunResult) => {
      if (settled) return
      settled = true
      resolve(result)
    }

    let child: ReturnType<typeof spawn>
    try {
      child = spawn(file, args, { stdio: ["ignore", "pipe", "ignore"], timeout: timeoutMs })
    } catch {
      done({ ok: false, code: null, stdout: "" })
      return
    }

    const timer = setTimeout(() => {
      timedOut = true
      child.kill("SIGKILL")
    }, timeoutMs)

    let bytes = 0
    const chunks: Buffer[] = []
    child.stdout?.on("data", (chunk: Buffer) => {
      if (overflow) return
      bytes += chunk.length
      if (bytes > MAX_STDOUT_BYTES) {
        overflow = true
        chunks.length = 0 // discard partial/oversized capture entirely
        return
      }
      chunks.push(chunk)
    })
    // ENOENT (e.g. rtk missing from PATH) settles as not-ok with empty stdout.
    child.on("error", () => {
      errored = true
      clearTimeout(timer)
      done({ ok: false, code: null, stdout: "" })
    })
    child.on("close", (code, signal) => {
      clearTimeout(timer)
      const ok = !errored && !timedOut && !overflow && signal === null && code !== null
      done({ ok, code, stdout: ok ? Buffer.concat(chunks).toString("utf8") : "" })
    })
  })
}

function timeoutMsFromOptions(options: Record<string, unknown>): number {
  const raw = options["timeoutMs"]
  if (typeof raw !== "number" || !Number.isFinite(raw)) return DEFAULT_TIMEOUT_MS
  return Math.min(Math.max(Math.trunc(raw), 1), MAX_TIMEOUT_MS)
}

export default Plugin.define({
  id: "rtk",
  async setup(ctx) {
    const timeoutMs = timeoutMsFromOptions(ctx.options)

    const probe = await run("which", ["rtk"], timeoutMs)
    if (!(probe.ok && probe.code === 0 && probe.stdout.trim())) {
      console.warn("[rtk] rtk binary not found in PATH — plugin disabled")
      return
    }

    await ctx.tool.hook("execute.before", async (event) => {
      const tool = String(event.tool ?? "").toLowerCase()
      if (tool !== "bash" && tool !== "shell") return

      const args = event.input
      if (!args || typeof args !== "object") return

      const command = (args as Record<string, unknown>).command
      if (typeof command !== "string" || !command) return

      const result = await run("rtk", ["rewrite", command], timeoutMs)
      // Fail closed: only a clean run with a verified success code applies.
      if (!result.ok || result.code === null || !REWRITE_SUCCESS_CODES.has(result.code)) return

      const rewritten = result.stdout.trim()
      if (rewritten && rewritten !== command) {
        ;(args as Record<string, unknown>).command = rewritten
      }
      // No RTK equivalent (exit 1) — pass through unchanged
    })
  },
})
