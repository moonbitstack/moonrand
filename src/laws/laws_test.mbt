///|
test "moonrand formal laws" {
  assert_true(@laws.law_split_count_nonneg(0))
  assert_true(@laws.law_index_offset_monotone(10, 5))
  assert_true(@laws.law_uniform_scaled_bound(500))
  assert_true(@laws.law_fold_distinct_tags(1, 2))
  assert_true(@laws.law_counter_window_nonneg(4, 8))
  assert_true(@laws.law_lemire_threshold_safe(100, 42))
  assert_true(@laws.law_feistel_bijection_domain(10, 3, 4, 3))
  assert_true(@laws.law_alias_bucket_in_bounds(8, 2, 5))
  assert_true(@laws.law_key_split_disjoint_domain(1, 2, 0, 1))
}
