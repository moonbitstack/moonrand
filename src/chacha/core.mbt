///|
fn rotl(x : UInt32, n : Int32) -> UInt32 {
  (x << n) | (x >> (32 - n))
}

///|
/// One ChaCha quarter round, in place on the state words.
fn quarter(
  s : Array[UInt32],
  a : Int32,
  b : Int32,
  c : Int32,
  d : Int32,
) -> Unit {
  s[a] = s[a] + s[b]
  s[d] = s[d] ^ s[a]
  s[d] = rotl(s[d], 16)
  s[c] = s[c] + s[d]
  s[b] = s[b] ^ s[c]
  s[b] = rotl(s[b], 12)
  s[a] = s[a] + s[b]
  s[d] = s[d] ^ s[a]
  s[d] = rotl(s[d], 8)
  s[c] = s[c] + s[d]
  s[b] = s[b] ^ s[c]
  s[b] = rotl(s[b], 7)
}

///|
/// Expand the key, nonce and counter into a fresh keystream block and write it
/// into `words`. Returns the advanced 32-bit counter.
fn generate_block_into(
  key : Array[UInt32],
  nonce0 : UInt32,
  nonce1 : UInt32,
  nonce2 : UInt32,
  ctr : UInt32,
  words : Array[UInt32],
  rounds : Int32,
) -> UInt32 {
  let s = Array::make(16, 0U)
  s[0] = 0x61707865U
  s[1] = 0x3320646eU
  s[2] = 0x79622d32U
  s[3] = 0x6b206574U
  for i = 0; i < 8; i = i + 1 {
    s[4 + i] = key[i]
  }
  s[12] = ctr
  s[13] = nonce0
  s[14] = nonce1
  s[15] = nonce2
  let v = Array::make(16, 0U)
  for i = 0; i < 16; i = i + 1 {
    v[i] = s[i]
  }
  for _r = 0; _r < rounds; _r = _r + 1 {
    if _r % 2 == 0 {
      quarter(s, 0, 4, 8, 12)
      quarter(s, 1, 5, 9, 13)
      quarter(s, 2, 6, 10, 14)
      quarter(s, 3, 7, 11, 15)
    } else {
      quarter(s, 0, 5, 10, 15)
      quarter(s, 1, 6, 11, 12)
      quarter(s, 2, 7, 8, 13)
      quarter(s, 3, 4, 9, 14)
    }
  }
  for i = 0; i < 16; i = i + 1 {
    words[i] = v[i] + s[i]
  }
  ctr + 1U
}

///|
/// Produce the next 64-bit word and return the advanced counter and position.
fn chacha_next_u64(
  key : Array[UInt32],
  nonce0 : UInt32,
  nonce1 : UInt32,
  nonce2 : UInt32,
  ctr : UInt32,
  words : Array[UInt32],
  pos : Int32,
  rounds : Int32,
) -> (UInt64, UInt32, Int32) {
  if pos >= 16 {
    let ctr = generate_block_into(
      key, nonce0, nonce1, nonce2, ctr, words, rounds,
    )
    (words[0].to_uint64() | (words[1].to_uint64() << 32), ctr, 2)
  } else {
    let lo = words[pos]
    let hi = words[pos + 1]
    (lo.to_uint64() | (hi.to_uint64() << 32), ctr, pos + 2)
  }
}

///|
fn key_from_seed(seed : BytesView) -> Array[UInt32] {
  let key = Array::make(8, 0U)
  let n = seed.length()
  for i = 0; i < 8; i = i + 1 {
    let mut w = 0U
    for j = 0; j < 4; j = j + 1 {
      let idx = i * 4 + j
      let b = if idx < n { seed[idx].to_uint() } else { 0U }
      w = w | (b << (j * 8))
    }
    key[i] = w
  }
  key
}

///|
fn new_chacha(seed : BytesView) -> (Array[UInt32], Array[UInt32]) {
  let key = key_from_seed(seed)
  let words = Array::make(16, 0U)
  (key, words)
}

///|
/// Overwrite key words and wipe buffered keystream words for NIST SP 800-90A
/// style online reseeding.
fn reseed_into(
  key : Array[UInt32],
  words : Array[UInt32],
  seed : BytesView,
) -> Unit {
  let fresh = key_from_seed(seed)
  for i = 0; i < 8; i = i + 1 {
    key[i] = fresh[i]
  }
  for i = 0; i < 16; i = i + 1 {
    words[i] = 0U
  }
}

///|
fn chacha_word_pos(ctr : UInt32, pos : Int32) -> UInt64 {
  if pos >= 16 {
    ctr.to_uint64() * 16UL
  } else {
    (ctr - 1U).to_uint64() * 16UL + pos.to_uint64()
  }
}

///|
/// Where a seek lands: only whole blocks can be skipped without generating
/// them, so the block counter moves and the position inside the block is set.
/// A remainder that is not zero generates the block it lands in.
fn chacha_advance(
  key : Array[UInt32],
  nonce0 : UInt32,
  nonce1 : UInt32,
  nonce2 : UInt32,
  words : Array[UInt32],
  ctr : UInt32,
  pos : Int32,
  rounds : Int32,
  n : UInt64,
) -> (UInt32, Int32) {
  let mut skip = n
  let left = ((16 - pos) / 2).to_uint64()
  if skip < left {
    return (ctr, pos + skip.to_int() * 2)
  }
  skip = skip - left
  let blocks = skip / 8UL
  let rest = (skip % 8UL).to_int()
  let moved = (ctr.to_uint64() + blocks).to_uint()
  if rest == 0 {
    (moved, 16)
  } else {
    ignore(
      generate_block_into(key, nonce0, nonce1, nonce2, moved, words, rounds),
    )
    // The block just written is the one the seek lands in, so the counter has
    // already moved past it; the next block generated is `moved + 1`.
    (moved + 1U, rest * 2)
  }
}
