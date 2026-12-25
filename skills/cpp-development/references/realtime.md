# Real-time C++

For control loops, audio callbacks and other code with a deadline. The goal is a
bounded worst case, not a fast average.

## In the loop, never

| Do not | Why | Instead |
|---|---|---|
| Allocate or free memory (`new`, `push_back` that grows, `std::string`, `std::function` with a large capture) | Unbounded time, takes a lock | Reserve at start, fixed-size containers |
| Lock a mutex that a normal thread also holds | Priority inversion | `try_lock`, a lock-free single-producer queue, a triple buffer |
| Read or write files, sockets, the console | Blocks | Hand data to another thread |
| Log directly | Allocates and does I/O | Real-time logger, or a counter that another thread reports |
| Throw an exception | Allocates, time not bounded | Return a status |
| Destroy the last `shared_ptr` | Frees memory | Give it back to a normal thread |
| Loop until convergence | Not bounded | Fixed number of iterations, then report |

Eigen: use fixed-size matrices, `noalias()`, and allocate dynamic ones before the loop.
In a debug build, `EIGEN_RUNTIME_NO_MALLOC` with
`Eigen::internal::set_is_malloc_allowed(false)` finds hidden allocations.

## Around the loop

- Create, connect and allocate before the loop starts.
- Pass the newest value with a buffer that never blocks the reader. If the hand-over
  fails, use the last value, for a limited number of cycles.
- Every command has an age. When it is too old, go to the safe output.
- Check each input for finite values and limits before it reaches an actuator.
- Decide what a missed deadline does, count it, and report it outside the loop.

## System set-up (Linux)

- `SCHED_FIFO` with a priority below the kernel's own threads; needs an `rtprio` limit.
- `mlockall(MCL_CURRENT | MCL_FUTURE)` before the loop, and touch the stack once.
- Sleep to an absolute time (`clock_nanosleep` with `TIMER_ABSTIME` on
  `CLOCK_MONOTONIC`), so that errors do not add up.
- PREEMPT_RT kernel, performance governor and an isolated core when jitter matters.
  Measure with `cyclictest` under load first.

## Check it

- Record the worst case and the 99.9th percentile under load for hours, not the mean
  of a short run.
- Recent Clang: mark the loop function `[[clang::nonblocking]]` and build with
  `-Wfunction-effects` and `-fsanitize=realtime`. This reports a blocking call.
- Test the logic without real time. Keep it a function of (state, input, period).

For ROS 2 controllers use `ros2-control` and its real-time tools.
