///|
/// Single-pass streaming reservoir samplers:
/// - `Reservoir[T]`: Li's Algorithm L geometric skip, O(k(1 + log(N/k))).
/// - `WeightedReservoir[T]`: Efraimidis-Spirakis A-ExpJ weighted reservoir
///   without replacement.

///|
/// Uniform single-pass streaming reservoir of capacity `k` using Algorithm L.
pub struct Reservoir[T] {
  k : Int32
  buf : Array[T]
  mut seen : Int64
  mut w : Double
  mut next_skip : Int64
  mut init_w : Bool
}

///|
/// Create a new `Reservoir` holding up to `k` uniformly sampled items.
pub fn[T] Reservoir::new(k : Int32) -> Reservoir[T] {
  if k < 0 {
    abort("Reservoir::new: k must not be negative")
  }
  { k, buf: [], seen: 0L, w: 1.0, next_skip: 0L, init_w: false, }
}

///|
/// Current number of items stored in the reservoir.
pub fn[T] Reservoir::len(self : Reservoir[T]) -> Int32 {
  self.buf.length()
}

///|
/// Total number of items observed so far.
pub fn[T] Reservoir::seen(self : Reservoir[T]) -> Int64 {
  self.seen
}

///|
/// Whether the reservoir has reached capacity `k`.
pub fn[T] Reservoir::is_full(self : Reservoir[T]) -> Bool {
  self.buf.length() >= self.k
}

///|
/// Snapshot of the currently retained sample.
pub fn[T] Reservoir::items(self : Reservoir[T]) -> Array[T] {
  self.buf.copy()
}

///|
fn[R : @contract.Rng] geom_skip(r : R, w : Double) -> Int64 {
  let mut u = random(r)
  while u <= 0.0 || u >= 1.0 {
    u = random(r)
  }
  (@math.ln(u) / @math.ln(1.0 - w)).floor().to_int64() + 1L
}

///|
fn[R : @contract.Rng] shrink_w(r : R, w : Double, k : Int32) -> Double {
  let mut u = random(r)
  while u <= 0.0 {
    u = random(r)
  }
  w * @math.exp(@math.ln(u) / k.to_double())
}

///|
/// Observe one element from the stream.
pub fn[R : @contract.Rng, T] Reservoir::push(
  self : Reservoir[T],
  r : R,
  item : T,
) -> Unit {
  if self.k == 0 {
    self.seen = self.seen + 1L
    return
  }
  self.seen = self.seen + 1L
  if self.buf.length() < self.k {
    self.buf.push(item)
    return
  }
  if !self.init_w {
    self.init_w = true
    self.w = shrink_w(r, 1.0, self.k)
    self.next_skip = self.seen - 1L + geom_skip(r, self.w)
  }
  if self.seen == self.next_skip {
    let idx = uniform_index(r, self.k.to_int64()).to_int()
    self.buf[idx] = item
    self.w = shrink_w(r, self.w, self.k)
    self.next_skip = self.seen + geom_skip(r, self.w)
  }
}

///|
/// Weighted single-pass streaming reservoir without replacement using the
/// Efraimidis-Spirakis A-ExpJ algorithm (IPL 2006).
pub struct WeightedReservoir[T] {
  k : Int32
  buf : Array[T]
  keys : Array[Double]
  mut seen : Int64
  mut min_idx : Int32
}

///|
/// Create a new `WeightedReservoir` holding up to `k` items.
pub fn[T] WeightedReservoir::new(k : Int32) -> WeightedReservoir[T] {
  if k < 0 {
    abort("WeightedReservoir::new: k must not be negative")
  }
  { k, buf: [], keys: [], seen: 0L, min_idx: 0, }
}

///|
/// Current number of items stored.
pub fn[T] WeightedReservoir::len(self : WeightedReservoir[T]) -> Int32 {
  self.buf.length()
}

///|
/// Total number of items observed so far.
pub fn[T] WeightedReservoir::seen(self : WeightedReservoir[T]) -> Int64 {
  self.seen
}

///|
/// Snapshot of the currently retained weighted sample.
pub fn[T] WeightedReservoir::items(self : WeightedReservoir[T]) -> Array[T] {
  self.buf.copy()
}

///|
fn find_min_key(keys : Array[Double]) -> Int32 {
  let mut idx = 0
  let mut mv = keys[0]
  for i = 1; i < keys.length(); i = i + 1 {
    if keys[i] < mv {
      mv = keys[i]
      idx = i
    }
  }
  idx
}

///|
/// Observe one element with non-negative `weight`. Zero-weight items are
/// ignored and never enter the reservoir.
pub fn[R : @contract.Rng, T] WeightedReservoir::push(
  self : WeightedReservoir[T],
  r : R,
  item : T,
  weight : Double,
) -> Unit {
  if weight < 0.0 {
    abort("WeightedReservoir::push: weight must not be negative")
  }
  self.seen = self.seen + 1L
  if self.k == 0 || weight == 0.0 {
    return
  }
  let mut u = random(r)
  while u <= 0.0 {
    u = random(r)
  }
  // Efraimidis-Spirakis exponential key in log-space avoids overflow/underflow.
  let key = @math.ln(u) / weight
  if self.buf.length() < self.k {
    self.buf.push(item)
    self.keys.push(key)
    if self.buf.length() == self.k {
      self.min_idx = find_min_key(self.keys)
    }
    return
  }
  if key > self.keys[self.min_idx] {
    self.buf[self.min_idx] = item
    self.keys[self.min_idx] = key
    self.min_idx = find_min_key(self.keys)
  }
}
