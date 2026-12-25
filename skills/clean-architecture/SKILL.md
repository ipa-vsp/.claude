---
name: clean-architecture
description: Structures code so that business or domain rules do not depend on frameworks, I/O or hardware, in any language. Covers layers, dependency direction, ports and adapters, composition roots, and when not to add a layer. Use when starting a module or service, deciding where code belongs, untangling a class that mixes logic with ROS, web, database or device calls, making code testable without its environment, or reviewing a design.
---

# Clean Architecture

One rule matters most: **source dependencies point inward**. Code that decides
does not know the code that talks to the outside.

```text
main / composition root      creates objects and connects them
  adapters                   ROS 2, HTTP, SQL, files, devices, CLI, UI
    application              one use case: load, decide, store, report
      domain                 rules, values, invariants; only the standard library
```

| Layer | May import | Never |
|---|---|---|
| Domain | Standard library, small maths library | Framework, I/O, clock, random source, logger setup |
| Application | Domain, ports that it defines itself | A concrete adapter |
| Adapters | Application, domain, framework | Another adapter's internals |
| Composition root | Everything | Decisions |

## How much structure

Start with the least that keeps the rule. Add a layer when it pays for itself.

| Situation | Enough |
|---|---|
| Script, tool, glue below about 200 lines | Functions; I/O at the edges |
| One service or node with real logic | Two parts: pure logic, and one adapter |
| Several use cases or several frontends | Domain, application, adapters |
| Teams or crates that release separately | Separate packages with enforced dependencies |

Add an interface (port) only if at least one is true:

- There are two real implementations now.
- The real one cannot run in a test (device, network, paid API, clock).
- It is a boundary between teams or packages.

"We may change the database one day" is not on the list. An interface with one
implementation and no fake is a layer without a job.

## Do it

1. **Write the decision as a function of values**: inputs in, result out.
2. **List what it needs from outside** (time, data, devices). Pass values if you
   can; pass a port if it must ask during the work.
3. **Define the port where it is used**, in the words of the domain:
   `latest_scan()`, not `execute_query(sql)`.
4. **Convert at the edge.** Framework types (messages, rows, JSON) stop in the
   adapter. Validate there, so that the inside can trust its values.
5. **Connect in one place**, by constructor arguments. No service locator, no
   global.

```python
# domain and application: no framework import
from collections.abc import Callable
from dataclasses import dataclass
from typing import Protocol


@dataclass(frozen=True, slots=True)
class Battery:
    charge: float  # 0 to 1

    def __post_init__(self) -> None:
        if not 0.0 <= self.charge <= 1.0:
            raise ValueError(f"charge outside 0..1: {self.charge}")

    def needs_dock(self, reserve: float) -> bool:
        return self.charge < reserve


class Navigator(Protocol):  # a port: a real robot cannot run in a unit test
    def go_to_dock(self) -> None: ...


def check_battery(battery: Battery, navigator: Navigator, reserve: float = 0.2) -> bool:
    if not battery.needs_dock(reserve):
        return False
    navigator.go_to_dock()
    return True
```

The same shape in C++ is a pure class library plus an abstract class or a
`std::function`; in Rust, a domain crate plus a trait (`rust-architecture`); in
ROS 2, a ROS-free library plus a node (`ros2-development`).

## Errors across layers

- Domain errors describe the rule that was broken. Adapters translate their own
  errors (timeout, SQL, HTTP 500) into errors the application knows.
- Keep "invalid input", "not possible", "try again" and "bug" apart. The caller
  handles each differently.
- The outermost layer turns errors into exit codes, HTTP statuses or messages.

## Signs of trouble

| You see | Do |
|---|---|
| A unit test needs a server, a node or a sleep | Move the logic out of the adapter |
| Domain imports a framework "only for the type" | Own value type, convert at the edge |
| `now()` or `random()` inside logic | Pass the time or the generator |
| A use case that only forwards one call | Delete it and call the domain directly |
| An interface for every class | Keep those that meet the list above |
| A change in one field touches five mapping files | Too many layers; merge some |

## Enforce it

A rule without a check decays. Use the cheapest one available:

- C++: a domain target that does not link the framework, so a wrong include fails.
- Rust: a separate crate; `cargo deny` bans for wrong edges.
- Python: `import-linter`, or a test that scans imports.
- TypeScript: package boundaries or a lint rule for restricted imports.

Record a decision that is hard to reverse as a short ADR: context, decision,
consequences, rejected options.
