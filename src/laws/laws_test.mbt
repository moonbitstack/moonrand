///|
test "moonrand formal laws" {
  assert_true(@laws.law_split_count_nonneg(0))
  assert_true(@laws.law_index_offset_monotone(10, 5))
  assert_true(@laws.law_uniform_scaled_bound(500))
  assert_true(@laws.law_fold_distinct_tags(1, 2))
  assert_true(@laws.law_counter_window_nonneg(4, 8))
}
