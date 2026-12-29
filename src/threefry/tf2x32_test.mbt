///|
test "threefry2x32_matches_jax_random123_vectors" {
  // Exact Random123 / JAX threefry2x32(key=(0,0), ctr=(i,0)) vectors.
  assert_eq(
    @threefry.threefry2x32_block(0U, 0U, 0U, 0U),
    (0x6b200159U, 0x99ba4efeU),
  )
  assert_eq(
    @threefry.threefry2x32_block(0U, 0U, 1U, 0U),
    (0x508efb2cU, 0xc0de3f32U),
  )
  assert_eq(
    @threefry.threefry2x32_block(0U, 0U, 2U, 0U),
    (0x64a626ecU, 0xfc15e573U),
  )
  assert_eq(
    @threefry.threefry2x32_block(0U, 0U, 3U, 0U),
    (0xb8abc4d1U, 0x0537eb86U),
  )
  assert_eq(
    @threefry.threefry2x32_block(0U, 42U, 0U, 0U),
    (0x6d3e048fU, 0x1022172dU),
  )

  let g = @threefry.Threefry2x32::with_key(0U, 0U)
  assert_eq(g.next_u32(), 0x6b200159U)
  assert_eq(g.next_u32(), 0x99ba4efeU)
  assert_eq(g.next_u32(), 0x508efb2cU)
  assert_eq(g.next_u32(), 0xc0de3f32U)

  let (l, r) = g.split()
  assert_not_eq(l.next_u64(), r.next_u64())
  assert_eq(g.stream(7UL).next_u64(), g.fold_in(7UL).next_u64())
  assert_not_eq(g.stream(7UL).next_u64(), g.stream(8UL).next_u64())

  let s = @threefry.Threefry2x32::with_key(5U, 9U)
  let w = @threefry.Threefry2x32::with_key(5U, 9U)
  for _i = 0; _i < 5; _i = _i + 1 {
    ignore(w.next_u64())
  }
  s.advance(5UL)
  assert_eq(s.next_u64(), w.next_u64())
  assert_eq(@threefry.Threefry2x32::seed_size(), 8)
}
