/-!
# Scalar types

A scalar type by the convention of `path()`: a value a call makes from
text its grammar reads, `semver("1.2.3")`, of a kind of its own that the
bare word names, `semver`, sharing no value with any other kind, and
holding its canonical text. The grammar is the host's (`Host.scalar` in
`spec/Aontu/Admits.lean`), so nothing proved of a type rests on what it
reads. What the definition holds of each type is in `ScalarSpec`: its
name, the canonical text of what the grammar reads, and its order, a
total preorder on texts. Two values are equal when their canonical
texts are; the order may hold two texts level, as semver's holds two
versions that differ in their build alone. `semver` is the one type,
and each type after it adds an instance.
-/

namespace Aontu

/-! ## Orders -/

/-- A strict total order, decided: irreflexive, transitive, and any two
things one below the other or equal. -/
structure Strict (α : Type) where
  lt : α → α → Bool
  irrefl : ∀ a, lt a a = false
  trans : ∀ {a b c}, lt a b = true → lt b c = true → lt a c = true
  total : ∀ a b, lt a b = true ∨ a = b ∨ lt b a = true

theorem Strict.eq_of_not_lt {α : Type} (o : Strict α) {a b : α} (h₁ : o.lt a b = false)
    (h₂ : o.lt b a = false) : a = b := by
  rcases o.total a b with h | h | h
  · rw [h₁] at h; exact nomatch h
  · exact h
  · rw [h₂] at h; exact nomatch h

/-- The natural numbers in their order. -/
def Strict.nat : Strict Nat where
  lt a b := decide (a < b)
  irrefl a := decide_eq_false (Nat.lt_irrefl a)
  trans h₁ h₂ := decide_eq_true (Nat.lt_trans (of_decide_eq_true h₁) (of_decide_eq_true h₂))
  total a b := by
    rcases Nat.lt_trichotomy a b with h | h | h
    · exact .inl (decide_eq_true h)
    · exact .inr (.inl h)
    · exact .inr (.inr (decide_eq_true h))

/-- Lists in the order of their first difference, a list below any
longer list it begins. -/
def Strict.lexLt {α : Type} (o : Strict α) : List α → List α → Bool
  | [], [] => false
  | [], _ :: _ => true
  | _ :: _, [] => false
  | a :: as, b :: bs => o.lt a b || (!o.lt b a && o.lexLt as bs)

theorem Strict.lexLt_irrefl {α : Type} (o : Strict α) : ∀ l : List α, o.lexLt l l = false
  | [] => rfl
  | a :: as => by simp only [Strict.lexLt, o.irrefl, o.lexLt_irrefl as]; rfl

theorem Strict.lexLt_trans {α : Type} (o : Strict α) :
    ∀ {l₁ l₂ l₃ : List α}, o.lexLt l₁ l₂ = true → o.lexLt l₂ l₃ = true → o.lexLt l₁ l₃ = true
  | [], [], _, h, _ => nomatch h
  | [], _ :: _, [], _, h => nomatch h
  | [], _ :: _, _ :: _, _, _ => rfl
  | _ :: _, [], _, h, _ => nomatch h
  | _ :: _, _ :: _, [], _, h => nomatch h
  | a :: as, b :: bs, c :: cs, h₁, h₂ => by
    change (o.lt a b || (!o.lt b a && o.lexLt as bs)) = true at h₁
    change (o.lt b c || (!o.lt c b && o.lexLt bs cs)) = true at h₂
    show (o.lt a c || (!o.lt c a && o.lexLt as cs)) = true
    cases hac : o.lt a c with
    | true => rfl
    | false =>
      cases hab : o.lt a b with
      | true =>
        cases hbc : o.lt b c with
        | true => rw [o.trans hab hbc] at hac; exact nomatch hac
        | false =>
          rw [hbc] at h₂
          cases hcb : o.lt c b with
          | true => rw [hcb] at h₂; exact nomatch h₂
          | false => rw [o.eq_of_not_lt hbc hcb, hac] at hab; exact nomatch hab
      | false =>
        rw [hab] at h₁
        cases hba : o.lt b a with
        | true => rw [hba] at h₁; exact nomatch h₁
        | false =>
          rw [hba] at h₁
          have e := o.eq_of_not_lt hab hba
          rw [← e, hac] at h₂
          cases hca : o.lt c a with
          | true => rw [hca] at h₂; exact nomatch h₂
          | false =>
            rw [hca] at h₂
            have h₁' : o.lexLt as bs = true := h₁
            have h₂' : o.lexLt bs cs = true := h₂
            exact o.lexLt_trans h₁' h₂'

