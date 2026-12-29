///|
/// Shared bit rotation and jump polynomial helpers for xoshiro/xoroshiro.
fn rotl(x : UInt64, k : Int32) -> UInt64 {
  (x << k) | (x >> (64 - k))
}

///|
fn rotl32(x : UInt32, k : Int32) -> UInt32 {
  (x << k) | (x >> (32 - k))
}

///|
/// Jump by the polynomial `poly`: accumulate the state wherever the polynomial
/// has a set bit and step once per bit, then take the accumulation as the new
/// state.
fn apply_jump(
  s : FixedArray[UInt64],
  poly : FixedArray[UInt64],
  step : (FixedArray[UInt64]) -> Unit,
) -> Unit {
  let n = s.length()
  let t = FixedArray::make(n, 0UL)
  for i = 0; i < poly.length(); i = i + 1 {
    for b = 0; b < 64; b = b + 1 {
      if (poly[i] & (1UL << b)) != 0UL {
        for k = 0; k < n; k = k + 1 {
          t[k] = t[k] ^ s[k]
        }
      }
      step(s)
    }
  }
  for k = 0; k < n; k = k + 1 {
    s[k] = t[k]
  }
}
