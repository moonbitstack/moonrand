///|
struct StubSeqRng {
  vals : Array[UInt64]
  mut idx : Int32
}

///|
impl @contract.Rng for StubSeqRng with fn next_u64(self) -> UInt64 {
  let v = self.vals[self.idx % self.vals.length()]
  self.idx = self.idx + 1
  v
}

///|
test "lemire_u64_below_rejection_path_and_u32_below" {
  // Bound = 2^63 + 1 exercises the exact Lemire rejection threshold branch.
  let bound = 0x8000000000000001UL
  // First draw: 0UL gives (lo=0, hi=0) which is < thresh, forcing retry.
  // Second draw: 0xFFFFFFFFFFFFFFFFUL gives (lo >= thresh, hi=0x8000000000000000UL).
  let stub : StubSeqRng = { vals: [0UL, 0xFFFFFFFFFFFFFFFFUL], idx: 0, }
  let res = @moonrand.u64_below(stub, bound)
  assert_true(res < bound)
  assert_eq(stub.idx, 2)

  let r = @moonrand.seeded(b"lemire-test-seed")
  for _i = 0; _i < 1000; _i = _i + 1 {
    assert_true(@moonrand.u32_below(r, 7U) < 7U)
    assert_true(@moonrand.u64_below(r, 13UL) < 13UL)
  }
}

///|
test "alias_table_and_weighted_tree" {
  let r = @moonrand.seeded(b"alias-tree-seed!!")
  let weights : Array[Double] = [1.0, 2.0, 5.0, 2.0]
  let table = @moonrand.AliasTable::new(weights[:])
  assert_eq(table.len(), 4)
  let counts = [0, 0, 0, 0]
  let n = 100000
  for _i = 0; _i < n; _i = _i + 1 {
    let idx = table.sample(r)
    counts[idx] = counts[idx] + 1
  }
  let expected = [0.1, 0.2, 0.5, 0.2]
  for i = 0; i < 4; i = i + 1 {
    let freq = counts[i].to_double() / n.to_double()
    assert_true((freq - expected[i]).abs() < 0.01)
  }
  assert_eq(table.sample_n(r, 16).length(), 16)

  // Dynamic Fenwick tree: zero out index 2 and verify it is never sampled.
  let tree = @moonrand.WeightedTree::new(weights[:])
  assert_eq(tree.len(), 4)
  assert_true((tree.total_weight() - 10.0).abs() < 1.0e-12)
  tree.update(2, 0.0)
  assert_eq(tree.weight_at(2), 0.0)
  assert_true((tree.total_weight() - 5.0).abs() < 1.0e-12)
  for _i = 0; _i < 5000; _i = _i + 1 {
    assert_true(tree.sample(r) != 2)
  }
}

///|
test "reservoir_and_weighted_reservoir" {
  let r = @moonrand.seeded(b"reservoir-seed!!!")
  let res : @moonrand.Reservoir[Int32] = @moonrand.Reservoir::new(50)
  for i = 0; i < 10000; i = i + 1 {
    res.push(r, i)
  }
  assert_eq(res.len(), 50)
  assert_eq(res.seen(), 10000L)
  assert_true(res.is_full())
  let items = res.items()
  assert_eq(items.length(), 50)
  for i = 0; i < 50; i = i + 1 {
    assert_true(items[i] >= 0 && items[i] < 10000)
  }

  let wr : @moonrand.WeightedReservoir[Int32] = @moonrand.WeightedReservoir::new(
    3,
  )
  wr.push(r, 0, 0.0)
  wr.push(r, 1, 1000.0)
  wr.push(r, 2, 1000.0)
  wr.push(r, 3, 1000.0)
  wr.push(r, 4, 0.0)
  assert_eq(wr.len(), 3)
  assert_eq(wr.seen(), 5L)
  for x in wr.items() {
    assert_true(x >= 1 && x <= 3)
  }
}

///|
test "feistel_permuter_strict_bijection_on_prime" {
  let n = 10007L
  let p = @moonrand.Permuter::new(n~, seed=123456789UL)
  assert_eq(p.len(), n)
  let seen = FixedArray::make(n.to_int(), false)
  for i = 0L; i < n; i = i + 1L {
    let y = p.forward(i)
    assert_true(y >= 0L && y < n)
    assert_true(!seen[y.to_int()])
    seen[y.to_int()] = true
    assert_eq(p.inverse(y), i)
  }
  assert_eq(@moonrand.permute_index(42L, n, 123456789UL), p.forward(42L))
}

///|
test "new_distributions_and_truncated_normal_tail" {
  let r = @moonrand.seeded(b"new-dists-seed!!!")
  // Extreme tail truncated normal on [4.0, 6.0].
  let tn_n = 5000
  let mut sum = 0.0
  for _i = 0; _i < tn_n; _i = _i + 1 {
    let v = @moonrand.truncated_normal(r, mu=0.0, sigma=1.0, low=4.0, high=6.0)
    assert_true(v >= 4.0 && v <= 6.0)
    sum = sum + v
  }
  let mean = sum / tn_n.to_double()
  // Theoretical E[Z | 4 <= Z <= 6] ~ 4.2256
  assert_true(mean > 4.1 && mean < 4.35)

  for _i = 0; _i < 100; _i = _i + 1 {
    let z = @moonrand.zipf(r, 20L, 1.5)
    assert_true(z >= 1L && z <= 20L)
    let nb = @moonrand.negative_binomial(r, 5.0, 0.4)
    assert_true(nb >= 0L)
    let hg = @moonrand.hypergeometric(r, 10L, 15L, 8L)
    assert_true(hg >= 0L && hg <= 8L)
  }

  let mn = @moonrand.multinomial(r, 100L, [0.2, 0.3, 0.5][:])
  assert_eq(mn.length(), 3)
  assert_eq(mn[0] + mn[1] + mn[2], 100L)

  let sp = @moonrand.unit_sphere(r, 5)
  assert_eq(sp.length(), 5)
  let mut norm2 = 0.0
  for i = 0; i < 5; i = i + 1 {
    norm2 = norm2 + sp[i] * sp[i]
  }
  assert_true((norm2 - 1.0).abs() < 1.0e-12)

  let (qw, qx, qy, qz) = @moonrand.haar_quat(r)
  let qnorm2 = qw * qw + qx * qx + qy * qy + qz * qz
  assert_true((qnorm2 - 1.0).abs() < 1.0e-12)
}

///|
test "lazy_stream_iterators_match_explicit_loop" {
  let r1 = @moonrand.seeded(b"stream-iter-seed")
  let r2 = @moonrand.seeded(b"stream-iter-seed")
  let got_u = @moonrand.iter_u64(r1).take(100).collect()
  for i = 0; i < 100; i = i + 1 {
    assert_eq(got_u[i], r2.next_u64())
  }
  let got_g = @moonrand.iter_gauss(r1, mu=2.0, sigma=0.5).take(50).collect()
  for i = 0; i < 50; i = i + 1 {
    assert_eq(got_g[i], @moonrand.gauss(r2, mu=2.0, sigma=0.5))
  }
  let tbl = @moonrand.AliasTable::new([1.0, 3.0][:])
  let got_a = @moonrand.iter_alias(r1, tbl).take(50).collect()
  for i = 0; i < 50; i = i + 1 {
    assert_eq(got_a[i], tbl.sample(r2))
  }
  assert_eq(
    @moonrand.iter_uniform(r1, -1.0, 1.0).take(10).collect().length(),
    10,
  )
  assert_eq(@moonrand.iter_randint(r1, 0L, 9L).take(10).collect().length(), 10)
}
