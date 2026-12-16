/-!
# Notation

The names the definition gives Lean's numbers, in a module of their own
beneath every module that writes them: `ℤ` and `ℕ`, Lean's `Int` and
`Nat`.
-/

namespace Aontu

/-- The integers of mathematics, every whole number with no bound:
Lean's `Int`, written `ℤ` here so that it never reads as aontu's
`Integer`. -/
notation "ℤ" => Int

/-- The natural numbers, Lean's `Nat`. -/
notation "ℕ" => Nat

end Aontu
