---
paths:
  - "**/test/**"
  - "**/tests/**"
  - "**/test_*"
  - "**/*_test.*"
  - "**/*.test.*"
  - "**/*.spec.*"
  - "**/conftest.py"
---

# Testing rules

- Test behaviour through the public interface. One reason to fail per test, and a name that says
  what must be true.
- Wait for a condition with a deadline. Never use a fixed sleep to synchronise.
- No real network, clock, shared temporary path, fixed port or unseeded random number in a unit
  test.
- See a new test fail once before you trust it.
- Never skip a test, weaken an assertion or widen a tolerance to get green. If the expected value
  changes on purpose, say why.
- Compare floats with a tolerance that has a reason. Compare rotations as rotations, not
  component by component.
- Check that the number of tests that ran is not zero.
