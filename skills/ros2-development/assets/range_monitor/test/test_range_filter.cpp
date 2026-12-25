#include <limits>
#include <stdexcept>
#include <vector>

#include "gtest/gtest.h"
#include "range_monitor/range_filter.hpp"

using range_monitor::RangeFilter;

TEST(RangeFilter, ReturnsClosestValidReading)
{
  const std::vector<float> ranges{3.0F, 1.5F, 2.0F};
  EXPECT_NEAR(RangeFilter(0.1, 10.0).closest(ranges).value(), 1.5, 1e-6);
}

TEST(RangeFilter, IgnoresNanInfAndOutOfBounds)
{
  const std::vector<float> ranges{
    std::numeric_limits<float>::quiet_NaN(),
    std::numeric_limits<float>::infinity(), 0.01F, 99.0F, 4.0F};
  EXPECT_NEAR(RangeFilter(0.1, 10.0).closest(ranges).value(), 4.0, 1e-6);
}

TEST(RangeFilter, NoValidReadingIsNotZero)
{
  EXPECT_FALSE(RangeFilter(0.1, 10.0).closest({}).has_value());
}

TEST(RangeFilter, RejectsBadLimits)
{
  EXPECT_THROW(RangeFilter(2.0, 1.0), std::invalid_argument);
}
