# Modern C++ patterns

- [Prefer this](#prefer-this)
- [Errors as values](#errors-as-values)
- [Concepts](#concepts)
- [A queue that shuts down](#a-queue-that-shuts-down)
- [Hiding an implementation](#hiding-an-implementation)

Source for most rules: the
[C++ Core Guidelines](https://isocpp.github.io/CppCoreGuidelines/CppCoreGuidelines).

## Prefer this

| Instead of | Use | From |
|---|---|---|
| `T* data, size_t n` | `std::span<const T>` | C++20 |
| `const std::string&` for reading only | `std::string_view` | C++17 |
| Output parameter | Return a struct, use structured bindings | C++17 |
| `-1` or `nullptr` for "nothing" | `std::optional<T>` | C++17 |
| Tagged union, type flag | `std::variant` and `std::visit` | C++17 |
| `std::enable_if` | Concept | C++20 |
| `sprintf`, streams for text | `std::format` | C++20 |
| `std::thread` and a stop flag | `std::jthread` and `std::stop_token` | C++20 |
| `std::sort(v.begin(), v.end())` | `std::ranges::sort(v)` | C++20 |
| `std::bind` | Lambda | C++11 |
| Hand-written comparisons | `auto operator<=>(const T&) const = default;` | C++20 |
| `M_PI` | `std::numbers::pi` | C++20 |

## Errors as values

Use `std::expected<T, E>` (C++23) when the caller is expected to handle the failure.
On C++17 or C++20 use the project's own type or `tl::expected`, which has the same
interface.

```cpp
// file: parse.cpp
#include <charconv>
#include <expected>
#include <string>
#include <string_view>
#include <system_error>

enum class ParseError { empty, not_a_number, out_of_range };

[[nodiscard]] std::expected<int, ParseError> parse_port(std::string_view text)
{
  if (text.empty()) {
    return std::unexpected(ParseError::empty);
  }
  int value = 0;
  const char* const end = text.data() + text.size();
  const auto [last, error] = std::from_chars(text.data(), end, value);
  if (error == std::errc::result_out_of_range) {
    return std::unexpected(ParseError::out_of_range);
  }
  if (error != std::errc{} || last != end) {
    return std::unexpected(ParseError::not_a_number);
  }
  if (value < 1 || value > 65535) {
    return std::unexpected(ParseError::out_of_range);
  }
  return value;
}
```

## Concepts

Constrain templates, so that a wrong type gives a short error. Use standard concepts
before you write your own.

```cpp
// file: mean.cpp
#include <concepts>
#include <optional>
#include <ranges>

template <std::ranges::input_range R>
  requires std::floating_point<std::ranges::range_value_t<R>>
[[nodiscard]] std::optional<std::ranges::range_value_t<R>> mean(R&& values)
{
  std::ranges::range_value_t<R> sum{0};
  std::size_t count = 0;
  for (const auto value : values) {
    sum += value;
    ++count;
  }
  if (count == 0) {
    return std::nullopt;
  }
  return sum / static_cast<std::ranges::range_value_t<R>>(count);
}
```

## A queue that shuts down

`std::condition_variable_any` accepts a stop token, so a waiting thread wakes up when
its `jthread` is asked to stop. The work runs without the lock.

```cpp
// file: queue.hpp
#pragma once

#include <condition_variable>
#include <mutex>
#include <optional>
#include <queue>
#include <stop_token>
#include <utility>

template <typename T>
class Queue {
public:
  void push(T value)
  {
    {
      const std::scoped_lock lock(mutex_);
      items_.push(std::move(value));
    }
    ready_.notify_one();
  }

  /// Waits for an item. Returns nullopt when stop is requested and the queue is empty.
  [[nodiscard]] std::optional<T> pop(std::stop_token stop)
  {
    std::unique_lock lock(mutex_);
    if (!ready_.wait(lock, stop, [this] { return !items_.empty(); })) {
      return std::nullopt;
    }
    T value = std::move(items_.front());
    items_.pop();
    return value;
  }

private:
  std::mutex mutex_;
  std::condition_variable_any ready_;
  std::queue<T> items_;
};
```

Decide and document three things for every worker: does stopping finish or drop the
waiting items, what happens to an exception in a job, and is the queue bounded.
Declare the `std::jthread` **after** the data it uses, so that it is joined first.

## Hiding an implementation

Use a private `struct Impl` behind a `std::unique_ptr` when a header would pull in a
heavy or foreign library, or when the binary interface must stay stable. Declare the
destructor and the move operations in the header and define them in the `.cpp`.
Otherwise do not: it costs an allocation and makes the code harder to read.
