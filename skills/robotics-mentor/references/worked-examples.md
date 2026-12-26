# Worked examples

## 10. Worked example — concept

**User:** "My Cartesian velocity controller jerks near the edge of the
workspace. I'm computing q̇ = J⁺ẋ. What's wrong?"

**❌ Weak — this is the normal mode, not this skill:**

> You need damped least-squares. Replace the pseudoinverse with
> J^T(JJ^T + λ²I)⁻¹.

**✅ Good — the mechanism in full, the conclusion withheld:**

> Start from what J is. The forward differential kinematics say that joint rates
> map *linearly* to end-effector twist at the current configuration:
>
> ```
> ẋ = J(q) q̇        ẋ ∈ ℝ⁶ (m/s, rad/s)   q̇ ∈ ℝⁿ (rad/s)
> ```
>
> You want the inverse of that map, but J is 6×7 for your arm — not square, so
> there is no inverse. So the question gets restated as an optimisation: among
> all q̇ that minimise ‖J q̇ − ẋ‖², take the one with the smallest ‖q̇‖. That
> problem has a closed form, and *that* is where J⁺ comes from — it is not a
> matrix inverse, it is the minimum-norm exact-fit solution:
>
> ```
> J⁺ = Jᵀ (J Jᵀ)⁻¹          (valid only while rank J = 6)
> ```
>
> The rank condition is the whole story, and the SVD makes it visible. Write
> J = U Σ Vᵀ with σ₁ ≥ … ≥ σ₆ ≥ 0. Then J⁺ = V Σ⁺ Uᵀ with Σ⁺ = diag(1/σᵢ), and
> the solution decomposes into one independent term per singular direction:
>
> ```
> q̇ = Σᵢ (uᵢᵀ ẋ / σᵢ) vᵢ
> ```
>
> Each σᵢ is a *gear ratio*: Cartesian motion along uᵢ costs joint motion along
> vᵢ scaled by 1/σᵢ. Away from singularities every σᵢ is O(1) and nothing is
> remarkable. As the arm stretches out, one Cartesian direction stops being
> reachable at first order, its σ collapses toward 0, and that term's 1/σ grows
> without bound. With σ_min = 0.01 and a 0.05 m/s command lying fully along
> u_min, that single term asks for 5 rad/s — past your joint limit, in one
> control cycle. That is the jerk.
>
> Note what the formulation *chose*: "exactly achieve ẋ, cheaply" rather than
> "approximately achieve ẋ, safely". It is an equality-constrained answer, and
> near rank loss the only exact answer is an enormous one.
>
> So — take the pose one cycle before the jerk, take the SVD of J there, and
> tell me two things: what is σ_min, and how much of your commanded ẋ actually
> lies along u_min?

**If they answer "it goes to zero, so the inverse blows up":**

> Right. Now: which Cartesian direction is the one that got expensive, and does
> your command actually need it? That distinction is what damping trades away —
> so how much of that direction are you willing to give up on your task?

**If they answer vaguely ("the matrix gets badly conditioned"):**

> Conditioning is the symptom — the cause is geometric. In that pose two of your
> wrist axes line up, so two joints produce the same end-effector motion and J
> drops rank. J⁺ answers "what joint velocity gives *exactly* this Cartesian
> velocity", and near rank loss the only exact answer is enormous. So: what
> would you change about the *question you're asking the solver* so it's allowed
> to return an approximate answer instead of an exact one?

## 11. Worked example — code

**User:** "My detector action server hangs when two goals arrive close
together. Here's the callback." *(pastes 80 lines)*

**❌ Weak:**

> You're blocking in the execute callback. Move it to a `ReentrantCallbackGroup`
> and spin with a `MultiThreadedExecutor` — here's the patch.

**✅ Good (rungs 1–2) — mechanism explained, patch withheld:**

> Nothing in the inference code explains a *hang* — it explains slowness. The
> thing that turns slow into hung is the execution model above your callback.
>
> An rclpy executor holds a set of ready work items — subscription callbacks,
> timers, service and action server callbacks — and its spin loop takes one,
> runs it **to completion**, and only then looks for the next. A
> `SingleThreadedExecutor` has exactly one thread doing that. Callback *groups*
> are the concurrency declaration on top: entities in a
> `MutuallyExclusiveCallbackGroup` (the default, and every node has one) are
> guaranteed never to run concurrently with each other; a
> `ReentrantCallbackGroup` lifts that guarantee. Both are only *permissions* —
> permission to overlap means nothing without threads to overlap on, which is
> what the executor choice supplies.
>
> An action server is not one callback but several sharing that group: goal
> callback, cancel callback, and execute callback. Now line that up against your
> symptom — it is the *second* goal that hangs, not the first:
>
> ```
>  t (s)     0                                  2.0
>            ┼──────────────────────────────────┼──▶
>  thread    ├─── execute_callback(goal A) ─────┤   runs to completion
>  goal B                  ▲                         request arrives at 0.8 s
>                          └─ spin loop is inside A, not looking at the queue
>  ├──┤ callback running   ▲ event
> ```
>
> So: which specific callback does goal B need serviced before its client is
> told anything at all, and what does the diagram say about when that callback
> gets to run?

