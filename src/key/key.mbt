///|
/// Counter-based backend powering a pure functional `Key`.
#derive(Eq, Hash, Debug, ToJson, FromJson)
pub(all) enum Backend {
  Threefry2x32
  Philox4x32
  Threefry2x64
}

///|
/// Immutable JAX-style splittable PRNG key.
#derive(Eq, Hash, Debug, ToJson, FromJson)
pub(all) struct Key {
  k0 : UInt64
  k1 : UInt64
}

///|
/// Create a `Key` using the specified counter-based cipher backend.
pub fn Key::with_backend(seed : UInt64, backend : Backend) -> Key {
  match backend {
    Threefry2x64 => {
      let rng = @threefry.Threefry2x64::with_key(seed, 0x9E3779B97F4A7C15UL)
      { k0: rng.next_u64(), k1: rng.next_u64(), }
    }
    Threefry2x32 => {
      let rng = @threefry.Threefry2x32::with_key(
        seed.to_uint(),
        (seed >> 32).to_uint(),
      )
      { k0: rng.next_u64(), k1: rng.next_u64(), }
    }
    Philox4x32 => {
      let rng = @philox.Philox4x32::with_key(
        seed.to_uint(),
        (seed >> 32).to_uint(),
      )
      { k0: rng.next_u64(), k1: rng.next_u64(), }
    }
  }
}

///|
pub fn Key::new(seed : UInt64) -> Key {
  Key::with_backend(seed, Threefry2x64)
}

///|
pub fn Key::hash_at(self : Key, index : UInt64) -> UInt64 {
  let rng = @threefry.Threefry2x64::with_key(self.k0, self.k1)
  rng.advance(index)
  rng.next_u64()
}

///|
pub fn Key::hash_at_with(
  self : Key,
  index : UInt64,
  backend : Backend,
) -> UInt64 {
  match backend {
    Threefry2x64 => self.hash_at(index)
    Threefry2x32 => {
      let rng = @threefry.Threefry2x32::with_key(
        self.k0.to_uint(),
        self.k1.to_uint(),
      )
      rng.advance(index)
      rng.next_u64()
    }
    Philox4x32 => {
      let rng = @philox.Philox4x32::with_key(
        self.k0.to_uint(),
        self.k1.to_uint(),
      )
      rng.advance(index)
      rng.next_u64()
    }
  }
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

///|
/// Lightweight `@contract.Rng` adapter over an immutable `Key` and local
/// counter, bridging pure functional keys to every distribution and sampler.
pub struct KeyRng {
  key : Key
  backend : Backend
  mut ctr : UInt64
}

///|
/// Adapt `self` into a stateful `@contract.Rng` starting at counter zero.
pub fn Key::to_rng(self : Key) -> KeyRng {
  { key: self, backend: Threefry2x64, ctr: 0UL, }
}

///|
/// Adapt `self` into a stateful `@contract.Rng` backed by `backend`.
pub fn Key::to_rng_with(self : Key, backend : Backend) -> KeyRng {
  { key: self, backend, ctr: 0UL, }
}

///|
pub impl @contract.Rng for KeyRng with fn next_u64(self) -> UInt64 {
  let v = self.key.hash_at_with(self.ctr, self.backend)
  self.ctr = self.ctr + 1UL
  v
}

///|
pub extend KeyRng with @contract.Rng::{next_u64, next_u32, fill}
