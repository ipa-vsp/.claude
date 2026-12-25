# ROS 2 nodes in Rust

`rclrs` is the Rust client library of the
[ros2_rust](https://github.com/ros2-rust/ros2_rust) project. It is still before
1.0, so its API changes between minor versions: pin the exact version, and read
its docs and examples for that version before writing code. Do not reuse
snippets from an older release.

- Put `rclrs` and message types in one adapter crate. Convert to domain types with
  `From` or `TryFrom` there. See `rust-architecture`.
- Message crates are generated for your workspace. Follow the project's README for
  the pinned version, because the build steps have changed over time.
- Check that the features you need exist in that version (parameters, actions,
  lifecycle, components) before you choose Rust for a node. If one is missing,
  write a thin C++ or Python node and call Rust through `rust-ffi` or PyO3.
- Callbacks that panic can end the process. Return errors and log them.
- Test the domain crate with `cargo test`, and the node with `launch_testing`, as
  any other executable. See `ros2-testing`.
