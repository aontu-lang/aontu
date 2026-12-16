import Aontu.Calendar
import Aontu.Text

/-!
# Scalar types

A scalar type by the convention of `path()`: a value a call makes from
text its grammar reads, `semver("1.2.3")`, of a kind of its own that the
bare word names, `semver`, sharing no value with any other kind, and
holding its canonical text. The grammar is the host's (`Host.scalar` in
`spec/Aontu/Admits.lean`), so nothing proved of a type rests on what it
reads, and so are the fields it reads in a text (`Host.reading`), from
which the definition computes the canonical text: a canonical spelling
and a decoding are the definition's, not the host's. What the
definition holds of each type is in `ScalarSpec`: its name, the name of
the format that reads its grammar and those of the encodings a second
argument names, the canonical text of what a grammar reads, which a
type may refuse with a reason, its order on texts, a total preorder
with a placement, which holds two texts placed where the order compares
them as their values compare: every two for a total order, and for
`duration` the pairs one of which is no shorter than the other from
every start; and the size `len` reads in a value, where it has one. Two
values are equal when their canonical texts are; the order may hold two
texts level, as semver's holds two versions that differ in their build
alone. The types are `semver`, `date`, `time`, `datetime`, `duration`,
the identifiers `uuid`, `uri`, `ipv4`, `ipv6` and `email`, and `bytes`,
which a second argument may read from one of three encodings, each a
grammar of its own, and whose value has a size, its bytes, which `len`
reads.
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

/-- A total preorder on texts, decided: reflexive, transitive, and any
two texts one at or below the other. -/
structure TotalPre where
  le : String → String → Bool
  refl : ∀ a, le a a = true
  trans : ∀ {a b c}, le a b = true → le b c = true → le a c = true
  total : ∀ a b, le a b = true ∨ le b a = true

/-- The total preorder a key under a strict total order gives texts:
`a` is at or below `b` where `b`'s key is not below `a`'s. -/
def Strict.preorder {κ : Type} (o : Strict κ) (key : String → κ) : TotalPre where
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

theorem Strict.nat_preorder_le {key : String → Nat} {a b : String} :
    (Strict.nat.preorder key).le a b = true ↔ key a ≤ key b := by
  show (!decide (key b < key a)) = true ↔ _
  cases h : decide (key b < key a)
  · exact ⟨fun _ => Nat.not_lt.mp (of_decide_eq_false h), fun _ => rfl⟩
  · exact ⟨(fun e => nomatch e), fun e => absurd (of_decide_eq_true h) (Nat.not_lt.mpr e)⟩

/-- A clock as a grammar reads it: the hour, minute and second written,
the fraction's digits, and the offset from UTC in minutes east of it. -/
structure Clock where
  hour : Nat
  minute : Nat
  second : Nat
  frac : List Nat
  offset : Int
  deriving DecidableEq, Repr, Inhabited

/-- The units a duration is written in. -/
inductive DurationUnit where
  | year | month | week | day | hour | minute | second
  deriving DecidableEq, Repr, Inhabited

/-- The fields a type's grammar reads in a text it reads whole: none
beyond the text for `semver` and `date`, a clock for `time`, a date and
a clock for `datetime`, and a duration's numbers, each with its unit, in
the order written. -/
inductive Reading where
  | text
  | clock (c : Clock)
  | instant (year month day : Nat) (c : Clock)
  | duration (units : List (Nat × DurationUnit))
  deriving Repr, Inhabited

/-- What the definition holds of a scalar type: its name, which is the
bare word for its kind and the name of the call that makes a value; the
name of the format that reads its grammar, which the call reads by
default; the names of the encodings a second argument of the call may
name in its place, each the name of a format that reads a grammar of its
own, none for a type whose call takes one argument; the canonical text
of a value made from text a grammar, named, reads and the fields it
reads there, or the reason it makes none; its order on texts, a total
preorder; which two texts the order places, where it compares them as
their values compare; and the size `len` reads in a value's text, none
for a type whose values have no size. The laws of placement are
theorems of `ScalarType` (`ScalarType.placed_trans` and its kin), not
fields, so that a term that reads the order rests on no axiom their
proofs use. -/
structure ScalarSpec where
  name : String
  grammar : String
  encodings : List String
  canon : String → String → Reading → Except String String
  order : TotalPre
  placed : String → String → Bool
  size : String → Option Nat

/-- A type read by one grammar, whose order places every two texts and
whose values have no size. -/
def ScalarSpec.total (name grammar : String) (canon : String → String → Reading → Except String String)
    (order : TotalPre) : ScalarSpec :=
  ⟨name, grammar, [], canon, order, fun _ _ => true, fun _ => none⟩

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
def semverSpec : ScalarSpec :=
  .total "semver" "semver" (fun _ s _ => .ok s) (semverOrd.preorder semverKey)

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
example : semverSpec.order.le "1.9.0" "1.10.0" = true ∧ semverSpec.order.le "1.10.0" "1.9.0" = false := by
  decide

example : semverSpec.order.le "1.0.0-rc.1" "1.0.0" = true ∧ semverSpec.order.le "1.0.0" "1.0.0-rc.1" = false := by
  decide

example : semverSpec.order.le "1.0.0-beta.2" "1.0.0-beta.11" = true ∧
    semverSpec.order.le "1.0.0-beta.11" "1.0.0-beta.2" = false := by
  decide

example : semverSpec.order.le "1.0.0-alpha.1" "1.0.0-alpha.beta" = true ∧
    semverSpec.order.le "1.0.0-alpha.beta" "1.0.0-alpha.1" = false := by
  decide

example : semverSpec.order.le "1.0.0-alpha" "1.0.0-alpha.1" = true ∧
    semverSpec.order.le "1.0.0-alpha.1" "1.0.0-alpha" = false := by
  decide

example : semverSpec.order.le "1.0.0-Beta" "1.0.0-beta" = true ∧
    semverSpec.order.le "1.0.0-beta" "1.0.0-Beta" = false := by
  decide

example : semverSpec.order.le "18446744073709551616.0.0" "18446744073709551617.0.0" = true ∧
    semverSpec.order.le "18446744073709551617.0.0" "18446744073709551616.0.0" = false := by
  decide

