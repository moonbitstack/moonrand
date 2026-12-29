///|
test "qmc_sobol_halton_bounds_fast_forward_and_convergence" {
  let s = @qmc.Sobol::new(dim=6, scramble_seed=42UL)
  assert_eq(s.dim(), 6)
  assert_eq(s.index(), 0UL)
  let p0 = s.next_point()
  let p1 = s.next_point()
  assert_eq(p0.length(), 6)
  for d = 0; d < 6; d = d + 1 {
    assert_true(p0[d] >= 0.0 && p0[d] < 1.0)
    assert_true(p1[d] >= 0.0 && p1[d] < 1.0)
  }

  let s2 = @qmc.Sobol::new(dim=6, scramble_seed=42UL)
  s2.fast_forward(10UL)
  let s_walk = @qmc.Sobol::new(dim=6, scramble_seed=42UL)
  for _i = 0; _i < 10; _i = _i + 1 {
    ignore(s_walk.next_point())
  }
  assert_eq(s2.next_point(), s_walk.next_point())

  s.reset()
  assert_eq(s.index(), 0UL)
  assert_eq(s.next_point(), p0)

  // Unscrambled 6D integral of sum(x_d) on [0,1)^6 (exact = 3.0) over 512 points.
  let sq = @qmc.Sobol::new(dim=6)
  let mut sum = 0.0
  for _i = 0; _i < 512; _i = _i + 1 {
    let pt = sq.next_point()
    for d = 0; d < 6; d = d + 1 {
      sum = sum + pt[d]
    }
  }
  let est = sum / 512.0
  assert_true((est - 3.0).abs() < 0.01)

  // Halton sequence bounds, reset, and fast_forward.
  let h = @qmc.Halton::new(dim=5, scramble=true, seed=7UL)
  assert_eq(h.dim(), 5)
  let hp0 = h.next_point()
  for d = 0; d < 5; d = d + 1 {
    assert_true(hp0[d] >= 0.0 && hp0[d] < 1.0)
  }
  let h2 = @qmc.Halton::new(dim=5, scramble=true, seed=7UL)
  h2.fast_forward(12UL)
  let hw = @qmc.Halton::new(dim=5, scramble=true, seed=7UL)
  for _i = 0; _i < 12; _i = _i + 1 {
    ignore(hw.next_point())
  }
  assert_eq(h2.next_point(), hw.next_point())
  h.reset()
  assert_eq(h.next_point(), hp0)
}
