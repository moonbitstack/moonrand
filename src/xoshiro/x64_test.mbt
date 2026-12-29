///|
test "xoroshiro64s_and_64ss_deterministic_and_distinct" {
  let a = @xoshiro.Xoroshiro64s::from_state([1U, 2U])
  let b = @xoshiro.Xoroshiro64s::from_state([1U, 2U])
  let c = @xoshiro.Xoroshiro64ss::from_state([1U, 2U])
  let wa = a.next_u32()
  assert_eq(wa, b.next_u32())
  assert_true(wa != c.next_u32())
  assert_eq(@xoshiro.Xoroshiro64s::seed_size(), 8)
  assert_eq(@xoshiro.Xoroshiro64ss::seed_size(), 8)
}
