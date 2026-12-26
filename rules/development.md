# Development rules (every project)

- **The project wins.** Follow its style, tools, versions and structure over any skill here.
  Read a neighbouring file before you write a new one.
- **Smallest change that solves the task.** No extra features, options, layers or files. No
  unrelated refactoring in the same change.
- **Decisions do not depend on frameworks or I/O.** Domain code imports no ROS, web, database or
  device package. See the `clean-architecture` skill for how much structure is enough.
- **Check input once, at the edge**: files, network, users, sensors. Handle each error or pass it
  on with its cause; never swallow it.
- **Units and frames are visible** in the type, name or doc comment. SI units unless the project
  says otherwise.
- **Check an API before you use it**, in the installed version, not from memory.
- **Proof before "done".** Run the build and the tests that cover the change, and report the
  command and the result. Say plainly what you did not run.
- **A bug fix starts with a test that fails.** Fix the cause, not the symptom.
- **Ask first** before you: move real hardware, touch production data, delete what you did not
  create, install system packages, add a large dependency, start a long or paid run, or publish
  anything.
- **No secrets** in code, logs, commits or prompts.
