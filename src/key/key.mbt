///|
#derive(Eq, Debug)
pub(all) struct Key {
  k0 : UInt64
  k1 : UInt64
}

///|
pub fn Key::new(seed : UInt64) -> Key {
  let rng = @threefry.Threefry2x64::with_key(seed, 0x9E3779B97F4A7C15UL)
  let k0 = rng.next_u64()
  let k1 = rng.next_u64()
  { k0, k1, }
}

///|
pub fn Key::hash_at(self : Key, index : UInt64) -> UInt64 {
  let rng = @threefry.Threefry2x64::with_key(self.k0, self.k1)
  rng.advance(index)
  rng.next_u64()
}

///|
pub fn Key::fold_in(self : Key, data : UInt64) -> Key {
  let rng = @threefry.Threefry2x64::with_key(
    self.k0 ^ data,
    self.k1 + 0x9E3779B97F4A7C15UL,
  )
  { k0: rng.next_u64(), k1: rng.next_u64(), }
}

///|
pub fn Key::split(self : Key) -> (Key, Key) {
  (self.fold_in(0UL), self.fold_in(1UL))
}

///|
pub fn Key::split_n(self : Key, n : Int32) -> Array[Key] {
  let out : Array[Key] = []
  for i = 0; i < n; i = i + 1 {
    out.push(self.fold_in(i.to_uint64()))
  }
  out
}

///|
pub fn Key::uniform_f64(self : Key, index : UInt64) -> Double {
  let u = self.hash_at(index) >> 11
  u.to_double() / 9007199254740992.0
}
