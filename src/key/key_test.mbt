///|
test "splittable key is deterministic, independent and counter-indexed" {
  let k = @key.Key::new(42UL)
  assert_eq(k.hash_at(7UL), @key.Key::new(42UL).hash_at(7UL))
  assert_true(k.hash_at(0UL) != k.hash_at(1UL))

  let (k1, k2) = k.split()
  assert_true(k1 != k2)
  assert_true(k1 != k)
  assert_true(k1.hash_at(0UL) != k2.hash_at(0UL))

  assert_true(k.fold_in(1UL) != k.fold_in(2UL))
  let keys = k.split_n(8)
  assert_eq(keys.length(), 8)
  for i = 0; i < 8; i = i + 1 {
    for j = i + 1; j < 8; j = j + 1 {
      assert_true(keys[i] != keys[j])
    }
  }

  for idx = 0UL; idx < 16UL; idx = idx + 1UL {
    let u = k.uniform_f64(idx)
    assert_true(u >= 0.0 && u < 1.0)
  }
}
