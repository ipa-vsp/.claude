# Prompt templates

Copy a block, fill the `<…>` fields, delete lines you don't need, and paste it as your
message. Every template has the same frame:

1. **Memory first and last.** Open with `rea-wiki-vault query` (what do we already know?) and
   close by recording the result in the vault (note, ADR, TEST, RUN, runbook). The vault keeps
   its own rules: SEEN / INFERRED / UNKNOWN, `repo@commit:path:line` citations, no secrets.
2. **Target → References → Skills → To-dos → Outcome.** *Outcome* is optional: keep it only
   when "done" isn't obvious from the to-dos.
3. **Mode and agents are explicit.** Say whether caveman / ponytail are on, and (in Claude
   Code) whether `uab` / `uat` sub-agents should run.

## Invocation per agent

The templates use Claude Code syntax. In another agent, swap the prefix:

| | Claude Code | Codex | agy | Copilot CLI |
|---|---|---|---|---|
| Repo skill | `/rea-wiki-vault` | `$rea-wiki-vault` | `/rea-wiki-vault` | `/rea-wiki-vault` |
| Plugin skill | `/caveman`, `/ponytail` | `$caveman`, `$ponytail` | `/caveman`, `/ponytail` | `/caveman`, `/ponytail:ponytail` |
| Simplify | `/simplify` | `$code-simplify` | `/code-simplify` | `/code-simplify` |
| Sub-agents | `uab` / `uat` in the message | — (use orchestration) | — | — |
| Model + effort | `claude --model opus --effort high` | `codex -m <model> -c model_reasoning_effort=high` | `agy --model <model> --effort high` | `copilot --model <model\|auto> --reasoning-effort high` |
| Vault access | `claude --add-dir ~/rea-wiki-vault` | `codex --sandbox workspace-write --add-dir ~/rea-wiki-vault` | `/add-dir ~/rea-wiki-vault` in the TUI | `copilot --add-dir ~/rea-wiki-vault` |

## When to turn on caveman / ponytail

| Situation | caveman | ponytail |
|---|---|---|
| Quick code / fix / test loop, context already known | **on** | `lite` or `full` |
| New feature where the agent tends to over-build | optional | **`full`** |
| Debugging (logs, hypotheses) | **on** | off |
| Design, ADR, docs, newsletter, explanations | **off** | off |
| Safety-critical / hardware / lifecycle & QoS boilerplate | off | **off** (rules win over "less code") |

## Model and effort by role

Effort levels: `low < medium < high < xhigh < max`. Use `max` only when you mean to pay for it.
Claude aliases: `fable`, `opus`, `sonnet`, `haiku`. Codex default here: `gpt-6.2-sol`, effort `medium`.

| Role | Model tier | Effort | Typical work |
|---|---|---|---|
| Coordinator / architect | top (`fable` / `opus`) | `high`–`xhigh` | Split work, design, decide, merge |
| Implementer | `opus` / `sonnet` (or Codex default) | `medium`–`high` | Feature code + tests |
| Mechanical editor | `sonnet` / `haiku` | `low` | Renames, formatting, 1–2 file edits |
| Locator / reader | `haiku` / `sonnet` | `low` | Find files, map a directory, summarise |
| Reviewer | `opus` | `high` | Bugs, security, design, tests |
| Hard debugging | `fable` / `opus` | `xhigh` | Intermittent, concurrency, timing faults |
| Writer | `opus` / `sonnet` | `medium` | Docs, newsletter, posts |

---

### T0 — Universal skeleton (any task)

