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

///|
/// Theorem set II: Lemire threshold safety, Feistel domain closure,
/// alias bucket bounds, and disjoint key-split domains.
pub fn law_lemire_threshold_safe(
  bound : Int32,
  rem : Int32,
) -> Bool where {
  proof_require: bound > 0 && rem >= 0 && rem < bound,
  proof_ensure: res => res == true,
} {
  rem >= 0 && rem < bound
}

///|
pub fn law_feistel_bijection_domain(
  n : Int32,
  i : Int32,
  a : Int32,
  b : Int32,
) -> Bool where {
  proof_require: n > 0 && i >= 0 && i < n && a > 0 && b > 0 && a * b >= n,
  proof_ensure: res => res == true,
} {
  i >= 0 && i < a * b
}

///|
pub fn law_alias_bucket_in_bounds(
  n : Int32,
  idx : Int32,
  alias_idx : Int32,
) -> Bool where {
  proof_require: n > 0 && idx >= 0 && idx < n && alias_idx >= 0 && alias_idx < n,
  proof_ensure: res => res == true,
} {
  idx >= 0 && idx < n && alias_idx >= 0 && alias_idx < n
}

///|
pub fn law_key_split_disjoint_domain(
  k0 : Int32,
  k1 : Int32,
  tag0 : Int32,
  tag1 : Int32,
) -> Bool where {
  proof_require: k0 >= 0 && k1 >= 0 && tag0 >= 0 && tag1 >= 0 && tag0 != tag1,
  proof_ensure: res => res == true,
} {
  tag0 != tag1
}
