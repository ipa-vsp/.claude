# Testing C++

- [GoogleTest](#googletest)
- [Sanitizers](#sanitizers)
- [Threads](#threads)
- [Coverage](#coverage)
- [Fuzzing](#fuzzing)

## GoogleTest

```cpp
// file: queue_test.cpp
#include <future>
#include <memory>
#include <optional>
#include <thread>
#include <vector>

#include <gtest/gtest.h>

#include "queue.hpp"

using namespace std::chrono_literals;

TEST(Queue, KeepsOrder)
{
  Queue<int> queue;
  queue.push(1);
  queue.push(2);
  EXPECT_EQ(queue.pop({}), 1);
  EXPECT_EQ(queue.pop({}), 2);
}

TEST(Queue, AcceptsMoveOnlyTypes)
{
  Queue<std::unique_ptr<int>> queue;
  queue.push(std::make_unique<int>(7));
  const auto item = queue.pop({});
  ASSERT_TRUE(item.has_value());
  EXPECT_EQ(**item, 7);
}

TEST(Queue, StopWakesAWaitingThread)
{
  Queue<int> queue;
  std::promise<std::optional<int>> result;
  auto future = result.get_future();
  std::jthread worker([&](std::stop_token stop) { result.set_value(queue.pop(stop)); });

  worker.request_stop();

  // A deadline, not a sleep: a correct queue returns at once.
  ASSERT_EQ(future.wait_for(5s), std::future_status::ready);
  EXPECT_FALSE(future.get().has_value());
}

class PushPop : public testing::TestWithParam<int> {};

TEST_P(PushPop, ReturnsTheSameNumberOfItems)
{
  Queue<int> queue;
  for (int i = 0; i < GetParam(); ++i) {
    queue.push(i);
  }
  for (int i = 0; i < GetParam(); ++i) {
    EXPECT_EQ(queue.pop({}), i);
  }
}
INSTANTIATE_TEST_SUITE_P(Sizes, PushPop, testing::Values(0, 1, 100));
```

- `ASSERT_*` when going on makes no sense (for example before a dereference);
  `EXPECT_*` otherwise.
- Floats: `EXPECT_NEAR(actual, expected, tolerance)`, with a tolerance that you can
  justify. `EXPECT_DOUBLE_EQ` allows 4 units in the last place.
- Prefer a small hand-written fake to GoogleMock. Mock only to check an interaction
  that is the behaviour, such as "the brake is called".
- Use `testing::TempDir()` or a unique directory. Never a fixed path in `/tmp`.
- Run in random order: `--gtest_shuffle --gtest_repeat=20`.

If GoogleTest is not installed, use `FetchContent` with a fixed tag and hash.

## Sanitizers

Use a separate build folder for each. Address and thread sanitizers cannot be
combined.

```bash
cmake -S . -B build-asan -DCMAKE_BUILD_TYPE=Debug \
  -DCMAKE_CXX_FLAGS="-fsanitize=address,undefined -fno-omit-frame-pointer -fno-sanitize-recover=all"
cmake --build build-asan -j && ctest --test-dir build-asan --output-on-failure

cmake -S . -B build-tsan -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DCMAKE_CXX_FLAGS="-fsanitize=thread"
cmake --build build-tsan -j && ctest --test-dir build-tsan --output-on-failure
```

Suppress a report only for third-party code, in a reviewed file with a reason. If the
thread sanitizer stops with "unexpected memory mapping", that is a tool and kernel
problem, not a race: try `setarch -R` or a newer compiler.

## Threads

- Wait on a future, latch or condition with a deadline. A sleep makes the test slow and
  still flaky.
- To prove that jobs run in parallel, let each job report that it started and then wait
  for a release. Release them also when the assertion fails.
- Test shutdown, submission after shutdown, and a job that throws.

## Coverage

```bash
cmake -S . -B build-cov -DCMAKE_BUILD_TYPE=Debug -DCMAKE_CXX_FLAGS=--coverage
cmake --build build-cov -j && ctest --test-dir build-cov
gcovr --root . --exclude '.*_test.cpp' --print-summary
```

## Fuzzing

Fuzz everything that parses foreign bytes. Clang only:

```cpp
#include <cstddef>
#include <cstdint>
#include <string_view>

extern "C" int LLVMFuzzerTestOneInput(const std::uint8_t* data, std::size_t size)
{
  (void)parse_port({reinterpret_cast<const char*>(data), size});
  return 0;
}
```

Build with `-fsanitize=fuzzer,address,undefined`. Keep each input that crashed as a
regression test.
