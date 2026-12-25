///|
test "threefry4x64_matches_the_reference_vector" {
  let g = @threefry.Threefry4x64::with_key(0UL, 0UL)
  let out : Array[UInt64] = []
  for _i = 0; _i < 8; _i = _i + 1 {
    out.push(g.next_u64())
  }
  assert_eq(out, threefry4x64_zero)
}

///|
test "threefry2x64_matches_the_reference_vector" {
  let g = @threefry.Threefry2x64::with_key(0UL, 0UL)
  let out : Array[UInt64] = []
  for _i = 0; _i < 8; _i = _i + 1 {
    out.push(g.next_u64())
  }
  assert_eq(out, threefry2x64_zero)
}

///|
test "threefry4x32_matches_the_reference_vector" {
  let g = @threefry.Threefry4x32::with_key(0U, 0U)
  let out : Array[UInt64] = []
  for _i = 0; _i < 8; _i = _i + 1 {
    out.push(g.next_u32().to_uint64())
  }
  assert_eq(out, threefry4x32_zero)
}

///|
test "threefry_advance_seeks_the_counter" {
  for skip in [0UL, 1UL, 2UL, 3UL, 7UL] {
    let walked = @threefry.Threefry4x64::with_key(7UL, 9UL)
    for _i = 0UL; _i < skip; _i = _i + 1UL {
      ignore(walked.next_u64())
    }
    let sought = @threefry.Threefry4x64::with_key(7UL, 9UL)
    sought.advance(skip)
    assert_eq(sought.next_u64(), walked.next_u64())
  }
  assert_eq(@threefry.Threefry4x64::seed_size(), 16)
}

///|
test "threefry parallel streams are deterministic and distinct across split/fold_in" {
  let g64 = @threefry.Threefry4x64::with_key(1UL, 2UL)
  let (l64, r64) = g64.split()
  assert_not_eq(l64.next_u64(), r64.next_u64())
  assert_eq(g64.stream(5UL).next_u64(), g64.fold_in(5UL).next_u64())
  assert_not_eq(g64.stream(5UL).next_u64(), g64.stream(6UL).next_u64())

  let g32 = @threefry.Threefry4x32::with_key(3U, 4U)
  let (l32, r32) = g32.split()
  assert_not_eq(l32.next_u64(), r32.next_u64())
  assert_not_eq(g32.stream(1UL).next_u64(), g32.stream(2UL).next_u64())

  let g2 = @threefry.Threefry2x64::with_key(9UL, 10UL)
  let (l2, r2) = g2.split()
  assert_not_eq(l2.next_u64(), r2.next_u64())
  assert_not_eq(g2.stream(9UL).next_u64(), g2.stream(10UL).next_u64())
}