theorem Strict.lexLt_total {α : Type} (o : Strict α) :
    ∀ l₁ l₂ : List α, o.lexLt l₁ l₂ = true ∨ l₁ = l₂ ∨ o.lexLt l₂ l₁ = true
  | [], [] => .inr (.inl rfl)
  | [], _ :: _ => .inl rfl
  | _ :: _, [] => .inr (.inr rfl)
  | a :: as, b :: bs => by
    show (o.lt a b || (!o.lt b a && o.lexLt as bs)) = true ∨ a :: as = b :: bs ∨
      (o.lt b a || (!o.lt a b && o.lexLt bs as)) = true
    rcases o.total a b with h | h | h
    · rw [h]; exact .inl rfl
    · subst h
      rw [o.irrefl]
      rcases o.lexLt_total as bs with h' | h' | h'
      · exact .inl h'
      · exact .inr (.inl (by rw [h']))
      · exact .inr (.inr h')
    · rw [h]; exact .inr (.inr rfl)

/-- Lists in lexicographic order, a strict total order where their
elements are in one. -/
def Strict.lex {α : Type} (o : Strict α) : Strict (List α) where
  lt := o.lexLt
  irrefl := o.lexLt_irrefl
  trans := o.lexLt_trans
  total := o.lexLt_total

/-! ## The structure of a scalar type -/

/-- What the definition holds of a scalar type: its name, which is the
bare word for its kind and the name of the call that makes a value;
the canonical text of a value made from text its grammar reads; and
its order on texts, a total preorder. -/
structure ScalarSpec where
  name : String
  canon : String → String
  le : String → String → Bool
  refl : ∀ a, le a a = true
  trans : ∀ {a b c}, le a b = true → le b c = true → le a c = true
  total : ∀ a b, le a b = true ∨ le b a = true

/-- The total preorder a key under a strict total order gives texts:
`a` is at or below `b` where `b`'s key is not below `a`'s. -/
def Strict.preorder {κ : Type} (o : Strict κ) (key : String → κ) (name : String)
    (canon : String → String) : ScalarSpec where
  name := name
  canon := canon
  le a b := !o.lt (key b) (key a)
  refl a := (congrArg (!·) (o.irrefl (key a))).trans rfl
  trans {a b c} h₁ h₂ := by
    change (!o.lt (key b) (key a)) = true at h₁
    change (!o.lt (key c) (key b)) = true at h₂
    show (!o.lt (key c) (key a)) = true
    cases h : o.lt (key c) (key a) with
    | false => rfl
    | true =>
      rcases o.total (key b) (key a) with h' | h' | h'
      · rw [h'] at h₁; exact nomatch h₁
      · rw [h', h] at h₂; exact nomatch h₂
      · rw [o.trans h h'] at h₂; exact nomatch h₂
  total a b := by
    show (!o.lt (key b) (key a)) = true ∨ (!o.lt (key a) (key b)) = true
    rcases o.total (key a) (key b) with h | h | h
    · cases h' : o.lt (key b) (key a)
      · exact .inl rfl
      · have h'' := o.trans h h'
        rw [o.irrefl] at h''; exact nomatch h''
    · rw [h, o.irrefl]; exact .inl rfl
    · cases h' : o.lt (key a) (key b)
      · exact .inr rfl
      · have h'' := o.trans h h'
        rw [o.irrefl] at h''; exact nomatch h''

/-! ## Semver

Semantic Versioning 2.0.0 (semver.org): `version-core ["-" pre-release]
["+" build]`, read by the grammar `grammar/format/semver.abnf`. The
canonical text is the text itself. The order is §11's precedence: the
three numbers of the version core by value, at any size; a pre-release
below its release; among pre-releases, identifier by identifier, a
numeric one by value and below any alphanumeric one, alphanumeric ones
by ASCII code, and a longer list above one it begins; the build no part
of it. -/

/-- A text cut at each `sep` it holds, `[[]]` for the empty text. -/
def splitOn (sep : Char) : List Char → List (List Char)
  | [] => [[]]
  | c :: cs =>
    if c = sep then [] :: splitOn sep cs
    else match splitOn sep cs with
      | w :: ws => (c :: w) :: ws
      | [] => [[c]]

/-- The number decimal digits write, at any size. -/
def digitsValue (cs : List Char) : Nat :=
  cs.foldl (fun n c => 10 * n + (c.toNat - '0'.toNat)) 0

/-- Whether a text is one or more ASCII digits. -/
def allDigits (cs : List Char) : Bool := !cs.isEmpty && cs.all Char.isDigit

/-- A pre-release identifier's place in precedence: a numeric one, all
digits, `[0, n]` for the number `n` it writes, below every other, which
is `1` and then its characters' codes. -/
def semverIdKey (cs : List Char) : List Nat :=
  if allDigits cs then [0, digitsValue cs] else 1 :: cs.map Char.toNat

/-- A version's place in precedence: the version core's numbers, each by
value, then each pre-release identifier by `semverIdKey`, or `[2]`, above
every identifier, for a release; the build, after the first `+`, is
dropped. -/
def semverKey (s : String) : List (List Nat) :=
  let v := s.toList.takeWhile (· ≠ '+')
  let core := v.takeWhile (· ≠ '-')
  (splitOn '.' core).map (fun p => [digitsValue p]) ++
    if core.length = v.length then [[2]] else (splitOn '.' (v.drop (core.length + 1))).map semverIdKey

/-- The precedence key's order: numbers in order, lists of them and lists
of those lexicographically. -/
def semverOrd : Strict (List (List Nat)) := Strict.nat.lex.lex

/-- Semver: its text canonical as written, ordered by precedence. -/
def semverSpec : ScalarSpec := semverOrd.preorder semverKey "semver" id

/-- The precedence ignores the build: a version and the same version
with a build are level. -/
theorem semverKey_build (v b : List Char) (hv : '+' ∉ v) :
    semverKey (String.mk (v ++ '+' :: b)) = semverKey (String.mk v) := by
  have h : ∀ l : List Char, '+' ∉ l → (l ++ '+' :: b).takeWhile (· ≠ '+') = l.takeWhile (· ≠ '+') := by
    intro l hl
    induction l with
    | nil => simp
    | cons c cs ih =>
      have hc : c ≠ '+' := fun e => hl (e ▸ List.mem_cons_self)
      have hcs : '+' ∉ cs := fun m => hl (List.mem_cons_of_mem c m)
      simp only [List.cons_append, List.takeWhile_cons, hc, ne_eq, not_false_eq_true,
        decide_true, ih hcs]
  simp only [semverKey, String.toList, h v hv]

/-- The order of §11, decided on its cases: `1.9.0` below `1.10.0`; a
pre-release below its release; `beta.2` below `beta.11`; `alpha.1` below
`alpha.beta`; `alpha` below `alpha.1`; `Beta` below `beta`, by ASCII
code; numbers past `2 ^ 64` by value; and the build ignored. -/
example : semverSpec.le "1.9.0" "1.10.0" = true ∧ semverSpec.le "1.10.0" "1.9.0" = false := by
  decide

example : semverSpec.le "1.0.0-rc.1" "1.0.0" = true ∧ semverSpec.le "1.0.0" "1.0.0-rc.1" = false := by
  decide

example : semverSpec.le "1.0.0-beta.2" "1.0.0-beta.11" = true ∧
    semverSpec.le "1.0.0-beta.11" "1.0.0-beta.2" = false := by
  decide

example : semverSpec.le "1.0.0-alpha.1" "1.0.0-alpha.beta" = true ∧
    semverSpec.le "1.0.0-alpha.beta" "1.0.0-alpha.1" = false := by
  decide

example : semverSpec.le "1.0.0-alpha" "1.0.0-alpha.1" = true ∧
    semverSpec.le "1.0.0-alpha.1" "1.0.0-alpha" = false := by
  decide

example : semverSpec.le "1.0.0-Beta" "1.0.0-beta" = true ∧
    semverSpec.le "1.0.0-beta" "1.0.0-Beta" = false := by
  decide

example : semverSpec.le "18446744073709551616.0.0" "18446744073709551617.0.0" = true ∧
    semverSpec.le "18446744073709551617.0.0" "18446744073709551616.0.0" = false := by
  decide

example : semverSpec.le "1.0.0+a" "1.0.0+b" = true ∧ semverSpec.le "1.0.0+b" "1.0.0+a" = true := by
  decide

/-! ## The types -/

/-- The scalar types, each made by a call and named by a bare word. -/
inductive ScalarType where
  | semver
  deriving DecidableEq, Repr, Inhabited

/-- What the definition holds of each type. -/
def ScalarType.spec : ScalarType → ScalarSpec
  | .semver => semverSpec

/-- The type's name: its kind's bare word and its call's name. -/
def ScalarType.name (t : ScalarType) : String := t.spec.name

/-- The type's order on texts: `t.le a b` where `a` is at or below `b`. -/
def ScalarType.le (t : ScalarType) (a b : String) : Bool := t.spec.le a b

theorem ScalarType.le_refl (t : ScalarType) (a : String) : t.le a a = true := t.spec.refl a

theorem ScalarType.le_trans (t : ScalarType) {a b c : String} (h₁ : t.le a b = true)
    (h₂ : t.le b c = true) : t.le a c = true :=
  t.spec.trans h₁ h₂

theorem ScalarType.le_total (t : ScalarType) (a b : String) : t.le a b = true ∨ t.le b a = true :=
  t.spec.total a b

/-- Of two texts, one is strictly below the other where the other is not
at or below it, and then the first is at or below the second. -/
theorem ScalarType.le_of_not_le (t : ScalarType) {a b : String} (h : t.le a b = false) :
    t.le b a = true := by
  rcases t.le_total a b with h' | h'
  · rw [h] at h'; exact nomatch h'
  · exact h'

/-- Every type, for what ranges over them. -/
def ScalarType.all : List ScalarType := [.semver]

theorem ScalarType.mem_all : ∀ t : ScalarType, t ∈ ScalarType.all
  | .semver => List.mem_cons_self

/-- The type a name names, where one does. -/
def ScalarType.named? (s : String) : Option ScalarType := ScalarType.all.find? (·.name == s)

theorem ScalarType.named?_name : ∀ t : ScalarType, ScalarType.named? t.name = some t
  | .semver => rfl

theorem ScalarType.named?_eq {s : String} {t : ScalarType} (h : ScalarType.named? s = some t) :
    s = t.name := by
  unfold ScalarType.named? at h
  have e := List.find?_some h
  exact (beq_iff_eq.mp e).symm

end Aontu