example : semverSpec.order.le "1.0.0+a" "1.0.0+b" = true ∧ semverSpec.order.le "1.0.0+b" "1.0.0+a" = true := by
  decide

/-! ## Dates, times and durations

RFC 3339's `full-date`, `full-time` and `date-time` (section 5.6) and
its duration (appendix A), read by the grammars `grammar/format/date.abnf`,
`grammar/format/time/time.abnf`, `grammar/format/date-time/date-time.abnf`
and `grammar/format/duration.abnf`, with the leap second held to the
minute that is 23:59 in UTC (section 5.7). A date is canonical as
written and ordered by its text, which is the calendar's order. A time
and a datetime are canonical in UTC: the offset applied, a datetime's
date carried a day either way across the end of a month and a year by
the Gregorian rule (year 0 a leap year), the second kept as read, a
leap second among them, the fraction without its trailing zeros, and
`Z`; a datetime whose instant in UTC leaves the years 0000 to 9999 is
refused. They are ordered by their text up to the fraction and then by
the fraction's digits, which is their instants' order. A duration is
its months and its seconds (`Y` 12 months, `M` one; `W` 604800 seconds,
`D` 86400, `H` 3600, `M` after `T` 60, `S` one), written in years,
months and days, then `T` and hours, minutes and seconds, each part
from its first non-zero unit to its last, `PT0S` for none. -/

/-- A text's code points. -/
def codes (s : String) : List Nat := s.toList.map Char.toNat

/-- A number in decimal, zeros before it to make `w` digits. -/
def padNat (w n : Nat) : String :=
  let s := toString n
  String.mk (List.replicate (w - s.length) '0') ++ s

/-- A date: its text canonical as written, ordered by code point. -/
def dateSpec : ScalarSpec := .total "date" "date" (fun _ s _ => .ok s) (Strict.nat.lex.preorder codes)

/-- A fraction's digits without their trailing zeros. -/
def dropTrailingZeros (ds : List Nat) : List Nat := (ds.reverse.dropWhile (· == 0)).reverse

/-- A clock in UTC and the days the offset moves it: the minute of the
day shifted by the offset, the second as read, the fraction without its
trailing zeros, and `Z`. -/
def Clock.utc (c : Clock) : String × Int :=
  let m : Int := c.hour * 60 + c.minute - c.offset
  let d := (m % 1440).toNat
  let f := dropTrailingZeros c.frac
  (padNat 2 (d / 60) ++ ":" ++ padNat 2 (d % 60) ++ ":" ++ padNat 2 c.second ++
    (if f.isEmpty then "" else "." ++ String.mk (f.map Nat.digitChar)) ++ "Z", m / 1440)

/-- A time's canonical text, its clock in UTC. -/
def timeCanon (_ : String) : Reading → Except String String
  | .clock c => .ok c.utc.1
  | _ => .error "it is read as no clock"

/-- A clock text's place in time: its first `w` characters, then its
fraction's digits, between the `.` and the `Z`. -/
def clockKey (w : Nat) (s : String) : List (List Nat) :=
  [(codes s).take w, ((codes s).drop (w + 1)).dropLast]

/-- A time: canonical in UTC, ordered by its clock. -/
def timeSpec : ScalarSpec :=
  .total "time" "time" (fun _ => timeCanon) (Strict.nat.lex.lex.preorder (clockKey 8))

/-- The day before a date. -/
def prevDay (y : Int) (m d : Nat) : Int × Nat × Nat :=
  if 1 < d then (y, m, d - 1)
  else if m = 1 then (y - 1, 12, 31)
  else (y, m - 1, Calendar.monthDays y.toNat (m - 1))

/-- The day after a date. -/
def nextDay (y : Int) (m d : Nat) : Int × Nat × Nat :=
  if d < Calendar.monthDays y.toNat m then (y, m, d + 1)
  else if m = 12 then (y + 1, 1, 1)
  else (y, m + 1, 1)

