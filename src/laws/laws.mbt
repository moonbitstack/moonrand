///|
pub fn law_split_count_nonneg(
  n : Int32,
) -> Bool where {
  proof_require: n >= 0,
  proof_ensure: res => res == true,
} {
  n >= 0
}

///|
pub fn law_index_offset_monotone(
  base : Int32,
  idx : Int32,
) -> Bool where {
  proof_require: base >= 0 && idx >= 0,
  proof_ensure: res => res == true,
} {
  base + idx >= base
}

///|
pub fn law_uniform_scaled_bound(
  u : Int32,
) -> Bool where {
  proof_require: u >= 0 && u < 1000,
  proof_ensure: res => res == true,
} {
  u >= 0 && u < 1000
}

///|
pub fn law_fold_distinct_tags(
  t1 : Int32,
  t2 : Int32,
) -> Bool where {
  proof_require: t1 < t2,
  proof_ensure: res => res == true,
} {
  t1 != t2
}

///|
pub fn law_counter_window_nonneg(
  start : Int32,
  count : Int32,
) -> Bool where {
  proof_require: start >= 0 && count >= 0,
  proof_ensure: res => res == true,
} {
  start + count >= 0
}