```markdown
# TARGET: <one line: what I want, in plain words>

Host: <claude | codex | agy | copilot>    Model/effort: <opus / high>
Mode: caveman <on|off> · ponytail <off|lite|full>    Agents: <uab | uat | none>

## 0. Memory (start)
/rea-wiki-vault query "<target>: what do we already know, what was tried, what failed?"

## 1. References
- Workspace / package: <path>
- Files to read first: <path>, <path:line>
- Vault notes: <wiki/concepts/...>, <targets/<id>.md>
- Links / docs / papers: <url or file>
- Attachments / data: <folder path>

## 2. Skills to use
- <skill> : <why>
- <skill> : <why>

## 3. To-dos
- [ ] <step>
- [ ] <step>
- [ ] <step>

## 4. Outcome (only if needed)
- Deliverable: <file / PR / note / answer>
- Done when: <command that passes / check that holds>

## 5. Constraints
- Don't: <touch X, commit, push, run on hardware, install Y>

## 6. Memory (end)
/rea-wiki-vault <adr|test|debug|runbook|experiment|ingest> "<title>": record what changed and the evidence.
```

### T1 — Develop a feature (write code)

```markdown
# TARGET: Add <feature> to <package>

Host: claude    Model/effort: opus / high
Mode: caveman off · ponytail full    Agents: uab   (architect before, reviewer after)

## 0. Memory
/rea-wiki-vault query "<package> architecture, existing ports/use cases for <feature>"
/rea-wiki-vault graph <target>   (only if the code map is stale)

## 1. References
- Package: <src/<pkg>>
- Related code: <path:line>
- Interface / spec: <API, schema, message file, datasheet, issue URL>
- Vault notes: <wiki/features/...>

## 2. Skills
- clean-architecture : where the code belongs
- python-development | cpp-development | rust-patterns : language and its tests
- ros2-development, ros2-testing : only in ROS 2 projects

## 3. To-dos
- [ ] Design: smallest option first; interfaces and errors (uab-architect)
- [ ] Implement the logic without framework imports
- [ ] Implement the adapter (node, route, CLI)
- [ ] Unit tests for the logic, one integration test for the adapter
- [ ] Build and test: <project command>
- [ ] Review (uab-reviewer), then /simplify, then test again

## 4. Outcome
- Done when: build + tests pass; blocking findings fixed

## 5. Constraints
- Don't commit/push; don't edit <other packages>

## 6. Memory
/rea-wiki-vault adr "<feature> design"   and/or   /rea-wiki-vault trace "<feature flow>"
```

### T2 — Debug / fix a bug

```markdown
# TARGET: Fix <symptom> in <component>

Host: claude    Model/effort: opus / xhigh
Mode: caveman on · ponytail off    Agents: uab (uat-diagnoser for pasted logs)

## 0. Memory
/rea-wiki-vault query "<symptom> <component>: known bugs, past fixes"
/rea-wiki-vault debug "<symptom>"   (opens the BUG note + hypotheses)

## 1. References
- Repro command: <ros2 launch ... / pytest ... / cargo test ...>
- Log / trace / bag: <~/.ros/log/... | path/to/bag>
- Suspect code: <path:line>
- Environment: <versions, commit, machine; for robots: real or simulated>

## 2. Skills
- debugging : reproduce, narrow, prove the cause, then fix
- the language or ROS 2 skill for the project

## 3. To-dos
- [ ] Reproduce; record the exact command and output
- [ ] Rank hypotheses; test each with one cheap experiment
- [ ] Write a failing test that shows the bug
- [ ] Minimal fix; test passes; nearby tests still pass

## 4. Outcome
- Done when: <repro command> no longer shows <symptom>; regression test added

## 5. Constraints
- Sim / bag / vcan only. Ask before any hardware command.

## 6. Memory
/rea-wiki-vault debug "<symptom>": root cause (SEEN), fix commit, test name
```

### T3 — Test (write tests, or run & verify the live system)