/-- A datetime's canonical text: its date carried the day its clock
moves in UTC, then `T` and the clock; refused where the date leaves the
years 0000 to 9999. -/
def datetimeCanon (_ : String) : Reading → Except String String
  | .instant y m d c =>
    let (t, shift) := c.utc
    let (y', m', d') := if shift < 0 then prevDay y m d else if 0 < shift then nextDay y m d else (y, m, d)
    if y' < 0 then .error "its instant in UTC is before 0000-01-01"
    else if 9999 < y' then .error "its instant in UTC is after 9999-12-31"
    else .ok (padNat 4 y'.toNat ++ "-" ++ padNat 2 m' ++ "-" ++ padNat 2 d' ++ "T" ++ t)
  | _ => .error "it is read as no date and clock"

/-- A datetime: canonical in UTC, ordered by its instant. -/
def datetimeSpec : ScalarSpec :=
  .total "datetime" "date-time" (fun _ => datetimeCanon) (Strict.nat.lex.lex.preorder (clockKey 19))

/-- A unit's months and seconds. -/
def DurationUnit.value : DurationUnit → Nat × Nat
  | .year => (12, 0)
  | .month => (1, 0)
  | .week => (0, 604800)
  | .day => (0, 86400)
  | .hour => (0, 3600)
  | .minute => (0, 60)
  | .second => (0, 1)

/-- A duration's months and seconds, its units summed. -/
def durationOf (us : List (Nat × DurationUnit)) : Nat × Nat :=
  us.foldl (fun acc p => (acc.1 + p.1 * p.2.value.1, acc.2 + p.1 * p.2.value.2)) (0, 0)

/-- Units from the first that is not zero to the last, each its number
and its letter. -/
def unitRun (ns : List (Nat × Char)) : String :=
  String.join ((((ns.dropWhile (·.1 == 0)).reverse.dropWhile (·.1 == 0)).reverse).map
    fun p => toString p.1 ++ p.2.toString)

/-- The canonical text of a duration of `v.1` months and `v.2` seconds. -/
def durationText (v : Nat × Nat) : String :=
  let date := unitRun [(v.1 / 12, 'Y'), (v.1 % 12, 'M'), (v.2 / 86400, 'D')]
  let rest := v.2 % 86400
  let time := unitRun [(rest / 3600, 'H'), (rest % 3600 / 60, 'M'), (rest % 60, 'S')]
  "P" ++ date ++ (if time = "" then (if date = "" then "T0S" else "") else "T" ++ time)

/-- A duration's canonical text, from the units read. -/
def durationCanon (_ : String) : Reading → Except String String
  | .duration us => .ok (durationText (durationOf us))
  | _ => .error "it is read as no duration"

/-- The unit a letter names, in a duration's date part or, after `T`,
its time part. -/
def DurationUnit.ofLetter? (time : Bool) (c : Char) : Option DurationUnit :=
  match time, c with
  | false, 'Y' => some .year
  | false, 'M' => some .month
  | false, 'W' => some .week
  | false, 'D' => some .day
  | true, 'H' => some .hour
  | true, 'M' => some .minute
  | true, 'S' => some .second
  | _, _ => none

/-- A duration's months and seconds, read back from its text: digits
make a number, the letter after them its unit, and `T` starts the time
part. -/
def durationValue (s : String) : Nat × Nat :=
  go false 0 (0, 0) ((s.toList.drop 1).map Char.toUpper)
where
  go (time : Bool) (n : Nat) (acc : Nat × Nat) : List Char → Nat × Nat
    | [] => acc
    | c :: cs =>
      if c = 'T' then go true n acc cs
      else if c.isDigit then go time (10 * n + (c.toNat - '0'.toNat)) acc cs
      else
        let v := ((DurationUnit.ofLetter? time c).map DurationUnit.value).getD (0, 0)
        go time 0 (acc.1 + n * v.1, acc.2 + n * v.2) cs

/-- A duration: canonical as its months and seconds, ordered by its
mean length, a month the mean month of the 400-year cycle, and placed
where one of two is no shorter than the other from every start
(`Calendar.placedV_mean_iff_every`). -/
def durationSpec : ScalarSpec where
  name := "duration"
  grammar := "duration"
  encodings := []
  canon _ := durationCanon
  order := Strict.nat.preorder fun s => Calendar.meanLen (durationValue s)
  placed a b := Calendar.placedV (durationValue a) (durationValue b)
  size _ := none

/-- The canonical texts, decided on their cases: an offset moves a time
across midnight; a datetime across the end of a month, of a year and of
February in a leap year, year 0 among them; a fraction loses its
trailing zeros, and a leap second is kept. -/
example : timeCanon "" (.clock ⟨0, 30, 0, [], 60⟩) = .ok "23:30:00Z" := rfl

example : timeCanon "" (.clock ⟨23, 59, 60, [5, 0, 0], 0⟩) = .ok "23:59:60.5Z" := rfl

example : datetimeCanon "" (.instant 2024 2 28 ⟨23, 30, 0, [], -60⟩) = .ok "2024-02-29T00:30:00Z" := rfl

example : datetimeCanon "" (.instant 0 3 1 ⟨0, 30, 0, [], 60⟩) = .ok "0000-02-29T23:30:00Z" := rfl

example : datetimeCanon "" (.instant 2023 12 31 ⟨23, 0, 0, [0], -120⟩) = .ok "2024-01-01T01:00:00Z" := rfl

example : datetimeCanon "" (.instant 0 1 1 ⟨0, 0, 0, [], 1⟩) =
    .error "its instant in UTC is before 0000-01-01" := rfl

example : datetimeCanon "" (.instant 9999 12 31 ⟨23, 59, 0, [], -1⟩) =
    .error "its instant in UTC is after 9999-12-31" := rfl

/-- A duration's units fold to its months and seconds, written from the
first non-zero unit to the last, zeros between kept, weeks as days. -/
example : durationCanon "" (.duration [(60, .minute)]) = .ok "PT1H" := rfl

example : durationCanon "" (.duration [(1, .week)]) = .ok "P7D" := rfl

example : durationCanon "" (.duration [(14, .month), (2, .day), (5, .second)]) = .ok "P1Y2M2DT5S" := rfl

example : durationCanon "" (.duration [(1, .year), (2, .day)]) = .ok "P1Y0M2D" := rfl

example : durationCanon "" (.duration [(0, .day)]) = .ok "PT0S" := rfl

example : durationValue "P1Y2M3DT4H5M6S" = (14, 3 * 86400 + 4 * 3600 + 5 * 60 + 6) := rfl

/-- The orders, decided on their cases: a time's fraction by its digits,
the leap second after the second before it; a datetime by its instant;
and a duration by its mean length, a month above 30 days and below 31. -/
example : timeSpec.order.le "23:59:59.95Z" "23:59:60Z" = true ∧
    timeSpec.order.le "23:59:60Z" "23:59:59.95Z" = false := by
  decide

example : timeSpec.order.le "12:00:00.05Z" "12:00:00.5Z" = true ∧
    timeSpec.order.le "12:00:00.5Z" "12:00:00.05Z" = false := by
  decide

example : datetimeSpec.order.le "2024-02-29T23:59:60Z" "2024-03-01T00:00:00Z" = true ∧
    datetimeSpec.order.le "2024-03-01T00:00:00Z" "2024-02-29T23:59:60Z" = false := by
  decide

example : durationSpec.order.le "P30D" "P1M" = true ∧ durationSpec.order.le "P1M" "P31D" = true ∧
    durationSpec.order.le "P1M" "P30D" = false := by
  decide

/-! ## Identifiers

RFC 4122's UUID (section 3), RFC 2673's dotted quad for IPv4 (section
3.2), RFC 4291's text of IPv6 (section 2.2) as RFC 3986 section 3.2.2
writes it, RFC 3986's absolute URI (section 3) and RFC 5321's mailbox
(section 4.1.2), read by the grammars `grammar/format/uuid.abnf`,
`grammar/format/ipv4.abnf`, `grammar/format/ipv6.abnf`,
`grammar/format/uri.abnf` and `grammar/format/email.abnf`. The grammar
says which texts are read; the canonical text is computed here from the
text it reads. A UUID is its hex digits in lower case, ordered by its
128 bits. An IPv4 address is its four numbers by value, ordered as a
32-bit number. An IPv6 address is its eight groups, written as RFC 5952
writes them: in lower case with no leading zero, the longest run of two
or more zero groups as `::`, the first of runs as long, and an
IPv4-mapped address's last two groups as a dotted quad (section 5);
ordered as a 128-bit number. A URI is normalised by RFC 3986 section
6.2.2, on its syntax alone: the scheme and the host in lower case, an
IPv6 host as `ipv6` writes it, a percent-encoded unreserved character
decoded and every other percent-encoding's hex digits in upper case,
and the dot segments of a path that begins with `/` removed, a path
with no authority that would then begin `//` begun `/.//`; nothing that
depends on the scheme. A mailbox keeps its local part as written, a
quoted one unquoted, written bare where it is a dot-string and quoted
with a backslash before `"` and `\` alone where it is not, and writes
its domain in lower case and an address literal as `ipv4` and `ipv6`
write the address, an IPv6 one tagged `IPv6`. A URI and a mailbox are
ordered by their canonical text's code points. -/

/-- A UUID's 128 bits: the number its hex digits write. -/
def uuidValue (s : String) : Nat :=
  (s.toList.filter (· ≠ '-')).foldl (fun n c => 16 * n + (hexValue? c).getD 0) 0

/-- A UUID: its hex digits in lower case, ordered by its 128 bits. -/
def uuidSpec : ScalarSpec :=
  .total "uuid" "uuid" (fun _ s _ => .ok (String.mk (s.toList.map Char.toLower)))
    (Strict.nat.preorder uuidValue)

/-- A dotted quad's numbers, each by value. -/
def ipv4Octets (cs : List Char) : List Nat := (splitOn '.' cs).map digitsValue

/-- Numbers in decimal, apart by `sep`. -/
def joinNats (sep : String) (ns : List Nat) : String := sep.intercalate (ns.map toString)

/-- Whether numbers are an IPv4 address's: four, each below 256. -/
def octetsOk (ns : List Nat) : Bool := ns.length == 4 && ns.all (· < 256)

/-- An IPv4 address's canonical text: its four numbers by value. -/
def ipv4Canon (_ s : String) (_ : Reading) : Except String String :=
  if octetsOk (ipv4Octets s.toList) then .ok (joinNats "." (ipv4Octets s.toList))
  else .error "it is read as no IPv4 address"

/-- An IPv4 address: its numbers by value, ordered as a 32-bit number. -/
def ipv4Spec : ScalarSpec :=
  .total "ipv4" "ipv4" ipv4Canon (Strict.nat.lex.preorder fun s => ipv4Octets s.toList)

/-- The number hex digits of either case write. -/
def hexDigitsValue (cs : List Char) : Nat := cs.foldl (fun n c => 16 * n + (hexValue? c).getD 0) 0

/-- A text cut at its first `::`, where it holds one. -/
def cutGap : List Char → Option (List Char × List Char)
  | ':' :: ':' :: rest => some ([], rest)
  | c :: rest => (cutGap rest).map fun p => (c :: p.1, p.2)
  | [] => none

/-- The groups a piece of an IPv6 address writes: one of one to four
hex digits, two of a dotted quad. -/
def ipv6Piece? (g : List Char) : Option (List Nat) :=
  if g.contains '.' then
    if octetsOk (ipv4Octets g) then
      match ipv4Octets g with
      | [a, b, c, d] => some [a * 256 + b, c * 256 + d]
      | _ => none
    else none
  else if 1 ≤ g.length && g.length ≤ 4 && g.all (fun c => (hexValue? c).isSome) then
    some [hexDigitsValue g]
  else none

/-- The groups pieces apart by `:` write, none for no pieces. -/
def ipv6Run? (cs : List Char) : Option (List Nat) :=
  if cs.isEmpty then some [] else ((splitOn ':' cs).mapM ipv6Piece?).map List.flatten

/-- An IPv6 address's eight groups: `::` written out as the zero groups
it stands for, at least one, and a dotted quad as two groups. -/
def ipv6Groups? (s : String) : Option (List Nat) :=
  match cutGap s.toList with
  | none => (ipv6Run? s.toList).bind fun gs => if gs.length = 8 then some gs else none
  | some (h, t) => do
    let hs ← ipv6Run? h
    let ts ← ipv6Run? t
    if hs.length + ts.length ≤ 7 then some (hs ++ List.replicate (8 - hs.length - ts.length) 0 ++ ts)
    else none

/-- A group in hex, lower case and with no leading zero. -/
def hexText (n : Nat) : String := String.mk (Nat.toDigits 16 n)

/-- The longest run of two or more zero groups, the first of runs as
long: where it starts and how long it is. -/
def zeroRun (gs : List Nat) : Option (Nat × Nat) :=
  (List.range gs.length).foldl (fun best i =>
    let n := ((gs.drop i).takeWhile (· == 0)).length
    if 2 ≤ n && (best.map fun b => decide (b.2 < n)).getD true then some (i, n) else best) none

/-- RFC 5952's text of eight groups: section 4's, and section 5's
dotted quad for an IPv4-mapped address. -/
def ipv6Text (gs : List Nat) : String :=
  match gs with
  | [0, 0, 0, 0, 0, 0xffff, a, b] => "::ffff:" ++ joinNats "." [a / 256, a % 256, b / 256, b % 256]
  | _ =>
    match zeroRun gs with
    | some (i, n) =>
      ":".intercalate ((gs.take i).map hexText) ++ "::" ++ ":".intercalate ((gs.drop (i + n)).map hexText)
    | none => ":".intercalate (gs.map hexText)

/-- An IPv6 address's canonical text: RFC 5952's text of its groups. -/
def ipv6Canon (_ s : String) (_ : Reading) : Except String String :=
  match ipv6Groups? s with
  | some gs => .ok (ipv6Text gs)
  | none => .error "it is read as no IPv6 address"

/-- An IPv6 address: RFC 5952's text, ordered as a 128-bit number. -/
def ipv6Spec : ScalarSpec :=
  .total "ipv6" "ipv6" ipv6Canon (Strict.nat.lex.preorder fun s => (ipv6Groups? s).getD [])

/-- Percent-encodings as RFC 3986 section 6.2.2.2 normalises them: an
unreserved character's decoded, and every other one's hex digits in
upper case. -/
def pctNormal : List Char → List Char
  | '%' :: h :: l :: rest =>
    match hexValue? h, hexValue? l with
    | some a, some b =>
      (if uriUnreserved (Char.ofNat (16 * a + b)) then [Char.ofNat (16 * a + b)]
        else ['%', h.toUpper, l.toUpper]) ++ pctNormal rest
    | _, _ => '%' :: pctNormal (h :: l :: rest)
  | c :: rest => c :: pctNormal rest
  | [] => []

/-- A host in lower case, its percent-encodings as they stand. -/
def hostLower : List Char → List Char
  | '%' :: a :: b :: rest => '%' :: a :: b :: hostLower rest
  | c :: rest => c.toLower :: hostLower rest
  | [] => []

/-- Where the last `/` of a text stands, 0 where none does. -/
def lastSlash (cs : List Char) : Nat := cs.length - 1 - (cs.reverse.takeWhile (· ≠ '/')).length

/-- RFC 3986 section 5.2.4's removal of dot segments from a path that
begins with `/`, one segment a step: `out` is what is written and
`rest` what is left; `/..` drops the last segment written. -/
def removeDotsF : Nat → List Char → List Char → List Char
  | 0, out, rest => out ++ rest
  | fuel + 1, out, rest =>
    match rest with
    | '/' :: tail =>
      let seg := '/' :: tail.takeWhile (· ≠ '/')
      let after := tail.dropWhile (· ≠ '/')
      if seg = ['/', '.'] then removeDotsF fuel out ('/' :: after.drop 1)
      else if seg = ['/', '.', '.'] then removeDotsF fuel (out.take (lastSlash out)) ('/' :: after.drop 1)
      else removeDotsF fuel (out ++ seg) after
    | _ => out ++ rest

/-- A path without its dot segments. -/
def removeDots (cs : List Char) : List Char := removeDotsF (cs.length + 1) [] cs

/-- An authority's host as RFC 3986 section 6.2.2 normalises it: an
IPv6 literal as `ipv6` writes it, and any other host in lower case. -/
def uriHost? (host : List Char) : Option (List Char) :=
  match host with
  | '[' :: c :: _ =>
    if (hexValue? c).isSome || c == ':' then
      (ipv6Groups? (String.mk (host.drop 1).dropLast)).map fun gs => '[' :: (ipv6Text gs).toList ++ [']']
    else some (hostLower host)
  | _ => some (hostLower host)

/-- A URI's canonical text, by RFC 3986 section 6.2.2 on its syntax
alone: the scheme in lower case; percent-encodings normalised; then,
after `//`, the authority's user information and port as they stand
and its host normalised (`uriHost?`); the dot segments of a path that
begins with `/` removed, and `/.` before a path with no authority that
would begin `//`; and the query and the fragment as they stand. -/
def uriCanon (_ s : String) (_ : Reading) : Except String String :=
  let cs := s.toList
  let scheme := cs.takeWhile (· ≠ ':')
  if scheme.length = cs.length then .error "it holds no scheme" else
  let rest := pctNormal (cs.drop (scheme.length + 1))
  let hier := rest.takeWhile fun c => c ≠ '?' && c ≠ '#'
  let tail := rest.drop hier.length
  let head := scheme.map Char.toLower ++ [':']
  match hier with
  | '/' :: '/' :: more =>
    let auth := more.takeWhile (· ≠ '/')
    let user := if auth.contains '@' then auth.takeWhile (· ≠ '@') ++ ['@'] else []
    let hp := auth.drop user.length
    let host := match hp with
      | '[' :: more' => if more'.contains ']' then '[' :: more'.takeWhile (· ≠ ']') ++ [']'] else hp.takeWhile (· ≠ ':')
      | _ => hp.takeWhile (· ≠ ':')
    match uriHost? host with
    | some h =>
      .ok (String.mk (head ++ ['/', '/'] ++ user ++ h ++ hp.drop host.length ++
        removeDots (more.drop auth.length) ++ tail))
    | none => .error "its IP literal is read as no IPv6 address"
  | _ =>
    let path := if hier.head? = some '/' then removeDots hier else hier
    .ok (String.mk (head ++ (if path.take 2 = ['/', '/'] then ['/', '.'] else []) ++ path ++ tail))

