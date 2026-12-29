///|
/// Lazy sampling iterators returning standard `Iter[T]` with zero intermediate
/// array allocation.

///|
/// Infinite lazy stream of raw 64-bit words from `r`.
pub fn[R : @contract.Rng] iter_u64(r : R) -> Iter[UInt64] {
  Iter(fn() { Some(r.next_u64()) })
}

///|
/// Infinite lazy stream of uniform `Double` values in `[a, b)`.
pub fn[R : @contract.Rng] iter_uniform(
  r : R,
  a : Double,
  b : Double,
) -> Iter[Double] {
  Iter(fn() { Some(uniform(r, a, b)) })
}

///|
/// Infinite lazy stream of unbiased integers in closed `[lo, hi]`.
pub fn[R : @contract.Rng] iter_randint(
  r : R,
  lo : Int64,
  hi : Int64,
) -> Iter[Int64] {
  Iter(fn() { Some(randint(r, lo, hi)) })
}

///|
/// Infinite lazy stream of normal `N(mu, sigma^2)` samples (Ziggurat).
pub fn[R : @contract.Rng] iter_gauss(
  r : R,
  mu~ : Double = 0.0,
  sigma~ : Double = 1.0,
) -> Iter[Double] {
  Iter(fn() { Some(gauss(r, mu~, sigma~)) })
}

///|
/// Infinite lazy stream of category indices from an `AliasTable`.
pub fn[R : @contract.Rng] iter_alias(r : R, table : AliasTable) -> Iter[Int32] {
  Iter(fn() { Some(table.sample(r)) })
}
