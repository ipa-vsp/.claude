---
name: debugging
description: Finds and fixes the root cause of a failure in any language or system by reproducing it, narrowing it down with evidence, and locking the fix in with a regression test. Use when something crashes, hangs, returns wrong results, is slow, fails only sometimes or only in CI, or when a first fix did not work.
---

# Debugging

Find the cause before you change the code. A fix that you cannot explain is a
guess, and it often hides the fault.

## Loop

1. **Reproduce.** Write down the exact command, input, version and output. Make it
   shorter and faster until it runs in seconds.
2. **Read the first error**, completely. Later errors are usually results of it.
3. **State what should happen** and where you know that it still does.
4. **Narrow.** Cut the distance between "known good" and "known bad" in half:
   - in time: `git bisect run <command>`
   - in space: check the value in the middle of the data flow
   - in input: remove half of the input
   - in environment: compare versions, variables and configuration with a system
     that works
5. **One hypothesis, one experiment.** Say what result would prove the hypothesis
   wrong, then run that. Change one thing at a time and undo it after.
6. **Explain** the chain from cause to symptom. If one step is "somehow", go on.
7. **Write a failing test**, then fix at the place where the wrong value or state is
   created, not where it hurts.
8. **Verify**: the test passes, the original command works, nearby tests pass, and
   your debug code is gone. Search for the same mistake elsewhere.

After three failed hypotheses, stop. Write down what is proven, and question an
assumption that you have not checked: is this the binary you built, the branch,
the configuration file, the machine?

## Pick the tool

| Symptom | First tool |
|---|---|
| Wrong result | Print or break at the midpoint; compare with a hand-calculated case |
| Worked before | `git bisect` |
| C or C++ crash, odd values | Build with `-fsanitize=address,undefined`; then `gdb -batch -ex run -ex bt --args <cmd>` |
| Data race, random hang in C or C++ | `-fsanitize=thread`; for a hang `gdb -p <pid> -batch -ex 'thread apply all bt'` |
| Python crash or hang | Full traceback; `python -X faulthandler`; `py-spy dump --pid <pid>` |
| Rust panic | `RUST_BACKTRACE=1`; Miri for `unsafe` code |
| Slow | Profile first: `perf`, `py-spy record`, `cargo flamegraph`, database query plan |
| Memory grows | Heap profile, or compare two snapshots |
| "Works on my machine" | Compare versions, locale, time zone, paths, CPU count, environment |
| Network or API | The raw request and response, not the client's summary |
| ROS 2 graph | The symptom table in `ros2-development`, references/operations.md |

## Failures that come and go

- Measure the rate first: run it 50 times and count. Without a rate you cannot show
  that a fix works. If it fails in 1 of 10 runs, 10 green runs prove little; 50
  green runs are good evidence.
- Common causes: race, order of tests, shared state, time and time zones, unseeded
  random numbers, iteration order, a resource that runs out.
- Raise the rate on purpose: more load, fewer CPUs, random order, a delay at the
  place you suspect.
- A retry, a longer timeout or a sleep is not a fix. Use a retry only for a cause
  outside your control, and log it.

## Do not

- Catch and ignore the error, lower the log level, or skip the test.
- Change several things and keep all of them because it now works.
- Say "fixed" without having run the command that failed.
- Test an idea on production data or on moving hardware. Use a copy, a recording or
  a simulation.

## Report

```text
Symptom:   <what was seen, exact command>
Cause:     <file:line, and why it leads to the symptom>
Evidence:  <the experiment that proves it>
Fix:       <what changed>
Test:      <name; failed before, passes now>
Not known: <anything still open>
```
