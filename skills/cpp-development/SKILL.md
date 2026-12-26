---
name: cpp-development
description: Writes, reviews, builds and tests modern C++ (C++17 to C++23) following the C++ Core Guidelines, with CMake, GoogleTest, sanitizers, clang-tidy and real-time rules. Use when creating or changing C++ or CMake files, fixing compiler or linker errors, writing gtest tests, hunting memory errors or data races, or writing code for a real-time loop.
---

# C++ Development

## First, look at the project

- The standard in CMake (`CMAKE_CXX_STANDARD`, `target_compile_features`) limits
  what you may use. Do not raise it without asking.
- Follow the project's `.clang-format`, `.clang-tidy` and naming.
- Match its error style (exceptions, status codes, `expected`). Do not mix.

| Feature | From | Notes |
|---|---|---|
| `std::optional`, `std::string_view`, `std::scoped_lock` | C++17 | |
| Concepts, `std::span`, `std::jthread`, ranges, designated initialisers | C++20 | `std::format` needs GCC 13 or newer |
| `std::expected`, `std::print`, deducing `this` | C++23 | Library support varies; check it |

More in [references/modern-cpp.md](references/modern-cpp.md).

## Rules that prevent most bugs

**Ownership**
- Every resource has one owner that is an object: `std::unique_ptr`, a container,
  or a small RAII class. No `new` or `delete` in application code.
- Raw pointers and references do not own. `std::shared_ptr` only when the lifetime is
  truly shared; `std::weak_ptr` breaks cycles.
- Rule of zero: use members that clean up after themselves, and write no destructor,
  copy or move. If you need one of them, decide all five.

**Lifetime**
- `string_view`, `span` and references do not extend a lifetime. Do not store them or
  return them for a temporary or a local.
- A lambda that outlives the current scope captures by value. `[&]` and `[this]` are
  safe only if the object outlives the callback.
- Inserting into a vector can invalidate every iterator, pointer and reference to it.

**Types and values**
- `const` by default. `enum class`, not `enum`. `explicit` on constructors with one
  argument.
- Initialise every variable and member where it is declared.
- Put units in the type or the name (`std::chrono::milliseconds`, `length_m`).
- Check the range before a narrowing conversion. A cast only hides the warning.
- Signed overflow, index out of range and reading an uninitialised value are
  undefined behaviour, not "a wrong number".

**Interfaces**
- Take cheap types by value and others by `const&`; take by value and move if you keep
  a copy. Return by value.
- `[[nodiscard]]` on results that must not be ignored; `noexcept` on moves and swap.
- Report expected failures in the return type, and keep exceptions for the rest.
- Base class: a public virtual destructor, or a protected non-virtual one. `override`
  on every override.

**Concurrency**
- Every shared variable has one named mutex or is atomic. `volatile` is not for threads.
- Hold a lock for the shortest time, and never while calling a callback.
- Wait on a condition variable with a predicate.
- `std::jthread` joins by itself. Never detach.

Writing for a control loop or audio callback? Read
[references/realtime.md](references/realtime.md).

## CMake

```cmake
# file: CMakeLists.txt
cmake_minimum_required(VERSION 3.22)
project(example LANGUAGES CXX)

add_library(example queue.cpp)
target_compile_features(example PUBLIC cxx_std_20)
target_include_directories(example PUBLIC
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}>)
target_compile_options(example PRIVATE -Wall -Wextra -Wpedantic -Wconversion -Wshadow)

find_package(Threads REQUIRED)
target_link_libraries(example PUBLIC Threads::Threads)

include(CTest)
if(BUILD_TESTING)
  find_package(GTest REQUIRED)
  include(GoogleTest)
  add_executable(example_test queue_test.cpp)
  target_link_libraries(example_test PRIVATE example GTest::gtest_main)
  gtest_discover_tests(example_test)
endif()
```

- Set properties on targets. No global `include_directories` or `CMAKE_CXX_FLAGS`.
- PUBLIC only for what your headers use; PRIVATE otherwise.
- `-Werror` belongs in CI, not in the CMake file that users build.

## Build errors

Read the **first** error, not the last. For templates, find the first line in your own
file.

| Message | Usual cause |
|---|---|
| `undefined reference to X` | Source or library not in `target_link_libraries`; missing definition; template in a `.cpp` |
| `undefined reference to vtable for X` | A virtual function is declared but not defined |
| `multiple definition` | A definition in a header without `inline` |
| `incomplete type` | Only a forward declaration is visible; with `unique_ptr` put the destructor in the `.cpp` |
| `No such file` for a header | Target not linked, so its include path is missing |
| `could not find package` | `CMAKE_PREFIX_PATH`, missing `-dev` package, environment not sourced |
| Strange behaviour after a change | Stale build: use a new build folder, do not edit the cache |

## Tests

Read [references/testing.md](references/testing.md) for GoogleTest patterns, sanitizer
builds, coverage and fuzzing.

## Before you finish

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
cmake --build build -j
ctest --test-dir build --output-on-failure
clang-tidy -p build <changed files>
```

- [ ] No new warnings
- [ ] Tests pass with address and undefined-behaviour sanitizers; with the thread
      sanitizer if threads changed
- [ ] No owning raw pointer, no `reinterpret_cast` or `const_cast` without a comment
- [ ] New public functions state units, ownership and thread safety
