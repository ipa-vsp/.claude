---
name: code-simplify
description: Portable stand-in for Claude Code's built-in /simplify, for Codex, Antigravity (agy), Copilot and other agents. Reviews the current diff for reuse, needless code, efficiency and wrong-altitude changes, then applies the fixes. Quality only, not a bug hunt. Use when a working change should be tidied before commit or PR. In Claude Code, prefer the built-in /simplify.
---

# code-simplify

Same job as Claude Code's `/simplify`, written as a plain skill so every agent can run it
(`$code-simplify` in Codex, `/code-simplify` in agy and Copilot).

## When to use
- A change works (builds, tests pass) and you want the diff smaller and cleaner before commit/PR.

## When NOT to use
- To find bugs: run a review first (`/code-review` in Claude Code, `/ponytail-review`, or the
  `code-reviewer` agent). Simplify after the bugs are fixed.
- In Claude Code: use the built-in `/simplify`.
- On safety-critical paths, or on lifecycle/QoS/`declare_parameter` boilerplate the rules in
  `.claude/rules/` require. The rules win over "less code".

## Procedure
1. **Scope:** `git diff` (unstaged + staged) or `git diff <base>...HEAD`. Only touch lines in
   the diff, plus code the diff duplicates.
2. **Look for, in this order:**
   - **Reuse:** the diff re-implements something that already exists in the repo or the
     standard library. Search before you keep new helpers.
   - **Needless code:** unused params/options, single-use wrappers, speculative abstractions,
     dead branches, defensive checks for states that cannot happen, comments restating code.
   - **Efficiency:** repeated work in loops, N+1 lookups, copies of large data, allocations
     in hot/real-time paths.
   - **Altitude:** logic in the wrong layer (domain importing `rclpy`/`rclcpp`/`*_msgs`, I/O
     inside a use case, business rules in a node callback).
3. **Apply** each fix as a small edit. Keep behaviour identical: no new features, no renames
   outside the diff, no formatting churn.
4. **Verify:** re-run the build and the tests that cover the touched files
   (`colcon build --packages-select <pkg>` + `colcon test`, `cargo test`, `pytest`).
   If anything fails, revert that fix.
5. **Report:** one line per change, `path:line — what changed — why`, then what was run and
   the result. "Not run" is never "passed".
