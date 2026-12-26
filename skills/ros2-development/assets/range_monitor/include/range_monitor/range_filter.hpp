// Domain: plain C++, no ROS headers. Unit-tested without a running graph.
#pragma once

#include <algorithm>
#include <cmath>
#include <optional>
#include <span>
#include <stdexcept>

namespace range_monitor
{

/// Finds the closest valid return in a scan. Ranges are in metres.
class RangeFilter
{
public:
  RangeFilter(double min_range_m, double max_range_m)
  : min_range_m_(min_range_m), max_range_m_(max_range_m)
  {
    if (!std::isfinite(min_range_m) || !std::isfinite(max_range_m) ||
      min_range_m < 0.0 || max_range_m <= min_range_m)
    {
      throw std::invalid_argument("need 0 <= min_range < max_range, both finite");
    }
  }

  /// Returns nullopt when no reading is valid: "no data" is not "0 m".
  [[nodiscard]] std::optional<double> closest(std::span<const float> ranges) const
  {
    std::optional<double> best;
    for (const double r : ranges) {
      if (std::isfinite(r) && r >= min_range_m_ && r <= max_range_m_) {
        best = best ? std::min(*best, r) : r;
      }
    }
    return best;
  }

private:
  double min_range_m_;
  double max_range_m_;
};

}  // namespace range_monitor