```markdown
# TARGET: <Write tests for <module>> | <Verify <behaviour> on the running system>

Host: claude    Model/effort: sonnet / medium
Mode: caveman on · ponytail lite    Agents: uat   (operator → diagnoser → fixer → operator)

## 0. Memory
/rea-wiki-vault query "<module>: existing tests, known flaky tests, test ladder"

## 1. References
- Code under test: <path>
- Run command (uat): <./app --port 8080 | ros2 launch <pkg> <file>.launch.py>
- Input to send (uat): <curl ... | arguments | ros2 action send_goal ...>
- Real hardware or real data involved? <no | yes: what>
- Expected behaviour / spec: <link or note>

## 2. Skills
- python-development | cpp-development | rust-testing : framework specifics
- ros2-testing : node and launch tests

## 3. To-dos
- [ ] List cases: nominal, edge, error contract
- [ ] Write tests (no fixed sleeps); see each one fail once
- [ ] Run: <test command>; check that the count is not zero
- [ ] (uat) start → drive → diagnose → fix; stop when it passes

## 4. Outcome
- Done when: all listed cases pass; "not run" is reported as not run

## 6. Memory
/rea-wiki-vault test "<scenario>": commands, results, coverage gaps
```

### T4 — Documentation (README, ADR, runbook, design doc)

```markdown
# TARGET: Write <doc type> for <subject>

Host: claude    Model/effort: opus / medium
Mode: caveman OFF · ponytail off    Agents: none

## 0. Memory
/rea-wiki-vault query "<subject>: existing notes, decisions, runbooks"

## 1. References
- Source of truth: <code path, config, commands>
- Existing docs to update (not duplicate): <path>
- Audience: <new team member | reviewer | operator>

## 2. Skills
- doc-coauthoring : blueprint (ADR, RFC, SOP, post-mortem ...) + cold-reader test
- ste : only for safety procedures / runbooks (/ste)
- humanizer : final pass on prose (never on commands or quoted values)

## 3. To-dos
- [ ] Outline first; agree it before writing
- [ ] Write section by section; every command copy-pasteable and checked
- [ ] Cold-reader check: can <audience> follow it without asking?

## 4. Outcome (only if needed)
- Deliverable: <path/to/doc.md> (+ .docx export if asked)

## 6. Memory
/rea-wiki-vault <adr|runbook> "<title>"   (link the doc; don't copy it into the vault)
```

### T5 — Research / ingest (paper, website, repo, datasheet)

```markdown
# TARGET: Understand <topic> and decide <question>

Host: claude    Model/effort: opus / high
Mode: caveman off · ponytail off    Agents: none (or T8 to fan out)

## 0. Memory
/rea-wiki-vault query "<topic>"
/rea-wiki-vault ingest <url | file>   (one per source; keeps the immutable copy + hash)

## 1. References
- Sources: <url>, <pdf path>, <repo@commit>
- Related vault concepts: <wiki/concepts/...>

## 2. Skills
- graphify : map an unfamiliar codebase
- anthropic-skills:deep-research : multi-source comparison

## 3. To-dos
- [ ] Ingest each source; note claims with page/section
- [ ] Compare options in a table: <criteria>
- [ ] Recommend one, with what would change the answer

## 4. Outcome
- Deliverable: wiki/analyses/<question>.md with a clear recommendation

## 6. Memory
/rea-wiki-vault query is now answerable; update the concept hub
```

### T6 — Review, simplify & prepare a PR

```markdown
# TARGET: Get <branch / PR #> ready to merge

Host: claude    Model/effort: opus / high
Mode: caveman off · ponytail off    Agents: uab   (uab-reviewer before the PR)

## 0. Memory
/rea-wiki-vault query "<feature>: related ADRs and tests"

## 1. References
- Branch / PR: <name or #>
- Base: <main>
- Linked issue / spec: <url>

## 2. Skills
- /code-review : bugs first
- /simplify (Claude) | code-simplify (others) : tidy after bugs are fixed
- ponytail:ponytail-review : over-engineering check (optional)
- caveman:caveman-commit : commit message

## 3. To-dos
- [ ] /code-review → fix blocking findings
- [ ] /simplify → re-run build + tests
- [ ] uab-reviewer (and uab-safety-reviewer for hardware) → fix
- [ ] PR description: what, why, how tested

## 4. Outcome
- Done when: review clean, tests green; I open/merge the PR myself

## 6. Memory
/rea-wiki-vault adr | test : link the PR and final test results
```

### T7 — Writing (newsletter issue, LinkedIn post, paper)

