///|
/// Shared constants and helpers for the Threefry ARX counter-based family.
const PARITY : UInt64 = 0x1BD11BDAA9FC1A22UL

///|
const PARITY32 : UInt32 = 0x1BD11BDAU

///|
/// The rotation constants for 4-word Threefry, in pairs.
fn threefry_rotations() -> FixedArray[Int32] {
  [14, 16, 52, 57, 23, 40, 5, 37, 25, 33, 46, 12, 58, 22, 32, 32]
}

///|
fn mix64(z0 : UInt64) -> UInt64 {
  let mut z = z0 + 0x9E3779B97F4A7C15UL
  z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9UL
  z = (z ^ (z >> 27)) * 0x94D049BB133111EBUL
  z ^ (z >> 31)
}

///|
fn rotl64(x : UInt64, k : Int32) -> UInt64 {
  (x << k) | (x >> (64 - k))
}

///|
fn rotl32(x : UInt32, k : Int32) -> UInt32 {
  (x << k) | (x >> (32 - k))
}
