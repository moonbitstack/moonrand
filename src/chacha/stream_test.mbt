///|
test "chacha_reseed_stream_and_word_pos" {
  let c = @chacha.ChaCha12::new(zeros_seed())
  assert_eq(c.word_pos(), 0UL)
  let first_zero = c.next_u64()
  assert_eq(c.word_pos(), 2UL)
  let second_zero = c.next_u64()
  assert_eq(c.word_pos(), 4UL)

  // Reseeding with ascending seed wipes buffered block and resets word_pos.
  c.reseed(ascending_seed())
  assert_eq(c.word_pos(), 0UL)
  let fresh = @chacha.ChaCha12::new(ascending_seed())
  let w_after_reseed = c.next_u64()
  assert_eq(w_after_reseed, fresh.next_u64())
  assert_true(w_after_reseed != first_zero)
  assert_true(w_after_reseed != second_zero)

  // Stream switching changes stream_id and produces distinct streams.
  c.set_stream(0x0102030405060708UL)
  assert_eq(c.stream_id(), 0x0102030405060708UL)
  assert_eq(c.word_pos(), 0UL)
  let s1 = c.next_u64()
  c.set_stream(0x0102030405060709UL)
  assert_eq(c.stream_id(), 0x0102030405060709UL)
  let s2 = c.next_u64()
  assert_true(s1 != s2)
}
