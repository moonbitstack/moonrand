///|
fn main {
  let root = @key.Key::new(2026UL)
  let (left, right) = root.split()
  let workers = root.split_n(4)
  let child = left.fold_in(99UL)

  println("root.hash_at(0) = \{root.hash_at(0UL)}")
  println("left.uniform_f64(0) = \{left.uniform_f64(0UL)}")
  println("right.uniform_f64(0) = \{right.uniform_f64(0UL)}")
  println("child.hash_at(1) = \{child.hash_at(1UL)}")
  println("workers = \{workers.length()}")
}
