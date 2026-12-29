///|
test "key_backends_json_hash_and_to_rng" {
  let k_tf32 = @key.Key::with_backend(42UL, Threefry2x32)
  let k_ph = @key.Key::with_backend(42UL, Philox4x32)
  let k_tf64 = @key.Key::with_backend(42UL, Threefry2x64)
  assert_eq(k_tf64, @key.Key::new(42UL))
  assert_true(k_tf32 != k_ph)

  // Key::to_rng produces deterministic sequences across backends.
  let r1 = k_tf64.to_rng()
  let r2 = k_tf64.to_rng()
  for _i = 0; _i < 8; _i = _i + 1 {
    assert_eq(r1.next_u64(), r2.next_u64())
  }
  assert_not_eq(
    k_tf64.to_rng_with(Threefry2x32).next_u64(),
    k_tf64.to_rng_with(Philox4x32).next_u64(),
  )

  // JSON round-trip preserves exact key words.
  let j = @json.ToJson::to_json(k_tf64)
  let decoded : @key.Key = @json.from_json(j)
  assert_eq(decoded, k_tf64)
}