/-- A URI: normalised by RFC 3986 section 6.2.2, ordered by code point. -/
def uriSpec : ScalarSpec := .total "uri" "uri" uriCanon (Strict.nat.lex.preorder codes)

/-- Whether a character is RFC 5321's `atext`. -/
def atext (c : Char) : Bool := c.isAlphanum || "!#$%&'*+/=?^_`{|}~-".toList.contains c

/-- Whether a text is RFC 5321's `Dot-string`: atoms of `atext` apart by
single dots. -/
def dotString (cs : List Char) : Bool := (splitOn '.' cs).all fun a => !a.isEmpty && a.all atext

/-- A quoted string's text read back: each character after a backslash
itself. -/
def unquotePairs : List Char → List Char
  | '\\' :: c :: rest => c :: unquotePairs rest
  | c :: rest => c :: unquotePairs rest
  | [] => []

/-- A text quoted, with a backslash before each `"` and `\` alone. -/
def quoteText (cs : List Char) : List Char :=
  '"' :: cs.flatMap (fun c => if c = '"' ∨ c = '\\' then ['\\', c] else [c]) ++ ['"']

/-- A mailbox's domain as written canonically: an IPv6 address literal
tagged `IPv6` and written as `ipv6` writes it, an IPv4 one as `ipv4`
writes it, and a domain in lower case. -/
def mailDomain? (dom : List Char) : Option (List Char) :=
  match dom with
  | '[' :: more =>
    if more.getLast? = some ']' then
      let inner := more.dropLast
      if (inner.take 5).map Char.toLower = "ipv6:".toList then
        (ipv6Groups? (String.mk (inner.drop 5))).map fun gs => ("[IPv6:" ++ ipv6Text gs ++ "]").toList
      else if octetsOk (ipv4Octets inner) then some ("[" ++ joinNats "." (ipv4Octets inner) ++ "]").toList
      else none
    else some (dom.map Char.toLower)
  | _ => some (dom.map Char.toLower)

/-- A mailbox's canonical text: cut at its last `@`, a quoted local part
unquoted and written bare where it is a dot-string, quoted again with a
backslash before `"` and `\` alone where it is not, any other local part
as written, and the domain as `mailDomain?` writes it. -/
def emailCanon (_ s : String) (_ : Reading) : Except String String :=
  let cs := s.toList
  let dom := (cs.reverse.takeWhile (· ≠ '@')).reverse
  if dom.length = cs.length then .error "it holds no `@`" else
  let loc := cs.take (cs.length - dom.length - 1)
  let loc' := match loc with
    | '"' :: more =>
      if dotString (unquotePairs more.dropLast) then unquotePairs more.dropLast
      else quoteText (unquotePairs more.dropLast)
    | _ => loc
  match mailDomain? dom with
  | some d => .ok (String.mk (loc' ++ '@' :: d))
  | none => .error "its address literal is read as no address"

/-- A mailbox: its domain in lower case, ordered by code point. -/
def emailSpec : ScalarSpec := .total "email" "email" emailCanon (Strict.nat.lex.preorder codes)

/-- The canonical texts, decided on their cases. -/
example : uuidSpec.canon "uuid" "123E4567-E89B-12D3-A456-426614174000" .text =
    .ok "123e4567-e89b-12d3-a456-426614174000" := rfl

example : ipv6Canon "" "2001:0DB8:0000:0000:0000:0000:0000:0001" .text = .ok "2001:db8::1" := rfl

example : ipv6Canon "" "2001:db8:0:0:1:0:0:1" .text = .ok "2001:db8::1:0:0:1" := rfl

example : ipv6Canon "" "2001:db8:0:1:1:1:1:1" .text = .ok "2001:db8:0:1:1:1:1:1" := rfl

example : ipv6Canon "" "::FFFF:C000:0201" .text = .ok "::ffff:192.0.2.1" := rfl

set_option maxRecDepth 2048 in
example : ipv6Canon "" "::192.0.2.1" .text = .ok "::c000:201" := rfl

example : ipv6Canon "" "0:0:0:0:0:0:0:0" .text = .ok "::" := rfl

example : uriCanon "" "HTTP://Ex%2fAmple.COM%41/" .text = .ok "http://ex%2Fample.coma/" := rfl

example : uriCanon "" "https://example.com/a/%2E%2E/b" .text = .ok "https://example.com/b" := rfl

example : uriCanon "" "http://[2001:DB8:0:0:0:0:0:1]:8080/" .text = .ok "http://[2001:db8::1]:8080/" := rfl

example : uriCanon "" "x:/..//a" .text = .ok "x:/.//a" := rfl

example : uriCanon "" "urn:a/../b" .text = .ok "urn:a/../b" := rfl

example : emailCanon "" "\"joe.q\"@EXAMPLE.COM" .text = .ok "joe.q@example.com" := rfl

example : emailCanon "" "\"j\\o\\\"e\"@example.com" .text = .ok "\"jo\\\"e\"@example.com" := rfl

example : emailCanon "" "joe@[ipv6:2001:DB8:0:0:0:0:0:1]" .text = .ok "joe@[IPv6:2001:db8::1]" := rfl

example : emailCanon "" "joe@[192.000.002.001]" .text = .ok "joe@[192.0.2.1]" := rfl

/-- The orders, decided on their cases: a UUID by its bits, letters
above digits; an IPv4 address by its numbers, not its text; an IPv6
address likewise; a URI and a mailbox by code point, a capital below a
small letter. -/
example : uuidSpec.order.le "9fffffff-ffff-ffff-ffff-ffffffffffff" "a0000000-0000-0000-0000-000000000000" = true ∧
    uuidSpec.order.le "a0000000-0000-0000-0000-000000000000" "9fffffff-ffff-ffff-ffff-ffffffffffff" = false := by
  decide

example : ipv4Spec.order.le "9.255.255.255" "10.0.0.1" = true ∧
    ipv4Spec.order.le "10.0.0.1" "9.255.255.255" = false := by
  decide

example : ipv6Spec.order.le "::9" "::10" = true ∧ ipv6Spec.order.le "::ffff:255.255.255.255" "1::" = true ∧
    ipv6Spec.order.le "1::" "::ffff:255.255.255.255" = false := by
  decide

example : emailSpec.order.le "Joe@example.com" "joe@example.com" = true ∧
    emailSpec.order.le "joe@example.com" "Joe@example.com" = false := by
  decide

/-! ## Bytes

A sequence of bytes, read from text in one of the three encodings of
RFC 4648 that `encode` and `decode` name: base64 with its padding by
default, by the grammar `grammar/format/base64.abnf`, and base64url
without padding or hex in either case where a second argument names
it, by `grammar/format/base64url.abnf` and `grammar/format/hex.abnf`.
The grammar says which texts are read; the bytes they spell are read
here, by `Encoding.read`, and the canonical text writes them in base64
with its padding, however they were spelled. Two values are equal when
their bytes are. The order is byte by byte, unsigned, a sequence below
any longer one it begins, and a value's size is its count of bytes. -/

/-- The bytes a value holds: its canonical text, base64 with its
padding, read back. -/
def bytesOf (s : String) : List Nat := (Encoding.base64.read s.toList).getD []

/-- A value's canonical text: the bytes the text spells in the encoding
the grammar names, written in base64 with its padding. -/
def bytesCanon (g s : String) (_ : Reading) : Except String String :=
  match Encoding.ofName? g with
  | some e =>
    match e.read s.toList with
    | some bs => .ok (String.mk (Encoding.base64.write bs))
    | none => .error "the encoding spells no bytes in it"
  | none => .error "it is read by no encoding"

/-- Bytes: read in one of three encodings, written in base64, ordered
byte by byte, and as long as their count. -/
def bytesSpec : ScalarSpec where
  name := "bytes"
  grammar := "base64"
  encodings := ["base64", "base64url", "hex"]
  canon := bytesCanon
  order := Strict.nat.lex.preorder bytesOf
  placed _ _ := true
  size s := (Encoding.base64.read s.toList).map List.length

/-- The canonical text, decided on its cases: hex in either case and
base64url's alphabet written in base64, and bytes that are no UTF-8. -/
example : bytesCanon "hex" "68656C6c6F" .text = .ok "aGVsbG8=" := rfl

example : bytesCanon "base64url" "-_8" .text = .ok "+/8=" := rfl

example : bytesCanon "hex" "ff" .text = .ok "/w==" := rfl

example : bytesCanon "base64" "" .text = .ok "" := rfl

/-- The order, decided on its cases: byte by byte, not by the text, and
a sequence below a longer one it begins, the empty one least. -/
example : bytesSpec.order.le "AA==" "/w==" = true ∧ bytesSpec.order.le "/w==" "AA==" = false ∧
    bytesSpec.order.le "AA==" "AAA=" = true ∧ bytesSpec.order.le "AAA=" "AA==" = false ∧
    bytesSpec.order.le "" "AA==" = true := by
  decide

example : bytesSpec.size "aGVsbG8=" = some 5 := rfl

/-! ## The types -/

/-- The scalar types, each made by a call and named by a bare word. -/
inductive ScalarType where
  | semver
  | date
  | time
  | datetime
  | duration
  | uuid
  | uri
  | ipv4
  | ipv6
  | email
  | bytes
  deriving DecidableEq, Repr, Inhabited

/-- What the definition holds of each type. -/
def ScalarType.spec : ScalarType → ScalarSpec
  | .semver => semverSpec
  | .date => dateSpec
  | .time => timeSpec
  | .datetime => datetimeSpec
  | .duration => durationSpec
  | .uuid => uuidSpec
  | .uri => uriSpec
  | .ipv4 => ipv4Spec
  | .ipv6 => ipv6Spec
  | .email => emailSpec
  | .bytes => bytesSpec

/-- The type's name: its kind's bare word and its call's name. -/
def ScalarType.name (t : ScalarType) : String := t.spec.name

/-- The name of the format that reads the type's grammar. -/
def ScalarType.grammar (t : ScalarType) : String := t.spec.grammar

/-- The names of the encodings a second argument names, each a grammar
the type reads; none for a type that takes no second argument. -/
def ScalarType.encodings (t : ScalarType) : List String := t.spec.encodings

/-- Whether the type reads the grammar a format names: its own, or an
encoding's. -/
def ScalarType.reads (t : ScalarType) (g : String) : Bool := g == t.grammar || t.encodings.contains g

/-- The size of a value of the type, where it has one: `len` reads it. -/
def ScalarType.size? (t : ScalarType) (s : String) : Option Nat := t.spec.size s

/-- The type's total preorder on texts: `t.order a b` where `a` is at or
below `b`. -/
def ScalarType.order (t : ScalarType) (a b : String) : Bool := t.spec.order.le a b

/-- Whether the type's order places two texts. -/
def ScalarType.placed (t : ScalarType) (a b : String) : Bool := t.spec.placed a b

/-- The type's order on values: `t.le a b` where `a` is placed with `b`
and at or below it, so that for `duration` `a` is no longer than `b`
from every start. -/
def ScalarType.le (t : ScalarType) (a b : String) : Bool := t.placed a b && t.order a b

/-- `t.lt a b` where `a` is placed with `b` and strictly below it. -/
def ScalarType.lt (t : ScalarType) (a b : String) : Bool := t.placed a b && !t.order b a

theorem ScalarType.order_refl (t : ScalarType) (a : String) : t.order a a = true :=
  t.spec.order.refl a

theorem ScalarType.order_trans (t : ScalarType) {a b c : String} (h₁ : t.order a b = true)
    (h₂ : t.order b c = true) : t.order a c = true :=
  t.spec.order.trans h₁ h₂

theorem ScalarType.order_total (t : ScalarType) (a b : String) :
    t.order a b = true ∨ t.order b a = true :=
  t.spec.order.total a b

theorem ScalarType.placed_refl : ∀ (t : ScalarType) (a : String), t.placed a a = true
  | .semver, _ | .date, _ | .time, _ | .datetime, _ | .uuid, _ | .uri, _ | .ipv4, _ | .ipv6, _
  | .email, _ | .bytes, _ => rfl
  | .duration, _ => Calendar.placedV_refl _

theorem ScalarType.placed_symm : ∀ (t : ScalarType) (a b : String), t.placed a b = t.placed b a
  | .semver, _, _ | .date, _, _ | .time, _, _ | .datetime, _, _ | .uuid, _, _ | .uri, _, _
  | .ipv4, _, _ | .ipv6, _, _ | .email, _, _ | .bytes, _, _ => rfl
  | .duration, _, _ => Calendar.placedV_symm _ _

/-- Placement holds of the ends of two placed steps up the order. -/
theorem ScalarType.placed_trans (t : ScalarType) {a b c : String} (h₁ : t.placed a b = true)
    (h₁' : t.order a b = true) (h₂ : t.placed b c = true) (h₂' : t.order b c = true) :
    t.placed a c = true := by
  cases t
  case duration =>
    exact Calendar.placedV_trans (a := durationValue a) (b := durationValue b)
      (c := durationValue c) h₁ (Strict.nat_preorder_le.mp h₁') h₂ (Strict.nat_preorder_le.mp h₂')
  all_goals rfl

theorem ScalarType.le_refl (t : ScalarType) (a : String) : t.le a a = true := by
  simp only [ScalarType.le, t.placed_refl, t.order_refl, Bool.and_self]

/-- The order on values is transitive, its placement holding of the ends
of two steps up it. -/
theorem ScalarType.le_trans (t : ScalarType) {a b c : String} (h₁ : t.le a b = true)
    (h₂ : t.le b c = true) : t.le a c = true := by
  simp only [ScalarType.le, Bool.and_eq_true] at h₁ h₂ ⊢
  exact ⟨t.placed_trans h₁.1 h₁.2 h₂.1 h₂.2, t.order_trans h₁.2 h₂.2⟩

/-- The order on values extends to the total preorder. -/
theorem ScalarType.order_of_le (t : ScalarType) {a b : String} (h : t.le a b = true) :
    t.order a b = true := by
  simp only [ScalarType.le, Bool.and_eq_true] at h
  exact h.2

theorem ScalarType.le_of_lt (t : ScalarType) {a b : String} (h : t.lt a b = true) :
    t.le a b = true := by
  simp only [ScalarType.lt, ScalarType.le, Bool.and_eq_true, Bool.not_eq_true'] at h ⊢
  refine ⟨h.1, ?_⟩
  rcases t.order_total a b with h' | h'
  · exact h'
  · rw [h.2] at h'; exact nomatch h'

theorem ScalarType.not_le_of_lt (t : ScalarType) {a b : String} (h : t.lt a b = true) :
    t.le b a = false := by
  simp only [ScalarType.lt, Bool.and_eq_true, Bool.not_eq_true'] at h
  simp only [ScalarType.le, h.2, Bool.and_false]

theorem ScalarType.not_lt_of_le (t : ScalarType) {a b : String} (h : t.le a b = true) :
    t.lt b a = false := by
  simp only [ScalarType.le, Bool.and_eq_true] at h
  simp only [ScalarType.lt, h.2, Bool.not_true, Bool.and_false]

theorem ScalarType.lt_irrefl (t : ScalarType) (a : String) : t.lt a a = false := by
  simp only [ScalarType.lt, t.order_refl, Bool.not_true, Bool.and_false]

theorem ScalarType.lt_of_lt_of_le (t : ScalarType) {a b c : String} (h₁ : t.lt a b = true)
    (h₂ : t.le b c = true) : t.lt a c = true := by
  have hac := t.le_trans (t.le_of_lt h₁) h₂
  simp only [ScalarType.lt, ScalarType.le, Bool.and_eq_true, Bool.not_eq_true'] at h₁ h₂ hac ⊢
  refine ⟨hac.1, ?_⟩
  cases hca : t.order c a with
  | false => rfl
  | true => rw [t.order_trans h₂.2 hca] at h₁; exact nomatch h₁.2

theorem ScalarType.lt_of_le_of_lt (t : ScalarType) {a b c : String} (h₁ : t.le a b = true)
    (h₂ : t.lt b c = true) : t.lt a c = true := by
  have hac := t.le_trans h₁ (t.le_of_lt h₂)
  simp only [ScalarType.lt, ScalarType.le, Bool.and_eq_true, Bool.not_eq_true'] at h₁ h₂ hac ⊢
  refine ⟨hac.1, ?_⟩
  cases hca : t.order c a with
  | false => rfl
  | true => rw [t.order_trans hca h₁.2] at h₂; exact nomatch h₂.2

/-- Of two placed texts one is strictly below the other where the other
is not at or below it. -/
theorem ScalarType.lt_of_not_le (t : ScalarType) {a b : String} (hp : t.placed a b = true)
    (h : t.le b a = false) : t.lt a b = true := by
  have hp' : t.placed b a = true := by rw [t.placed_symm]; exact hp
  simp only [ScalarType.le, hp', Bool.true_and] at h
  simp only [ScalarType.lt, hp, h, Bool.not_false, Bool.and_self]

/-- Every type, for what ranges over them. -/
def ScalarType.all : List ScalarType :=
  [.semver, .date, .time, .datetime, .duration, .uuid, .uri, .ipv4, .ipv6, .email, .bytes]

theorem ScalarType.mem_all (t : ScalarType) : t ∈ ScalarType.all := by
  cases t <;> simp [ScalarType.all]

/-- The type a name names, where one does. -/
def ScalarType.named? (s : String) : Option ScalarType := ScalarType.all.find? (·.name == s)

theorem ScalarType.named?_name : ∀ t : ScalarType, ScalarType.named? t.name = some t
  | .semver | .date | .time | .datetime | .duration | .uuid | .uri | .ipv4 | .ipv6 | .email
  | .bytes => rfl

theorem ScalarType.named?_eq {s : String} {t : ScalarType} (h : ScalarType.named? s = some t) :
    s = t.name := by
  unfold ScalarType.named? at h
  have e := List.find?_some h
  exact (beq_iff_eq.mp e).symm

/-- The type that reads the grammar a format names, where one does:
`date-time` names `datetime`'s, and `hex` an encoding of `bytes`. -/
def ScalarType.ofGrammar? (s : String) : Option ScalarType := ScalarType.all.find? (·.reads s)

theorem ScalarType.ofGrammar?_grammar : ∀ t : ScalarType, ScalarType.ofGrammar? t.grammar = some t
  | .semver | .date | .time | .datetime | .duration | .uuid | .uri | .ipv4 | .ipv6 | .email
  | .bytes => rfl

theorem ScalarType.ofGrammar?_eq {s : String} {t : ScalarType}
    (h : ScalarType.ofGrammar? s = some t) : t.reads s = true := by
  unfold ScalarType.ofGrammar? at h
  have e := List.find?_some h
  exact e

/-- Only a value of `bytes` has a size. -/
theorem ScalarType.eq_bytes_of_size {t : ScalarType} {s : String} {n : Nat} (h : t.size? s = some n) :
    t = .bytes := by
  cases t <;> first | rfl | cases h

/-- The types that read a grammar of more than their own, and those
that have a size: `bytes` alone. -/
example : ScalarType.all.filter (!·.encodings.isEmpty) = [.bytes] ∧
    ScalarType.all.filter (fun t => (t.size? "").isSome) = [.bytes] := by
  decide

/-! ## The duration order

The lemma of decision 153 on texts: a duration is at or below another in
`duration`'s order on values exactly where it is no longer from any day
of any month, its months added first and then its seconds; the first of
each month suffices (`Calendar.placedV_mean_iff_all`). Two durations
placed and level are as long as each other from every first of a month
(`Calendar.placedV_level_iff`), as `P400Y` and `P146097D` are
(`Calendar.durLen_400y`), and unequal. -/

theorem ScalarType.duration_le_iff (a b : String) :
    ScalarType.duration.le a b = true ↔ ∀ i d, 1 ≤ d → d ≤ Calendar.monthLen i →
      Calendar.durLenOn i d (durationValue a) ≤ Calendar.durLenOn i d (durationValue b) := by
  rw [← Calendar.placedV_mean_iff_every]
  show (Calendar.placedV _ _ && (Strict.nat.preorder _).le a b) = true ↔ _
  rw [Bool.and_eq_true, Strict.nat_preorder_le]

end Aontu