```markdown
# TARGET: Write <newsletter section | LinkedIn post | paper section> about <topic>

Host: claude    Model/effort: opus / medium
Mode: caveman OFF · ponytail off    Agents: none

## 0. Memory
/rea-wiki-vault query "<topic>: facts, numbers, sources we already verified"

## 1. References
- Source material: <folder: ./2026-11-05/>, <notes>, <transcript>
- Past issues for tone: <path>
- Images / slides: <Folie2.PNG>, <Slide1.JPG>
- Links to cite: <url>

## 2. Skills
- linkedin-post : posts, pinned/first comment, score
- doc-coauthoring : longer newsletter pieces
- humanizer : final pass (facts, names, numbers untouched)

## 3. To-dos
- [ ] Outline / hook options (2–3), pick one
- [ ] Draft; every claim traceable to a source
- [ ] Score / cold read; trim

## 4. Outcome (only if needed)
- Length: <~N words>; audience: <ROS-Industrial community>; CTA: <link>

## 6. Memory
/rea-wiki-vault ingest <final text or link> (only if it should be findable later)
```

### T8 — Orchestration: fan out to child agents

Uses the `orchestration` skill (Orca workers in their own worktrees). The main session is
the coordinator: it splits the work, dispatches, waits, reviews and merges.

```markdown
# TARGET: <overall goal>
/orchestration

Coordinator: claude · model fable/opus · effort high
Mode: caveman on for workers · off for the final report

## 0. Memory (coordinator only)
/rea-wiki-vault query "<goal>"   → pass the relevant notes to each worker

## 1. Shared references
- Repo: <path>   Base branch: <main>
- Spec / issue: <url>
- Rules every worker follows: .claude/rules/, AGENTS.md

## 2. Child agents
| # | Worker | Agent | Model | Effort | Worktree / branch | Task | Skills | Returns |
|---|--------|-------|-------|--------|-------------------|------|--------|---------|
| 1 | design | claude | opus | high | — (read-only) | Ports + message types | clean-architecture, rust-architecture | design note |
| 2 | impl-a | codex | <codex default> | medium | wt/<feat>-a | <module A> + tests | $python-development | diff + test log |
| 3 | impl-b | claude | sonnet | medium | wt/<feat>-b | <module B> + tests | cpp-development | diff + test log |
| 4 | docs | agy | <model> | low | wt/<feat>-docs | README + runbook | doc-coauthoring | doc diff |
| 5 | review | copilot | <model or auto> | high | — (read-only) | Review 2+3 | /code-simplify | findings |

## 3. Order / dependencies
- 1 → (2 ∥ 3 ∥ 4) → 5 → coordinator merges

## 4. Gates (ask me before)
- Merging into <base>; anything touching hardware; installing packages

## 5. Outcome
- One merged branch, all tests green, one summary with each worker's result

## 6. Memory (coordinator)
/rea-wiki-vault adr "<goal>" + test note with the final commands and results
```

### T9 — Experiment / RL training run

```markdown
# TARGET: Train / evaluate <policy> on <task> to answer <question>

Host: claude    Model/effort: opus / high
Mode: caveman on · ponytail lite    Agents: uab (uab-ml-debugger on crash)

## 0. Memory
/rea-wiki-vault query "<task>: previous runs, seeds, baselines, failures"

## 1. References
- Env / task: <Isaac-...> (suffixless task name)
- Config: <path/to/cfg.py>
- Baseline run: <wiki/runs/...>
- Hardware budget: <GPU, hours>

## 2. Skills
- isaaclab (→ create-environments | train-rl-agents | debug-rl-training)
- pytorch-patterns
- robotics-planning-benchmark : if comparing planners / IK

## 3. To-dos
- [ ] Smoke test (few iterations, 1 env) before the real run
- [ ] Ask me before the long run (cost)
- [ ] Evaluate on held-out seeds; compare to baseline

## 4. Outcome
- Metric: <success rate / return> vs baseline <x>, seeds <list>

## 6. Memory
/rea-wiki-vault experiment "<run name>": seeds, versions, metrics, checkpoint path (not the file)
```