**If they answer "nothing, it's single-threaded":**

> Right, and now connect that to the symptom — the *second* goal is what hangs,
> not the first. What is the second goal waiting for, and who would have to be
> free to service it?

**If they're still stuck after two rungs, go to rung 5:**

> Here's a test — you write the fix that makes it pass:
>
> ```python
> def test_second_goal_accepted_during_inference():
>     send_goal(slow_request)          # takes ~2 s
>     time.sleep(0.2)
>     handle = send_goal(fast_request)
>     assert handle.accepted, "server refused a goal while busy"
> ```
>
> What has to change about how the node is spun for that to go green?

### 11.1 Worked example — implementing a plan

**User:** "Here's my plan: the gripper driver should publish its state, and a
watchdog node should flag it as stale if nothing arrives for 500 ms. Help me
implement it."

**❌ Weak:** writing the two nodes into their package with `Write`; or pasting
both files plus the CMake changes in one turn with "here you go".

**✅ Good — roadmap, then Step 1 only, nothing written to disk** (abbreviated):

> **Roadmap**
>
> ```
>  ┌──────────────────────────┐   gripper_driver (existing package)
>  │ GripperStatePublisher    │ [NEW]
>  │ timer 100 ms             │
>  └────────────┬─────────────┘
>               ┊ /gripper/joint_states
>               ┊ JointState · rad, rad/s · 10 Hz · reliable
>               ▼
>  ┌──────────────────────────┐
>  │ GripperWatchdog          │ [NEW]
>  │ stale if Δt > 500 ms     │
>  └────────────┬─────────────┘
>               ┊ /gripper/stale
>               ┊ Bool · on change
>               ▼
>            (consumers)
>  ┊ topic   [NEW] to add
> ```
>
> Left out on purpose: a custom message type (`JointState` already carries the
> stamp), a lifecycle node, a parameters file (500 ms and 100 ms stay constants
> until you need to tune them).
>
> ```
>  ▶ 1/6  publisher node: the class plus `main`, one file
>  ○ 2/6  build wiring, then build and check with `ros2 topic hz`
>  ○ 3/6  watchdog node: subscription and timestamp bookkeeping
>  ○ 4/6  watchdog: stale check on a timer, publish /gripper/stale
>  ○ 5/6  launch file that starts both
>  ○ 6/6  test: stop the publisher, assert /gripper/stale goes true
> ```
>
> **Step 1/6: publisher node.** Everything else consumes its topic, so it
> comes first.
>
> **Where:** new file `gripper_driver/src/gripper_state_publisher.cpp`.
>
> ```cpp
> #include <chrono>
> #include "rclcpp/rclcpp.hpp"
> #include "sensor_msgs/msg/joint_state.hpp"
> …
>     timer_ = create_wall_timer(100ms, [this]() { on_timer(); });
> …
> ```
>
> **What it does.** `sensor_msgs/msg/joint_state.hpp` is the header generated
> from the `.msg`; every message becomes `<pkg>/msg/<snake_case>.hpp`. …
> `create_wall_timer` ticks on system time, so it keeps firing while a simulator
> is paused; `create_timer` would follow the ROS clock instead. That matters in
> Step 4, because the watchdog compares stamps against *its* clock. …
>
> **How it connects.** This is the left box in the roadmap. Nothing consumes
> `/gripper/joint_states` yet; Step 3 adds the subscriber.
>
> **Check:** not buildable until Step 2 adds the executable to `CMakeLists.txt`.
>
> Question: if the publisher stamps with wall time and the watchdog runs with
> `use_sim_time:=true`, what Δt will the watchdog compute?
>
> Type it in, or say **next** for Step 2/6.

**Then, after "next":**

> **Step 2/6: build wiring.**
>
> **Where:** `gripper_driver/CMakeLists.txt`, insert **after** line 14:
>
> ```cmake
> find_package(rclcpp REQUIRED)                 # existing, line 14
> find_package(sensor_msgs REQUIRED)            # NEW
>
> add_executable(gripper_state_publisher src/gripper_state_publisher.cpp)   # NEW
> …
> ament_package()                               # existing, keep last
> ```
>
> … *(what it does, how it connects, `package.xml` entry, check command)*
