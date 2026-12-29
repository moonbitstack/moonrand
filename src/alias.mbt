///|
/// Discrete weighted sampling:
/// - `AliasTable`: Walker-Vose O(N) build, O(1) draw for static weights.
/// - `WeightedTree`: Fenwick / binary indexed tree with O(log N) dynamic
///   updates and O(log N) draws.

///|
/// Walker-Vose O(1) alias table for sampling discrete indices in proportion
/// to non-negative weights.
pub struct AliasTable {
  prob : FixedArray[Double]
  alias_idx : FixedArray[Int32]
  n : Int32
}

///|
/// Build an `AliasTable` from non-negative weights (at least one positive).
pub fn AliasTable::new(weights : ArrayView[Double]) -> AliasTable {
  let n = weights.length()
  if n == 0 {
    abort("AliasTable::new: weights must not be empty")
  }
  let mut total = 0.0
  for i = 0; i < n; i = i + 1 {
    if weights[i] < 0.0 {
      abort("AliasTable::new: weight must not be negative")
    }
    total = total + weights[i]
  }
  if total <= 0.0 {
    abort("AliasTable::new: weights must have positive sum")
  }
  let scaled = FixedArray::make(n, 0.0)
  let small : Array[Int32] = []
  let large : Array[Int32] = []
  let nf = n.to_double()
  for i = 0; i < n; i = i + 1 {
    let p = weights[i] * nf / total
    scaled[i] = p
    if p < 1.0 {
      small.push(i)
    } else {
      large.push(i)
    }
  }
  let prob = FixedArray::make(n, 1.0)
  let alias_idx = FixedArray::make(n, 0)
  while small.length() > 0 && large.length() > 0 {
    let l = small.pop().unwrap()
    let g = large.pop().unwrap()
    prob[l] = scaled[l]
    alias_idx[l] = g
    scaled[g] = scaled[g] + scaled[l] - 1.0
    if scaled[g] < 1.0 {
      small.push(g)
    } else {
      large.push(g)
    }
  }
  while large.length() > 0 {
    let g = large.pop().unwrap()
    prob[g] = 1.0
    alias_idx[g] = g
  }
  while small.length() > 0 {
    let l = small.pop().unwrap()
    prob[l] = 1.0
    alias_idx[l] = l
  }
  { prob, alias_idx, n, }
}

///|
/// Number of categories in this table.
pub fn AliasTable::len(self : AliasTable) -> Int32 {
  self.n
}

///|
/// Draw one index in `[0, self.len())` in O(1) time.
pub fn[R : @contract.Rng] AliasTable::sample(self : AliasTable, r : R) -> Int32 {
  let i = uniform_index(r, self.n.to_int64()).to_int()
  if random(r) < self.prob[i] {
    i
  } else {
    self.alias_idx[i]
  }
}

///|
/// Draw `k` indices with replacement in O(k) time.
pub fn[R : @contract.Rng] AliasTable::sample_n(
  self : AliasTable,
  r : R,
  k : Int32,
) -> Array[Int32] {
  let out : Array[Int32] = []
  for _i = 0; _i < k; _i = _i + 1 {
    out.push(self.sample(r))
  }
  out
}

///|
/// Dynamic weighted sampler backed by a Fenwick (binary indexed) tree.
/// Supports O(log N) single-element weight updates and O(log N) sampling.
pub struct WeightedTree {
  weights : FixedArray[Double]
  tree : FixedArray[Double]
  n : Int32
  mut total : Double
}

///|
fn fenwick_add(
  tree : FixedArray[Double],
  n : Int32,
  idx : Int32,
  delta : Double,
) -> Unit {
  let mut i = idx + 1
  while i <= n {
    tree[i] = tree[i] + delta
    i = i + (i & -i)
  }
}

///|
/// Build a `WeightedTree` from initial non-negative weights.
pub fn WeightedTree::new(weights : ArrayView[Double]) -> WeightedTree {
  let n = weights.length()
  let ws = FixedArray::make(n, 0.0)
  let tree = FixedArray::make(n + 1, 0.0)
  let mut total = 0.0
  for i = 0; i < n; i = i + 1 {
    let w = weights[i]
    if w < 0.0 {
      abort("WeightedTree::new: weight must not be negative")
    }
    ws[i] = w
    total = total + w
    fenwick_add(tree, n, i, w)
  }
  { weights: ws, tree, n, total, }
}

///|
/// Number of items in the tree.
pub fn WeightedTree::len(self : WeightedTree) -> Int32 {
  self.n
}

///|
/// Current sum of all weights.
pub fn WeightedTree::total_weight(self : WeightedTree) -> Double {
  self.total
}

///|
/// Current weight at `idx`.
pub fn WeightedTree::weight_at(self : WeightedTree, idx : Int32) -> Double {
  if idx < 0 || idx >= self.n {
    abort("WeightedTree::weight_at: index out of bounds")
  }
  self.weights[idx]
}

///|
/// Set the weight at `idx` to `weight` (>= 0) in O(log N) time.
/// Setting a weight to `0.0` guarantees it will never be sampled.
pub fn WeightedTree::update(
  self : WeightedTree,
  idx : Int32,
  weight : Double,
) -> Unit {
  if idx < 0 || idx >= self.n {
    abort("WeightedTree::update: index out of bounds")
  }
  if weight < 0.0 {
    abort("WeightedTree::update: weight must not be negative")
  }
  let delta = weight - self.weights[idx]
  self.weights[idx] = weight
  self.total = self.total + delta
  fenwick_add(self.tree, self.n, idx, delta)
}

///|
/// Draw one index in proportion to current weights in O(log N) time.
/// Strictly skips zero-weight items.
pub fn[R : @contract.Rng] WeightedTree::sample(
  self : WeightedTree,
  r : R,
) -> Int32 {
  if self.n == 0 || self.total <= 0.0 {
    abort("WeightedTree::sample: total weight must be positive")
  }
  let target = random(r) * self.total
  let mut idx = 0
  let mut acc = 0.0
  let mut bit = 1
  while bit <= self.n {
    bit = bit << 1
  }
  bit = bit >> 1
  while bit > 0 {
    let next = idx + bit
    if next <= self.n && acc + self.tree[next] <= target {
      acc = acc + self.tree[next]
      idx = next
    }
    bit = bit >> 1
  }
  let mut chosen = if idx >= self.n { self.n - 1 } else { idx }
  // Guard against floating-point rounding landing on a zero-weight item.
  if self.weights[chosen] <= 0.0 {
    let mut j = chosen + 1
    while j < self.n && self.weights[j] <= 0.0 {
      j = j + 1
    }
    if j < self.n {
      chosen = j
    } else {
      let mut p = chosen - 1
      while p >= 0 && self.weights[p] <= 0.0 {
        p = p - 1
      }
      if p < 0 {
        abort("WeightedTree::sample: no positive weight remains")
      }
      chosen = p
    }
  }
  chosen
}
