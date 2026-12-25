import Aontu.Output
import Aontu.Alias
import Aontu.Annotation
import Aontu.Text
import Aontu.Read
import Aontu.Subsume

/-!
# The verdicts

What `aontu vet` answers about a schema and a document of data: `valid`,
`invalid`, `incomplete` or `error`, each defined from `Admits` and
`Output`. A schema whose normal form holds a `nil` anywhere but in a
spread, or a preference clash, two preferred arms of one rank that
single out different values, does not stand on its own: `error`,
whatever the data. Otherwise the schema read against the data, the data
filling each hole the schema leaves unfilled, is dead, and the data is
refused outright: `invalid`. Otherwise it singles out a value, the data
filled by the schema's defaults:
`valid` in the default mode, and without the fill only where the data
as written is an instance. What remains, a meet alive that singles out
nothing, or a fill the data lacks, is `incomplete`, which `--partial`
turns to `valid`. `vet` computes the verdict beside `vet_iff`, and the
theorems hold the verdicts to the two relations: without the fill,
`valid` is `Instance`; with it, the filled value is an instance of the
schema; and `invalid` refuses the data as an instance. A document reads
as its expansion under its declarations, and one that refers to a name
it does not declare, or whose names break the alias-cycle rule, is an
`error` before anything else is asked.
-/

namespace Aontu

/-- The four answers of `vet`. -/
inductive Verdict where
  | valid
  | invalid
  | incomplete
  | error
  deriving DecidableEq, Repr

/-- The modes of `vet`: whether the schema fills the data, the default;
whether what is left unresolved passes, which is `--partial`, `lax`
here since Lean keeps the word; and whether the data's numbers are read
exactly, which is `--exact-numbers` (`NumText.read`). -/
structure Mode where
  fill : Bool := true
  lax : Bool := false
  exact : Bool := false

/-! ## The data as a term -/

mutual
/-- A document of data as the term it is: each scalar its literal, an
address the path value that captures it, a map its members as required
keys, open, and a list its elements, open. -/
def Data.term : Data → Val
  | .num x => .lit (.num x)
  | .str s => .lit (.str s)
  | .bool b => .lit (.bool b)
  | .null => .lit .null
  | .map fs => .map (termMembers fs) none false
  | .list xs => .list (termElems xs) none false
  | .addr a => .addr a
  | .typed t s => .lit (.typed t s)

def termMembers : List (String × Data) → List (String × Bool × Val)
  | [] => []
  | (k, x) :: fs => (k, false, x.term) :: termMembers fs

def termElems : List Data → List Val
  | [] => []
  | x :: xs => x.term :: termElems xs
end

/-! ## The data as a term can be read -/

mutual
theorem Data.term_checkableA : ∀ j : Data, j.term.CheckableA
  | .num _ => .lit
  | .str _ => .lit
  | .bool _ => .lit
  | .null => .lit
  | .addr _ => .addr
  | .typed _ _ => .lit
  | .map fs => .map (termMembers_checkableA fs) (fun _ h => nomatch h)
  | .list xs => .list (termElems_checkableA xs) (fun _ h => nomatch h)

theorem termMembers_checkableA : ∀ fs : List (String × Data), ∀ k o v, (k, o, v) ∈ termMembers fs →
    v.CheckableA
  | [], _, _, _, h => absurd h (List.not_mem_nil)
  | (_, x) :: fs, k, o, v, h => by
    rcases List.mem_cons.mp h with h | h
    · simp only [Prod.mk.injEq] at h
      obtain ⟨-, -, rfl⟩ := h
      exact Data.term_checkableA x
    · exact termMembers_checkableA fs k o v h

theorem termElems_checkableA : ∀ xs : List Data, ∀ v, v ∈ termElems xs → v.CheckableA
  | [], _, h => absurd h (List.not_mem_nil)
  | x :: xs, v, h => by
    rcases List.mem_cons.mp h with rfl | h
    · exact Data.term_checkableA x
    · exact termElems_checkableA xs v h
end

/-! ## Selecting: `match` and `filter`

A `match` holds a value to the result of the first arm whose pattern
admits the value its scrutinee generates, as the output reads it, its
`type()` and `hide()` members left out (decision 86), and a `filter` to
the members of its source that its condition takes, each tried as the
term it is.
Each selects by a value the document has settled, so each is made once
the document is read, before the meet, and a document reads as its
expansion with its selections made. -/

/-- The arms a lone preference in normal form stands as where it is an
arm of a disjunction: its own arms that prefer, the riders and links
around it carried onto each, where every other arm it has is the parent
type the meet marked (`Val.parentOf`); none for any other term. A
disjunction a document writes has arms with no such mark, and a
preference whose default a meet refused has no arm that prefers, so
neither reads this way. -/
def Val.loneArms : Val → Option (List (ℕ × Val))
  | .or arms =>
    if arms.any (fun p => p.1 != 0) && arms.all (fun p => p.1 != 0 || p.2.isParent) then
      some (arms.filter fun p => p.1 != 0)
    else none
  | .ride k v r => v.loneArms.map fun arms => arms.map fun p => (p.1, .ride k p.2 r)
  | .link v t => v.loneArms.map fun arms => arms.map fun p => (p.1, .link p.2 t)
  | _ => none

theorem Val.loneArms_checkableA : ∀ {v : Val} {arms : List (ℕ × Val)}, v.CheckableA →
    v.loneArms = some arms → ∀ p, p ∈ arms → p.2.CheckableA
  | .or as, arms, h, he, p, hp => by
    simp only [Val.loneArms] at he
    split at he
    · cases he
      cases h with | or ha => exact ha p.1 p.2 (List.mem_filter.mp hp).1
    · exact nomatch he
  | .ride k v r, arms, h, he, p, hp => by
    simp only [Val.loneArms, Option.map_eq_some_iff] at he
    obtain ⟨inner, hi, rfl⟩ := he
    obtain ⟨q, hq, rfl⟩ := List.mem_map.mp hp
    cases h with | ride hv => exact .ride (Val.loneArms_checkableA hv hi q hq)
  | .link v t, arms, h, he, p, hp => by
    simp only [Val.loneArms, Option.map_eq_some_iff] at he
    obtain ⟨inner, hi, rfl⟩ := he
    obtain ⟨q, hq, rfl⟩ := List.mem_map.mp hp
    cases h with | link hv ht => exact .link (Val.loneArms_checkableA hv hi q hq) ht
  | .integer, _, _, he, _, _ | .float, _, _, he, _, _ | .biginteger, _, _, he, _, _
  | .bigdecimal, _, _, he, _, _ | .number, _, _, he, _, _ | .string, _, _, he, _, _
  | .anyString, _, _, he, _, _ | .boolean, _, _, he, _, _ | .mapKind, _, _, he, _, _
  | .listKind, _, _, he, _, _ | .pathKind, _, _, he, _, _ | .lit _, _, _, he, _, _
  | .min _, _, _, he, _, _ | .max _, _, _, he, _, _ | .above _, _, _, he, _, _
  | .beneath _, _, _, he, _, _ | .neq _, _, _, he, _, _ | .mulof _, _, _, he, _, _
  | .len _, _, _, he, _, _ | .unique _, _, _, he, _, _ | .re _, _, _, he, _, _
  | .format _, _, _, he, _, _ | .grammar _, _, _, he, _, _ | .any, _, _, he, _, _
  | .nil, _, _, he, _, _ | .absent, _, _, he, _, _ | .nothing, _, _, he, _, _
  | .map _ _ _, _, _, he, _, _ | .list _ _ _, _, _, he, _, _ | .pref _ _, _, _, he, _, _
  | .meet _ _, _, _, he, _, _ | .alias _, _, _, he, _, _ | .path _, _, _, he, _, _
  | .addr _, _, _, he, _, _ | .nof _ _, _, _, he, _, _ | .must _ _, _, _, he, _, _
  | .when _ _ _, _, _, he, _, _ | .contains _ _, _, _, he, _, _ | .rest _ _, _, _, he, _, _
  | .select _ _ _, _, _, he, _, _ | .filter _ _, _, _, he, _, _ | .key, _, _, he, _, _
  | .keyUp _, _, _, he, _, _ | .hole, _, _, he, _, _ | .call _ _, _, _, he, _, _ => nomatch he

mutual
/-- Whether a term holds a list whose length nothing fixes yet: a list
that has no spread and is not sealed, or any term under `open()`, at
its top, in a member or an element, on a side of a meet or under a
rider. A list a document writes in an arm, a pattern or a condition is
sealed where it is read, so such a list is one that arrived another
way: the body of a name, a path's copy, or what `copy()` made. -/
def Val.unfixed : Val → Bool
  | .list items none c => !c || unfixedItems items
  | .map fs _ _ => unfixedFields fs
  | .ride .opened _ _ => true
  | .ride _ v _ => v.unfixed
  | .link v _ => v.unfixed
  | .pref _ v => v.unfixed
  | .meet a b => a.unfixed || b.unfixed
  | _ => false
  termination_by structural v => v

def unfixedItems : List Val → Bool
  | [] => false
  | v :: vs => v.unfixed || unfixedItems vs
  termination_by structural vs => vs

def unfixedFields : List (String × Bool × Val) → Bool
  | [] => false
  | (_, _, v) :: fs => v.unfixed || unfixedFields fs
  termination_by structural fs => fs
end

mutual
/-- The lengths a term in normal form holds: each list that has no
spread as a sealed list of as many elements, each read so in turn; a
map as the open map of its members that hold a list, each optional;
the riders and links around either read through; and `any` for a term
that holds no list. A meet the normal form leaves holds the lengths
of both its sides. -/
def Val.lengths : Val → Val
  | .list items none _ => .list (lengthsItems items) none true
  | .map fs _ _ =>
    match lengthsFields fs with
    | [] => .any
    | gs => .map gs none false
  | .ride _ v _ => v.lengths
  | .link v _ => v.lengths
  | .meet a b =>
    match a.lengths, b.lengths with
    | .any, w => w
    | w, .any => w
    | w, u => .meet w u
  | _ => .any
  termination_by structural v => v

def lengthsItems : List Val → List Val
  | [] => []
  | v :: vs => v.lengths :: lengthsItems vs
  termination_by structural vs => vs

def lengthsFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, _, v) :: fs =>
    match v.lengths with
    | .any => lengthsFields fs
    | w => (k, true, w) :: lengthsFields fs
  termination_by structural fs => fs
end

/-- A term with each list it reads as held to its own length (ruling
114). An arm of a disjunction, a pattern of `match` and the condition
of `filter` ask which value a list is, so a list that stands there is
its own length however it got there: by a name, a path's copy, `open()`
or `copy()`, as one written there is where the reader seals it. The
term is met with the lengths its normal form holds (`Val.lengths`). A
term that holds no such list (`Val.unfixed`) stands as written. -/
def Decls.ownLengths (ds : Decls) (a : Val) : Val :=
  if a.unfixed then
    match (normaliseD ds a).lengths with
    | .any => a
    | w => .meet a w
  else a

/-- Whether an arm may read as a preference: any term but a leaf or a
container, which stand as they are written. -/
def Val.mayPrefer : Val → Bool
  | .pref _ _ | .or _ | .meet _ _ | .alias _ | .path _ | .ride _ _ _ | .link _ _ | .call _ _ => true
  | _ => false

/-- An arm as a disjunction holds it once read (ruling 89). An arm that
reads as a lone preference, whichever way it got there, a `pref()`, a
name, a path's copy, a call's result or a meet that leaves the
preference standing, is the arm of its rank with no parent type, as a
written `*x` arm is: the disjunction admits what its arms say and no
more. What it reads as is its normal form (`Val.loneArms`), and a rank
the arm is written with adds to the preference's own, as stars count.
Any other arm stands as written, a list it reads as held to its own
length (`Decls.ownLengths`, ruling 114). -/
def Decls.armStands (ds : Decls) (r : ℕ) (a : Val) : List (ℕ × Val) :=
  if a.mayPrefer then
    match (normaliseD ds a).loneArms with
    | some arms => arms.map fun p => (r + p.1, p.2)
    | none => [(r, ds.ownLengths a)]
  else [(r, ds.ownLengths a)]

theorem mem_lengthsItems : ∀ {vs : List Val} {w : Val}, w ∈ lengthsItems vs → ∃ v, v ∈ vs ∧ w = v.lengths
  | [], _, h => by simp only [lengthsItems, List.not_mem_nil] at h
  | v :: vs, w, h => by
    simp only [lengthsItems, List.mem_cons] at h
    rcases h with h | h
    · exact ⟨v, List.mem_cons_self, h⟩
    · obtain ⟨u, hu, hw⟩ := mem_lengthsItems h
      exact ⟨u, List.mem_cons_of_mem _ hu, hw⟩

theorem mem_lengthsFields : ∀ {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val},
    (k, o, w) ∈ lengthsFields fs → ∃ o' v, (k, o', v) ∈ fs ∧ w = v.lengths
  | [], _, _, _, h => by simp only [lengthsFields, List.not_mem_nil] at h
  | (k', o', v) :: fs, k, o, w, h => by
    simp only [lengthsFields] at h
    split at h
    · obtain ⟨o'', u, hu, hw⟩ := mem_lengthsFields h
      exact ⟨o'', u, List.mem_cons_of_mem _ hu, hw⟩
    · rename_i s hs
      rcases List.mem_cons.mp h with h | h
      · simp only [Prod.mk.injEq] at h
        obtain ⟨rfl, -, rfl⟩ := h
        exact ⟨o', v, List.mem_cons_self, rfl⟩
      · obtain ⟨o'', u, hu, hw⟩ := mem_lengthsFields h
        exact ⟨o'', u, List.mem_cons_of_mem _ hu, hw⟩

/-- The lengths a term the checker can read holds are a term it can read. -/
theorem Val.lengths_checkableA {v : Val} (h : v.CheckableA) : v.lengths.CheckableA := by
  induction h with
  | @list items spread closed _ _ ihi _ =>
    cases spread with
    | none =>
      simp only [Val.lengths]
      refine .list (fun w hw => ?_) (fun s hs => nomatch hs)
      obtain ⟨u, hu, rfl⟩ := mem_lengthsItems hw
      exact ihi u hu
    | some sp => simp only [Val.lengths]; exact .any
  | @map fs spread closed _ _ ihf _ =>
    simp only [Val.lengths]
    split
    · exact .any
    · rename_i gs hgs
      refine .map (fun k o w hw => ?_) (fun s hs => nomatch hs)
      obtain ⟨o', u, hu, rfl⟩ := mem_lengthsFields hw
      exact ihf k o' u hu
  | ride _ ih => simp only [Val.lengths]; exact ih
  | link _ _ ih _ => simp only [Val.lengths]; exact ih
  | meet _ _ iha ihb =>
    simp only [Val.lengths]
    split
    · exact ihb
    · exact iha
    · exact .meet iha ihb
  | _ => simp only [Val.lengths]; exact .any

theorem Decls.ownLengths_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {a : Val}
    (h : a.CheckableA) : (ds.ownLengths a).CheckableA := by
  unfold Decls.ownLengths
  split
  · split
    · exact h
    · exact .meet h (Val.lengths_checkableA (normaliseD_checkableA hd h))
  · exact h

theorem Decls.armStands_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {r : ℕ} {a : Val}
    (h : a.CheckableA) : ∀ p, p ∈ ds.armStands r a → p.2.CheckableA := by
  intro p hp
  unfold Decls.armStands at hp
  split at hp
  · split at hp
    · rename_i arms he
      obtain ⟨q, hq, rfl⟩ := List.mem_map.mp hp
      exact Val.loneArms_checkableA (normaliseD_checkableA hd h) he q hq
    · rw [List.mem_singleton.mp hp]; exact Decls.ownLengths_checkableA hd h
  · rw [List.mem_singleton.mp hp]; exact Decls.ownLengths_checkableA hd h

/-- The result the arms select for the value `x`: the first whose
pattern admits it, the default where none does, and `nil`, which no
value satisfies, where there is no default: no match and no default is
an error of the document, not an empty answer. -/
def selectArm (ds : Decls) (x : Data) : List (Val × Val) → Option Val → Val
  | [], d => d.getD .nil
  | (p, r) :: arms, d => if checkR ds (ds.ownLengths p) x then r else selectArm ds x arms d

/-- A term without the riders around it. -/
def Val.unride : Val → Val
  | .ride _ v _ => v.unride
  | .link v _ => v.unride
  | v => v

/-- The arm no data could change, for a scrutinee `s` that generates no
value (ruling 87). The arms are read in order: one that shares nothing
with the scrutinee, their meet dead, is passed over; one whose pattern
every value of the scrutinee satisfies, the scrutinee below the pattern
in the order as `leDecF` decides it, the riders around either read
through, since the order reads none (`ride_le_iff`), is taken; and any
other leaves the selection to the data, `none`. Past the last arm the
default stands, or `nil`. -/
def certainArm (ds : Decls) (s : Val) : List (Val × Val) → Option Val → Option Val
  | [], d => some (d.getD .nil)
  | (p, r) :: arms, d =>
    if (normaliseD ds (.meet s (ds.ownLengths p))).dead then certainArm ds s arms d
    else if (leDecF .empty 64 (normaliseD ds s).unride (normaliseD ds (ds.ownLengths p)).unride).isSome then some r
    else none

/-- A term with its riders and a lone `*` read through. -/
def Val.unwrap : Val → Val
  | .ride _ v _ => v.unwrap
  | .link v _ => v.unwrap
  | .pref _ x => x.unwrap
  | v => v

mutual
/-- The values a term in normal form holds, as a call reads them: each
arm of a disjunction read so in turn, through the layers a meet nests,
the parent type a lone preference stands for, which the meet marks
(`Val.isParent`) and may have narrowed, left out; any other term
itself. -/
def Val.armValues : Val → List Val
  | .or arms => armsValues arms
  | v => [v]
  termination_by structural v => v

/-- The values a disjunction's arms hold (`Val.armValues`). -/
def armsValues : List (ℕ × Val) → List Val
  | [] => []
  | (_, a) :: arms => (if a.isParent then [] else a.armValues) ++ armsValues arms
  termination_by structural arms => arms
end

/-- A term in normal form whose arms all hold one value, read as that
value (rulings 99 and 113), whatever the arms' ranks and whoever wrote
them: a lone `*x`, whose second arm is the parent type it stands for;
the one preferred arm a meet leaves of a choice; and several defaults
of one value, `*1 & *1`, `*1 | **1` and a written `*1 | 1`. Two values
are one where they are written alike under their riders (`Val.beq`). A
written `*x | super(x)` is still a choice, since the document writes
its second arm, and so is any term whose arms differ. -/
def Val.oneValue : Val → Val
  | .or arms =>
    match armsValues arms with
    | a :: others => if others.all (fun b => a.unwrap.beq b.unwrap) then a else .or arms
    | [] => .or arms
  | v => v

/-- A term as a call reads its argument: its riders and a lone
preference read through, a normal form whose arms all hold one value
read as that value (`Val.oneValue`), and the riders inside it. -/
def Val.operand (v : Val) : Val := v.unwrap.oneValue.unwrap

/-- The number a term is, read as a call reads its argument. -/
def Val.number? (v : Val) : Option Number :=
  match v.operand with
  | .lit (.num n) => some n
  | _ => none

/-- Whether a term is the kind `list`, `some true`, or the kind `map`,
`some false`. -/
def Val.bagWord? : Val → Option Bool
  | .listKind => some true
  | .mapKind => some false
  | _ => none

/-- Whether a term is a list, `some true`, or a map, `some false`, the
riders and links around it read through, and a bag met with its own
kind read as the bag, so that `list & (list & [1])` is a list too. -/
def Val.bagKind? : Val → Option Bool
  | .ride _ v _ => v.bagKind?
  | .link v _ => v.bagKind?
  | .list _ _ _ => some true
  | .map _ _ _ => some false
  | .meet a b =>
    match a.bagWord?, b.bagWord? with
    | some k, _ => if b.bagKind? = some k then some k else none
    | none, some k => if a.bagKind? = some k then some k else none
    | none, none => none
  | _ => none

/-- Whether `k` is the kind of the bag `v` is: `list` beside a list, `map`
beside a map. -/
def Val.kindOfBag (k v : Val) : Bool :=
  match k, v.bagKind? with
  | .listKind, some true | .mapKind, some false => true
  | _, _ => false

/-- The bag a term is: the riders and links around it read through, and
its own kind met with it, so that `list & [1]` is the list. -/
def Val.bag : Val → Val
  | .ride _ v _ => v.bag
  | .link v _ => v.bag
  | .meet a b => if a.kindOfBag b then b.bag else if b.kindOfBag a then a.bag else .meet a b
  | v => v

/-- The members a fold reads in a bag's normal form, the riders around
it read through, and a bag met with its own kind, `list & [1]`, read as
the bag: a list's elements in order, and a map's members in key
order, but an optional one whose value generates nothing or an empty map
or list, one that is absence, and a marked one, which is no part of the
output, unless the bag carries a mark itself, which lifts its members'
marks. -/
def Val.members (ds : Decls) (lifted : Bool := false) : Val → Option (List Val)
  | .ride k v _ => v.members ds (lifted || decide (k = .type) || decide (k = .hide))
  | .link v _ => v.members ds lifted
  | .list items _ _ => some items
  | .map fs _ _ => some ((fs.mergeSort fun a b => decide (a.1 ≤ b.1)).filterMap fun m =>
      if (!lifted && m.2.2.marked) || m.2.2.isAbsent || (m.2.1 && (genD ds m.2.2).all Data.emptyBag) then none
      else some m.2.2)
  | .meet a b =>
    if a.kindOfBag b then b.members ds lifted else if b.kindOfBag a then a.members ds lifted else none
  | _ => none

/-- What a call that can wait makes of its arguments: the term it is, a
refusal, or arguments it does not take yet, where it waits. -/
inductive Made where
  | made (v : Val)
  | refused
  | waits


/-- The text `+` writes for a scalar beside a string, a scalar type's
value its canonical text; `null` has none. -/
def Scalar.plusText? : Scalar → Option String
  | .str s => some s
  | .bool b => some (if b then "true" else "false")
  | .num n => some n.text
  | .null => none
  | .typed _ s => some s

/-- A term as `+` reads its operand: as a call reads its argument
(`Val.operand`), an address as the text that spells it (`Addr.text`),
so that `path($.a) + "/n"` is `"$.a/n"`, and a scalar type's value as
its canonical text. -/
def Val.plusOperand (v : Val) : Val :=
  match v.operand with
  | .addr a => .lit (.str a.text)
  | .lit (.typed _ s) => .lit (.str s)
  | w => w

/-- What `+` makes of two terms in normal form: two lists one list, the
left's elements then the right's; two booleans either; a string and a
scalar with text the two texts joined, an address read as its text; two
numbers their sum by `add`, refused where no leaf holds it; and
anything else waits: a kind, `null`, a map, a list beside a scalar, a
boolean beside a number. -/
def plusOf (a b : Val) : Made :=
  match a.plusOperand, b.plusOperand with
  | .list xs _ _, .list ys _ _ => .made (.list (xs ++ ys) none false)
  | .lit (.bool p), .lit (.bool q) => .made (.lit (.bool (p || q)))
  | .lit (.str s), .lit y => (y.plusText?.map fun t => .made (.lit (.str (s ++ t)))).getD .waits
  | .lit x, .lit (.str t) => (x.plusText?.map fun s => .made (.lit (.str (s ++ t)))).getD .waits
  | .lit (.num x), .lit (.num y) => ((Number.binary .add x y).map fun n => .made (.lit (.num n))).getD .refused
  | _, _ => .waits

/-- Two lists concatenate under `+`: the left's elements, then
the right's. -/
theorem plusOf_lists {xs ys : List Val} {s s' : Option Val} {c c' : Bool} :
    plusOf (.list xs s c) (.list ys s' c') = .made (.list (xs ++ ys) none false) := rfl

/-- The empty list adds nothing to a list's elements. -/
theorem plusOf_nil_list {ys : List Val} {s s' : Option Val} {c c' : Bool} :
    plusOf (.list [] s c) (.list ys s' c') = .made (.list ys none false) := rfl

/-- A list beside a scalar is no sum: `+` waits, in either order. -/
theorem plusOf_list_lit {xs : List Val} {s : Option Val} {c : Bool} {x : Scalar} :
    plusOf (.list xs s c) (.lit x) = .waits ∧ plusOf (.lit x) (.list xs s c) = .waits := by
  cases x <;> exact ⟨rfl, rfl⟩

/-- Whether two arms are written alike: the same literal, the same
numeric kind or the same bound, which both ports read as one arm, so
that `1 | 1` and `min(1) | min(1)` are each one size. -/
def Val.sameArm : Val → Val → Bool
  | .lit a, .lit b => decide (a = b)
  | .integer, .integer | .float, .float | .biginteger, .biginteger | .bigdecimal, .bigdecimal
  | .number, .number => true
  | .min a, .min b | .max a, .max b | .above a, .above b | .beneath a, .beneath b => decide (a = b)
  | .neq a, .neq b => decide (a = b)
  | .mulof a, .mulof b => decide (a = b)
  | _, _ => false

/-- Whether a term in normal form still holds a choice: a disjunction
whose arms aren't one arm of rank `0` written alike, or a preference,
through `&` and the riders. -/
def Val.choiceLeft : Val → Bool
  | .or ((0, a) :: arms) => arms.any fun p => p.1 != 0 || !a.sameArm p.2
  | .or _ => true
  | .pref _ _ => true
  | .meet a b => a.choiceLeft || b.choiceLeft
  | .ride _ v _ => v.choiceLeft
  | .link v _ => v.choiceLeft
  | _ => false

/-- A term in normal form with a choice the meet or a dead arm settled
to one arm read as that arm, the riders around the choice kept. -/
def Val.settledArm : Val → Val
  | .ride k v r => .ride k v.settledArm r
  | .link v t => .link v.settledArm t
  | .or ((0, a) :: _) => a
  | v => v

/-- Whether a term is a disjunction. -/
def Val.isArms : Val → Bool
  | .or _ => true
  | _ => false

/-- A term in normal form as a call reads it: where it holds no choice
still to make (`Val.choiceLeft`) and is a disjunction under its riders,
the arm that disjunction is left with (`Val.settledArm`); any other
term as it is. Both ports read a choice the meet or a dead arm settles
to one arm as that arm, wherever it stands. -/
def Val.armRead (w : Val) : Val :=
  if !w.choiceLeft && w.unride.isArms then w.settledArm else w

/-- A bag's member in normal form, as a call reads it (`Val.armRead`). -/
def Decls.memberNF (ds : Decls) (m : Val) : Val := (normaliseD ds m).armRead

/-- Whether a term in normal form is settled for `join`, its riders and a
lone preference read through: a scalar, a map or a list. -/
def Val.settled (v : Val) : Bool :=
  match v.operand with
  | .lit _ | .map _ _ _ | .list _ _ _ => true
  | _ => false

/-- The text `join` writes for a member: a scalar's as `+` writes it;
`null`, a map and a list have none. -/
def Val.joinText? (v : Val) : Option String :=
  match v.operand with
  | .lit x => x.plusText?
  | _ => none

/-- What `join` makes of its bag and its separator: where the bag is one,
and its separator or a member is not settled, it waits; otherwise it
refuses a separator that is no string, a value that is no bag, and a
member with no text, and joins the members' texts with the separator,
`""` where there is none. -/
def joinOf (ds : Decls) (b : Val) (sep : Option Val) : Made :=
  let sep' := sep.map (normaliseD ds)
  match (normaliseD ds b).members ds with
  | none => .refused
  | some ms =>
    let ms' := ms.map ds.memberNF
    if sep'.any (fun s => !s.settled) || ms'.any (fun m => !m.settled) then .waits
    else
      let t? : Option String := match sep' with
        | none => some ""
        | some s => match s.operand with
          | .lit (.str t) => some t
          | _ => none
      match t?, ms'.mapM Val.joinText? with
      | some t, some ps => .made (.lit (.str (t.intercalate ps)))
      | _, _ => .refused

/-- A projector in normal form, its riders read through: a string or an
integer. -/
def Val.projector? (v : Val) : Option (String ⊕ ℤ) :=
  match v.unride with
  | .lit (.str s) => some (.inl s)
  | .lit (.num (.integer i)) => some (.inr i.value)
  | _ => none

/-- The key a projector names in a map member: a string itself, and an
integer its digits, after a `-` where it is negative. -/
def projKey : String ⊕ ℤ → String
  | .inl s => s
  | .inr i => toString i

/-- The index a projector names in a list member: an integer itself, and
a string the integer its digits write, ASCII and at least one, after
one optional sign; `" 0"`, `"0.0"` and `"1e0"` name none. -/
def projIndex? : String ⊕ ℤ → Option ℤ
  | .inl s => match s.toList with
    | '-' :: ds => (String.mk ds).toNat?.map fun n => -(n : ℤ)
    | '+' :: ds => (String.mk ds).toNat?.map fun n => (n : ℤ)
    | _ => s.toNat?.map fun n => (n : ℤ)
  | .inr i => some i

/-- What a projector reads in a member in normal form, its riders read
through: a map's field at the key it names, or a list's item at the
index it names, where the list has one. -/
def Val.project? (m : Val) (p : String ⊕ ℤ) : Option Val :=
  match m.unride with
  | .map fs _ _ => (fs.find? fun f => f.1 = projKey p).map fun f => f.2.2
  | .list items _ _ => match projIndex? p with
    | some i => if 0 ≤ i then items[i.toNat]? else none
    | none => none
  | _ => none

/-- What `pick` makes of its bag and its projector: the list of what the
projector reads in each member, the members read as the folds read
them; a refusal where the bag is none, where the projector, read as a
call reads its argument, is no string and no integer or is `""`, which
names no key, or where a member lacks what it names. -/
def pickOf (ds : Decls) (b k : Val) : Made :=
  match (normaliseD ds b).members ds, (normaliseD ds k).operand.projector? with
  | _, some (.inl "") => .refused
  | some ms, some p =>
    match (ms.map ds.memberNF).mapM (fun m => m.project? p) with
    | some vs => .made (.list vs none false)
    | none => .refused
  | _, _ => .refused

/-- The index digits spell in canonical decimal: `0`, or digits that
don't begin with `0`. -/
def digitsOf? : List Char → Option ℕ
  | ['0'] => some 0
  | '0' :: _ => none
  | [] => none
  | cs => cs.foldl (fun acc c => acc.bind fun n =>
      if c.isDigit then some (10 * n + (c.toNat - '0'.toNat)) else none) (some 0)

/-- The index a step's text spells in canonical decimal. -/
def indexOf? (k : String) : Option ℕ := digitsOf? k.toList

/-- The term `at` steps in, read as a path reads its target: a name's
bodies met with the marks they write kept, so that a step reads a
marked member, and whether that term is a definition; any other term's
normal form. -/
def Decls.atData (ds : Decls) (d : Val) : Val × Bool :=
  match d with
  | .alias n =>
    match ds.bodies n with
    | [] => (normaliseD ds d, false)
    | v :: vs => (normaliseD ds (vs.foldl .meet v).unident, ds.typed n)
  | _ => (normaliseD ds d, d.hasMark .type)

/-- The element of a list at the position a key of `at` names: an
integer, counted from the end where it is negative, or a string that
spells it in canonical decimal. -/
def atIndex? (xs : List Val) : String ⊕ ℤ → Option Val
  | .inl s => (indexOf? s).bind fun i => xs[i]?
  | .inr i =>
    if 0 ≤ i then xs[i.toNat]? else if 0 ≤ xs.length + i then xs[(xs.length + i).toNat]? else none

/-- The member a key of `at` names in a term, its riders and its own
kind met with it read through (`Val.bag`): in a map the member under the
key a string is or an integer's digits write, and in a list the element
at the position an integer is, counted from the end where it is
negative, or a string spells in canonical decimal, among the elements
that carry no mark of their own, as a list's copy holds them; none for
any other step. -/
def Val.atStep (v : Val) (k : String ⊕ ℤ) : Option Val :=
  match v.bag with
  | .map fs _ _ => (fs.find? fun f => f.1 = projKey k).map fun f => f.2.2
  | .list items _ _ => atIndex? (items.filter fun x => !x.marked) k
  | _ => none

/-- The member a chain of keys names, each step read in the normal form
of the last, and whether it is a definition's or inside one; none where
a step names nothing. -/
def Decls.atSteps (ds : Decls) : Val × Bool → List (String ⊕ ℤ) → Option (Val × Bool)
  | w, [] => some w
  | (v, t), k :: ks =>
    (v.atStep k).bind fun w => ds.atSteps (normaliseD ds w, t || w.hasMark .type) ks

/-- What `at` makes of its data and its keys: the member the keys name,
copied as a reference copies it (`Decls.env`), without its identity and
its marks, and sealed where it is a definition's (`Val.restrict`); a
refusal where a key, read as a call reads its argument, is no string
and no integer, and where a step names nothing. -/
def atOf (ds : Decls) (d : Val) (ks : List Val) : Made :=
  match ks.mapM fun k => (normaliseD ds k).operand.projector? with
  | none => .refused
  | some ps =>
    match ds.atSteps (ds.atData d) ps with
    | some (w, t) =>
      if t then .made (.meet w.unident.unmark w.unident.unmark.restrict) else .made w.unident.unmark
    | none => .refused

/-- The key `sort` orders a member by: a number, a string or a value of
a scalar type, read as a call reads its argument. -/
def Val.sortKey? (v : Val) : Option Scalar :=
  match v.operand with
  | .lit (.num n) => some (.num n)
  | .lit (.str s) => some (.str s)
  | .lit (.typed t s) => some (.typed t s)
  | _ => none

/-- `sort`'s order on keys: numbers by exact value, strings by code
point, and a scalar type's values in its total preorder, strictly. -/
def sortLt : Scalar → Scalar → Bool
  | .num a, .num b => decide (a.lt b)
  | .str a, .str b => decide (a < b)
  | .typed t a, .typed u b => decide (t = u) && !t.order b a
  | _, _ => false

/-- Whether each two neighbours among sorted keys are placed: two values
of a scalar type its order places, as two numbers and two strings
always are. Neighbours suffice, since two placed steps up the order
place their ends. -/
def sortPlaced : List Scalar → Bool
  | .typed t a :: .typed u b :: ks => (decide (t ≠ u) || t.placed a b) && sortPlaced (.typed u b :: ks)
  | _ :: k :: ks => sortPlaced (k :: ks)
  | _ => true

/-- Whether keys share one of `sort`'s orders: all numbers, all strings,
or all values of one scalar type. -/
def sortable (ks : List Scalar) : Bool :=
  ks.all (fun k => match k with | .num _ => true | _ => false) ||
    ks.all (fun k => match k with | .str _ => true | _ => false) ||
    match ks with
    | .typed t _ :: _ => ks.all fun k => match k with | .typed u _ => decide (u = t) | _ => false
    | _ => false

/-- `sort`'s order on keyed members, descending or ascending, equal keys
each before the other, so that a stable sort keeps their order. -/
def sortLe (desc : Bool) (x y : Scalar × Val) : Bool :=
  if desc then !(sortLt x.1 y.1) else !(sortLt y.1 x.1)

/-- The projector `sort` reads in its second argument, read as `pick`
reads one and by value (`Val.operand`, decision 133): none where there is
no argument or it is `""`, which orders the members themselves. -/
def sortProjector? (ds : Decls) : Option Val → Option (Option (String ⊕ ℤ))
  | none => some none
  | some p => match (normaliseD ds p).operand.projector? with
    | some (.inl "") => some none
    | some q => some (some q)
    | none => none

/-- Whether `sort`'s third argument, read by value (`Val.operand`, ruling
133), orders descending: `desc` does, and `asc` or no argument does
not. -/
def sortDesc? (ds : Decls) : Option Val → Option Bool
  | none => some false
  | some d => match (normaliseD ds d).operand with
    | .lit (.str "asc") => some false
    | .lit (.str "desc") => some true
    | _ => none

/-- What `sort` makes of its bag, its projector and its direction: the
members, read as the folds read them, ordered by the key the projector
reads in each, or by the member itself where `sortProjector?` reads
none, equal keys in their order. A refusal where the bag is none, where
the projector is no string and no integer, where the direction is
neither `asc` nor `desc`, where a member lacks what the projector names
or its key is no number and no string, where the keys are not all
numbers, all strings or all values of one scalar type, and where two
neighbours the sort leaves are values the type's order does not place. -/
def sortOf (ds : Decls) (b : Val) (p d : Option Val) : Made :=
  match (normaliseD ds b).members ds, sortProjector? ds p, sortDesc? ds d with
  | some ms, some q, some desc =>
    match (ms.map ds.memberNF).mapM fun m => (q.elim (some m) m.project?).bind Val.sortKey? with
    | some ks =>
      if sortable ks && sortPlaced (((ks.zip (ms.map ds.memberNF)).mergeSort (sortLe desc)).map Prod.fst)
      then
        .made (.list (((ks.zip (ms.map ds.memberNF)).mergeSort (sortLe desc)).map Prod.snd)
          none false)
      else .refused
    | none => .refused
  | _, _, _ => .refused

/-- The run of code points, from `lo` up to `hi`, a start and a length
select in a string of `n`: from a start of zero or more the run reaches
forward, and from a negative one it ends that far from the end; a
negative length is the whole string, and both ends clamp. -/
def caseSpan (n : ℕ) (start len : ℤ) : ℕ × ℕ :=
  let span := if len < 0 then n else len.toNat
  if 0 ≤ start then (min start.toNat n, min (min start.toNat n + span) n)
  else (((n : ℤ) + start).toNat - span, ((n : ℤ) + start).toNat)

/-- A string with the run of code points a start and a length select
converted by `conv`, the run converted whole, and the rest as it
stands. -/
def caseRun (conv : String → String) (s : String) (start len : ℤ) : String :=
  let (lo, hi) := caseSpan s.length start len
  if hi ≤ lo then s
  else String.mk (s.toList.take lo) ++ conv (String.mk ((s.toList.drop lo).take (hi - lo)))
    ++ String.mk (s.toList.drop hi)

/-- An index in normal form, read as a call reads its argument
(`Val.operand`): an integer, or a big integer that 64 bits hold, as an
integer's value does. -/
def Val.index? (v : Val) : Option ℤ :=
  match v.operand with
  | .lit (.num (.integer i)) => some i.value
  | .lit (.num (.biginteger i)) =>
    if -2 ^ 63 ≤ i.value ∧ i.value < 2 ^ 63 then some i.value else none
  | _ => none

/-- A range argument of `upper` and `lower`, an index where it is given,
and `dflt` where it is not. -/
def rangeArg? (ds : Decls) (dflt : ℤ) : Option Val → Option ℤ
  | none => some dflt
  | some a => (normaliseD ds a).index?

/-- What `upper` (`up`) or `lower` makes of its argument and its range,
the argument read as a call reads one (`Val.operand`): a string, the run
the range selects converted by the host's case conversion; a number,
where no range is given, rounded up or down in its own leaf; and a
refusal for anything else, a range that is no index among them. -/
def caseOf (ds : Decls) (up : Bool) (s : Val) (start len : Option Val) : Made :=
  match (normaliseD ds s).operand, rangeArg? ds 0 start, rangeArg? ds (-1) len with
  | .lit (.str t), some a, some n =>
    .made (.lit (.str (caseRun (if up then host.upper else host.lower) t a n)))
  | .lit (.num x), _, _ =>
    if start.isNone && len.isNone then ((x.round up).map fun y => .made (.lit (.num y))).getD .refused
    else .refused
  | _, _, _ => .refused

/-- A string in normal form, its riders read through. -/
def Val.string? (v : Val) : Option String :=
  match v.unride with
  | .lit (.str s) => some s
  | _ => none

/-- The string a call on text reads in a term in normal form: the term
read as a call reads its argument (`Val.operand`), so that a default of
a string, and arms that all hold one string, are that string (ruling
120). -/
def Val.text? (v : Val) : Option String :=
  match v.operand with
  | .lit (.str s) => some s
  | _ => none

/-- A pair added to pairs whose keys are distinct: met with the value
its key already has, as a map's repeated key is, or added at the end. -/
def mergeKey (acc : List (String × Val)) (m : String × Val) : List (String × Val) :=
  if acc.any (fun a => a.1 == m.1) then acc.map fun a => if a.1 = m.1 then (a.1, .meet a.2 m.2) else a
  else acc ++ [m]

/-- Pairs with their keys made distinct, in the order each key first
comes, the values a key has met. -/
def mergeKeys (acc : List (String × Val)) : List (String × Val) → List (String × Val)
  | [] => acc
  | m :: ms => mergeKeys (mergeKey acc m) ms

/-- The members `pack` reads, each under the key its instance takes, in a
bag's normal form, the riders around it read through, and a bag met
with its own kind read as the bag, as `Val.members` reads it: a map's
members under their keys, in key order, skipped as `Val.members` skips
them, and a list's elements, each under the string it is, read by value
(`Val.text?`, decision 133); none where a list holds anything but a string,
or the value is no bag. -/
def Val.keyedMembers (ds : Decls) (lifted : Bool := false) : Val → Option (List (String × Val))
  | .ride k v _ => v.keyedMembers ds (lifted || decide (k = .type) || decide (k = .hide))
  | .link v _ => v.keyedMembers ds lifted
  | .list items _ _ => items.mapM fun (i : Val) => i.text?.map fun s => (s, i)
  | .map fs _ _ => some ((fs.mergeSort fun a b => decide (a.1 ≤ b.1)).filterMap fun m =>
      if (!lifted && m.2.2.marked) || m.2.2.isAbsent || (m.2.1 && (genD ds m.2.2).all Data.emptyBag) then none
      else some (m.1, m.2.2))
  | .meet a b =>
    if a.kindOfBag b then b.keyedMembers ds lifted else if b.kindOfBag a then a.keyedMembers ds lifted else none
  | _ => none

/-- The members `pack` with a key reads, each with the step its own place
takes, in a bag's normal form, the riders around it read through: a
map's members as `Val.keyedMembers` reads them, each at its key, and a
list's elements, each at its index, whatever they are. -/
def Val.segMembers (ds : Decls) (lifted : Bool := false) : Val → Option (List (Seg × Val))
  | .ride k v _ => v.segMembers ds (lifted || decide (k = .type) || decide (k = .hide))
  | .link v _ => v.segMembers ds lifted
  | .list items _ _ => some (((List.range items.length).zip items).map fun p => (.idx p.1, p.2))
  | .map fs sp cl => ((Val.map fs sp cl).keyedMembers ds lifted).map (·.map fun m => (.key m.1, m.2))
  | _ => none

/-- A character set's code points with its ranges expanded, `a-z` every
code point from `a` to `z`, the surrogates' among them where the range
crosses them, and a `-` with no character on one side standing for
itself; none where a range descends. -/
def expandSet : List Char → Option (List ℕ)
  | c :: '-' :: d :: rest =>
    if d.toNat < c.toNat then none
    else (expandSet rest).map fun r => (List.range (d.toNat - c.toNat + 1)).map (c.toNat + ·) ++ r
  | c :: rest => (expandSet rest).map (c.toNat :: ·)
  | [] => some []

/-- The character a code point is, U+FFFD for a surrogate, which is none. -/
def scalar (n : ℕ) : Char := if n.isValidChar then Char.ofNat n else Char.ofNat 0xFFFD

/-- What `translate` writes for a code point: where `fr` names it, the
`to` code point at the position of its last naming, `to`'s last where
`to` is shorter, and nothing where `to` is empty; itself otherwise. -/
def translateChar (fr to : List ℕ) (c : Char) : List Char :=
  match fr.zipIdx.reverse.find? (·.1 == c.toNat) with
  | none => [c]
  | some (_, i) => match to.getLast? with
    | none => []
    | some last => [scalar (to.getD i last)]

/-- What `translate` makes of its source, its `from` set and its `to`
set, each a string in normal form, read as `Val.text?` reads one, `to` empty
where it is not given: the source with each code point written as
`translateChar` writes it; a refusal where an argument is no string or
a set's range descends. -/
def translateOf (ds : Decls) (s fr : Val) (to : Option Val) : Made :=
  match (normaliseD ds s).text?, ((normaliseD ds fr).text?).bind (fun t => expandSet t.toList),
      (to.map fun t => ((normaliseD ds t).text?).bind (fun t => expandSet t.toList)).getD (some []) with
  | some src, some f, some t => .made (.lit (.str (String.mk (src.toList.flatMap (translateChar f t)))))
  | _, _, _ => .refused

/-- What `esc` (`enc`) or `usc` makes of its text and its variant, each a
string in normal form, read as `Val.text?` reads one, the variant C and JSON
in double quotes where none is given: the text written in the
convention, or read back out of it (`Aontu/Text.lean`); a refusal where
an argument is no string, the variant names no convention, or `usc`'s
text has no original. -/
def escOf (ds : Decls) (enc : Bool) (s : Val) (v : Option Val) : Made :=
  match (normaliseD ds s).text?,
      (v.map fun v => ((normaliseD ds v).text?).bind Escape.ofName?).getD (some .dq) with
  | some t, some e =>
    if enc then .made (.lit (.str (String.mk (e.esc t.toList))))
    else ((e.usc t.toList).map fun cs => .made (.lit (.str (String.mk cs)))).getD .refused
  | _, _ => .refused

/-- The bytes `encode` writes of a term in normal form, read as a call
reads its argument: a string's UTF-8 bytes, and a value of `bytes` its
own. -/
def Val.bytes? (v : Val) : Option (List ℕ) :=
  match v.operand with
  | .lit (.str s) => some (s.toList.flatMap utf8Bytes)
  | .lit (.typed .bytes s) => some (bytesOf s)
  | _ => none

/-- What `encode` (`enc`) or `decode` makes of its text and its name, each
in normal form, the name a string read as `Val.text?` reads one: the
bytes of a string or of a value of `bytes` (`Val.bytes?`) written in the
encoding, or a string read back out of it (`Aontu/Text.lean`); a
refusal where the name is no encoding, `encode`'s argument neither a
string nor such a value, or `decode`'s no string, none the encoding
writes, or one that spells bytes that are no string. -/
def encodeOf (ds : Decls) (enc : Bool) (s n : Val) : Made :=
  match ((normaliseD ds n).text?).bind Encoding.ofName? with
  | some e =>
    if enc then ((normaliseD ds s).bytes?.map fun bs => .made (.lit (.str (String.mk (e.write bs))))).getD .refused
    else match (normaliseD ds s).text? with
      | some t => ((e.decode t.toList).map fun cs => .made (.lit (.str (String.mk cs)))).getD .refused
      | none => .refused
  | none => .refused

/-- The fields `split` cuts a string into at a literal separator, the
empty ones kept: at each occurrence from the left, the occurrences never
overlapping, or between every two code points where the separator is
`""`. -/
def splitText (s sep : String) : List String :=
  if sep = "" then s.toList.map Char.toString else s.splitOn sep

/-- Every match the host finds of a pattern in a text, as a scan reads
them. -/
def Host.matches (h : Host) (p t : String) : List Match :=
  scanMatches (h.find p t) t.length (t.length + 1) 0 none

/-- The fields a pattern's matches cut a text into; a pattern other than
`""` cuts the empty text into one empty field, before it looks for a
match. -/
def Host.cut (h : Host) (p t : String) : List String :=
  if p ≠ "" ∧ t = "" then [""] else (cutFields t.toList 0 0 (h.matches p t)).map String.mk

/-- What `split` makes of its text and its separator, each in normal
form, read as a call reads its argument: the list of the fields a string cuts the
text into, literally, or a pattern in the subset cuts it into at its
matches; a refusal where the text is no string, the separator neither
a string nor a pattern, or the pattern outside the subset. -/
def splitOf (ds : Decls) (s sep : Val) : Made :=
  match (normaliseD ds s).text?, (normaliseD ds sep).operand with
  | some t, .lit (.str p) => .made (.list ((splitText t p).map fun f => .lit (.str f)) none false)
  | some t, .re p =>
    if host.portable p then .made (.list ((host.cut p t).map fun f => .lit (.str f)) none false)
    else .refused
  | _, _ => .refused

/-- What `rep` makes of its text, its pattern and its replacement, each
a string in normal form, read as `Val.text?` reads one: the text with each
match of a pattern in the subset replaced by what the replacement
writes for it; a refusal where an argument is no string, the pattern
lies outside the subset, or the replacement names something the
pattern's groups lack, read before the text is scanned, so that a text
with no match is refused alike. -/
def repOf (ds : Decls) (s p r : Val) : Made :=
  match (normaliseD ds s).text?, (normaliseD ds p).text?, (normaliseD ds r).text? with
  | some t, some q, some u =>
    if host.portable q && subReads (host.groups q) u.toList then
      ((replaceMatches t.toList u.toList 0 (host.matches q t)).map fun cs =>
        .made (.lit (.str (String.mk cs)))).getD .refused
    else .refused
  | _, _, _ => .refused

/-- The acronyms a list names, the list and each member read as a call
reads its argument, each a string and none of them `""`; none where the
value is no list or a member no such string. -/
def acronymsOf? (ds : Decls) (v : Val) : Option (List (List Char)) :=
  match (normaliseD ds v).operand with
  | .list items _ _ => items.mapM fun i => i.text?.bind fun s => if s = "" then none else some s.toList
  | _ => none

/-- What `nom` reads after the name: a style, an acronym list, or a
style and then an acronym list; none where an argument is neither, a
style names no spelling, or an acronym list has a third argument after
it. -/
def nomArgs? (ds : Decls) : Option Val → Option Val → Option (Option NameStyle × List (List Char))
  | none, none => some (none, [])
  | none, some _ => none
  | some a, b =>
    match (normaliseD ds a).operand, b with
    | .list _ _ _, none => (acronymsOf? ds a).map fun acr => (none, acr)
    | .list _ _ _, some _ => none
    | _, none => ((normaliseD ds a).text?.bind NameStyle.ofName?).map fun st => (some st, [])
    | _, some b => ((normaliseD ds a).text?.bind NameStyle.ofName?).bind fun st =>
        (acronymsOf? ds b).map fun acr => (some st, acr)

/-- The member of `nom`'s map for one spelling: its name, and the name
in it. -/
def nomField (acr : List (List Char)) (nm : String) (st : NameStyle) : Option (String × Bool × Val) :=
  (nomName acr st nm.toList).map fun cs => (st.name, false, .lit (.str (String.mk cs)))

/-- What `nom` makes of its name and the rest of its arguments: the
name in the spelling a style names, or, where none is named, the sealed
map of every spelling; a refusal where the name is no string with a
word in it, a style names no spelling, or an acronym list is no list of
strings. -/
def nomOf (ds : Decls) (n : Val) (a b : Option Val) : Made :=
  match (normaliseD ds n).text?, nomArgs? ds a b with
  | some nm, some (some st, acr) =>
    match nomName acr st nm.toList with
    | some cs => .made (.lit (.str (String.mk cs)))
    | none => .refused
  | some nm, some (none, acr) =>
    match NameStyle.all.mapM (nomField acr nm) with
    | some fs => .made (.map fs none true)
    | none => .refused
  | _, _ => .refused

/-! ## The component tree -/

/-- The name a component's node carries. -/
def Cmp.node : Cmp → String
  | .project => "Project" | .folder => "Folder" | .file => "File" | .content => "Content"
  | .line => "Line" | .fragment => "Fragment" | .slot => "Slot" | .inject => "Inject"
  | .copyfiles => "CopyFiles" | .listitems => "ListItems"

/-- Every component. -/
def Cmp.all : List Cmp :=
  [.project, .folder, .file, .content, .line, .fragment, .slot, .inject, .copyfiles, .listitems]

/-- The prop a component's spec fills where the spec is a string;
`listitems` has none. -/
def Cmp.text? : Cmp → Option String
  | .project => some "folder"
  | .folder | .file | .slot | .inject => some "name"
  | .content | .line => some "src"
  | .fragment | .copyfiles => some "from"
  | .listitems => none

/-- Whether that prop must be written: all but `project`'s. -/
def Cmp.required : Cmp → Bool
  | .project => false
  | _ => true

/-- Whether that prop is a span of text, where `""` is a value. -/
def Cmp.span : Cmp → Bool
  | .content | .line => true
  | _ => false

/-- The prop that must hold a list: `listitems`'s `item`. -/
def Cmp.bag? : Cmp → Option String
  | .listitems => some "item"
  | _ => none

/-- The components a component holds as children; none for a leaf. -/
def Cmp.kids : Cmp → List Cmp
  | .project => [.project, .folder, .file, .copyfiles]
  | .folder => [.folder, .file, .copyfiles]
  | .file => [.content, .line, .fragment, .inject, .listitems, .copyfiles]
  | .content | .line | .copyfiles => []
  | .fragment => [.slot, .content, .line, .listitems]
  | .slot => [.content, .line, .fragment, .listitems]
  | .inject => [.content, .line, .listitems]
  | .listitems => [.content, .line, .fragment]

/-- The props a component admits. -/
def Cmp.props : Cmp → List String
  | .project => ["name", "folder"]
  | .folder | .slot => ["name"]
  | .file => ["name", "exclude", "mode"]
  | .content | .line => ["arg", "src", "name", "indent", "extra", "replace", "raw"]
  | .fragment => ["from", "indent", "replace", "eject"]
  | .inject => ["name", "markers", "exclude"]
  | .copyfiles => ["from", "to", "replace", "exclude"]
  | .listitems => ["item", "line", "indent"]

/-- Whether a component's call takes so many arguments: a spec, which
`project` alone may leave out, and children, which a leaf takes none
of. -/
def Cmp.takes (c : Cmp) (n : ℕ) : Bool :=
  (!c.required || 1 ≤ n) && n ≤ (if c.kids.isEmpty then 1 else 2)

/-- What `gen` makes of its argument: a written `nil` as it is
(`Val.isVoid`), which both ports hand on unchanged, so that `v?: gen(nil)`
is absent; the annotation of the record the argument spells out
(`Val.record?`, `Val.annotation`); and a refusal where it spells out
none, a kind or a preference among it, since both ports read the record
from the document as it is written. -/
def genOf (ds : Decls) (a : Val) : Made :=
  if (normaliseD ds a).isVoid then .made (normaliseD ds a) else
  match (normaliseD ds a).record? with
  | some r => .made (Val.annotation r)
  | none => .refused

/-- Whether a function takes so many arguments, as both ports' shared
signatures give each its count: `neq` one or more, a source's load its
path and the names a destructure takes, a component's call as
`Cmp.takes` reads it, and every other a range. -/
def Fn.takes : Fn → ℕ → Bool
  | .add, n | .sub, n | .mul, n | .div, n | .mod, n | .rem, n | .plus, n | .pick, n
  | .split, n | .each, n | .emit, n | .apply, n | .encode, n | .decode, n => n == 2
  | .pack, n => 2 ≤ n && n ≤ 3
  | .neg, n | .sum, n | .least, n | .greatest, n | .super, n | .pref, n | .move, n
  | .abnf, n | .maybe, n | .copy, n | .gen, n | .range, n => n == 1
  | .join, n | .esc, n | .usc, n | .parse, n => 1 ≤ n && n ≤ 2
  | .sort, n | .upper, n | .lower, n | .nom, n => 1 ≤ n && n ≤ 3
  | .translate, n => 2 ≤ n && n ≤ 3
  | .at, n => 2 ≤ n
  | .rep, n => n == 3
  | .relate, n | .path, n | .index, n | .outer, n => n ≤ 1
  | .typed t, n => n ≤ 1 || (n == 2 && !t.encodings.isEmpty)
  | .cmp c, n => c.takes n
  | .load, n | .bnd .neq, n => 1 ≤ n
  | .bnd _, n | .inverse, n => n == 1
  | .acyclic, n => n == 0

/-- Whether a string names a relation, as both ports read a name an
`inverse` takes: a letter or `_`, then letters, digits, `-` and `_`. -/
def isRelName (s : String) : Bool :=
  match s.toList with
  | [] => false
  | c :: cs => (c.isAlpha || c == '_') && cs.all fun c => c.isAlphanum || c == '-' || c == '_'

/-- What `inverse(k)` is as a term: absence carrying the atom, so that
it rides the value it meets, and `nil` where `k` isn't a name a string
writes. -/
def inverseOf : Val → Val
  | .lit (.str k) => if isRelName k then .ride (.inverse k) .absent [] else .nil
  | _ => .nil

/-- Whether a call's value holds its argument, so that the moves the
argument holds ride the value already: `super`, `pref`, `move`, `copy`
and `relate`. -/
def Fn.holdsArg : Fn → Bool
  | .super | .pref | .move | .copy | .relate => true
  | _ => false

/-- A node of the component tree: the sealed map of its component's
name, its props and its children. -/
def cmpNode (c : Cmp) (props : Val) (kids : List Val) : Val :=
  .map [("cmp", false, .lit (.str c.node)), ("props", false, props),
    ("children", false, .list kids none false)] none true

/-- The node a bare string child stands for: a line of that text. -/
def lineNode (s : String) : Val := cmpNode .line (.map [("src", false, .lit (.str s))] none false) []

/-- The component a node is: a map whose `cmp` is a string naming one,
its riders read through. -/
def Val.cmp? (v : Val) : Option Cmp :=
  match v.unride with
  | .map fs _ _ => (fs.find? (·.1 == "cmp")).bind fun f =>
      f.2.2.string?.bind fun s => Cmp.all.find? (·.node == s)
  | _ => none

/-- Whether a component admits its props: every key one it admits; the
prop a string fills, where it is written, a string, read by value
(`Val.text?`, decision 133), and `""` only where it is a span, and
written where it is required; and the bag a list. -/
def cmpPropsOk (c : Cmp) (fs : List (String × Bool × Val)) : Bool :=
  fs.all (fun f => c.props.contains f.1) &&
  (match c.text? with
    | none => true
    | some k => match fs.find? (·.1 == k) with
      | none => !c.required
      | some f => match f.2.2.text? with
        | some t => t != "" || c.span
        | none => false) &&
  (match c.bag? with
    | none => true
    | some k => match fs.find? (·.1 == k) with
      | some f => match f.2.2.unride with
        | .list _ _ _ => true
        | _ => false
      | none => false)

/-- The prop a component's text spec fills: the spec where it's written as
a string, riders and all, and else the string it reads (decision 133). -/
def Val.textProp (v : Val) (t : String) : Val :=
  match v.unride with
  | .lit (.str _) => v
  | _ => .lit (.str t)

/-- The props a component's spec writes, in normal form with its riders
kept, which ride into the node as a rider rides any value, the spec
read by value (`Val.operand`, decision 133): none written, the empty map;
a string, the map of the prop it fills, which holds the string it reads
(`Val.textProp`); a map, itself, or the one map arms that all hold it
are; nothing for anything else. -/
def cmpProps? (ds : Decls) (c : Cmp) : Option Val → Option Val
  | none => some (.map [] none false)
  | some s =>
    match (normaliseD ds s).text?, (normaliseD ds s).unride with
    | some t, _ => c.text?.map fun k => .map [(k, false, (normaliseD ds s).textProp t)] none false
    | none, .map _ _ _ => some (normaliseD ds s)
    | none, _ =>
      if (normaliseD ds s).operand matches .map _ _ _ then some (normaliseD ds s).operand else none

/-- The children a component holds, each nested list spliced into its
place: a string, read by value (`Val.text?`, decision 133), a line, where
the component holds lines, and a node of a component it holds; nothing
where a child is anything else. The fuel bounds the nesting. -/
def cmpKids (c : Cmp) : ℕ → List Val → Option (List Val)
  | 0, _ => none
  | n + 1, ks => (ks.mapM fun (k : Val) => match k.unride with
      | .list items _ _ => cmpKids c n items
      | _ => match k.text? with
        | some s => if c.kids.contains .line then some [lineNode s] else none
        | none => if (k.cmp?.map c.kids.contains).getD false then some [k] else none).map List.flatten

/-- The children a call writes: none written, no children; a list, in
normal form and its riders read through, those it holds; nothing for
anything else. -/
def cmpChildren (ds : Decls) (c : Cmp) : Option Val → Option (List Val)
  | none => some []
  | some k => match (normaliseD ds k).unride with
    | .list items _ _ => cmpKids c (normaliseD ds k).size items
    | _ => none

/-- What a component's call makes of its spec and its children: its
node, where the component admits its props, read through their riders,
and holds its children; a refusal otherwise. The node holds its props and children open in both
ports, against a `close()` from above, which the definition, holding
no `open()`, leaves unsaid. -/
def cmpOf (ds : Decls) (c : Cmp) (spec kids : Option Val) : Made :=
  match cmpProps? ds c spec, cmpChildren ds c kids with
  | some p, some xs =>
    match p.unride with
    | .map fs _ _ => if cmpPropsOk c fs then .made (cmpNode c p xs) else .refused
    | _ => .refused
  | _, _ => .refused

/-- The number a call computes from its arguments: a fold from the
numbers its one bag's members are, and any other function from the
numbers its arguments are, each read in its normal form. -/
def callValue (ds : Decls) (f : Fn) (args : List Val) : Option Number :=
  if f.folds then
    match args with
    | [b] => ((normaliseD ds b).members ds).bind fun ms =>
        (ms.mapM fun m => (ds.memberNF m).number?).bind (Number.fold f)
    | _ => none
  else (args.mapM fun a => (normaliseD ds a).number?).bind (Number.arith f)

/-- What `path` makes of a string: the address its text spells, text with
no start read from one dot (`Addr.ofText?`), and refused where the text
spells none; of a path value, the value itself; refused for any other
scalar and for a container; and waiting for anything else, a kind, a
disjunction or a preference among them, its riders read through, since
only a string's text converts. -/
def pathOf (ds : Decls) (s : Val) : Made :=
  match (normaliseD ds s).unride with
  | .lit (.str t) =>
    match Addr.ofText? t with
    | some a => .made (.addr a)
    | none => .refused
  | .addr a => .made (.addr a)
  | .lit _ | .map _ _ _ | .list _ _ _ => .refused
  | _ => .waits

/-- What a scalar type's call makes of its argument by the grammar `g`,
read as a call reads one (`Val.operand`): of a string the grammar reads
(`Host.scalar`), the value of its canonical text (`Host.canonOf`); of a
value of the type, the value itself; refused for a string the grammar
refuses or the type makes no value of, a datetime whose instant in UTC
leaves the years 0000 to 9999, for any other scalar, a path value and a
container; and waiting for anything else, a kind or a disjunction,
since only a string's text converts. -/
def typedRead (ds : Decls) (t : ScalarType) (g : String) (s : Val) : Made :=
  match (normaliseD ds s).operand with
  | .lit (.str x) =>
    match host.canonOf t g x with
    | some c => .made (.lit (.typed t c))
    | none => .refused
  | .lit (.typed u x) => if u = t then .made (.lit (.typed u x)) else .refused
  | .lit _ | .addr _ | .map _ _ _ | .list _ _ _ => .refused
  | _ => .waits

/-- What a scalar type's call makes of its argument and of the name a
second argument gives, `n`: the name first, read as a call reads its
argument, so that a string that names one of the type's encodings
(`ScalarType.encodings`) reads the argument by that grammar, as
`bytes("68656c6c6f", "hex")` does, a string that names none, any other
scalar and a container are refused, even beside a value of the type,
and anything else waits; with no name, the argument read by the type's
own grammar (`typedRead`). -/
def typedOf (ds : Decls) (t : ScalarType) (s : Val) (n : Option Val) : Made :=
  match n.map fun n => (normaliseD ds n).operand with
  | none => typedRead ds t t.grammar s
  | some (.lit (.str g)) => if t.encodings.contains g then typedRead ds t g s else .refused
  | some (.lit _) | some (.addr _) | some (.map _ _ _) | some (.list _ _ _) => .refused
  | some _ => .waits

/-- A value of a scalar type, its type and text, read as a call reads its
argument. -/
def Val.typed? (v : Val) : Option (ScalarType × String) :=
  match v.operand with
  | .lit (.typed t s) => some (t, s)
  | _ => none

/-- The first of a type's values no other is below (`up` false) or above
(`up` true) in its total preorder. -/
def typedExtreme (t : ScalarType) (up : Bool) (x : String) (xs : List String) : String :=
  xs.foldl (fun acc y => if (if up then t.order y acc else t.order acc y) then acc else y) x

/-- What `least` (`up` false) or `greatest` (`up` true) answers of a bag
whose members are all values of one scalar type: the first member no
other is below, or above, in its type's total preorder, so that of two
that tie the first written stands, where its order places every member
with it; none for any other bag, and where a member is not placed with
it. -/
def typedFold? (ds : Decls) (up : Bool) (b : Val) : Option Val :=
  ((normaliseD ds b).members ds).bind fun ms =>
    match (ms.map ds.memberNF).mapM Val.typed? with
    | some ((t, x) :: xs) =>
      if xs.all (fun p => decide (p.1 = t)) &&
          (x :: xs.map Prod.snd).all (t.placed (typedExtreme t up x (xs.map Prod.snd))) then
        some (.lit (.typed t (typedExtreme t up x (xs.map Prod.snd))))
      else none
    | _ => none

/-- What `abnf` makes of a string, read as a call reads its argument:
the string itself, a grammar's source, where the host's compiler
compiles it, and refused where it doesn't, as for any other scalar and
a container; waiting for anything else. -/
def abnfOf (ds : Decls) (g : Val) : Made :=
  match (normaliseD ds g).operand with
  | .lit (.str t) => if host.compiles t then .made (.lit (.str t)) else .refused
  | .lit _ | .map _ _ _ | .list _ _ _ => .refused
  | _ => .waits

/-- What `parse` makes of a grammar's text: alone, the constraint of the
strings it parses whole, which admits none where it doesn't compile;
with a string, the tree the host's parser builds, as data, and refused
where the string is empty or the grammar doesn't read it. A scalar that
isn't a string and a container are refused, and anything else waits. -/
def parseOf (ds : Decls) (g : Val) (v : Option Val) : Made :=
  match (normaliseD ds g).operand with
  | .lit (.str t) =>
    match v.map fun v => (normaliseD ds v).operand with
    | none => .made (.grammar t)
    | some (.lit (.str s)) =>
      if s = "" then .refused else
        match host.tree t s with
        | some d => .made d.term
        | none => .refused
    | some (.lit _) | some (.map _ _ _) | some (.list _ _ _) => .refused
    | some _ => .waits
  | .lit _ | .map _ _ _ | .list _ _ _ => .refused
  | _ => .waits

/-- Whether two bounds' ends are of one domain: two numbers, two
strings, or two values of one scalar type. -/
def Bound.sameDomain : Bound → Bound → Bool
  | .num _, .num _ | .str _, .str _ => true
  | .typed t _, .typed u _ => decide (t = u)
  | _, _ => false

/-- The end of a bound a term in normal form names: a number, a string
or a value of a scalar type. -/
def Val.boundEnd? : Val → Option Bound
  | .lit (.num n) => some (.num n)
  | .lit (.str s) => some (.str s)
  | .lit (.typed t s) => some (.typed t s)
  | _ => none

/-- Whether a term in normal form can name no bound's end at all: a
boolean, `null`, a map or a list, a kind or `any`, a bound, a pattern,
a meet, or an atom that admits nothing. -/
def Val.noEnd : Val → Bool
  | .lit (.bool _) | .lit .null | .map _ _ _ | .list _ _ _ => true
  | .integer | .float | .biginteger | .bigdecimal | .number | .string | .anyString | .boolean
  | .mapKind | .listKind | .pathKind | .typedKind _ | .any => true
  | .min _ | .max _ | .above _ | .beneath _ | .neq _ | .mulof _ | .len _ | .unique _ => true
  | .re _ | .format _ | .grammar _ | .meet _ _ | .nothing => true
  | _ => false

/-- A disjunction in normal form whose arms are one arm of rank `0`
written alike, as the meet or a dead arm leaves it, read as that arm,
its riders read through; any other term as it is. -/
def Val.soleArm : Val → Val
  | .or ((0, a) :: _) => a.unride
  | v => v

/-- Whether a call reads its arguments' values, so that a choice the
meet or a dead arm settles to one arm is that arm for it, as it is for
a size and a bound (decisions 16 and 55 of the design note's §7): the
functions on numbers and the folds, `+`, and the calls on bags and
text. -/
def Fn.readsArms : Fn → Bool
  | .add | .sub | .mul | .div | .mod | .rem | .neg | .sum | .least | .greatest
  | .plus | .join | .pick | .at | .sort | .upper | .lower | .translate | .esc | .usc | .split | .rep
  | .nom => true
  | _ => false

/-- A call's argument as the call reads it: where its normal form holds
no choice still to make (`Val.choiceLeft`) and is a disjunction under
its riders, the arm that disjunction is left with (`Val.settledArm`),
as both ports read `(integer | string) & 1` as `1`; any other argument
as it stands. -/
def Decls.argArm (ds : Decls) (a : Val) : Val :=
  if !(normaliseD ds a).choiceLeft && (normaliseD ds a).unride.isArms then (normaliseD ds a).settledArm
  else a

/-- A call's arguments as the call reads them (`Decls.argArm`), for a
call that reads values (`Fn.readsArms`). -/
def Decls.argArms (ds : Decls) (f : Fn) (args : List Val) : List Val :=
  if f.readsArms then args.map ds.argArm else args

/-- What a bound written over terms makes of them: the bound itself,
`min($.lo)` being `min(2)` where `lo` is `2`, once each argument's
normal form, read by value (`Val.operand`), is a number, a string or a
value of a scalar type, as both ports settle such a bound, so that a
default and arms that all hold one value are that value (decision 133);
the atom that admits nothing where an argument is outside the bound's
domain, a written `nil`, read before its rider comes off, a boolean,
`null`, a container, a kind, a bound, a pattern or a meet, where `neq`
takes ends of more than one domain and where `mulof` takes a string,
however the argument is written (decision 28 of the design note's §7,
and ruling 54); refused where an argument is a choice still to make,
which both ports refuse as an argument whatever the bound meets (#413),
and where a bound takes another count of arguments than its own;
waiting for anything else, a conflict among them. A choice the meet or
a dead arm settles to one arm is that arm, as a size's is (decision 16
and ruling 55), so `min(1 | (1 & 2))` and `min(nil | 1)` are `min(1)`.
A `neq` over a sole list that isn't empty reads its elements as its
arguments, as both ports read `neq([1, 3])` as `neq(1, 3)`, a choice
among them refused. -/
def bndOf (ds : Decls) (b : Bnd) (args : List Val) : Made :=
  let ws := match b, args.map fun a => (normaliseD ds a).unride with
    | .neq, [.list (x :: xs) _ _] => (x :: xs).map (normaliseD ds)
    | _, _ => args.map (normaliseD ds)
  let ns := ws.map fun w => w.operand.soleArm
  if ws.any (fun w => w.operand.choiceLeft) then .refused else
  if ws.any Val.isVoid || ns.any Val.noEnd then .made .nothing else
  match ns.mapM Val.boundEnd?, b with
  | none, _ => .waits
  | some [e], .min => .made (.min e)
  | some [e], .max => .made (.max e)
  | some [e], .above => .made (.above e)
  | some [e], .below => .made (.beneath e)
  | some [.num d], .mulof => .made (.mulof d)
  | some [.str _], .mulof => .made .nothing
  | some [], .neq => .refused
  | some (e :: es), .neq =>
    if es.all (Bound.sameDomain e) then .made (.neq (e :: es)) else .made .nothing
  | some _, _ => .refused

/-- Whether a term is a scalar literal or an address, the leaves `pref`
makes preferences of. -/
def Val.prefLeaf : Val → Bool
  | .lit _ | .addr _ => true
  | _ => false

/-- A preference's rank and the value it prefers. -/
def Val.prefOf? : Val → Option (ℕ × Val)
  | .pref r x => some (r, x)
  | _ => none

mutual
/-- What `pref` makes of its argument, read before the normal form, as
both ports walk it: each scalar literal and each address a preference
of rank one, and each preference and each preferred arm of a
disjunction a rank weaker, a plain arm that is a leaf preferred, and a
leaf or a preference under a rider preferred whole, rider and all, as
both ports carry a rider on the value it rides; each member of a map
and of a list, each side of a meet and the value under any other rider
read so too, a spread left as written; a path not read yet and a call
that waits read as `pref` of themselves, which waits; and a kind, a
bound and any other constraint left as they are. -/
def Val.prefer : Val → Val
  | .lit s => .pref 1 (.lit s)
  | .addr a => .pref 1 (.addr a)
  | .pref r x => .pref (r + 1) x
  | .map fs spread closed => .map (preferFields fs) spread closed
  | .list items spread closed => .list (preferItems items) spread closed
  | .or arms => .or (preferArms arms)
  | .meet a b => .meet a.prefer b.prefer
  | .ride k v r =>
    if v.unride.prefLeaf then .pref 1 (.ride k v r)
    else match v.prefOf? with
      | some (s, x) => .pref (s + 1) (.ride k x r)
      | none => .ride k v.prefer r
  | .link v t =>
    if v.unride.prefLeaf then .pref 1 (.link v t)
    else match v.prefOf? with
      | some (s, x) => .pref (s + 1) (.link x t)
      | none => .link v.prefer t
  | .path p => .call .pref [.path p]
  | .call f args => .call .pref [.call f args]
  | v => v
  termination_by structural v => v

def preferFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.prefer) :: preferFields fs
  termination_by structural fs => fs

def preferItems : List Val → List Val
  | [] => []
  | v :: vs => v.prefer :: preferItems vs
  termination_by structural vs => vs

def preferArms : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: arms =>
    (if r == 0 && !a.unride.prefLeaf then (0, a.prefer) else (r + 1, a)) :: preferArms arms
  termination_by structural arms => arms
end


/-- The name the relation kind is declared under, which no document
can write, since a name a document writes holds no parenthesis. -/
def relName : String := "relate()"

/-- The relation kind: an address, or a list or a map whose every
element or member is one in turn, so that a relation's value is an
address, or lists and maps of them nested as deep as they go, with
an address at each leaf. -/
def relKind : Val :=
  .or [(0, .pathKind), (0, .list [] (some (.alias relName)) false),
    (0, .map [] (some (.alias relName)) false)]

/-- What a call that can wait is as a term: the term it makes, `nil`
where it refuses its arguments, and itself, its arguments in normal
form, where it waits. -/
def Made.term (ds : Decls) (f : Fn) (args : List Val) : Made → Val
  | .made v => v
  | .refused => .nil
  | .waits => .call f (args.map (normaliseD ds))

/-- The integers from 0 up to, and not including, `n`. -/
def rangeList (n : ℕ) : List Val :=
  (List.range n).map fun (k : ℕ) =>
    if h : IntegerLeaf (k : ℤ) then .lit (.num (.integer ⟨(k : ℤ), h⟩)) else .nothing

/-- What `range` makes of its count (task C4): the list of the integers
from 0 up to, and not including, the count, an integer or a big integer
of no sign, and a refusal for any other term, a negative count among
them. The budget both ports count the members against is no part of the
definition. -/
def rangeOf (ds : Decls) (n : Val) : Made :=
  match (normaliseD ds n).operand with
  | .lit (.num (.integer x)) => if 0 ≤ x.value then .made (.list (rangeList x.value.toNat) none false) else .refused
  | .lit (.num (.biginteger x)) =>
    if 0 ≤ x.value then .made (.list (rangeList x.value.toNat) none false) else .refused
  | _ => .refused

/-- The term a call `callTerm` leaves to the rest is: an `at` what
`atOf` makes, and any other call the number `callValue` computes, where
it computes one, and itself otherwise, which no reading makes. -/
def restTerm (ds : Decls) (f : Fn) (args : List Val) : Val :=
  match f, args with
  | .at, d :: ks => (atOf ds d ks).term ds f args
  | .range, [n] => (rangeOf ds n).term ds f args
  | _, _ =>
    match callValue ds f args with
    | some n => .lit (.num n)
    | none => .call f args

/-- The term a call is, its arguments resolved: a `+` what `plusOf` makes
of its operands' normal forms, each read through its riders and a lone
preference first, as `*1 + 1` is `2`; a call on a bag or on text what
its function's own reading makes, `joinOf`, `pickOf`, `sortOf`,
`caseOf`, `translateOf`, `escOf`, `encodeOf`, `splitOf`, `repOf` and `nomOf`; a
component's call, with the arguments it takes, the node `cmpOf` makes; a `super` its
argument's parent type, `Val.super` read before the normal form, so
that a preference reads as its default, as `super(*1)` is `integer`;
a `pref` what `Val.prefer` makes of its argument read before the normal
form, as `super` reads it, so that a preference stays one, and a `move`
the same, its source hidden where the document is read (`Decls.withMoves`);
a `copy` its argument's normal form with its marks cleared and every
map and list in it unsealed (`Val.unmark`, `Val.unseal`);
a `relate` the relation kind, `relName`,
carrying its template (`Val.link`), so that the template rides the
value the link meets, in every arm and copy the value is in, and is
met into each target the normal form names where the document is read
(`Decls.withRefers`); a graph atom, `acyclic()` or `inverse(k)`,
absence carrying the atom (`Rider.acyclic`, `Rider.inverse`), so that it
rides the value it meets and leaves the value as it is, and an `inverse`
whose argument is no name (`isRelName`) `nil`; a `gen` the annotation of
the record its argument spells out (`genOf`); a bound
written over terms the bound `bndOf` makes of them; a scalar type's
call with no argument its kind, and with one or two what `typedOf`
makes of them; a `least` or a `greatest` over values of one scalar type
what `typedFold?` answers; and any other call the term `restTerm`
makes. -/
def callTerm (ds : Decls) (f : Fn) (args : List Val) : Val :=
  match f with
  | .plus =>
    match args with
    | [a, b] => (plusOf (normaliseD ds a.operand) (normaliseD ds b.operand)).term ds f args
    | _ => restTerm ds f args
  | .join =>
    match args with
    | [b] => (joinOf ds b none).term ds f args
    | [b, s] => (joinOf ds b (some s)).term ds f args
    | _ => restTerm ds f args
  | .pick =>
    match args with
    | [b, k] => (pickOf ds b k).term ds f args
    | _ => restTerm ds f args
  | .sort =>
    match args with
    | [b] => (sortOf ds b none none).term ds f args
    | [b, p] => (sortOf ds b (some p) none).term ds f args
    | [b, p, d] => (sortOf ds b (some p) (some d)).term ds f args
    | _ => restTerm ds f args
  | .upper =>
    match args with
    | [s] => (caseOf ds true s none none).term ds f args
    | [s, a] => (caseOf ds true s (some a) none).term ds f args
    | [s, a, n] => (caseOf ds true s (some a) (some n)).term ds f args
    | _ => restTerm ds f args
  | .lower =>
    match args with
    | [s] => (caseOf ds false s none none).term ds f args
    | [s, a] => (caseOf ds false s (some a) none).term ds f args
    | [s, a, n] => (caseOf ds false s (some a) (some n)).term ds f args
    | _ => restTerm ds f args
  | .translate =>
    match args with
    | [s, fr] => (translateOf ds s fr none).term ds f args
    | [s, fr, t] => (translateOf ds s fr (some t)).term ds f args
    | _ => restTerm ds f args
  | .esc =>
    match args with
    | [s] => (escOf ds true s none).term ds f args
    | [s, v] => (escOf ds true s (some v)).term ds f args
    | _ => restTerm ds f args
  | .usc =>
    match args with
    | [s] => (escOf ds false s none).term ds f args
    | [s, v] => (escOf ds false s (some v)).term ds f args
    | _ => restTerm ds f args
  | .encode =>
    match args with
    | [s, n] => (encodeOf ds true s n).term ds f args
    | _ => restTerm ds f args
  | .decode =>
    match args with
    | [s, n] => (encodeOf ds false s n).term ds f args
    | _ => restTerm ds f args
  | .super =>
    match args with
    | [x] => x.super
    | _ => restTerm ds f args
  | .pref =>
    match args with
    | [x] => x.prefer
    | _ => restTerm ds f args
  | .move =>
    match args with
    | [x] => x.prefer
    | _ => restTerm ds f args
  | .copy =>
    match args with
    | [x] => (normaliseD ds x).unmark.unseal
    | _ => restTerm ds f args
  | .relate =>
    match args with
    | [] => .link (.alias relName) .any
    | [t] => .link (.alias relName) t
    | _ => restTerm ds f args
  | .acyclic =>
    match args with
    | [] => .ride .acyclic .absent []
    | _ => restTerm ds f args
  | .inverse =>
    match args with
    | [k] => inverseOf (normaliseD ds k).operand
    | _ => restTerm ds f args
  | .gen =>
    match args with
    | [a] => (genOf ds a).term ds f args
    | _ => restTerm ds f args
  | .split =>
    match args with
    | [s, sep] => (splitOf ds s sep).term ds f args
    | _ => restTerm ds f args
  | .rep =>
    match args with
    | [s, p, r] => (repOf ds s p r).term ds f args
    | _ => restTerm ds f args
  | .nom =>
    match args with
    | [n] => (nomOf ds n none none).term ds f args
    | [n, a] => (nomOf ds n (some a) none).term ds f args
    | [n, a, b] => (nomOf ds n (some a) (some b)).term ds f args
    | _ => restTerm ds f args
  | .path =>
    match args with
    | [s] => (pathOf ds s).term ds f args
    | _ => restTerm ds f args
  | .typed t =>
    match args with
    | [] => .typedKind t
    | [s] => (typedOf ds t s none).term ds f args
    | [s, n] => (typedOf ds t s (some n)).term ds f args
    | _ => restTerm ds f args
  | .least =>
    match args with
    | [b] => (typedFold? ds false b).getD (restTerm ds f args)
    | _ => restTerm ds f args
  | .greatest =>
    match args with
    | [b] => (typedFold? ds true b).getD (restTerm ds f args)
    | _ => restTerm ds f args
  | .abnf =>
    match args with
    | [g] => (abnfOf ds g).term ds f args
    | _ => restTerm ds f args
  | .parse =>
    match args with
    | [g] => (parseOf ds g none).term ds f args
    | [g, v] => (parseOf ds g (some v)).term ds f args
    | _ => restTerm ds f args
  | .cmp c =>
    if c.takes args.length then (cmpOf ds c args.head? (args.drop 1).head?).term ds f args
    else .call f args
  | .bnd b => (bndOf ds b args).term ds f args
  | _ => restTerm ds f args

mutual
/-- Whether a term holds a node `p` picks out, at any depth: `p` tried at
the term, then through its members and spreads, arms, sides, riders, a
link's value, the operands of a check or a trial, and a call's
arguments. -/
def Val.holds (p : Val → Bool) (v : Val) : Bool :=
  p v || match v with
  | .ride _ w _ | .link w _ | .len w | .pref _ w | .must w _ => w.holds p
  | .map fs s _ => holdsFields p fs || holdsSpread p s
  | .list items s _ => holdsItems p items || holdsSpread p s
  | .or arms => holdsArms p arms
  | .meet a b | .contains a b | .filter a b => a.holds p || b.holds p
  | .nof n cs => n.holds p || holdsItems p cs
  | .when c t e => c.holds p || t.holds p || holdsSpread p e
  | .rest t cs => t.holds p || holdsCovers p cs
  | .select s arms d => s.holds p || holdsPairs p arms || holdsSpread p d
  | .call _ args => holdsItems p args
  | _ => false
termination_by structural v

def holdsFields (p : Val → Bool) : List (String × Bool × Val) → Bool
  | [] => false
  | (_, _, v) :: fs => v.holds p || holdsFields p fs

def holdsItems (p : Val → Bool) : List Val → Bool
  | [] => false
  | v :: vs => v.holds p || holdsItems p vs

def holdsSpread (p : Val → Bool) : Option Val → Bool
  | none => false
  | some s => s.holds p

def holdsArms (p : Val → Bool) : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => a.holds p || holdsArms p arms

def holdsPairs (p : Val → Bool) : List (Val × Val) → Bool
  | [] => false
  | (q, r) :: ps => q.holds p || r.holds p || holdsPairs p ps

def holdsCovers (p : Val → Bool) : List Cover → Bool
  | [] => false
  | (c, k, m) :: cs => holdsSpread p c || holdsSpread p k || holdsSpread p m || holdsCovers p cs
end

/-- Whether a selection's patterns or results hold a call, at any depth:
a `+` or a `join` that waits, or a call no reading made. -/
def callPairs : List (Val × Val) → Bool := holdsPairs fun | .call _ _ => true | _ => false

/-- Whether a term holds a form no reading has made yet, at any depth:
a call, a selection or a `filter`. -/
def Val.unmade : Val → Bool :=
  Val.holds fun | .call _ _ | .select _ _ _ | .filter _ _ => true | _ => false

/-- Whether a term holds a relative path, which only a template a reading
keeps as written still holds, read where the template lands. -/
def Val.holdsUp (v : Val) : Bool := v.paths.any fun | .up _ :: _ => true | _ => false

/-- Whether a term is a `key(n)`. -/
def Val.isKeyUp : Val → Bool
  | .keyUp _ | .call .index _ => true
  | _ => false

/-- Whether a term holds a `key(n)` no reading has placed, at any depth,
a call's arguments among them: a term whose value waits on the position
it lands at. `keyItems` and `keyPairs` ask it of a list's elements and of
a selection's patterns and results. -/
def Val.holdsKey : Val → Bool := Val.holds Val.isKeyUp

def keyItems : List Val → Bool := holdsItems Val.isKeyUp

def keyPairs : List (Val × Val) → Bool := holdsPairs Val.isKeyUp

/-- Whether a term is `key()`, a `key(n)` or the hole `_`: a term whose
value is the member it lands on. -/
def Val.isUnbound : Val → Bool
  | .key | .keyUp _ | .hole | .call .index _ | .call .outer _ => true
  | _ => false

/-- Whether a term holds one at any depth, so that nothing can be said
of its values until it lands. -/
def Val.unbound : Val → Bool := Val.holds Val.isUnbound

/-- Whether a pattern of a selection does. -/
def unboundPats : List (Val × Val) → Bool
  | [] => false
  | (p, _) :: ps => p.unbound || unboundPats ps

mutual
/-- Whether a term waits for the place a use gives it: whether it holds
the hole `_` or a `key(n)` at any depth, or names a declaration `w`
reads as waiting, but in the template of an `each` or a `pack`, which
reads its template for each member, so that the member binds both, or
in an `emit`'s table, read for each node. -/
def Val.waits (w : String → Bool) : Val → Bool
  | .hole | .keyUp _ | .call .index _ | .call .outer _ => true
  | .alias n => w n
  | .call .each args | .call .pack args | .call .emit args | .call .apply args => waitsHead w args
  | .call _ args => waitsItems w args
  | .ride _ v _ => v.waits w
  | .link v _ => v.waits w
  | .len c => c.waits w
  | .map fs spread _ => waitsFields w fs || waitsSpread w spread
  | .list items spread _ => waitsItems w items || waitsSpread w spread
  | .or arms => waitsArms w arms
  | .pref _ x => x.waits w
  | .meet a b => a.waits w || b.waits w
  | .nof n cs => n.waits w || waitsItems w cs
  | .must c _ => c.waits w
  | .when c t e => c.waits w || t.waits w || waitsSpread w e
  | .contains c n => c.waits w || n.waits w
  | .rest t cs => t.waits w || waitsCovers w cs
  | .select s arms d => s.waits w || waitsPairs w arms || waitsSpread w d
  | .filter s c => s.waits w || c.waits w
  | _ => false

def waitsHead (w : String → Bool) : List Val → Bool
  | [] => false
  | v :: _ => v.waits w

def waitsFields (w : String → Bool) : List (String × Bool × Val) → Bool
  | [] => false
  | (_, _, v) :: fs => v.waits w || waitsFields w fs

def waitsItems (w : String → Bool) : List Val → Bool
  | [] => false
  | v :: vs => v.waits w || waitsItems w vs

def waitsSpread (w : String → Bool) : Option Val → Bool
  | none => false
  | some s => s.waits w

def waitsArms (w : String → Bool) : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => a.waits w || waitsArms w arms

def waitsPairs (w : String → Bool) : List (Val × Val) → Bool
  | [] => false
  | (p, r) :: ps => p.waits w || r.waits w || waitsPairs w ps

def waitsCovers (w : String → Bool) : List Cover → Bool
  | [] => false
  | (c, k, m) :: cs => waitsSpread w c || waitsSpread w k || waitsSpread w m || waitsCovers w cs
end

/-! ## Absence

`maybe(v)` is `v` where it names something, and absence where all that
is wrong with it is that it doesn't: a reference at the top of `v`, `v`
itself, a side of a meet, an arm of a disjunction or the value under a
rider, names nothing in the document read, or an `at` that is the
argument names nothing at a step or in its data (`atMissD`). Absence admits every value,
generates nothing, and is the unit of the meet, but met with `any` it
stays absence; a map leaves it out of its output at a required key as
at an optional one, a list holds no position for it, and a call that
takes it makes it. -/

mutual
/-- Whether a path not read yet stands at the top of `maybe`'s
argument, as in the root the paths are read from. -/
def Val.pathTop : Val → Bool
  | .path _ => true
  | .meet a b => a.pathTop || b.pathTop
  | .or arms => pathTopArms arms
  | .ride _ v _ => v.pathTop
  | .link v _ => v.pathTop
  | _ => false
  termination_by structural v => v

def pathTopArms : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => a.pathTop || pathTopArms arms
  termination_by structural arms => arms
end

mutual
/-- Whether a reference at the top of `maybe`'s argument names nothing. -/
def Val.missingTop (ds : Decls) : Val → Bool
  | .alias n => (ds.bodies n).isEmpty
  | .meet a b => a.missingTop ds || b.missingTop ds
  | .or arms => missingTopArms ds arms
  | .ride _ v _ => v.missingTop ds
  | .link v _ => v.missingTop ds
  | _ => false
  termination_by structural v => v

def missingTopArms (ds : Decls) : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => a.missingTop ds || missingTopArms ds arms
  termination_by structural arms => arms
end

/-- Whether every arm of a choice holds a reference at its top that
names nothing. -/
def missingAllArms (ds : Decls) : List (ℕ × Val) → Bool
  | [] => true
  | (_, a) :: arms => a.missingTop ds && missingAllArms ds arms

mutual
/-- The top of `maybe`'s argument with each reference that names
nothing read as `w`, but a choice whose arms all name nothing, which is
the empty choice whatever they read as (decision 116). -/
def fillTop (ds : Decls) (w : Val) : Val → Val
  | .alias n => if (ds.bodies n).isEmpty then w else .alias n
  | .meet a b => .meet (fillTop ds w a) (fillTop ds w b)
  | .or arms => if missingAllArms ds arms then .nil else .or (fillTopArms ds w arms)
  | .ride k v r => .ride k (fillTop ds w v) r
  | .link v lt => .link (fillTop ds w v) lt
  | v => v
  termination_by structural v => v

def fillTopArms (ds : Decls) (w : Val) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: arms => (r, fillTop ds w a) :: fillTopArms ds w arms
  termination_by structural arms => arms
end

/-- What `maybe` makes of its argument, read: absence where a reference
at its top names nothing and that is all that is wrong with it, so that
the argument is dead with each such reference read as `nil` and live
with each read as `any`; otherwise the argument with each such
reference read as `nil`, which drops an arm that holds one and leaves a
conflict for the document to answer. Where a path at its top is not
read yet, the call waits. -/
def maybeOf (ds : Decls) (v : Val) : Val :=
  if v.pathTop then .call .maybe [v]
  else if v.missingTop ds then
    if (normaliseD ds (fillTop ds .nil v)).dead && !(normaliseD ds (fillTop ds .any v)).dead then .absent
    else fillTop ds .nil v
  else v

/-- What `maybe` makes of its argument read as `r`, where an `at` at its
top names nothing (decision 108): absence where it is dead with each such
`at` and each reference that names nothing read as `nil`, as `lo` reads
it, and live with each read as `any`, as `hi` does; otherwise `r` with
each such reference read as `nil`. -/
def maybeAtOf (ds : Decls) (r lo hi : Val) : Val :=
  if r.pathTop then .call .maybe [r]
  else if (normaliseD ds (fillTop ds .nil lo)).dead && !(normaliseD ds (fillTop ds .any hi)).dead then .absent
  else fillTop ds .nil r

mutual
/-- Whether a term waits on a reference that names nothing yet: a path
not read yet or a name nothing declares, which a later round of the
paths may declare, at its top, through meets, disjunctions and riders,
or as what a call, a selection or a `filter` it is waits on. A call or
a generator handed such a term waits. -/
def Val.pending (ds : Decls) : Val → Bool
  | .path _ => true
  | .alias n => (ds.bodies n).isEmpty
  | .meet a b => a.pending ds || b.pending ds
  | .or arms => pendingArms ds arms
  | .ride _ v _ => v.pending ds
  | .link v _ => v.pending ds
  | .call _ args => pendingItems ds args
  | .select s _ _ => s.pending ds
  | .filter s _ => s.pending ds
  | .hole => true
  | _ => false

def pendingItems (ds : Decls) : List Val → Bool
  | [] => false
  | v :: vs => v.pending ds || pendingItems ds vs

def pendingArms (ds : Decls) : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => a.pending ds || pendingArms ds arms
end

/-- Whether `at` names nothing that its data and its keys, resolved, let
it read: its data is a term, its keys are strings and integers, and a
step names nothing, which `maybe` reads as a reference that names
nothing. -/
def Decls.atMisses (ds : Decls) (d : Val) (ks : List Val) : Bool :=
  !(d :: ks).any (fun a => a.pending ds || (normaliseD ds a).isAbsent) && !(normaliseD ds d).dead &&
    match ks.mapM fun k => (normaliseD ds k).projector? with
    | some ps => (ds.atSteps (ds.atData d) ps).isNone
    | none => false

/-- The term a reference into an `emit`'s node names, `.p` in a body:
the node's field at each key, its element at each position, the field
a map holds under the position's digits, the riders around each read
through, and nothing for any other step, as both ports read a chain of
names and positions as a field of the node. -/
def Val.fieldAt : Val → List Seg → Option Val
  | v, [] => some v
  | v, .key k :: p =>
    match v.unride with
    | .map fs _ _ =>
      match fs.find? (fun f => f.1 == k) with
      | some f => f.2.2.fieldAt p
      | none => none
    | _ => none
  | v, .idx i :: p =>
    match v.unride with
    | .list items _ _ =>
      match items[i]? with
      | some x => x.fieldAt p
      | none => none
    | .map fs _ _ =>
      match fs.find? (fun f => f.1 == toString i) with
      | some f => f.2.2.fieldAt p
      | none => none
    | _ => none
  | _, _ :: _ => none
termination_by structural _ p => p

/-- A path read for the node `b` a body of `emit` is read for: a
reference into the node, `Seg.node` and the steps after it, is the
node's field there (`Val.fieldAt`), and stays as written where the node
has none or no node is being read, as does any other path. -/
def nodeRef (b : Option Val) : List Seg → Val
  | .node :: p =>
    match b with
    | some m => (m.fieldAt p).getD (.path (.node :: p))
    | none => .path (.node :: p)
  | p => .path p

/-- An `emit` template's `match` and `body`, each the meet of the
template's members so named (`fieldsMeet`), so that two `match` fields
meet and two `body` fields make no list; none for a template that lacks
either, or that is no map. -/
def emitRule : Val → Option (Val × Val)
  | .map fs _ _ =>
    match fieldsMeet fs "match", fieldsMeet fs "body" with
    | some m, some b => some (m, b)
    | _, _ => none
  | _ => none

/-- Whether a template is one both ports take before they read a node: a
map whose `match` and `body` are written, the body a list. -/
def emitRuleOk (r : Val) : Bool :=
  match emitRule r with
  | some (_, .list _ _ _) => true
  | _ => false

/-- Whether a template as written is one both ports take: a map's
`match` and `body` written and the body written as a list, not a path
or a call that makes one. Any other template is read once resolved. -/
def emitRawOk : Val → Bool
  | .map fs spread closed => emitRuleOk (.map fs spread closed)
  | _ => true

/-- The templates an `emit`'s table holds: a list's elements, or the
table itself, since a table of one template may be the template. -/
def emitTable : Val → List Val
  | .list items _ _ => items
  | t => [t]

/-- The pieces an element of a body makes, a list's own pieces spliced
in its place to `n` levels and any other element itself, so that
`e.size` levels splice `e` whole. The element is read in normal form,
a rider around it read through, so a meet that makes a list splices
too. -/
def emitSpliceF (ds : Decls) : ℕ → Val → List Val
  | 0, e => [e]
  | n + 1, e =>
    match normaliseD ds e with
    | .list xs _ _ => xs.flatMap (emitSpliceF ds n)
    | .ride _ (.list xs _ _) _ => xs.flatMap (emitSpliceF ds n)
    | _ => [e]

/-- The pieces a body read at no position makes: its elements, each list
among them spliced in its place at any depth (`emitSpliceF`). None for a
body that is no list, for one that still holds a reference into the
node, one the node doesn't answer, and for one that holds a `key(n)`,
which only a position places: the body of a template a reference or a
call makes, which the table doesn't write. -/
def emitBody (ds : Decls) : Val → Option (List Val)
  | .list items _ _ =>
    if items.any (fun e => e.paths.any fun p => p.head? == some .node) then none
    else if items.any Val.holdsKey then none
    else some (items.flatMap fun e => emitSpliceF ds e.size e)
  | _ => none

mutual
/-- A `match` read as both ports read its holes, which no node binds:
a hole that stands at a position, the `match` itself, a member, an
element or a spread, waits for a value that never comes, so admits
nothing, as `nil`, and one a meet or an arm of a disjunction holds is
the value it is met with, as `any`. -/
def Val.matchRead : Val → Val
  | .hole => .nil
  | .meet a b =>
    .meet (match a with | .hole => .any | a => a.matchRead) (match b with | .hole => .any | b => b.matchRead)
  | .or arms => .or (matchArms arms)
  | .map fs spread closed => .map (matchFields fs) (matchSpread spread) closed
  | .list items spread closed => .list (matchItems items) (matchSpread spread) closed
  | .ride k v r => .ride k v.matchRead r
  | .link v lt => .link v.matchRead lt
  | v => v

def matchSpread : Option Val → Option Val
  | none => none
  | some s => some s.matchRead

def matchArms : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, .hole) :: arms => (r, .any) :: matchArms arms
  | (r, a) :: arms => (r, a.matchRead) :: matchArms arms

def matchFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.matchRead) :: matchFields fs

def matchItems : List Val → List Val
  | [] => []
  | v :: vs => v.matchRead :: matchItems vs
end

/-- A term in normal form read through a disjunction whose arms are one
arm of rank `0` written alike (`Val.beq`), as both ports keep one arm of
such a disjunction. -/
def Val.one : Val → Val
  | .or ((0, a) :: arms) => if arms.all (fun p => p.1 == 0 && p.2.beq a) then a.one else .or ((0, a) :: arms)
  | v => v

/-- A term in normal form with a container kind dropped beside a
container of its kind, which the kind narrows in nothing, so that
`list & [1]` is `[1]` and `map & {k: 1}` is `{k: 1}`. -/
def Val.kindless : Val → Val
  | .meet .listKind (.list items spread closed) => .list items spread closed
  | .meet (.list items spread closed) .listKind => .list items spread closed
  | .meet .mapKind (.map fs spread closed) => .map fs spread closed
  | .meet (.map fs spread closed) .mapKind => .map fs spread closed
  | v => v

/-- Whether a map's field is one of its members as both ports count them
in a dispatch, as `Val.members` reads them: not one that is marked or
absence, nor an optional one whose value generates nothing or an empty
map or list. -/
def memberField (ds : Decls) (f : String × Bool × Val) : Bool :=
  !(f.2.2.marked || f.2.2.isAbsent || (f.2.1 && (genD ds f.2.2).all Data.emptyBag))

/-- The terms a meet is written of, in order and at any depth; any other
term is its own. -/
def Val.conjuncts : Val → List Val
  | .meet a b => a.conjuncts ++ b.conjuncts
  | v => [v]

/-- Whether two terms meet the same conjuncts, each conjunct of either
written alike one of the other's (`Val.beq`), so that a meet that
repeats a conjunct, `min(1) & min(1)`, is alike the conjunct. -/
def conjAlike (a b : Val) : Bool :=
  a.conjuncts.all (fun x => b.conjuncts.any x.beq) &&
    b.conjuncts.all (fun y => a.conjuncts.any y.beq)

/-- Whether a term's meet with another narrows nothing in it: the two
meet the same conjuncts (`conjAlike`), or, where neither is a
disjunction, the term is below the meet in the order as `leDecF`
decides it, so that a bound met with a looser one, `min(3)` with
`min(1)`, is alike itself. A disjunction is compared arm by arm where
its reader does so, and not here. -/
def meetAlike (a b : Val) : Bool :=
  conjAlike a b ||
    match a, b with
    | .or _, _ | _, .or _ => false
    | _, _ => (leDecF .empty 64 a b).isSome

mutual
/-- Whether a node and its meet with a `match` are alike, as both ports
compare them: two maps with the same members (`memberField`), each
alike, two lists with the same elements alike, each read through its
riders, a disjunction of one arm (`Val.one`) and a container kind beside
a container of its kind (`Val.kindless`), and any other pair where the
meet narrows nothing (`meetAlike`). -/
def Val.alike (ds : Decls) : Val → Val → Bool
  | .ride _ v _, b => v.alike ds b
  | .link v _, b => v.alike ds b
  | .map fs _ _, .map gs _ _ =>
    (fs.filter (memberField ds)).length == (gs.filter (memberField ds)).length && alikeIn ds fs gs
  | .list xs _ _, .list ys _ _ => alikeItems ds xs ys
  | a, b => meetAlike a b

def alikeIn (ds : Decls) : List (String × Bool × Val) → List (String × Bool × Val) → Bool
  | [], _ => true
  | (k, o, v) :: fs, gs =>
    (!memberField ds (k, o, v) ||
      match gs.find? (·.1 == k) with
      | some g => v.alike ds g.2.2.unride.one.kindless
      | none => false) && alikeIn ds fs gs

def alikeItems (ds : Decls) : List Val → List Val → Bool
  | [], [] => true
  | x :: xs, y :: ys => x.alike ds y.unride.one.kindless && alikeItems ds xs ys
  | _, _ => false
end

/-- Whether a term in normal form is a disjunction with no preference
among its arms, the riders around it read through, as both ports
dispatch a node under a rider as the node. -/
def Val.freeChoice : Val → Bool
  | .or arms => arms.all (·.1 == 0)
  | .ride _ v _ => v.freeChoice
  | .link v _ => v.freeChoice
  | _ => false

/-- Whether a template's `match` takes the node `m`, as both ports
dispatch: the node met with the `match`, its holes read by
`Val.matchRead`, doesn't die and is alike the node (`Val.alike`), so
that the meet narrows nothing; or, where the node is a disjunction with
no preference among its arms, doesn't die. -/
def emitTakes (ds : Decls) (pat m : Val) : Bool :=
  let met := normaliseD ds (meetD ds pat.matchRead m)
  !met.dead && ((normaliseD ds m).freeChoice ||
    (normaliseD ds m).unride.kindless.alike ds met.unride.one.kindless)

mutual
/-- Whether a child and its meet with a `filter`'s condition are alike,
as both ports admit a child: as `Val.alike` reads them, but with an
optional member the meet holds and the child lacks read as none, and a
member of the meet that is a disjunction, where the child's member is
none, alike where one of its arms is. -/
def Val.admitAlike (ds : Decls) : Val → Val → Bool
  | .ride _ v _, b => v.admitAlike ds b
  | .link v _, b => v.admitAlike ds b
  | .map fs _ _, .map gs _ _ =>
    (fs.filter (memberField ds)).length ==
      (gs.filter fun g => memberField ds g && (!g.2.1 || fs.any (·.1 == g.1))).length && admitIn ds fs gs
  | .list xs _ _, .list ys _ _ => admitItems ds xs ys
  | a, b => meetAlike a b

def admitIn (ds : Decls) : List (String × Bool × Val) → List (String × Bool × Val) → Bool
  | [], _ => true
  | (k, o, v) :: fs, gs =>
    (!memberField ds (k, o, v) ||
      match gs.find? (·.1 == k) with
      | some g =>
        match v.unride, g.2.2.unride.one.kindless with
        | .or _, w => v.admitAlike ds w
        | _, .or arms => arms.any fun x => v.admitAlike ds x.2.unride.one.kindless
        | _, w => v.admitAlike ds w
      | none => false) && admitIn ds fs gs

def admitItems (ds : Decls) : List Val → List Val → Bool
  | [], [] => true
  | x :: xs, y :: ys =>
    (match x.unride, y.unride.one.kindless with
      | .or _, w => x.admitAlike ds w
      | _, .or arms => arms.any fun a => x.admitAlike ds a.2.unride.one.kindless
      | _, w => x.admitAlike ds w) && admitItems ds xs ys
  | _, _ => false
end

/-- Whether a `filter`'s condition `c`, read for the child, takes the
value `v` as the term it is: `v` met with the condition doesn't die and
is alike `v` (`Val.admitAlike`), so that the meet narrows nothing and
every value `v` admits is one the condition admits, a meet that is a
disjunction, where `v` is none, alike where one of its arms is. -/
def filterTakesArm (ds : Decls) (c v : Val) : Bool :=
  let met := normaliseD ds (meetD ds c v)
  !met.dead &&
    match (normaliseD ds v).unride.kindless, met.unride.one.kindless with
    | .or _, w => (normaliseD ds v).unride.kindless.admitAlike ds w
    | _, .or arms => arms.any fun a => (normaliseD ds v).unride.kindless.admitAlike ds a.2.unride.one.kindless
    | _, w => (normaliseD ds v).unride.kindless.admitAlike ds w

/-- Whether a `filter`'s condition `c`, read for the child, takes the
child `v` as the term it is (ruling 51), as both ports try it: as
`filterTakesArm` takes it; where the child is a disjunction that prefers
an arm, each of its arms, read preferring nothing (`Val.unranked`), so
that a meet stacking ranks on the preferred arm doesn't refuse it; and
where the child is a disjunction with no preference among its arms,
where the meet doesn't die, so that an arm the condition takes keeps it. -/
def filterTakes (ds : Decls) (c v : Val) : Bool :=
  !(normaliseD ds (meetD ds (ds.ownLengths c) v)).dead && ((normaliseD ds v).freeChoice ||
    match (normaliseD ds (normaliseD ds v).unranked).unride.kindless with
    | .or arms => arms.all fun a => filterTakesArm ds (ds.ownLengths c) a.2
    | _ => filterTakesArm ds (ds.ownLengths c) v)

mutual
/-- The references into the node a term holds as written, but those in
a map's or a list's spread, which both ports leave unbound, and those in
a nested `emit`'s table, a generator's template and a `filter`'s
condition, which read their own nodes and members. -/
def Val.nodePaths : Val → List (List Seg)
  | .path p => if p.head? == some .node then [p] else []
  | .call .emit (s :: _) | .call .each (s :: _) | .call .pack (s :: _) | .call .apply (s :: _) => s.nodePaths
  | .filter s _ => s.nodePaths
  | .call _ args => nodeItems args
  | .len c => c.nodePaths
  | .map fs _ _ => nodeFields fs
  | .list items _ _ => nodeItems items
  | .or arms => nodeArms arms
  | .pref _ x => x.nodePaths
  | .meet a b => a.nodePaths ++ b.nodePaths
  | .nof n cs => n.nodePaths ++ nodeItems cs
  | .must c _ => c.nodePaths
  | .when c t e => c.nodePaths ++ t.nodePaths ++ nodeSpread e
  | .contains c n => c.nodePaths ++ n.nodePaths
  | .rest t cs => t.nodePaths ++ nodeCovers cs
  | .select s arms d => s.nodePaths ++ nodePairs arms ++ nodeSpread d
  | .ride _ v _ => v.nodePaths
  | .link v _ => v.nodePaths
  | _ => []

def nodePairs : List (Val × Val) → List (List Seg)
  | [] => []
  | (p, r) :: ps => p.nodePaths ++ r.nodePaths ++ nodePairs ps

def nodeCovers : List Cover → List (List Seg)
  | [] => []
  | (c, k, m) :: cs => nodeSpread c ++ nodeSpread k ++ nodeSpread m ++ nodeCovers cs

def nodeFields : List (String × Bool × Val) → List (List Seg)
  | [] => []
  | (_, _, v) :: fs => v.nodePaths ++ nodeFields fs

def nodeItems : List Val → List (List Seg)
  | [] => []
  | v :: vs => v.nodePaths ++ nodeItems vs

def nodeSpread : Option Val → List (List Seg)
  | none => []
  | some s => s.nodePaths

def nodeArms : List (ℕ × Val) → List (List Seg)
  | [] => []
  | (_, a) :: arms => a.nodePaths ++ nodeArms arms
end

/-- Whether the node `m` answers every reference into it that a
template's body holds as written (`Val.nodePaths`), even in a part the
reading drops, as both ports bind a body before they read it. -/
def emitBound (m t : Val) : Bool :=
  match emitRule t with
  | some r => r.2.nodePaths.all fun q => (m.fieldAt (q.drop 1)).isSome
  | none => true

/-- The templates of an `emit`'s table side by side: as written, `tW`,
where the table read for no node, `tB`, holds as many, and otherwise as
`tB` holds them; as `tB` holds them; and as the table read for the node,
`tM`, holds them. -/
def emitTriples (tW tB tM : Val) : List (Val × Val × Val) :=
  (if (emitTable tW).length == (emitTable tB).length then emitTable tW else emitTable tB).zip
    ((emitTable tB).zip (emitTable tM))

/-- How an `emit`'s table reads the node `m`, its `match`es read from
`tB`, the table read for no node: by the first template whose `match`
takes the node (`emitTakes`). Its index, `.inl`, where the table writes
that template as a map, so that its body is read as written, each
element where its piece lands; and where a reference or a call made it,
the pieces its body read for the node in `tM` makes (`emitBody`),
`.inr`. None where no template takes the node, where the body as
written holds a reference the node doesn't answer (`emitBound`), or
where the body read for the node makes no pieces, each of which both
ports refuse. -/
def emitPlan (ds : Decls) (m tW tB tM : Val) : Option (ℕ ⊕ List Val) :=
  match (emitTriples tW tB tM).findIdx? (fun p =>
      match emitRule p.2.1 with
      | some r => emitTakes ds r.1 m
      | none => false) with
  | some k =>
    match (emitTriples tW tB tM)[k]? with
    | some p =>
      if !emitBound m p.1 then none
      else
        match p.1 with
        | .map _ _ _ =>
          if (emitTable tW).length == (emitTable tB).length then some (.inl k)
          else ((emitRule p.2.2).bind fun r => emitBody ds r.2).map .inr
        | _ => ((emitRule p.2.2).bind fun r => emitBody ds r.2).map .inr
    | none => none
  | none => none

/-- The elements `keep` keeps, data or terms, in order, each tried at the
index it takes among those kept before it, as a list's `filter` places
its trial. -/
def keptTerms {α} (keep : ℕ → α → Bool) : ℕ → List α → List α
  | _, [] => []
  | i, v :: vs => if keep i v then v :: keptTerms keep (i + 1) vs else keptTerms keep i vs

/-- The members of a map's normal form a `filter` tries, under their
keys, in the order the normal form holds them, as `Val.members` skips
them: none that is marked or absence, nor an optional one whose value
generates nothing or an empty map or list. -/
def filterFields (ds : Decls) (fs : List (String × Bool × Val)) : List (String × Val) :=
  (fs.filter (memberField ds)).map fun f => (f.1, f.2.2)

/-- The elements of a list a `filter` tries: none that is marked or
absence. -/
def filterItems (items : List Val) : List Val :=
  items.filter fun v => !v.marked && !v.isAbsent

/-- Whether a term writes, at any depth, a path no round of the paths has
read yet, which one reads as a name: what a trial or a `filter` makes of
the term is still to say. -/
def Val.unread (v : Val) : Bool :=
  v.paths.any fun p => !(p.head? == some .node || landsPath p || relPath p)

/-- Whether a `filter` over the source `s` with the condition `c` stays
as written: where the condition waits for a path (`Val.unread`), and
where the source generates nothing and its normal form is absence, a
conflict, or holds a form no reading has made yet, which a later reading
may make. -/
def Decls.filterWaits (ds : Decls) (s c : Val) : Bool :=
  c.unread ||
    (genD ds s).isNone && ((normaliseD ds s).isAbsent || (normaliseD ds s).dead || (normaliseD ds s).unmade)

/-- The elements of a list, each paired with the data it generates,
that `keep` admits, the data read at the index the element takes among
those kept. -/
def keptPairs (keep : ℕ → Data → Bool) : ℕ → List (Val × Data) → List Val
  | _, [] => []
  | i, (v, x) :: ps => if keep i x then v :: keptPairs keep (i + 1) ps else keptPairs keep i ps

/-- What a `filter` over a map makes of the members `kept` its condition
admits: each the member of the source's normal form `nf` under its key,
as both ports keep a child's own value, and the data it generates where
`nf` holds no member there or is no map. -/
def keptFields (nf : Val) (kept : List (String × Data)) : Val :=
  match nf with
  | .map fs _ _ =>
    .map (kept.map fun m => (m.1, false, ((fs.find? (·.1 == m.1)).map (·.2.2)).getD m.2.term)) none false
  | _ => (Data.map kept).term

/-- What a `filter` over a list makes of the elements `keep` admits: each
the element of the source's normal form `nf` at its position, as both
ports keep a child's own value, and the data the elements generate where
`nf` is no list of as many elements as the data. -/
def keptElems (nf : Val) (keep : ℕ → Data → Bool) (xs : List Data) : Val :=
  match nf with
  | .list items _ _ =>
    if items.length = xs.length then .list (keptPairs keep 0 (items.zip xs)) none false
    else (Data.list (keptTerms keep 0 xs)).term
  | _ => (Data.list (keptTerms keep 0 xs)).term

/-! ## Terms that do not stand -/

/-- Whether the arms the rank rule picks single out two different
values: a preference clash, where a positive rank is picked. -/
def clash (arms : List (ℕ × Val)) : Bool :=
  match pickRank arms with
  | none => false
  | some _ =>
    match (arms.filter (picked arms)).filterMap fun p => gen p.2 with
    | [] => false
    | x :: rest => rest.any fun y => decide (y ≠ x)

/-- The members a container literal generates: each position of a list,
each required key of a map, and each optional key whose value generates
something but an empty map or list, as the reference's `len` counts what
generates. -/
def Val.genCount : Val → Option ℕ
  | .list items _ _ => some items.length
  | .map fs _ _ => some (fs.countP fun f => !f.2.1 || (gen f.2.2).any fun x => !x.emptyBag)
  | _ => none

mutual
/-- A size with its lower ends dropped and an exact size read as its
upper end: the half the meet decides against a literal's count, since
members only accumulate. -/
def Val.upperHalf : Val → Val
  | .min _ | .above _ => .any
  | .lit (.num x) => .max (.num x)
  | .meet a b => .meet a.upperHalf b.upperHalf
  | .or arms => .or (upperArms arms)
  | v => v

def upperArms : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: arms => (r, a.upperHalf) :: upperArms arms
end

/-- Whether a term is a map or a list, through its riders: a member the
meet counts whatever it holds, as both ports count a container. -/
def Val.bagLike : Val → Bool
  | .map _ _ _ | .list _ _ _ => true
  | .ride _ v _ => v.bagLike
  | .link v _ => v.bagLike
  | _ => false

/-- The members a container literal holds where the meet reads it, as
both ports read them there: each position of a list and each key of a
map but a marked one, and an optional key only where its value
generates something but an empty map or list, each read under the
declarations `ds`. None where a member it requires is no container and
generates nothing yet, whose reading waits for it. -/
def Val.meetMembers (ds : Decls) : Val → Option (List Val)
  | .list items _ _ =>
    (items.filter fun v => !v.marked).mapM fun v => if v.bagLike || (genD ds v).isSome then some v else none
  | .map fs _ _ =>
    ((fs.filter fun f => !f.2.2.marked && (!f.2.1 || (genD ds f.2.2).any fun x => !x.emptyBag)).map
      (·.2.2)).mapM fun v => if v.bagLike || (genD ds v).isSome then some v else none
  | _ => none

/-- Whether two of the members are written alike (`Val.beq`). -/
def dupAlike : List Val → Bool
  | [] => false
  | x :: xs => xs.any x.beq || dupAlike xs

/-- A map's member at the key `k`, through its riders. -/
def Val.keyVal (k : String) : Val → Option Val
  | .map fs _ _ => (fs.find? (·.1 == k)).map (·.2.2)
  | .ride _ v _ => v.keyVal k
  | .link v _ => v.keyVal k
  | _ => none

/-- Whether an atom refuses, where the meet reads them, the members of a
container literal: a size whose upper half refuses their count,
`unique()` where two are written alike, `unique("k")` where one is no
map holding `k` or two hold it alike, and `contains(c, n)` where `n`'s
upper half refuses the count of those that generate a value `c` admits,
each read under the declarations `ds`, so that a name `c` holds reads
as its body. -/
def Val.refusesAtMeet (ds : Decls) (ms : List Val) : Val → Bool
  | .len c => if h : IntegerLeaf ms.length then !checkR ds c.upperHalf (.num (.integer ⟨ms.length, h⟩)) else false
  | .unique none => dupAlike ms
  | .unique (some k) => ms.any (fun m => (m.keyVal k).isNone) || dupAlike (ms.filterMap (·.keyVal k))
  | .contains c n =>
    if h : IntegerLeaf (ms.countP fun m => (genD ds m).any (checkR ds c)) then
      !checkR ds n.upperHalf (.num (.integer ⟨ms.countP fun m => (genD ds m).any (checkR ds c), h⟩))
    else false
  | _ => false

/-- Whether the conjuncts of a meet hold an atom that refuses the members
of their container literals, met, where the meet reads them
(`Val.meetMembers`), as both ports refuse at the meet: a literal too
long for its size (decision 9 of the design note's §7), two members
alike under `unique`, and more members than `contains` counts. A literal
short of its size is tried at generation, after the fills. -/
def meetClash (ds : Decls) (cs : List Val) : Bool :=
  match ((cs.filter fun v => v.genCount.isSome).foldl meet .any).meetMembers ds with
  | none => false
  | some ms => cs.any (·.refusesAtMeet ds ms)

/-- Whether a size, the argument of `len`, holds a choice once in normal
form and read by value (`Val.operand`): `len` takes a conjunction of
integers, bounds, exclusions and multiples, as both ports read it, so
that `len(1 | 3)` and `len(type(1 | 3))` are ill-formed, a default is
its value, `len(*1)` being `len(1)` (decision 133), and a choice the meet
or a dead arm settles to one arm, `len(1 & (1 | 3))` or
`len(1 | (1 & 2))`, is that arm's size (decision 16 of the design
note's §7). -/
def Val.sizeIll (c : Val) : Bool := (normalise c).operand.choiceLeft

/-- Whether a size or the count of `nof` or `contains` still holds a
choice once in normal form and read by value (`Val.operand`), which both
ports refuse as such an argument (decision 133). -/
def Decls.choiceArg (ds : Decls) (c : Val) : Bool := (normaliseD ds c).operand.choiceLeft

/-- A size or the count of `nof` or `contains` as the check reads it, by
value (decision 133): the term as it stands where its normal form holds no
choice, and otherwise the one value its arms hold (`Val.operand`), so
that `len(*2)` admits a length of two and no other. -/
def Decls.byValue (ds : Decls) (c : Val) : Val :=
  if (normaliseD ds c).choiceLeft then (normaliseD ds c).operand else c

mutual
/-- Whether a spread's template holds a preference clash (`clash`), in
the template itself or in a member, an element, an arm or a template it
holds. Two defaults of the picked rank that disagree can give no member
a default, so such a template doesn't stand where it is written,
whatever lands on it (ruling 90). -/
def Val.tmplClash : Val → Bool
  | .or arms => clash arms || tmplClashArms arms
  | .map fs spread _ => tmplClashFields fs || tmplClashSpread spread
  | .list items spread _ => tmplClashItems items || tmplClashSpread spread
  | .pref _ x => x.tmplClash
  | .meet a b => a.tmplClash || b.tmplClash
  | .ride _ v _ => v.tmplClash
  | .link v _ => v.tmplClash
  | _ => false

def tmplClashFields : List (String × Bool × Val) → Bool
  | [] => false
  | (_, _, v) :: fs => v.tmplClash || tmplClashFields fs

def tmplClashItems : List Val → Bool
  | [] => false
  | v :: vs => v.tmplClash || tmplClashItems vs

def tmplClashArms : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => a.tmplClash || tmplClashArms arms

def tmplClashSpread : Option Val → Bool
  | none => false
  | some t => t.tmplClash
end

mutual
/-- Whether a term in normal form does not stand: a `nil` anywhere but
in a spread, which the engines read only against a member, and the one
a document writes, which stands (`Val.void`, ruling 54), a
preference clash, in a spread's template too (`Val.tmplClash`, ruling
90), a conflict two templates found as they met (`Val.metClash`,
ruling 129), a size that holds a disjunction or a preference, and
a call the reading could not make. A `+`, a `join` and a `pref` that
the reading leaves as written stand where their arguments do and they
have as many as they take. A hole that nothing binds is read before
this (`Decls.illFormedR`). The verdict reads it of a term staged
(`Val.staged`), so that a conflict the meet finds is a `nil`. -/
def Val.illFormed : Val → Bool
  | .nil => true
  | .len c => c.sizeIll
  | .map fs spread _ => illFields fs || tmplClashSpread spread || (spread.map Val.metClash).getD false
  | .list items spread _ => illItems items || tmplClashSpread spread || (spread.map Val.metClash).getD false
  | .or arms => clash arms || illArms arms
  | .pref _ x => x.illFormed
  | .meet a b => a.illFormed || b.illFormed
  | .ride .void _ _ => false
  | .ride .failed _ _ => true
  | .ride _ v _ => v.illFormed
  | .link v _ => v.illFormed
  | .call .plus args => args.length != 2 || illItems args
  | .call .join args => (args.length != 1 && args.length != 2) || illItems args
  | .call .pref args => args.length != 1 || illItems args
  | .call _ _ => true
  | .select _ arms _ => illPats arms
  | _ => false

def illFields : List (String × Bool × Val) → Bool
  | [] => false
  | (_, _, v) :: fs => v.illFormed || illFields fs

def illItems : List Val → Bool
  | [] => false
  | v :: vs => v.illFormed || illItems vs

def illArms : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => a.illFormed || illArms arms

def illPats : List (Val × Val) → Bool
  | [] => false
  | (p, _) :: ps => p.illFormed || illPats ps
end

/-- Whether arms are a lone preference's, `*x` read as `x | super(x)`
(`Val.loneArms`), with the arms it stands for flattened in
(`flattenArm`), whose own value no longer stands: no arm that prefers
does (`Val.illFormed`), so that its parent type alone would be left.
Both ports report that conflict at the place, whatever the data would
have put in the value's stead, and drop an arm of the value that holds
one as any arm is dropped, so `*((1 & 2) | 3)` prefers `3`. -/
def loneFails (arms : List (ℕ × Val)) : Bool :=
  match (Val.or (arms.flatMap flattenArm)).loneArms with
  | some prefs => prefs.all fun p => p.2.illFormed
  | none => false

/-- The arms of a disjunction once a record has met each of them
(`Val.withRecord`) or each is held to its own (`Val.held`): the arms as
they are where each still stands, and otherwise those that do
(`mkOr`), an arm that no longer stands dropped as an arm that holds any
conflict is; but `nil` where the disjunction is a lone preference whose
own value no longer stands (`loneFails`). -/
def recordArms (arms : List (ℕ × Val)) : Val :=
  if arms.all (fun p => !p.2.illFormed) then .or arms
  else if loneFails arms then .nil
  else mkOr (arms.filter fun p => !p.2.illFormed)

mutual
/-- A staged term with the record `r` met into the record each value in
it carries, as an annotation rides what its value becomes: through the
other riders and a link, which it stands inside, into each arm of a
disjunction and the value of a preference, and onto the value itself.
Where the value carries a record already the two unify
(`Record.unify`), and where they disagree the value is `nil`, the
conflict both ports report as `gen_conflict`. An arm that holds one
drops, and a lone preference whose value holds one is `nil`
(`recordArms`). -/
def Val.withRecord (r : Record) : Val → Val
  | .ride .gen v s =>
    match Record.unify r s with
    | some t => .ride .gen v t
    | none => .nil
  | .ride k v s => .ride k (v.withRecord r) s
  | .link v t => .link (v.withRecord r) t
  | .or arms => recordArms (withRecordArms r arms)
  | .pref n x => .pref n (x.withRecord r)
  | v => .ride .gen v r

def withRecordArms (r : Record) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (n, a) :: arms => (n, a.withRecord r) :: withRecordArms r arms
end

mutual
/-- A term in normal form with each meet whose conjuncts clash
(`meetClash`) read as `nil`, and each arm so read dropped (`mkOr`), as
is each arm that does not stand (`Val.illFormed`): the conflicts both
ports find at the meet, an arm's the arm's alone, and a member's its
container's, and an arm that does not stand the arm's alone too, as
both ports drop it. An arm is read with the arms it stands for
flattened in (`flattenArm`), so that a preference clash between them
stays the disjunction's, and a lone preference whose own value no longer
stands is `nil` (`loneFails`). An output annotation's record is met
into the record its value carries (`Val.withRecord`), so that two
records that disagree are a conflict too. `Val.staged` is this and
`Val.held`. -/
def Val.stagedMeets (ds : Decls) : Val → Val
  | .meet a b =>
    if meetClash ds (a.conjuncts ++ b.conjuncts) then .nil else .meet (a.stagedMeets ds) (b.stagedMeets ds)
  | .map fs spread closed => .map (stagedFields ds fs) spread closed
  | .list items spread closed => .list (stagedItems ds items) spread closed
  | .or arms =>
    if loneFails (stagedArms ds arms) then .nil
    else mkOr (((stagedArms ds arms).flatMap flattenArm).filter fun p => !p.2.illFormed)
  | .pref r x => .pref r (x.stagedMeets ds)
  | .ride .gen v r => (v.stagedMeets ds).withRecord r
  | .ride k v r => .ride k (v.stagedMeets ds) r
  | .link v lt => .link (v.stagedMeets ds) lt
  | v => v

def stagedFields (ds : Decls) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.stagedMeets ds) :: stagedFields ds fs

def stagedItems (ds : Decls) : List Val → List Val
  | [] => []
  | v :: vs => v.stagedMeets ds :: stagedItems ds vs

def stagedArms (ds : Decls) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: arms => (r, a.stagedMeets ds) :: stagedArms ds arms
end

mutual
/-- A term with each value in it held to the record it carries
(`Val.heldTo`), once its records have met: a value whose type is known
and doesn't take its record is `nil`, the conflict both ports report as
`gen_option`, an arm that holds one drops, and a lone preference whose
value holds one is `nil` (`recordArms`). A spread's template is left as
it is, since a record in it is held to each member it meets. -/
def Val.held : Val → Val
  | .ride .gen v r => v.held.heldTo r
  | .ride k v r => .ride k v.held r
  | .link v t => .link v.held t
  | .meet a b => .meet a.held b.held
  | .map fs spread closed => .map (heldFields fs) spread closed
  | .list items spread closed => .list (heldItems items) spread closed
  | .or arms => recordArms (heldArms arms)
  | .pref n x => .pref n x.held
  | v => v

def heldFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.held) :: heldFields fs

def heldItems : List Val → List Val
  | [] => []
  | v :: vs => v.held :: heldItems vs

def heldArms : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (n, a) :: arms => (n, a.held) :: heldArms arms
end

/-- A term in normal form staged: its meets read for the conflicts both
ports find at them, the records its values carry met among them
(`Val.stagedMeets`), and each value then held to its record
(`Val.held`). -/
def Val.staged (ds : Decls) (v : Val) : Val := (v.stagedMeets ds).held

/-- Whether an argument both ports read as they build a trial holds a
conflict: its normal form, staged, does not stand (`Val.illFormed`),
so that a conflict anywhere in it but in a spread is the schema's
error, at an optional member and among the conflicts the meet finds
alike, as both ports answer (decision 62 of the design note's §7). An
arm that holds one drops, and a written `nil` stands, which both read
as a value that admits nothing, met with whatever it meets (`Val.void`,
ruling 54). One that waits for a path (`Val.unread`) holds none yet. -/
def Decls.clashes (ds : Decls) (v : Val) : Bool :=
  !v.unread && ((normaliseD ds v).staged ds).illFormed

/-- Whether a call's argument holds an output annotation and a conflict
(`Decls.clashes`): a value that doesn't take the record it carries, or
two records that disagree, among them. A call reads its argument's value
through the riders around it, the annotation one of them, so a
conflict only staging finds would go unread; both ports read each
argument whole and report it, an argument of `gen` itself among them. -/
def Decls.argClashes (ds : Decls) (a : Val) : Bool :=
  a.holds (fun | .ride .gen _ _ => true | _ => false) && ds.clashes a

/-- An argument a trial tries against a value, a branch of `nof`,
`when`'s three and the conditions of `contains` and `filter`, admits
nothing where it doesn't stand, whatever depth its conflict sits at,
as both ports read it; one that computes with a key no position places
yet is read where it lands. -/
def Decls.tried (ds : Decls) (here : Option (List Step)) (v : Val) : Val :=
  if here.isNone && v.holdsKey then v else if ds.clashes v then .nil else v

theorem Decls.tried_checkableA {ds : Decls} {here : Option (List Step)} {v : Val}
    (h : v.CheckableA) : (ds.tried here v).CheckableA := by
  unfold Decls.tried; split
  · exact h
  · split
    · exact .nil
    · exact h

/-- Whether a list's marked element is a conflict, under the riders it
carries, met with the list's spread `s`: both ports read the element
and meet it with the spread before the list drops it (decision 18). -/
def Decls.markClashes (ds : Decls) (s : Option Val) : Val → Bool
  | .ride _ v _ => ds.markClashes s v
  | .link v _ => ds.markClashes s v
  | v => ds.clashes (match s with | some t => .meet v t | none => v)

mutual
/-- The names of the paths the moves a term holds read (`Rider.move`):
under each member's key and element's index, through riders, links,
meets and preferences, and in every arm of a disjunction, as both ports
make a `move` in each arm. A spread's template is left out, as a `move`
in it is made only where a member instantiates it, and so is a
selection no scrutinee has picked an arm of, or a call that waits. -/
def Val.moves : Val → List String
  | .map fs _ _ => movesFields fs
  | .list items _ _ => movesItems items
  | .ride (.move n) v _ => n :: v.moves
  | .ride _ v _ => v.moves
  | .link v _ => v.moves
  | .meet a b => a.moves ++ b.moves
  | .pref _ x => x.moves
  | .or arms => movesArms arms
  | _ => []

def movesFields : List (String × Bool × Val) → List String
  | [] => []
  | (_, _, v) :: fs => v.moves ++ movesFields fs

def movesItems : List Val → List String
  | [] => []
  | v :: vs => v.moves ++ movesItems vs

def movesArms : List (ℕ × Val) → List String
  | [] => []
  | (_, a) :: as => a.moves ++ movesArms as
end

/-- A term carrying a rider for each name in `ns` (`Rider.move`). -/
def rideAll (ns : List String) (v : Val) : Val := ns.foldr (fun n acc => .ride (.move n) acc []) v

/-- What a call, a selection, a `filter` or a generator makes of values
that hold moves, carrying those moves (`ns`), as both ports make a
`move` whose value another form then reads. The riders go inside a
preference and each arm of a disjunction, so that the value reads as
it would without them. -/
def Val.rideMoves (ns : List String) : Val → Val
  | .pref r x => .pref r (rideAll ns x)
  | .or arms => .or (arms.map fun a => (a.1, rideAll ns a.2))
  | v => rideAll ns v

/-- The moves an arm that reads as a lone preference holds
(`Decls.armStands`), which its disjunction carries on every arm. A
`move`'s value is a default, and where the data takes another arm that
default's own arm is gone, with no parent type to carry the move as a
lone preference's does; both ports make the `move` all the same, in
whichever arm it is written. -/
def Decls.armMoves (ds : Decls) (a : Val) : List String :=
  if a.moves.isEmpty then [] else if (normaliseD ds a).loneArms.isSome then a.moves else []

mutual
/-- Whether a term holds a call that waits, a `+`, a `join` or a `pref`
the reading left as written: at its top, in a member, an element, an
arm or a meet, through riders, links and a preference, so that a
starred branch waits with its call (ruling 91). A spread's template is
left out, read at each member instead. -/
def Val.stalls : Val → Bool
  | .call .plus _ | .call .join _ | .call .pref _ => true
  | .map fs _ _ => stallsFields fs
  | .list items _ _ => stallsItems items
  | .or arms => stallsArms arms
  | .pref _ x => x.stalls
  | .meet a b => a.stalls || b.stalls
  | .ride _ v _ => v.stalls
  | .link v _ => v.stalls
  | _ => false

def stallsFields : List (String × Bool × Val) → Bool
  | [] => false
  | (_, _, v) :: fs => v.stalls || stallsFields fs

def stallsItems : List Val → Bool
  | [] => false
  | v :: vs => v.stalls || stallsItems vs

def stallsArms : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => a.stalls || stallsArms arms
end

/-- The term that waits: a `+` that takes neither operand, which stands,
generates nothing and refuses every value where a trial tries it, so
that a document holding it where a value must stand is `incomplete`. -/
def Val.waiting : Val := .call .plus [.any, .any]

theorem Val.waiting_checkableA : Val.waiting.CheckableA :=
  .call fun a ha => by
    simp only [List.mem_cons, List.mem_nil_iff, or_false] at ha
    rcases ha with rfl | rfl <;> exact .any

/-- A trial as it reads where an argument it tries waits (`Val.stalls`):
as the term that waits, since both ports stage each argument before
they try it, so that the trial neither admits nor refuses (#432). One
that computes with a key no position places yet stays as written, to be
read where it lands. -/
def waitOr (here : Option (List Step)) (args : List Val) (t : Val) : Val :=
  if here.isNone && keyItems args then t else if stallsItems args then .waiting else t

theorem waitOr_checkableA {here : Option (List Step)} {args : List Val} {t : Val}
    (h : t.CheckableA) : (waitOr here args t).CheckableA := by
  unfold waitOr; split
  · exact h
  · split
    · exact Val.waiting_checkableA
    · exact h

/-- Whether a selection's patterns hold a call, at any depth. -/
def callPats : List (Val × Val) → Bool
  | [] => false
  | (p, _) :: ps => (p.holds fun | .call _ _ => true | _ => false) || callPats ps

/-- A selection whose scrutinee outputs `x`, as it reads. One whose
arms compute with a key no position places yet stays as written, to be
read where it lands, and so does one with a pattern that is a path not
read yet (`Val.pending`), or that writes one at any depth (`Val.unread`),
since which arm it takes is still to say. One whose patterns hold a call
stays as written
where a pattern doesn't stand, an error, or where none waits, and is
the term that waits where one does (`Val.stalls`), whichever arm the
value would take, as both ports stage every pattern before they select
(#432). Any other is the result its arms select, a call that result
holds read where the selection stood. -/
def selectRead (ds : Decls) (here : Option (List Step)) (x : Data) (s : Val)
    (arms : List (Val × Val)) (d : Option Val) : Val :=
  if here.isNone && keyPairs arms || pendingItems ds (arms.map (·.1)) || arms.any (·.1.unread) then
    .select s arms d
  else if callPats arms then
    if illPats arms || !stallsItems (arms.map (·.1)) then .select s arms d
    else Val.waiting.rideMoves s.moves
  else (selectArm ds x arms d).rideMoves s.moves

/-- A call that's no generator, `maybe`, `index` or `outer`, its
arguments `rs` resolved, as `resolveD` reads it. -/
def callRest (ds : Decls) (here : Option (List Step)) (f : Fn) (rs : List Val) : Val :=
  if here.isNone && keyItems rs && f != .relate then .call f rs
  else if rs.any (fun a => (normaliseD ds a).isAbsent) then .absent
  else if rs.any (·.pending ds) then .call f rs
  else if rs.any ds.argClashes then .nil
  else if f.holdsArg then callTerm ds f (ds.argArms f rs)
  else (callTerm ds f (ds.argArms f rs)).rideMoves (rs.flatMap Val.moves)

/-- `index` read where it stands, at a position or with none, as written. -/
def indexHere (here : Option (List Step)) (f : Fn) (args : List Val) : Val :=
  match here with
  | some pos => indexAt pos args
  | none => .call f args

/-- `outer` read inside the generators `b` carries (`Val.bindIn`): the
member as many levels out as the count it names, the call as written
where there are fewer, and `nil` for a count not written as one. -/
def outerOf (b : Option Val) (f : Fn) (args : List Val) : Val :=
  match levelOf args with
  | some n => (Val.outers b)[n]?.getD (.call f args)
  | none => .nil

mutual
/-- A term with its selections made, `b` the member a generator's
template is read for, which each hole in the template stands for, and
`here` the position the term stands at, where one is placed: each
`match` whose scrutinee generates a value is the result its arms select
for it. A `filter` whose source's normal form is a map or a list is the
members its condition takes as the terms they are (`filterTakes`, ruling
51), tried in the order `Val.members` reads them; one whose source is
otherwise a value that generates a container is the members whose data
its condition admits, as a term; and one whose source generates a
scalar, which has no members, is `nil`. A selection whose scrutinee
generates nothing is the result of the arm no data could change
(`certainArm`, ruling 87), and stays, and generates nothing, where the
data decides or a hole or a key nothing has bound stands in it; and so
does a `filter`
whose source generates nothing and is no map or list, or holds a form
no reading has made yet (`Val.unmade`). An `each` is the list of
its template read for each member of its data, in the order `Val.members`
reads them, less each reading that is absence or carries a mark of its
own, as a list holds no position for either, and `nil` where the data
is no bag or a marked reading is a conflict. A `pack` is the open map
of its template read for each member `Val.keyedMembers` reads, under the
member's key, the instances of a repeated key met, and `nil` where the
data is no bag or a list holds anything but a string. A `pack` with a key,
`pack(d, t, k)`, puts each member's instance under the string `k` is,
read by value (`Val.text?`), at the place the instance would
take under the member's own key or index (`Val.segMembers`), the
template read under that string, the instances of a repeated string met,
waits while any member's key waits, and for good where the data has a
member and the key reads the output it makes through a relative path,
which only such a key keeps, and is `nil` where a key is no string (task
C2, rulings 5 to 8). An `emit` is the
list of the pieces its table makes of each member of its selection, in
the order `Val.members` reads them, its `match`es read for no member and
its bodies for the member, each hole and each reference into the node
bound to it (`nodeRef`), each element of a body the table writes read
where its piece lands in the list (`emitTableD`, `emitElemsD`), and
stays as written, a call no reading makes, where a template lacks its
`match` or a list for its `body`, the selection is no bag, or a member
makes no pieces (`emitPlan`), and where no position places a `key(n)`
the table holds. A `maybe` is
what `maybeOf` makes of its argument, but one whose argument is an `at`,
which reads as a reference there (ruling 2 of C1): absence where the
`at`'s data is a reference that names nothing, or an `at` that names
nothing so, or a step names nothing (`atMissD`), and one that holds
such an `at` at a side of a meet, in an arm or under a rider is what
`maybeAtOf` makes of it; a call, a generator, a
selection or a `filter` that takes absence is absence, as a list holds
no position for an element that is absence, nor for one a mark of its
own, `hide()` or `type()`, leaves out, each element after
it read at the index it takes, though a list whose marked element is a
conflict, alone or met with the list's spread, is `nil` where it stands
(`Decls.markClashes`). A call or a generator
handed a reference that names nothing yet (`Val.pending`) waits, as a
later round of the paths may declare it. Any other call, its
arguments resolved, is the term `callTerm` makes of it. What a call, a selection,
a `filter` and a generator make carries the moves the values they read
hold (`Val.rideMoves`), so that a `move` another form reads still hides
its source, as both ports make it, but a call whose value holds its
argument already (`Fn.holdsArg`). A spread binds no hole and no
generator binds one in a spread's template, so a hole there is one
nothing binds (ruling 34), and a `filter`'s condition and a template
are read for their own members, so none of them is read for `b`. Each `key(n)` reads `here`, by
`keyUpAt`: a template stands at the position its instance lands at, the
member's index or key below the call, and a `filter`'s condition where
the member it tries lands, under its key or at the index it takes among
those kept. A term read with no position keeps its keys as written, and
a selection whose arms hold a key, a call or a generator whose arguments
hold one, and a `filter` whose condition does, or holds a relative path
an `emit`'s table keeps (`Val.holdsUp`), stay as written
too, so that a path copies them to be read where it lands, but a
`relate`, whose value no argument decides. A size over a term
outside `len`'s domain (`Val.unsized`) is the atom that admits nothing,
as a bound over one is (`bndOf`), so that both refuse at the meet. A
size and the count of `nof` and of `contains` read by value
(`Decls.byValue`), and are `nil` where they still hold a choice
(`Decls.choiceArg`), as both ports refuse one. A
trial both ports build as they read it is `nil` where an argument they
read then holds a conflict anywhere (`Decls.clashes`): a size, `must`'s
condition and the count of `nof` and of `contains`; and so are a
`filter` whose source and a selection whose scrutinee holds one, or is
dead, written `nil` or not. So such a trial is an error where it stands, an arm holding it drops,
and a spread holding it refuses each member it's tried on. So is a call
whose argument holds an output annotation and a conflict
(`Decls.argClashes`), as `upper("a" & gen({keys: "camel"}))` is. An argument a
trial tries against a value instead, a branch of `nof`, `when`'s three
and the conditions of `contains` and `filter`, admits nothing where it
holds a conflict anywhere (`Decls.tried`), as one at its top does. A
`match` whose scrutinee generates a value reads as `selectRead` reads
it, and a `nof`, a `must` and a `when` as `waitOr` does: one that tries
a call that waits is the term that waits (`Val.waiting`), so that it
neither admits nor refuses (#432). -/
def resolveD (ds : Decls) (b : Option Val) (here : Option (List Step)) : Val → Val
  | .select s arms d =>
    let s' := resolveD ds b here s
    let arms' := resolvePairs ds b here arms
    let d' := resolveSpread ds b here d
    if ds.clashes s' then .nil else
    match outputD ds s' with
    | some x => selectRead ds here x s' arms' d'
    | none =>
      if (normaliseD ds s').isAbsent then .absent else if (normaliseD ds s').dead then .nil
      else if s'.unbound || unboundPats arms' || callPairs arms' || here.isNone && keyPairs arms'
      then .select s' arms' d'
      else match certainArm ds s' arms' d' with
        | some r => r.rideMoves s'.moves
        | none => .select s' arms' d'
  | .filter s c =>
    let s' := resolveD ds b here s
    if ds.clashes s' then .nil else
    if here.isNone && (c.holdsKey || c.holdsUp) then .filter s' c else
    if ds.filterWaits s' c then
      if (normaliseD ds s').isAbsent then .absent else if (normaliseD ds s').dead then .nil
      else .filter s' (resolveD ds none none c)
    else
    match (normaliseD ds s').unride with
    | .map fs _ _ => (Val.map ((filterFields ds fs).filterMap fun m =>
        if filterTakes ds (ds.tried (stepped here (.seg (.key m.1)))
            (resolveD ds (some (Val.bindIn b m.2)) (stepped here (.seg (.key m.1))) c)) m.2
        then some (m.1, false, m.2) else none) none false).rideMoves s'.moves
    | .list items _ _ => (Val.list (keptTerms (fun i v =>
        filterTakes ds (ds.tried (stepped here (.seg (.idx i)))
          (resolveD ds (some (Val.bindIn b v)) (stepped here (.seg (.idx i))) c)) v) 0 (filterItems items))
        none false).rideMoves s'.moves
    | _ =>
    match genD ds s' with
    | some (.map fs) => (keptFields (normaliseD ds s').unride (fs.filter fun m =>
        checkR ds (ds.ownLengths (ds.tried (stepped here (.seg (.key m.1)))
          (resolveD ds (some (Val.bindIn b m.2.term)) (stepped here (.seg (.key m.1))) c))) m.2)).rideMoves s'.moves
    | some (.list xs) => (keptElems (normaliseD ds s').unride (fun i x =>
        checkR ds (ds.ownLengths (ds.tried (stepped here (.seg (.idx i)))
          (resolveD ds (some (Val.bindIn b x.term)) (stepped here (.seg (.idx i))) c))) x) xs).rideMoves s'.moves
    | some _ => .nil
    | none => .filter s' (resolveD ds none none c)
  | .call f args => resolveCall ds b here f args (fun _ => resolveItems ds b here args)
  | .len c =>
    if ds.clashes (resolveD ds b here c) then .nil
    else waitOr here [resolveD ds b here c]
      (if (normaliseD ds (resolveD ds b here c)).unsized then .nothing
       else if ds.choiceArg (resolveD ds b here c) then .nil
       else .len (ds.byValue (resolveD ds b here c)))
  | .map fs spread closed =>
    .map (resolveFields ds b here fs) (resolveSpread ds none (stepped here .spread) spread) closed
  | .list items spread closed =>
    if (resolveElems ds b here 0 items).any (fun e => (normaliseD ds e).marked &&
        ds.markClashes (resolveSpread ds none (stepped here .spread) spread) e) then .nil else
    .list ((resolveElems ds b here 0 items).filter fun e =>
        !(normaliseD ds e).isAbsent && !(normaliseD ds e).marked)
      (resolveSpread ds none (stepped here .spread) spread) closed
  | .or arms => (Val.or (resolveArms ds b here arms)).rideMoves (resolveArmMoves ds b here arms)
  | .pref r x => .pref r (resolveD ds b here x)
  | .meet a c => .meet (resolveD ds b here a) (resolveD ds b here c)
  | .nof n cs =>
    if ds.clashes (resolveD ds b here n) then .nil
    else waitOr here (resolveD ds b here n :: (resolveItems ds b here cs).map (ds.tried here))
      (if ds.choiceArg (resolveD ds b here n) then .nil
       else .nof (ds.byValue (resolveD ds b here n)) ((resolveItems ds b here cs).map (ds.tried here)))
  | .must c m =>
    if ds.clashes (resolveD ds b here c) then .nil
    else waitOr here [resolveD ds b here c] (.must (resolveD ds b here c) m)
  | .when c t e =>
    waitOr here (ds.tried here (resolveD ds b here c) :: ds.tried here (resolveD ds b here t) ::
        ((resolveSpread ds b here e).map (ds.tried here)).toList)
      (.when (ds.tried here (resolveD ds b here c)) (ds.tried here (resolveD ds b here t))
        ((resolveSpread ds b here e).map (ds.tried here)))
  | .contains c n =>
    if ds.clashes (resolveD ds b here n) then .nil
    else waitOr here [ds.tried here (resolveD ds b here c), resolveD ds b here n]
      (if ds.choiceArg (resolveD ds b here n) then .nil
       else .contains (ds.tried here (resolveD ds b here c)) (ds.byValue (resolveD ds b here n)))
  | .rest t cs =>
    waitOr here (resolveD ds b here t :: (resolveCovers ds b here cs).flatMap fun c => [c.1, c.2.1, c.2.2].filterMap id)
      (.rest (resolveD ds b here t) (resolveCovers ds b here cs))
  | .ride k v r => .ride k (resolveD ds b here v) r
  | .link v lt => .link (resolveD ds b here v) lt
  | .keyUp n =>
    match here with
    | some pos => keyUpAt pos n
    | none => .keyUp n
  | .hole => (b.map Val.bound).getD .hole
  | .path p => nodeRef (b.map Val.bound) p
  | v => v
  termination_by structural v => v

/-- A call as `resolveD` reads it, `rs` its arguments resolved, read only
where they're needed: a
generator, `maybe`, `index` and `outer` as each reads, and any other
call as `callRest` makes it. -/
def resolveCall (ds : Decls) (b : Option Val) (here : Option (List Step)) (f : Fn) (args : List Val)
    (rs : Unit → List Val) : Val :=
  match f with
  | .each =>
    match args with
    | [d, t] =>
      if here.isNone && (resolveD ds b here d).holdsKey then .call .each [resolveD ds b here d, t] else
      match (normaliseD ds (resolveD ds b here d)).armRead.members ds with
      | some ms =>
        if (ms.zipIdx.map fun m => resolveD ds (some (Val.bindIn b m.1)) (stepped here (.seg (.idx m.2))) t).any
            (fun e => (normaliseD ds e).marked && ds.markClashes none e) then .nil else
        (Val.list ((ms.zipIdx.map fun m => resolveD ds (some (Val.bindIn b m.1)) (stepped here (.seg (.idx m.2))) t).filter
          fun e => !(normaliseD ds e).isAbsent && !(normaliseD ds e).marked) none false).rideMoves
          (resolveD ds b here d).moves
      | none =>
        if (normaliseD ds (resolveD ds b here d)).isAbsent then .absent
        else if (resolveD ds b here d).pending ds then .call .each [resolveD ds b here d, t]
        else .nil
    | _ => callRest ds here f (rs ())
  | .pack =>
    match args with
    | [d, t] =>
      if here.isNone && (resolveD ds b here d).holdsKey then .call .pack [resolveD ds b here d, t] else
      match (normaliseD ds (resolveD ds b here d)).armRead.keyedMembers ds with
      | some ms =>
        (Val.map ((mergeKeys [] (ms.map fun m => (m.1, resolveD ds (some (Val.bindIn b m.2)) (stepped here (.seg (.key m.1))) t))).map
          fun m => (m.1, false, m.2)) none false).rideMoves (resolveD ds b here d).moves
      | none =>
        if (normaliseD ds (resolveD ds b here d)).isAbsent then .absent
        else if (resolveD ds b here d).pending ds then .call .pack [resolveD ds b here d, t]
        else .nil
    | [d, t, k] =>
      if here.isNone && ((resolveD ds b here d).holdsKey || k.holdsKey) then
        .call .pack [resolveD ds b here d, t, k] else
      match (normaliseD ds (resolveD ds b here d)).armRead.segMembers ds with
      | some ms =>
        if k.holdsUp && !ms.isEmpty then Val.waiting else
        if (ms.map fun m => resolveD ds (some (Val.bindIn b m.2)) (stepped here (.seg m.1)) k).any (·.pending ds) then
          .call .pack [resolveD ds b here d, t, k]
        else
        match (ms.map fun m => resolveD ds (some (Val.bindIn b m.2)) (stepped here (.seg m.1)) k).mapM
            fun x => (normaliseD ds x).text? with
        | some ss =>
          (Val.map ((mergeKeys [] ((ms.zip ss).map fun m =>
            (m.2, resolveD ds (some (Val.bindIn b m.1.2)) (stepped here (.seg (.key m.2))) t))).map
              fun m => (m.1, false, m.2)) none false).rideMoves (resolveD ds b here d).moves
        | none => .nil
      | none =>
        if (normaliseD ds (resolveD ds b here d)).isAbsent then .absent
        else if (resolveD ds b here d).pending ds then .call .pack [resolveD ds b here d, t, k]
        else .nil
    | _ => callRest ds here f (rs ())
  | .apply =>
    match args with
    | [v, f] =>
      if here.isNone && (resolveD ds b here v).holdsKey then .call .apply [resolveD ds b here v, f] else
      if (normaliseD ds (resolveD ds b here v)).isAbsent then .absent
      else if (resolveD ds b here v).pending ds then .call .apply [resolveD ds b here v, f]
      else resolveD ds (some (Val.bindIn b (normaliseD ds (resolveD ds b here v)))) here f
    | _ => callRest ds here f (rs ())
  | .maybe =>
    match args with
    | [.call .at (d :: ks)] =>
      if (resolveD ds b here d).pathTop then .call .maybe [resolveD ds b here (.call .at (d :: ks))]
      else if atMissD ds b here (.call .at (d :: ks)) then .absent
      else maybeOf ds (resolveD ds b here (.call .at (d :: ks)))
    | [v] =>
      if atWaitTopD ds b here v then .call .maybe [resolveD ds b here v]
      else if atMissTopD ds b here v then
        maybeAtOf ds (resolveD ds b here v) (fillAtD ds b here .nil v (resolveD ds b here v))
          (fillAtD ds b here .any v (resolveD ds b here v))
      else maybeOf ds (resolveD ds b here v)
    | _ => .call .maybe (rs ())
  | .emit =>
    match args with
    | [s, t] =>
      if here.isNone && (resolveD ds b here s).holdsKey then .call .emit [resolveD ds b here s, t] else
      if (emitTable t).any (fun r => !emitRawOk r) ||
        (emitTable (resolveD ds none none t)).any (fun r => !emitRuleOk r) then
        .call .emit [resolveD ds b here s, t] else
      match (normaliseD ds (resolveD ds b here s)).members ds with
      | some ms =>
        match ms.foldl (fun (acc : Option (List Val)) m => acc.bind fun ps =>
            match emitPlan ds m t (resolveD ds none none t) (resolveD ds (some (Val.bindIn b m)) none t) with
            | some (.inl k) => (emitTableD ds (Val.bindIn b m) here ps.length k t).map (ps ++ ·)
            | some (.inr qs) => some (ps ++ qs)
            | none => none) (some []) with
        | some ps => (Val.list ps none false).rideMoves (resolveD ds b here s).moves
        | none => .call .emit [resolveD ds b here s, t]
      | none =>
        if (normaliseD ds (resolveD ds b here s)).isAbsent then .absent
        else .call .emit [resolveD ds b here s, t]
    | _ => callRest ds here f (rs ())
  | .index => indexHere here f args
  | .outer => outerOf b f args
  | _ => callRest ds here f (rs ())
  termination_by structural args

/-- Whether an `at` names nothing that `maybe` reads as a reference
that names nothing: its data, resolved, is a reference that names
nothing or an `at` that names nothing so, or a step names nothing
(`Decls.atMisses`). -/
def atMissD (ds : Decls) (b : Option Val) (here : Option (List Step)) : Val → Bool
  | .call .at (d :: ks) =>
    atMissD ds b here d || (resolveD ds b here d).missingTop ds ||
      ds.atMisses (resolveD ds b here d) (resolveItems ds b here ks)
  | _ => false
  termination_by structural v => v

/-- Whether an `at` at the top of `maybe`'s argument, through meets,
arms and riders, names nothing so (`atMissD`). -/
def atMissTopD (ds : Decls) (b : Option Val) (here : Option (List Step)) : Val → Bool
  | .call .at (d :: ks) =>
    atMissD ds b here d || (resolveD ds b here d).missingTop ds ||
      ds.atMisses (resolveD ds b here d) (resolveItems ds b here ks)
  | .meet a c => atMissTopD ds b here a || atMissTopD ds b here c
  | .or arms => atMissTopArms ds b here arms
  | .ride _ v _ => atMissTopD ds b here v
  | .link v _ => atMissTopD ds b here v
  | _ => false
  termination_by structural v => v

def atMissTopArms (ds : Decls) (b : Option Val) (here : Option (List Step)) : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => atMissTopD ds b here a || atMissTopArms ds b here arms
  termination_by structural arms => arms

/-- Whether an `at` at the top of `maybe`'s argument has data whose path
is not read yet. -/
def atWaitTopD (ds : Decls) (b : Option Val) (here : Option (List Step)) : Val → Bool
  | .call .at (d :: _) => (resolveD ds b here d).pathTop
  | .meet a c => atWaitTopD ds b here a || atWaitTopD ds b here c
  | .or arms => atWaitTopArms ds b here arms
  | .ride _ v _ => atWaitTopD ds b here v
  | .link v _ => atWaitTopD ds b here v
  | _ => false
  termination_by structural v => v

def atWaitTopArms (ds : Decls) (b : Option Val) (here : Option (List Step)) : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => atWaitTopD ds b here a || atWaitTopArms ds b here arms
  termination_by structural arms => arms

/-- The top of `maybe`'s argument `v`, read, `r` its reading, with each
`at` there that names nothing so read as `w`, but a choice whose arms
all name nothing, which is the empty choice (decision 116). -/
def fillAtD (ds : Decls) (b : Option Val) (here : Option (List Step)) (w : Val) : Val → Val → Val
  | .call .at (d :: ks), r =>
    if atMissD ds b here d || (resolveD ds b here d).missingTop ds ||
      ds.atMisses (resolveD ds b here d) (resolveItems ds b here ks) then w else r
  | .meet a c, _ => .meet (fillAtD ds b here w a (resolveD ds b here a)) (fillAtD ds b here w c (resolveD ds b here c))
  | .or arms, _ => if missAtAllArms ds b here arms then .nil else .or (fillAtArms ds b here w arms)
  | .ride k v rr, _ => .ride k (fillAtD ds b here w v (resolveD ds b here v)) rr
  | .link v lt, _ => .link (fillAtD ds b here w v (resolveD ds b here v)) lt
  | _, r => r
  termination_by structural v => v

def missAtAllArms (ds : Decls) (b : Option Val) (here : Option (List Step)) : List (ℕ × Val) → Bool
  | [] => true
  | (_, a) :: arms =>
    (atMissTopD ds b here a || (resolveD ds b here a).missingTop ds) && missAtAllArms ds b here arms
  termination_by structural arms => arms

def fillAtArms (ds : Decls) (b : Option Val) (here : Option (List Step)) (w : Val) :
    List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: arms => (r, fillAtD ds b here w a (resolveD ds b here a)) :: fillAtArms ds b here w arms
  termination_by structural arms => arms

def resolveFields (ds : Decls) (b : Option Val) (here : Option (List Step)) :
    List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, resolveD ds b (stepped here (.seg (.key k))) v) :: resolveFields ds b here fs
  termination_by structural fs => fs

def resolveElems (ds : Decls) (b : Option Val) (here : Option (List Step)) : ℕ → List Val → List Val
  | _, [] => []
  | i, v :: vs =>
    resolveD ds b (stepped here (.seg (.idx i))) v :: resolveElems ds b here
      (if (normaliseD ds (resolveD ds b (stepped here (.seg (.idx i))) v)).isAbsent ||
        (normaliseD ds (resolveD ds b (stepped here (.seg (.idx i))) v)).marked then i else i + 1) vs
  termination_by structural _ vs => vs

def resolveItems (ds : Decls) (b : Option Val) (here : Option (List Step)) : List Val → List Val
  | [] => []
  | v :: vs => resolveD ds b here v :: resolveItems ds b here vs
  termination_by structural vs => vs

def resolveSpread (ds : Decls) (b : Option Val) (here : Option (List Step)) : Option Val → Option Val
  | none => none
  | some s => some (resolveD ds b here s)
  termination_by structural sp => sp

def resolveArms (ds : Decls) (b : Option Val) (here : Option (List Step)) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: arms => ds.armStands r (resolveD ds b here a) ++ resolveArms ds b here arms
  termination_by structural arms => arms

def resolveArmMoves (ds : Decls) (b : Option Val) (here : Option (List Step)) : List (ℕ × Val) → List String
  | [] => []
  | (_, a) :: arms => ds.armMoves (resolveD ds b here a) ++ resolveArmMoves ds b here arms
  termination_by structural arms => arms

def resolvePairs (ds : Decls) (b : Option Val) (here : Option (List Step)) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (resolveD ds b here p, resolveD ds b here r) :: resolvePairs ds b here ps
  termination_by structural ps => ps

def resolveCovers (ds : Decls) (b : Option Val) (here : Option (List Step)) : List Cover → List Cover
  | [] => []
  | (c, k, m) :: cs =>
    (resolveSpread ds b here c, resolveSpread ds b here k, resolveSpread ds b here m) :: resolveCovers ds b here cs
  termination_by structural cs => cs

/-- The pieces the `k`th template of an `emit`'s table as written makes
of the node `m`, the first landing at the index `c` of the output: a
table of one template being the template. -/
def emitTableD (ds : Decls) (m : Val) (here : Option (List Step)) (c k : ℕ) : Val → Option (List Val)
  | .list rs _ _ => emitPickD ds m here c k rs
  | .map fs _ _ => emitFieldsD ds m here c fs
  | _ => none
  termination_by structural t => t

def emitPickD (ds : Decls) (m : Val) (here : Option (List Step)) (c : ℕ) : ℕ → List Val → Option (List Val)
  | _, [] => none
  | 0, r :: _ => emitTmplD ds m here c r
  | k + 1, _ :: rs => emitPickD ds m here c k rs
  termination_by structural _ rs => rs

/-- The pieces a template written as a map makes. -/
def emitTmplD (ds : Decls) (m : Val) (here : Option (List Step)) (c : ℕ) : Val → Option (List Val)
  | .map fs _ _ => emitFieldsD ds m here c fs
  | _ => none
  termination_by structural r => r

/-- The pieces the member named `body` makes. -/
def emitFieldsD (ds : Decls) (m : Val) (here : Option (List Step)) (c : ℕ) :
    List (String × Bool × Val) → Option (List Val)
  | [] => none
  | (k, _, v) :: fs => if k == "body" then emitBodyD ds m here c v else emitFieldsD ds m here c fs
  termination_by structural fs => fs

/-- The pieces a body written as a list makes. -/
def emitBodyD (ds : Decls) (m : Val) (here : Option (List Step)) (c : ℕ) : Val → Option (List Val)
  | .list items _ _ => emitElemsD ds m here c items
  | _ => none
  termination_by structural v => v

/-- The pieces a body's elements make for the node `m`, each element
read where its piece lands, at the index `c` the pieces before it leave
in the output, cumulative across the nodes, so that a `key(n)` in it
reads that position, an element inside a list in it its index there, and
a nested `emit` the positions in its own output (ruling 52). Each list
it makes splices in its place at any depth (`emitSpliceF`); one that
reads as absence or is marked makes no piece and takes no position, as
a list holds none for it. None where one still holds a reference into
the node. -/
def emitElemsD (ds : Decls) (m : Val) (here : Option (List Step)) : ℕ → List Val → Option (List Val)
  | _, [] => some []
  | c, e :: es =>
    if (normaliseD ds (resolveD ds (some m) (stepped here (.seg (.idx c))) e)).isAbsent ||
        (normaliseD ds (resolveD ds (some m) (stepped here (.seg (.idx c))) e)).marked then
      emitElemsD ds m here c es
    else if (resolveD ds (some m) (stepped here (.seg (.idx c))) e).paths.any
        (fun p => p.head? == some .node) then none
    else
      (emitElemsD ds m here (c + (emitSpliceF ds (resolveD ds (some m) (stepped here (.seg (.idx c))) e).size
          (resolveD ds (some m) (stepped here (.seg (.idx c))) e)).length) es).map
        (emitSpliceF ds (resolveD ds (some m) (stepped here (.seg (.idx c))) e).size
          (resolveD ds (some m) (stepped here (.seg (.idx c))) e) ++ ·)
  termination_by structural _ es => es
end

/-- A key's first declaration met with each later one, in the order
they're written, and its flag, optional only where each declaration is. -/
def joinAt (k : String) : Val × Bool → List (String × Bool × Val) → Val × Bool
  | x, [] => x
  | x, (k', o', y) :: fs => joinAt k (if k' == k then (.meet x.1 y, x.2 && o') else x) fs

/-- A map's fields with each key declared more than once read as one
declaration at its first, as the engines merge them: its declarations
met in the order they're written, optional only where each is. -/
def joinFields (seen : List String) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, x) :: fs =>
    if seen.contains k then joinFields seen fs
    else (k, (joinAt k (x, o) fs).2, (joinAt k (x, o) fs).1) :: joinFields (k :: seen) fs

/-- `+` over two lists written as lists with no spread, joined as
`plusOf` joins them, so that a meet around it pairs the joined list's
members with its peer's; but one whose right list holds a `key(n)`,
which reads its index where it's written, one over a list whose spread
is still to meet its elements, and any other `+`, kept as the call. -/
def joinedArgs (args : List Val) : Val :=
  match args with
  | [.list xs none _, .list ys none _] => if keyItems ys then .call .plus args else .list (xs ++ ys) none false
  | _ => .call .plus args

mutual
/-- The term with a map's declarations of a key read as one meet, in the
order they're written, a `+` over two lists joined, and a spread's
template without the marks written around it, which no member takes
(ruling 39), through every form but a generator's template, an `emit`'s
table and a `filter`'s condition, which are read at each member. `&` is
a meet everywhere: a hole is bound only by a generator or an `apply`
(ruling 34). -/
def Val.filled : Val → Val
  | .meet a b => .meet a.filled b.filled
  | .map fs spread closed => .map (joinFields [] (filledFields fs)) (tmplSpread spread) closed
  | .list items spread closed => .list (filledItems items) (tmplSpread spread) closed
  | .or arms => .or (filledArms arms)
  | .pref r x => .pref r x.filled
  | .ride k v r => .ride k v.filled r
  | .link v lt => .link v.filled lt
  | .len c => .len c.filled
  | .nof n cs => .nof n.filled (filledItems cs)
  | .must c m => .must c.filled m
  | .when c t e => .when c.filled t.filled (filledSpread e)
  | .contains c n => .contains c.filled n.filled
  | .rest t cs => .rest t.filled (filledCovers cs)
  | .select s arms d => .select s.filled (filledPairs arms) (filledSpread d)
  | .filter s c => .filter s.filled c
  | .call .each args => .call .each (filledHead args)
  | .call .pack args => .call .pack (filledHead args)
  | .call .emit args => .call .emit (filledHead args)
  | .call .apply args => .call .apply (filledHead args)
  | .call .plus args => joinedArgs (filledItems args)
  | .call f args => .call f (filledItems args)
  | v => v

def filledHead : List Val → List Val
  | [] => []
  | d :: ts => d.filled :: ts

def filledFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.filled) :: filledFields fs

def filledItems : List Val → List Val
  | [] => []
  | v :: vs => v.filled :: filledItems vs

def filledSpread : Option Val → Option Val
  | none => none
  | some s => some s.filled

/-- A spread's template read so, without the marks written around it,
which no member takes (ruling 39). -/
def tmplSpread : Option Val → Option Val
  | none => none
  | some s => some s.filled.dropMarks

def filledArms : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.filled) :: filledArms as

def filledPairs : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: as => (p.filled, r.filled) :: filledPairs as

def filledCovers : List Cover → List Cover
  | [] => []
  | (a, b, c) :: cs => (filledSpread a, filledSpread b, filledSpread c) :: filledCovers cs
end


theorem mem_filledItems : ∀ {vs : List Val} {w : Val}, w ∈ filledItems vs → ∃ v, v ∈ vs ∧ w = v.filled :=
  Iff.mp (mem_mapItems rfl fun _ _ => rfl)

theorem mem_filledHead : ∀ {vs : List Val} {w : Val}, w ∈ filledHead vs → w ∈ vs ∨ ∃ v, v ∈ vs ∧ w = v.filled
  | [], _, h => nomatch h
  | v :: vs, w, h => by
    simp only [filledHead, List.mem_cons] at h
    rcases h with rfl | h
    · exact .inr ⟨v, List.mem_cons_self, rfl⟩
    · exact .inl (List.mem_cons_of_mem _ h)

theorem mem_filledFields : ∀ {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val},
    (k, o, w) ∈ filledFields fs → ∃ v, (k, o, v) ∈ fs ∧ w = v.filled :=
  Iff.mp (mem_mapFields rfl fun _ _ _ _ => rfl)

theorem filledSpread_some : ∀ {sp : Option Val} {t : Val}, filledSpread sp = some t → ∃ s, sp = some s ∧ t = s.filled
  | none, _, h => nomatch h
  | some s, t, h => by simp only [filledSpread, Option.some.injEq] at h; exact ⟨s, rfl, h.symm⟩

theorem tmplSpread_some : ∀ {sp : Option Val} {t : Val}, tmplSpread sp = some t →
    ∃ s, sp = some s ∧ t = s.filled.dropMarks
  | none, _, h => nomatch h
  | some s, t, h => by
    simp only [tmplSpread, Option.some.injEq] at h
    exact ⟨s, rfl, h.symm⟩

theorem mem_filledArms : ∀ {arms : List (ℕ × Val)} {r : ℕ} {b : Val},
    (r, b) ∈ filledArms arms → ∃ a, (r, a) ∈ arms ∧ b = a.filled :=
  Iff.mp (mem_mapArms rfl fun _ _ _ => rfl)

theorem mem_filledPairs : ∀ {arms : List (Val × Val)} {p r : Val},
    (p, r) ∈ filledPairs arms → ∃ p₀ r₀, (p₀, r₀) ∈ arms ∧ p = p₀.filled ∧ r = r₀.filled :=
  Iff.mp (mem_mapPairs rfl fun _ _ _ => rfl)

theorem mem_filledCovers : ∀ {cs : List Cover} {c : Cover}, c ∈ filledCovers cs →
    ∃ c₀, c₀ ∈ cs ∧ c = (filledSpread c₀.1, filledSpread c₀.2.1, filledSpread c₀.2.2)
  | [], _, h => nomatch h
  | (a, b, d) :: cs, c, h => by
    simp only [filledCovers, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨(a, b, d), List.mem_cons_self, rfl⟩
    · obtain ⟨c₀, hm, rfl⟩ := mem_filledCovers h
      exact ⟨c₀, List.mem_cons_of_mem _ hm, rfl⟩

theorem joinAt_checkableA {k : String} : ∀ {fs : List (String × Bool × Val)} {x : Val × Bool},
    x.1.CheckableA → (∀ k o y, (k, o, y) ∈ fs → y.CheckableA) → (joinAt k x fs).1.CheckableA
  | [], _, hx, _ => hx
  | (k', o', y) :: fs, x, hx, hf => by
    have hf' : ∀ k o y, (k, o, y) ∈ fs → y.CheckableA := fun k o y h => hf k o y (List.mem_cons_of_mem _ h)
    simp only [joinAt]
    split
    · exact joinAt_checkableA (x := (_, _)) (.meet hx (hf k' o' y List.mem_cons_self)) hf'
    · exact joinAt_checkableA hx hf'

theorem joinFields_checkableA : ∀ {seen : List String} {fs : List (String × Bool × Val)},
    (∀ k o x, (k, o, x) ∈ fs → x.CheckableA) → ∀ k o w, (k, o, w) ∈ joinFields seen fs → w.CheckableA
  | _, [], _, _, _, _, h => by simp [joinFields] at h
  | seen, (k₁, o₁, x) :: fs, hf, k, o, w, h => by
    have hf' : ∀ k o x, (k, o, x) ∈ fs → x.CheckableA := fun k o x h => hf k o x (List.mem_cons_of_mem _ h)
    have hx : x.CheckableA := hf k₁ o₁ x List.mem_cons_self
    simp only [joinFields] at h
    split at h
    · exact joinFields_checkableA hf' _ _ _ h
    · rcases List.mem_cons.mp h with h | h
      · simp only [Prod.mk.injEq] at h
        obtain ⟨-, -, rfl⟩ := h
        exact joinAt_checkableA (x := (x, o₁)) hx hf'
      · exact joinFields_checkableA hf' _ _ _ h

/-- Joining two lists the checker can read leaves one it can read. -/
theorem joinedArgs_checkableA {vs : List Val} (h : ∀ a, a ∈ vs → a.CheckableA) :
    (joinedArgs vs).CheckableA := by
  unfold joinedArgs
  split
  · split
    · exact .call h
    · have hx := h _ (List.mem_cons_self ..)
      have hy := h _ (List.mem_cons_of_mem _ (List.mem_cons_self ..))
      cases hx with
      | list hxs _ =>
        cases hy with
        | list hys _ =>
          refine .list (fun v hv => ?_) (fun _ hs => absurd hs (by simp))
          rcases List.mem_append.mp hv with hv | hv
          · exact hxs v hv
          · exact hys v hv
  · exact .call h

/-- Reading a term's meets, its declarations of a key and its spreads'
templates leaves a term the checker can read. -/
theorem filled_checkableA {v : Val} (h : v.CheckableA) : v.filled.CheckableA := by
  induction h with
  | meet _ _ iha ihb => exact .meet iha ihb
  | @map fs spread closed hf₀ hs₀ ihf ihs =>
    have hj : ∀ k o x, (k, o, x) ∈ joinFields [] (filledFields fs) → x.CheckableA :=
      joinFields_checkableA fun k o x hm => by
        obtain ⟨v, hv, rfl⟩ := mem_filledFields hm
        exact ihf k o v hv
    exact .map hj fun t ht => by
      obtain ⟨s, hs, rfl⟩ := tmplSpread_some ht
      exact (ihs _ hs).dropMarks
  | @list items spread closed hi₀ hs₀ ihi ihs =>
    refine .list (fun w hm => ?_) fun t ht => ?_
    · obtain ⟨v, hv, rfl⟩ := mem_filledItems hm
      exact ihi v hv
    · obtain ⟨s, hs, rfl⟩ := tmplSpread_some ht
      exact (ihs _ hs).dropMarks
  | @or arms _ ih =>
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_filledArms hm
    exact ih r a ha
  | pref _ ih => exact .pref ih
  | ride _ ih => exact .ride ih
  | link _ ht ih _ => exact .link ih ht
  | len _ ih => exact .len ih
  | must _ ih => exact .must ih
  | contains _ _ ihc ihn => exact .contains ihc ihn
  | @nof n cs _ _ ihn ihc =>
    refine .nof ihn fun c hc => ?_
    obtain ⟨u, hu, rfl⟩ := mem_filledItems hc
    exact ihc u hu
  | @when c t e _ _ _ ihc iht ihe =>
    refine .when ihc iht fun e' he' => ?_
    obtain ⟨s, hs, rfl⟩ := filledSpread_some he'
    exact ihe s hs
  | @rest t cs _ _ _ _ iht ih₁ ih₂ ih₃ =>
    refine .rest iht ?_ ?_ ?_ <;> intro c hc v hv <;>
      obtain ⟨c₀, hm₀, rfl⟩ := mem_filledCovers hc <;>
      obtain ⟨s, hs, rfl⟩ := filledSpread_some hv
    · exact ih₁ c₀ hm₀ s hs
    · exact ih₂ c₀ hm₀ s hs
    · exact ih₃ c₀ hm₀ s hs
  | @selectKey arms d _ _ _ ihp ihr ihd =>
    refine .selectKey ?_ ?_ ?_
    · intro p r hm
      obtain ⟨p₀, r₀, hm₀, rfl, rfl⟩ := mem_filledPairs hm
      exact ihp p₀ r₀ hm₀
    · intro p r hm
      obtain ⟨p₀, r₀, hm₀, rfl, rfl⟩ := mem_filledPairs hm
      exact ihr p₀ r₀ hm₀
    · intro e he
      obtain ⟨s, hs, rfl⟩ := filledSpread_some he
      exact ihd s hs
  | @selectLit sc arms d _ _ _ ihp ihr ihd =>
    refine .selectLit ?_ ?_ ?_
    · intro p r hm
      obtain ⟨p₀, r₀, hm₀, rfl, rfl⟩ := mem_filledPairs hm
      exact ihp p₀ r₀ hm₀
    · intro p r hm
      obtain ⟨p₀, r₀, hm₀, rfl, rfl⟩ := mem_filledPairs hm
      exact ihr p₀ r₀ hm₀
    · intro e he
      obtain ⟨s, hs, rfl⟩ := filledSpread_some he
      exact ihd s hs
  | @call f args h ih =>
    have hi : ∀ a, a ∈ filledItems args → a.CheckableA := fun a ha => by
      obtain ⟨u, hu, rfl⟩ := mem_filledItems ha
      exact ih u hu
    have hh : ∀ a, a ∈ filledHead args → a.CheckableA := fun a ha => by
      rcases mem_filledHead ha with ha | ⟨u, hu, rfl⟩
      · exact h a ha
      · exact ih u hu
    cases f <;> first | exact .call hh | exact .call hi | exact joinedArgs_checkableA hi
  | _ => simp only [Val.filled]; constructor <;> assumption

theorem joinAt_absent {k : String} : ∀ {fs : List (String × Bool × Val)} {x : Val × Bool},
    declared k fs = false → joinAt k x fs = x
  | [], _, _ => rfl
  | (k', o', y) :: fs, x, h => by
    simp only [declared, List.any_cons, Bool.or_eq_false_iff] at h
    simp only [joinAt, h.1, Bool.false_eq_true, ↓reduceIte]
    exact joinAt_absent h.2

/-- A map that declares each key once is joined as it stands. -/
theorem joinFields_distinct : ∀ {seen : List String} {fs : List (String × Bool × Val)},
    keysDistinct fs = true → (∀ k, seen.contains k = true → declared k fs = false) → joinFields seen fs = fs
  | _, [], _, _ => rfl
  | seen, (k, o, x) :: fs, hd, hs => by
    simp only [keysDistinct, Bool.and_eq_true, Bool.not_eq_true'] at hd
    have hk : seen.contains k = false := by
      cases hc : seen.contains k with
      | false => rfl
      | true =>
        have := hs k hc
        simp only [declared, List.any_cons, Bool.or_eq_false_iff] at this
        exact nomatch (beq_iff_eq.mpr rfl : (k == k) = true).symm.trans this.1
    have hs' : ∀ k', (k :: seen).contains k' = true → declared k' fs = false := by
      intro k' hc
      rcases List.mem_cons.mp (List.contains_iff_mem.mp hc) with rfl | hm
      · exact hd.1
      · have := hs k' (List.contains_iff_mem.mpr hm)
        simp only [declared, List.any_cons, Bool.or_eq_false_iff] at this
        exact this.2
    simp only [joinFields, hk, Bool.false_eq_true, ↓reduceIte, joinAt_absent hd.1, joinFields_distinct hd.2 hs']

theorem joinFields_single {k : String} {o : Bool} {x : Val} : joinFields [] [(k, o, x)] = [(k, o, x)] := by
  simp [joinFields, joinAt]

theorem termMembers_declared {k : String} : ∀ {fs : List (String × Data)},
    declared k (termMembers fs) = true → k ∈ fs.map Prod.fst
  | [], h => by simp [termMembers, declared] at h
  | (k', x) :: fs, h => by
    simp only [termMembers, declared, List.any_cons, Bool.or_eq_true, beq_iff_eq] at h
    rcases h with rfl | h
    · exact List.mem_cons_self
    · exact List.mem_cons_of_mem _ (termMembers_declared h)

theorem termMembers_distinct : ∀ {fs : List (String × Data)}, (fs.map Prod.fst).Nodup →
    keysDistinct (termMembers fs) = true
  | [], _ => rfl
  | (k, x) :: fs, h => by
    rw [List.map_cons, List.nodup_cons] at h
    have hk : declared k (termMembers fs) = false := by
      cases hc : declared k (termMembers fs) with
      | false => rfl
      | true => exact absurd (termMembers_declared hc) h.1
    simp only [termMembers, keysDistinct, hk, Bool.not_false, Bool.true_and]
    exact termMembers_distinct h.2

mutual
/-- A value as a term holds no meet and no key twice, so the fill
leaves it as it is. -/
theorem Data.term_filled : ∀ j : Data, j.wf = true → j.term.filled = j.term
  | .num _, _ => rfl
  | .str _, _ => rfl
  | .bool _, _ => rfl
  | .null, _ => rfl
  | .addr _, _ => rfl
  | .typed _ _, _ => rfl
  | .map fs, h => by
    simp only [Data.wf, Bool.and_eq_true, decide_eq_true_eq] at h
    simp only [Data.term, Val.filled, tmplSpread, termMembers_filled fs h.2,
      joinFields_distinct (seen := []) (termMembers_distinct h.1) (fun _ hc => by simp at hc)]
  | .list xs, h => by
    simp only [Data.wf] at h
    simp only [Data.term, Val.filled, tmplSpread, termElems_filled xs h]

theorem termMembers_filled : ∀ fs : List (String × Data), Data.wfMembers fs = true →
    filledFields (termMembers fs) = termMembers fs
  | [], _ => rfl
  | (_, x) :: fs, h => by
    simp only [Data.wfMembers, Bool.and_eq_true] at h
    simp only [termMembers, filledFields, Data.term_filled x h.1, termMembers_filled fs h.2]

theorem termElems_filled : ∀ xs : List Data, Data.wfAll xs = true → filledItems (termElems xs) = termElems xs
  | [], _ => rfl
  | x :: xs, h => by
    simp only [Data.wfAll, Bool.and_eq_true] at h
    simp only [termElems, filledItems, Data.term_filled x h.1, termElems_filled xs h.2]
end

/-- How a document reads: its term expanded and filled, with its
selections made and each key placed, the document standing at the top,
and the directives on its places read again (`Val.directed`), so that a
bare `close()` seals what a call makes at its place (ruling 121), and
one a call's template writes seals where the template lands. -/
def Decls.readR (ds : Decls) (S : Val) : Val := (resolveD ds none (some []) (ds.read S).filled).directed

/-- How a document reads with its keys as written: the root its paths
read, so that a key a path reaches reads where the path lands. -/
def Decls.readU (ds : Decls) (S : Val) : Val := (resolveD ds none none (ds.read S).filled).directed

mutual
/-- Whether a term in normal form holds a spread whose template has a
preference clash (`Val.tmplClash`), at any depth of members, elements,
arms, preferences, meets and riders. -/
def Val.spreadsClash : Val → Bool
  | .map fs spread _ => spreadsClashFields fs || tmplClashSpread spread
  | .list items spread _ => spreadsClashItems items || tmplClashSpread spread
  | .or arms => spreadsClashArms arms
  | .pref _ x => x.spreadsClash
  | .meet a b => a.spreadsClash || b.spreadsClash
  | .ride _ v _ => v.spreadsClash
  | .link v _ => v.spreadsClash
  | _ => false

def spreadsClashFields : List (String × Bool × Val) → Bool
  | [] => false
  | (_, _, v) :: fs => v.spreadsClash || spreadsClashFields fs

def spreadsClashItems : List Val → Bool
  | [] => false
  | v :: vs => v.spreadsClash || spreadsClashItems vs

def spreadsClashArms : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => a.spreadsClash || spreadsClashArms arms
end

/-- Whether a spread's template, as the document writes it in its
schema or in a body, holds a preference clash: read with no place, so
that a template that reads its member's key or a member beside it is
read too, which a reading at each member would leave unread where the
document holds no member (ruling 90). -/
def Decls.templatesClash (ds : Decls) (S : Val) : Bool :=
  ((normaliseD ds (ds.readU S)).staged ds).spreadsClash ||
    ds.any fun d => ((normaliseD ds (ds.readU d.2)).staged ds).spreadsClash

/-- How a document reads against data: the schema as read, its
recursive names expanded again for as many turns as the data holds
terms, met with the data, the data last, and read again, so that a call
whose arguments the data settles is made, and a rule set that names
itself walks a selection the data alone supplies as deep as the data
goes, past the turns the document's own expansion has. -/
def Decls.readJ (ds : Decls) (S : Val) (j : Data) : Val :=
  resolveD ds none (some []) (.meet (expandF ds j.term.size (ds.readR S)) j.term)

theorem mem_resolveFields {ds : Decls} {b : Option Val} {here : Option (List Step)} :
    ∀ {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val},
    (k, o, w) ∈ resolveFields ds b here fs → ∃ v, (k, o, v) ∈ fs ∧ w = resolveD ds b (stepped here (.seg (.key k))) v
  | [], _, _, _, h => nomatch h
  | (k', o', v') :: fs, k, o, w, h => by
    simp only [resolveFields, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨rfl, rfl, rfl⟩ | h
    · exact ⟨v', List.mem_cons_self, rfl⟩
    · obtain ⟨v, hv, rfl⟩ := mem_resolveFields h
      exact ⟨v, List.mem_cons_of_mem _ hv, rfl⟩

theorem mem_resolveElems {ds : Decls} {b : Option Val} {here : Option (List Step)} :
    ∀ {i : ℕ} {vs : List Val} {w : Val},
    w ∈ resolveElems ds b here i vs → ∃ v, v ∈ vs ∧ ∃ i', w = resolveD ds b (stepped here (.seg (.idx i'))) v
  | _, [], _, h => nomatch h
  | i, v' :: vs, w, h => by
    simp only [resolveElems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨v', List.mem_cons_self, i, rfl⟩
    · obtain ⟨v, hv, i', rfl⟩ := mem_resolveElems h
      exact ⟨v, List.mem_cons_of_mem _ hv, i', rfl⟩

theorem mem_resolveItems {ds : Decls} {b : Option Val} {here : Option (List Step)} : ∀ {vs : List Val} {w : Val},
    w ∈ resolveItems ds b here vs → ∃ v, v ∈ vs ∧ w = resolveD ds b here v :=
  Iff.mp (mem_mapItems rfl fun _ _ => rfl)

theorem resolveSpread_some {ds : Decls} {b : Option Val} {here : Option (List Step)} : ∀ {sp : Option Val} {w : Val},
    resolveSpread ds b here sp = some w → ∃ s, sp = some s ∧ w = resolveD ds b here s
  | none, _, h => nomatch h
  | some s, _, h => by simp only [resolveSpread, Option.some.injEq] at h; exact ⟨s, rfl, h.symm⟩

theorem mem_resolveArms {ds : Decls} {b : Option Val} {here : Option (List Step)} :
    ∀ {arms : List (ℕ × Val)} {p : ℕ × Val},
    p ∈ resolveArms ds b here arms → ∃ r a, (r, a) ∈ arms ∧ p ∈ ds.armStands r (resolveD ds b here a)
  | [], _, h => by simp [resolveArms] at h
  | (r, a) :: arms, p, h => by
    simp only [resolveArms, List.mem_append] at h
    rcases h with h | h
    · exact ⟨r, a, List.mem_cons_self, h⟩
    · obtain ⟨r', a', ha, he⟩ := mem_resolveArms h
      exact ⟨r', a', List.mem_cons_of_mem _ ha, he⟩

theorem mem_resolvePairs {ds : Decls} {b : Option Val} {here : Option (List Step)} :
    ∀ {ps : List (Val × Val)} {p r : Val},
    (p, r) ∈ resolvePairs ds b here ps → ∃ p₀ r₀, (p₀, r₀) ∈ ps ∧ p = resolveD ds b here p₀ ∧ r = resolveD ds b here r₀ :=
  Iff.mp (mem_mapPairs rfl fun _ _ _ => rfl)

theorem mem_resolveCovers {ds : Decls} {b : Option Val} {here : Option (List Step)} : ∀ {cs : List Cover} {c : Cover},
    c ∈ resolveCovers ds b here cs → ∃ c₀, c₀ ∈ cs ∧ c.1 = resolveSpread ds b here c₀.1 ∧
      c.2.1 = resolveSpread ds b here c₀.2.1 ∧ c.2.2 = resolveSpread ds b here c₀.2.2
  | [], _, h => nomatch h
  | (c₁, k₁, m₁) :: cs, c, h => by
    simp only [resolveCovers, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨(c₁, k₁, m₁), List.mem_cons_self, rfl, rfl, rfl⟩
    · obtain ⟨c₀, hc, h1, h2, h3⟩ := mem_resolveCovers h
      exact ⟨c₀, List.mem_cons_of_mem _ hc, h1, h2, h3⟩

/-- A key placed at a position is one the checker can read. -/
theorem keyUpAt_checkableA (pos : List Step) (n : ℤ) : (keyUpAt pos n).CheckableA := by
  unfold keyUpAt
  split
  · exact .lit
  · split
    · exact .lit
    · split
      · exact .key
      · exact .keyUp
    · exact .lit

/-- The selection a literal makes is one of its arms' results, its
default, or `nil`, each of which the checker can read. -/
theorem selectArm_checkableA {ds : Decls} {x : Data} {d : Option Val} :
    ∀ {arms : List (Val × Val)}, (∀ p r, (p, r) ∈ arms → r.CheckableA) →
      (∀ e, d = some e → e.CheckableA) → (selectArm ds x arms d).CheckableA
  | [], _, hd => by
    simp only [selectArm]
    cases d with
    | none => exact .nil
    | some e => exact hd e rfl
  | (p, r) :: arms, hr, hd => by
    simp only [selectArm]
    split
    · exact hr p r List.mem_cons_self
    · exact selectArm_checkableA (fun p' r' hm => hr p' r' (List.mem_cons_of_mem _ hm)) hd

/-- Making a term's selections keeps it a term the checker can read: a
`match` on a literal is the arm it selects, and one on a key, which no
value settles, stays. -/
theorem mem_armsValues : ∀ {arms : List (ℕ × Val)} {x : Val},
    x ∈ armsValues arms → ∃ r a, (r, a) ∈ arms ∧ x ∈ a.armValues
  | [], _, h => by simp only [armsValues, List.not_mem_nil] at h
  | (r, a) :: arms, x, h => by
    simp only [armsValues, List.mem_append] at h
    rcases h with h | h
    · split at h
      · exact absurd h List.not_mem_nil
      · exact ⟨r, a, List.mem_cons_self, h⟩
    · obtain ⟨r', b, hb, hx⟩ := mem_armsValues h
      exact ⟨r', b, List.mem_cons_of_mem _ hb, hx⟩

theorem Val.armValues_checkableA {v : Val} (h : v.CheckableA) :
    v.CheckableA → ∀ x, x ∈ v.armValues → x.CheckableA := by
  induction h with
  | @or arms ha iha =>
    intro _ x hx
    obtain ⟨r, a, hm, hxa⟩ := mem_armsValues (by simpa only [Val.armValues] using hx)
    exact iha r a hm (ha r a hm) x hxa
  | _ =>
    intro h0 x hx
    simp only [Val.armValues, List.mem_singleton] at hx
    rw [hx]; exact h0

theorem Val.oneValue_checkableA {v : Val} (h : v.CheckableA) : v.oneValue.CheckableA := by
  unfold Val.oneValue
  split
  · rename_i arms
    split
    · rename_i a others heq
      split
      · cases h with
        | or ha =>
          obtain ⟨r, x, hm, hx⟩ :=
            mem_armsValues (show a ∈ armsValues arms by rw [heq]; exact List.mem_cons_self)
          exact Val.armValues_checkableA (ha r x hm) (ha r x hm) a hx
      · exact h
    · exact h
  · exact h

theorem Val.unwrap_checkableA : ∀ {v : Val}, v.CheckableA → v.unwrap.CheckableA
  | .ride _ v _, .ride h => show v.unwrap.CheckableA from Val.unwrap_checkableA h
  | .link v _, .link h _ => show v.unwrap.CheckableA from Val.unwrap_checkableA h
  | .pref _ x, .pref h => show x.unwrap.CheckableA from Val.unwrap_checkableA h
  | .integer, h | .float, h | .biginteger, h | .bigdecimal, h | .number, h | .string, h
  | .anyString, h | .boolean, h | .mapKind, h | .listKind, h | .pathKind, h | .typedKind _, h
  | .lit _, h | .addr _, h | .min _, h
  | .max _, h | .above _, h | .beneath _, h | .neq _, h | .mulof _, h | .len _, h
  | .unique _, h | .re _, h | .format _, h | .grammar _, h | .any, h | .absent, h | .nil, h
  | .nothing, h
  | .map _ _ _, h | .list _ _ _, h | .or _, h | .meet _ _, h | .alias _, h | .path _, h | .nof _ _, h
  | .must _ _, h | .when _ _ _, h | .contains _ _, h | .rest _ _, h | .select _ _ _, h
  | .filter _ _, h | .key, h | .keyUp _, h | .call _ _, h | .hole, h => h

theorem Val.operand_checkableA {v : Val} (h : v.CheckableA) : v.operand.CheckableA :=
  Val.unwrap_checkableA (Val.oneValue_checkableA (Val.unwrap_checkableA h))

theorem Val.checkableA_unride {v : Val} (h : v.CheckableA) : v.unride.CheckableA := by
  induction v using Val.unride.induct with
  | case1 k v r ih => cases h with | ride h => exact ih h
  | case2 v t ih => cases h with | link h _ => exact ih h
  | case3 v h1 h2 => rw [Val.unride.eq_3 v h1 h2]; exact h

theorem Val.checkableA_bag {v : Val} (h : v.CheckableA) : v.bag.CheckableA := by
  induction v using Val.bag.induct with
  | case1 k v r ih => cases h with | ride h => exact ih h
  | case2 v t ih => cases h with | link h _ => exact ih h
  | case3 a b hk ih => cases h with | meet ha hb => rw [Val.bag, if_pos hk]; exact ih hb
  | case4 a b hk hk' ih => cases h with | meet ha hb => rw [Val.bag, if_neg hk, if_pos hk']; exact ih ha
  | case5 a b hk hk' => rw [Val.bag, if_neg hk, if_neg hk']; exact h
  | case6 v h1 h2 h3 => rw [Val.bag.eq_4 v h1 h2 h3]; exact h

/-- What an `Option` `mapM` makes holds what each of its results holds. -/
theorem mapM_some_forall {α β : Type} {f : α → Option β} {P : β → Prop} :
    ∀ {l : List α} {ys : List β}, (∀ x, x ∈ l → ∀ y, f x = some y → P y) →
      l.mapM f = some ys → ∀ y, y ∈ ys → P y
  | [], ys, _, h => by
    simp only [List.mapM_nil] at h
    cases h
    simp
  | x :: l, ys, hf, h => by
    simp only [List.mapM_cons] at h
    cases hx : f x with
    | none => simp [hx] at h
    | some y =>
      cases hl : l.mapM f with
      | none => simp [hx, hl] at h
      | some ys' =>
        simp [hx, hl] at h
        subst h
        intro z hz
        rcases List.mem_cons.mp hz with rfl | hz
        · exact hf x List.mem_cons_self z hx
        · exact mapM_some_forall (fun x' hx' => hf x' (List.mem_cons_of_mem _ hx')) hl z hz

/-- The members a fold reads in a bag the checker can read are ones it
can read. -/
theorem Val.settledArm_checkableA : ∀ {v : Val}, v.CheckableA → v.settledArm.CheckableA
  | .ride _ _ _, h => by
    cases h with | ride hv => exact .ride (Val.settledArm_checkableA hv)
  | .link _ _, h => by
    cases h with | link hv ht => exact .link (Val.settledArm_checkableA hv) ht
  | .or ((0, _) :: _), h => by
    cases h with | or ha => exact ha 0 _ List.mem_cons_self
  | .or [], h | .or ((_ + 1, _) :: _), h => h
  | .integer, h | .float, h | .biginteger, h | .bigdecimal, h | .number, h | .string, h | .anyString, h
  | .boolean, h | .mapKind, h | .listKind, h | .pathKind, h | .typedKind _, h | .lit _, h | .min _, h
  | .max _, h | .above _, h | .beneath _, h | .neq _, h | .mulof _, h | .len _, h | .unique _, h
  | .re _, h | .format _, h | .grammar _, h | .any, h | .nil, h | .absent, h | .nothing, h
  | .map _ _ _, h | .list _ _ _, h | .pref _ _, h | .meet _ _, h | .alias _, h | .path _, h
  | .addr _, h | .nof _ _, h | .must _ _, h | .when _ _ _, h | .contains _ _, h | .rest _ _, h
  | .select _ _ _, h | .filter _ _, h | .key, h | .keyUp _, h | .hole, h | .call _ _, h => h

theorem Val.armRead_checkableA {w : Val} (h : w.CheckableA) : w.armRead.CheckableA := by
  unfold Val.armRead
  split
  · exact Val.settledArm_checkableA h
  · exact h

theorem Decls.memberNF_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {m : Val}
    (h : m.CheckableA) : (ds.memberNF m).CheckableA :=
  Val.armRead_checkableA (normaliseD_checkableA hd h)

theorem Val.members_checkableA {ds : Decls} :
    ∀ {lifted : Bool} {v : Val} {ms : List Val}, v.CheckableA → v.members ds lifted = some ms →
      ∀ m, m ∈ ms → m.CheckableA
  | _, .ride _ _ _, _, .ride h, hm => Val.members_checkableA h hm
  | _, .link _ _, _, .link h _, hm => Val.members_checkableA h hm
  | _, .list _ _ _, _, .list hi _, hm => by
    simp only [Val.members, Option.some.injEq] at hm
    exact hm ▸ hi
  | _, .map _ _ _, _, .map hf _, hm => by
    simp only [Val.members, Option.some.injEq] at hm
    subst hm
    intro m hm
    obtain ⟨x, hx, hxm⟩ := List.mem_filterMap.mp hm
    split at hxm
    · cases hxm
    · obtain rfl := Option.some.inj hxm
      exact hf x.1 x.2.1 x.2.2 (List.mem_mergeSort.mp hx)
  | _, .meet _ _, _, .meet ha hb, hm => by
    simp only [Val.members] at hm
    split at hm
    · exact Val.members_checkableA hb hm
    · split at hm
      · exact Val.members_checkableA ha hm
      · cases hm
  | _, .integer, _, _, hm | _, .float, _, _, hm | _, .biginteger, _, _, hm
  | _, .bigdecimal, _, _, hm | _, .number, _, _, hm | _, .string, _, _, hm
  | _, .anyString, _, _, hm | _, .boolean, _, _, hm | _, .mapKind, _, _, hm
  | _, .listKind, _, _, hm | _, .pathKind, _, _, hm | _, .lit _, _, _, hm | _, .addr _, _, _, hm
  | _, .min _, _, _, hm | _, .max _, _, _, hm
  | _, .above _, _, _, hm | _, .beneath _, _, _, hm | _, .neq _, _, _, hm
  | _, .mulof _, _, _, hm | _, .len _, _, _, hm | _, .unique _, _, _, hm | _, .re _, _, _, hm
  | _, .format _, _, _, hm | _, .grammar _, _, _, hm | _, .any, _, _, hm | _, .nil, _, _, hm
  | _, .or _, _, _, hm
  | _, .pref _ _, _, _, hm | _, .alias _, _, _, hm
  | _, .path _, _, _, hm | _, .nof _ _, _, _, hm | _, .must _ _, _, _, hm
  | _, .when _ _ _, _, _, hm | _, .contains _ _, _, _, hm | _, .rest _ _, _, _, hm
  | _, .select _ _ _, _, _, hm | _, .filter _ _, _, _, hm | _, .key, _, _, hm
  | _, .keyUp _, _, _, hm | _, .call _ _, _, _, hm => by simp [Val.members] at hm

/-- The term at a reference into a node the checker can read is one it
can read. -/
theorem Val.fieldAt_checkableA : ∀ (p : List Seg) {v w : Val}, v.CheckableA → v.fieldAt p = some w →
    w.CheckableA
  | [], _, _, hv, h => by
    simp only [Val.fieldAt, Option.some.injEq] at h
    exact h ▸ hv
  | .key k :: p, v, w, hv, h => by
    have hu := Val.checkableA_unride hv
    simp only [Val.fieldAt] at h
    split at h
    · rename_i fs _ _ hm
      rw [hm] at hu
      cases hu with
      | map hf _ =>
        split at h
        · rename_i f hfind
          exact Val.fieldAt_checkableA p (hf f.1 f.2.1 f.2.2 (List.mem_of_find?_eq_some hfind)) h
        · exact absurd h (by simp)
    · exact absurd h (by simp)
  | .idx i :: p, v, w, hv, h => by
    have hu := Val.checkableA_unride hv
    simp only [Val.fieldAt] at h
    split at h
    · rename_i items _ _ hm
      rw [hm] at hu
      cases hu with
      | list hi _ =>
        split at h
        · rename_i x hx
          exact Val.fieldAt_checkableA p (hi x (List.mem_of_getElem? hx)) h
        · exact absurd h (by simp)
    · rename_i fs _ _ hm
      rw [hm] at hu
      cases hu with
      | map hf _ =>
        split at h
        · rename_i f hfind
          exact Val.fieldAt_checkableA p (hf f.1 f.2.1 f.2.2 (List.mem_of_find?_eq_some hfind)) h
        · exact absurd h (by simp)
    · exact absurd h (by simp)
  | .var _ :: _, _, _, _, h => by simp [Val.fieldAt] at h
  | .up _ :: _, _, _, _, h => by simp [Val.fieldAt] at h
  | .node :: _, _, _, _, h => by simp [Val.fieldAt] at h
  | .own _ :: _, _, _, _, h => by simp [Val.fieldAt] at h
  | .lands _ :: _, _, _, _, h => by simp [Val.fieldAt] at h
  | .global :: _, _, _, _, h => by simp [Val.fieldAt] at h

/-- A path read for a node the checker can read is a term it can read. -/
theorem Val.outers_checkableA {b : Option Val} (hb : ∀ m, b = some m → m.CheckableA) :
    ∀ v, v ∈ Val.outers b → v.CheckableA := by
  intro v hv
  unfold Val.outers at hv
  split at hv
  · rename_i ms
    cases hb _ rfl with
    | call h => exact h v hv
  · rename_i w _
    rw [List.mem_singleton.mp hv]; exact hb w rfl
  · cases hv

theorem Val.bindIn_checkableA {b : Option Val} (hb : ∀ m, b = some m → m.CheckableA) {m : Val}
    (hm : m.CheckableA) : (Val.bindIn b m).CheckableA :=
  .call fun a ha => (List.mem_cons.mp ha).elim (fun h => h ▸ hm) (Val.outers_checkableA hb a)

theorem Val.bound_checkableA {m : Val} (hm : m.CheckableA) : m.bound.CheckableA := by
  unfold Val.bound
  split
  · cases hm with
    | call h => exact h _ List.mem_cons_self
  · exact hm

theorem Val.mapBound_checkableA {b : Option Val} (hb : ∀ m, b = some m → m.CheckableA) :
    ∀ m, b.map Val.bound = some m → m.CheckableA := by
  intro m hm
  obtain ⟨w, hw, rfl⟩ := Option.map_eq_some_iff.mp hm
  exact Val.bound_checkableA (hb w hw)

theorem indexLit_checkableA (i : ℕ) : (indexLit i).CheckableA := by
  unfold indexLit; split
  · exact .lit
  · exact .nothing

theorem indexAt_checkableA (pos : List Step) {args : List Val} (h : ∀ a, a ∈ args → a.CheckableA) :
    (indexAt pos args).CheckableA := by
  unfold indexAt
  split
  · exact .nil
  · split
    · exact indexLit_checkableA _
    · exact .call h
    · exact .nil

theorem indexIn_checkableA (pos : List Step) {args : List Val} (h : ∀ a, a ∈ args → a.CheckableA) :
    (indexIn pos args).CheckableA := by
  unfold indexIn
  split
  · exact .nil
  · split <;> first | exact indexLit_checkableA _ | exact .call h | exact .nil
theorem indexHere_checkableA {here : Option (List Step)} {f : Fn} {args : List Val}
    (h : ∀ a, a ∈ args → a.CheckableA) : (indexHere here f args).CheckableA := by
  unfold indexHere
  split
  · exact indexAt_checkableA _ h
  · exact .call h

theorem outerOf_checkableA {b : Option Val} (hb : ∀ m, b = some m → m.CheckableA) {f : Fn}
    {args : List Val} (h : ∀ a, a ∈ args → a.CheckableA) : (outerOf b f args).CheckableA := by
  unfold outerOf
  split
  · rename_i n _
    cases ho : (Val.outers b)[n]? with
    | none => exact .call h
    | some w => exact Val.outers_checkableA hb w (List.mem_of_getElem? ho)
  · exact .nil

theorem nodeRef_checkableA {b : Option Val} (hb : ∀ m, b = some m → m.CheckableA) :
    ∀ p, (nodeRef b p).CheckableA
  | .node :: p => by
    cases b with
    | none => exact .path
    | some m =>
      show ((m.fieldAt p).getD (.path (.node :: p))).CheckableA
      cases h : m.fieldAt p with
      | none => exact .path
      | some w => exact Val.fieldAt_checkableA p (hb m rfl) h
  | [] => by exact .path
  | .key _ :: _ => by exact .path
  | .idx _ :: _ => by exact .path
  | .var _ :: _ => by exact .path
  | .up _ :: _ => by exact .path
  | .own _ :: _ => by exact .path
  | .lands _ :: _ => by exact .path
  | .global :: _ => by exact .path

/-- A template the checker can read has a body it can read. -/
theorem emitRule_checkableA {t : Val} {r : Val × Val} (ht : t.CheckableA) (h : emitRule t = some r) :
    r.2.CheckableA := by
  unfold emitRule at h
  split at h
  · rename_i fs spread closed
    cases ht with
    | map hf _ =>
      cases hm : fieldsMeet fs "match" with
      | none => simp [hm] at h
      | some mt =>
        cases hb : fieldsMeet fs "body" with
        | none => simp [hm, hb] at h
        | some bd =>
          simp only [hm, hb, Option.some.injEq] at h
          subst h
          exact fieldsMeet_checkableA hf hb
  · exact absurd h (by simp)

/-- The templates of a table the checker can read are terms it can read. -/
theorem emitTable_checkableA {T : Val} (hT : T.CheckableA) : ∀ t, t ∈ emitTable T → t.CheckableA := by
  intro t ht
  cases T with
  | list items spread closed =>
    cases hT with
    | list hi _ => exact hi t ht
  | _ => exact (List.mem_singleton.mp ht) ▸ hT

/-- The pieces an element the checker can read makes are terms it can
read. -/
theorem emitSpliceF_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) :
    ∀ (n : ℕ) (e : Val), e.CheckableA → ∀ w, w ∈ emitSpliceF ds n e → w.CheckableA
  | 0, e, he, w, hw => by
    simp only [emitSpliceF, List.mem_cons, List.mem_nil_iff, or_false] at hw
    exact hw ▸ he
  | n + 1, e, he, w, hw => by
    have hn := normaliseD_checkableA hd he
    simp only [emitSpliceF] at hw
    split at hw
    · rename_i heq
      rw [heq] at hn
      cases hn with
      | list hi _ =>
        obtain ⟨x, hx, hwx⟩ := List.mem_flatMap.mp hw
        exact emitSpliceF_checkableA hd n x (hi x hx) w hwx
    · rename_i heq
      rw [heq] at hn
      cases hn with
      | ride hv =>
        cases hv with
        | list hi _ =>
          obtain ⟨x, hx, hwx⟩ := List.mem_flatMap.mp hw
          exact emitSpliceF_checkableA hd n x (hi x hx) w hwx
    · simp only [List.mem_cons, List.mem_nil_iff, or_false] at hw
      exact hw ▸ he

/-- The pieces a body the checker can read makes are terms it can read. -/
theorem emitBody_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {b : Val} {ps : List Val}
    (hb : b.CheckableA) (h : emitBody ds b = some ps) : ∀ w, w ∈ ps → w.CheckableA := by
  cases b with
  | list items spread closed =>
    cases hb with
    | list hi _ =>
      simp only [emitBody] at h
      split at h
      · exact absurd h (by simp)
      split at h
      · exact absurd h (by simp)
      simp only [Option.some.injEq] at h
      subst h
      intro w hw
      obtain ⟨e, he, hwe⟩ := List.mem_flatMap.mp hw
      exact emitSpliceF_checkableA hd _ e (hi e he) w hwe
  | _ => simp [emitBody] at h

/-- The pieces a template the checker can read makes of a node, its body
read at no position, are terms it can read. -/
theorem emitRuleBody_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {t : Val}
    {qs : List Val} (ht : t.CheckableA)
    (h : ((emitRule t).bind fun r => emitBody ds r.2).map Sum.inr = some (Sum.inr qs : ℕ ⊕ List Val)) :
    ∀ w, w ∈ qs → w.CheckableA := by
  cases hr : emitRule t with
  | none => rw [hr] at h; exact absurd h (by simp)
  | some r =>
    rw [hr] at h
    obtain ⟨x, hx, hxq⟩ := Option.map_eq_some_iff.mp h
    obtain rfl := Sum.inr.inj hxq
    exact emitBody_checkableA hd (emitRule_checkableA ht hr) hx

/-- The pieces a table the checker can read, its bodies read for a node
at no position, makes of the node where a reference or a call made the
template are terms it can read. -/
theorem emitPlan_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {m tW tB tM : Val}
    {qs : List Val} (hT : tM.CheckableA) (h : emitPlan ds m tW tB tM = some (.inr qs)) :
    ∀ w, w ∈ qs → w.CheckableA := by
  unfold emitPlan at h
  split at h
  · split at h
    · rename_i p hp
      have hmem := List.of_mem_zip (List.of_mem_zip (List.mem_of_getElem? hp)).2
      have hM := emitTable_checkableA hT p.2.2 hmem.2
      split at h
      · exact absurd h (by simp)
      · split at h
        · split at h
          · exact absurd h (by simp)
          · exact emitRuleBody_checkableA hd hM h
        · exact emitRuleBody_checkableA hd hM h
    · exact absurd h (by simp)
  · exact absurd h (by simp)

/-- That a term reads, for whatever node and wherever it stands, as a
term the checker can read. -/
abbrev ResolvesA (ds : Decls) (v : Val) : Prop :=
  ∀ {b : Option Val} {here : Option (List Step)}, (∀ m, b = some m → m.CheckableA) →
    (resolveD ds b here v).CheckableA

/-- That the pieces a term makes, read in an `emit` as a table or as a
body, for a node the checker can read, are terms it can read. -/
abbrev EmitsA (ds : Decls) (v : Val) : Prop :=
  ∀ (m : Val) (here : Option (List Step)) (c k : ℕ) (qs : List Val), m.CheckableA →
    (emitTableD ds m here c k v = some qs ∨ emitBodyD ds m here c v = some qs) →
      ∀ w, w ∈ qs → w.CheckableA

/-- The pieces a body's elements make, each read where it lands, are
terms the checker can read where each element reads as one. -/
theorem emitElemsD_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {m : Val}
    (hm : m.CheckableA) {here : Option (List Step)} :
    ∀ {items : List Val} {c : ℕ} {qs : List Val}, (∀ e, e ∈ items → ResolvesA ds e) →
      emitElemsD ds m here c items = some qs → ∀ w, w ∈ qs → w.CheckableA
  | [], _, qs, _, h => by
    rw [emitElemsD.eq_1, Option.some.injEq] at h
    subst h
    intro w hw
    exact absurd hw List.not_mem_nil
  | e :: es, c, qs, hr, h => by
    have he : (resolveD ds (some m) (stepped here (.seg (.idx c))) e).CheckableA :=
      hr e List.mem_cons_self fun m' hm' => by
        obtain rfl := Option.some.inj hm'
        exact hm
    have hes : ∀ e', e' ∈ es → ResolvesA ds e' := fun e' h' => hr e' (List.mem_cons_of_mem _ h')
    rw [emitElemsD.eq_2] at h
    split at h
    · exact emitElemsD_checkableA hd hm hes h
    split at h
    · exact absurd h (by simp)
    · obtain ⟨x, hx, rfl⟩ := Option.map_eq_some_iff.mp h
      intro w hw
      rcases List.mem_append.mp hw with hw | hw
      · exact emitSpliceF_checkableA hd _ _ he w hw
      · exact emitElemsD_checkableA hd hm hes hx w hw

/-- The pieces a template's `body` makes are terms the checker can read
where each member's value reads its pieces as such. -/
theorem emitFieldsD_checkableA {ds : Decls} {m : Val} (hm : m.CheckableA) {here : Option (List Step)}
    {c : ℕ} :
    ∀ {fs : List (String × Bool × Val)} {qs : List Val}, (∀ k o v, (k, o, v) ∈ fs → EmitsA ds v) →
      emitFieldsD ds m here c fs = some qs → ∀ w, w ∈ qs → w.CheckableA
  | [], qs, _, h => by
    rw [emitFieldsD.eq_1] at h
    exact absurd h (by simp)
  | (k, o, v) :: fs, qs, hf, h => by
    have hfs : ∀ k' o' v', (k', o', v') ∈ fs → EmitsA ds v' :=
      fun k' o' v' h' => hf k' o' v' (List.mem_cons_of_mem _ h')
    rw [emitFieldsD.eq_2] at h
    split at h
    · exact hf k o v List.mem_cons_self m here c 0 qs hm (.inr h)
    · exact emitFieldsD_checkableA hm hfs h

/-- The pieces the `k`th template of a table makes are terms the checker
can read where each template reads its pieces as such. -/
theorem emitPickD_checkableA {ds : Decls} {m : Val} (hm : m.CheckableA) {here : Option (List Step)}
    {c : ℕ} :
    ∀ {k : ℕ} {rs : List Val} {qs : List Val}, (∀ r, r ∈ rs → EmitsA ds r) →
      emitPickD ds m here c k rs = some qs → ∀ w, w ∈ qs → w.CheckableA
  | _, [], qs, _, h => by
    rw [emitPickD.eq_1] at h
    exact absurd h (by simp)
  | 0, r :: rs, qs, hr, h => by
    rw [emitPickD.eq_2, emitTmplD.eq_def] at h
    split at h
    · rename_i fs sp cl
      exact hr (.map fs sp cl) List.mem_cons_self m here c 0 qs hm (.inl (by rw [emitTableD.eq_2]; exact h))
    · exact absurd h (by simp)
  | k + 1, r :: rs, qs, hr, h => by
    rw [emitPickD.eq_3] at h
    exact emitPickD_checkableA hm (fun r' h' => hr r' (List.mem_cons_of_mem _ h')) h

/-- The members `pack` reads in a bag the checker can read are ones it
can read. -/
theorem Val.keyedMembers_checkableA {ds : Decls} :
    ∀ {lifted : Bool} {v : Val} {ms : List (String × Val)}, v.CheckableA →
      v.keyedMembers ds lifted = some ms → ∀ m, m ∈ ms → m.2.CheckableA
  | _, .ride _ _ _, _, .ride h, hm => Val.keyedMembers_checkableA h hm
  | _, .link _ _, _, .link h _, hm => Val.keyedMembers_checkableA h hm
  | _, .list _ _ _, _, .list hi _, hm => by
    simp only [Val.keyedMembers] at hm
    intro m hm'
    refine mapM_some_forall (P := fun p : String × Val => p.2.CheckableA)
      (fun x hx y hy => ?_) hm m hm'
    simp only [Option.map_eq_some_iff] at hy
    obtain ⟨_, -, rfl⟩ := hy
    exact hi x hx
  | _, .map _ _ _, _, .map hf _, hm => by
    simp only [Val.keyedMembers, Option.some.injEq] at hm
    subst hm
    intro m hm
    obtain ⟨x, hx, hxm⟩ := List.mem_filterMap.mp hm
    split at hxm
    · cases hxm
    · obtain rfl := Option.some.inj hxm
      exact hf x.1 x.2.1 x.2.2 (List.mem_mergeSort.mp hx)
  | _, .meet _ _, _, .meet ha hb, hm => by
    simp only [Val.keyedMembers] at hm
    split at hm
    · exact Val.keyedMembers_checkableA hb hm
    · split at hm
      · exact Val.keyedMembers_checkableA ha hm
      · cases hm
  | _, .integer, _, _, hm | _, .float, _, _, hm | _, .biginteger, _, _, hm
  | _, .bigdecimal, _, _, hm | _, .number, _, _, hm | _, .string, _, _, hm
  | _, .anyString, _, _, hm | _, .boolean, _, _, hm | _, .mapKind, _, _, hm
  | _, .listKind, _, _, hm | _, .pathKind, _, _, hm | _, .lit _, _, _, hm | _, .addr _, _, _, hm
  | _, .min _, _, _, hm | _, .max _, _, _, hm
  | _, .above _, _, _, hm | _, .beneath _, _, _, hm | _, .neq _, _, _, hm
  | _, .mulof _, _, _, hm | _, .len _, _, _, hm | _, .unique _, _, _, hm | _, .re _, _, _, hm
  | _, .format _, _, _, hm | _, .grammar _, _, _, hm | _, .any, _, _, hm | _, .nil, _, _, hm
  | _, .or _, _, _, hm
  | _, .pref _ _, _, _, hm | _, .alias _, _, _, hm
  | _, .path _, _, _, hm | _, .nof _ _, _, _, hm | _, .must _ _, _, _, hm
  | _, .when _ _ _, _, _, hm | _, .contains _ _, _, _, hm | _, .rest _ _, _, _, hm
  | _, .select _ _ _, _, _, hm | _, .filter _ _, _, _, hm | _, .key, _, _, hm
  | _, .keyUp _, _, _, hm | _, .call _ _, _, _, hm => by simp [Val.keyedMembers] at hm

theorem Val.segMembers_checkableA {ds : Decls} :
    ∀ {lifted : Bool} {v : Val} {ms : List (Seg × Val)}, v.CheckableA →
      v.segMembers ds lifted = some ms → ∀ m, m ∈ ms → m.2.CheckableA
  | _, .ride _ _ _, _, .ride h, hm => Val.segMembers_checkableA h hm
  | _, .link _ _, _, .link h _, hm => Val.segMembers_checkableA h hm
  | _, .list _ _ _, _, .list hi _, hm => by
    simp only [Val.segMembers, Option.some.injEq] at hm
    subst hm
    intro m hm
    obtain ⟨p, hp, rfl⟩ := List.mem_map.mp hm
    exact hi p.2 (List.of_mem_zip hp).2
  | _, .map _ _ _, _, hv@(.map _ _), hm => by
    simp only [Val.segMembers, Option.map_eq_some_iff] at hm
    obtain ⟨ks, hks, rfl⟩ := hm
    intro m hm
    obtain ⟨p, hp, rfl⟩ := List.mem_map.mp hm
    exact Val.keyedMembers_checkableA hv hks p hp
  | _, .integer, _, _, hm | _, .float, _, _, hm | _, .biginteger, _, _, hm
  | _, .bigdecimal, _, _, hm | _, .number, _, _, hm | _, .string, _, _, hm
  | _, .anyString, _, _, hm | _, .boolean, _, _, hm | _, .mapKind, _, _, hm
  | _, .listKind, _, _, hm | _, .pathKind, _, _, hm | _, .lit _, _, _, hm | _, .addr _, _, _, hm
  | _, .min _, _, _, hm | _, .max _, _, _, hm
  | _, .above _, _, _, hm | _, .beneath _, _, _, hm | _, .neq _, _, _, hm
  | _, .mulof _, _, _, hm | _, .len _, _, _, hm | _, .unique _, _, _, hm | _, .re _, _, _, hm
  | _, .format _, _, _, hm | _, .grammar _, _, _, hm | _, .any, _, _, hm | _, .nil, _, _, hm
  | _, .or _, _, _, hm
  | _, .pref _ _, _, _, hm | _, .meet _ _, _, _, hm | _, .alias _, _, _, hm
  | _, .path _, _, _, hm | _, .nof _ _, _, _, hm | _, .must _ _, _, _, hm
  | _, .when _ _ _, _, _, hm | _, .contains _ _, _, _, hm | _, .rest _ _, _, _, hm
  | _, .select _ _ _, _, _, hm | _, .filter _ _, _, _, hm | _, .key, _, _, hm
  | _, .keyUp _, _, _, hm | _, .call _ _, _, _, hm => by simp [Val.segMembers] at hm

/-- Pairs whose values the checker can read keep values it can read when
a repeated key's values are met. -/
theorem mergeKey_checkableA {acc : List (String × Val)} {m : String × Val}
    (ha : ∀ a ∈ acc, a.2.CheckableA) (hm : m.2.CheckableA) : ∀ x ∈ mergeKey acc m, x.2.CheckableA := by
  intro x hx
  unfold mergeKey at hx
  split at hx
  · obtain ⟨a, ha', rfl⟩ := List.mem_map.mp hx
    split
    · exact .meet (ha a ha') hm
    · exact ha a ha'
  · rcases List.mem_append.mp hx with h | h
    · exact ha x h
    · rw [List.mem_singleton.mp h]; exact hm

theorem mergeKeys_checkableA : ∀ {acc ms : List (String × Val)}, (∀ a ∈ acc, a.2.CheckableA) →
    (∀ m ∈ ms, m.2.CheckableA) → ∀ x ∈ mergeKeys acc ms, x.2.CheckableA
  | _, [], ha, _ => ha
  | acc, m :: ms, ha, hm => mergeKeys_checkableA (acc := mergeKey acc m) (ms := ms)
      (mergeKey_checkableA ha (hm m List.mem_cons_self)) (fun m' h => hm m' (List.mem_cons_of_mem _ h))

/-- What a projector reads in a member the checker can read is one it
can read. -/
theorem Val.project?_checkableA {m w : Val} {p : String ⊕ ℤ} (h : m.CheckableA)
    (hp : m.project? p = some w) : w.CheckableA := by
  have hu := Val.checkableA_unride h
  unfold Val.project? at hp
  split at hp
  · rename_i fs _ _ hm
    rw [hm] at hu
    cases hu with
    | map hf _ =>
      obtain ⟨f, hf', rfl⟩ := Option.map_eq_some_iff.mp hp
      exact hf f.1 f.2.1 f.2.2 (List.mem_of_find?_eq_some hf')
  · rename_i items _ _ hm
    rw [hm] at hu
    split at hp
    · split at hp
      · cases hu with
        | list hi _ => exact hi w (List.mem_of_getElem? hp)
      · cases hp
    · cases hp
  · cases hp

theorem pickOf_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {b k v : Val}
    (hb : b.CheckableA) (h : pickOf ds b k = .made v) : v.CheckableA := by
  unfold pickOf at h
  split at h
  · cases h
  · rename_i ms p _ hms _
    split at h
    · rename_i vs hvs
      obtain rfl := (Made.made.injEq _ _).mp h
      refine .list (fun w hw => ?_) (fun _ hs => absurd hs (by simp))
      refine mapM_some_forall (fun m hm w' hw' => ?_) hvs w hw
      obtain ⟨m₀, hm₀, rfl⟩ := List.mem_map.mp hm
      exact Val.project?_checkableA (Decls.memberNF_checkableA hd
        (Val.members_checkableA (normaliseD_checkableA hd hb) hms m₀ hm₀)) hw'
    · cases h
  · cases h

theorem caseOf_checkableA {ds : Decls} {up : Bool} {s v : Val} {start len : Option Val}
    (h : caseOf ds up s start len = .made v) : v.CheckableA := by
  unfold caseOf at h
  split at h
  · obtain rfl := (Made.made.injEq _ _).mp h
    exact .lit
  · split at h
    · simp only [Option.map] at h
      split at h <;> simp at h
      subst h
      exact .lit
    · cases h
  · cases h

theorem translateOf_checkableA {ds : Decls} {s fr v : Val} {to : Option Val}
    (h : translateOf ds s fr to = .made v) : v.CheckableA := by
  unfold translateOf at h
  split at h
  · obtain rfl := (Made.made.injEq _ _).mp h
    exact .lit
  · cases h

theorem escOf_checkableA {ds : Decls} {enc : Bool} {s v : Val} {var : Option Val}
    (h : escOf ds enc s var = .made v) : v.CheckableA := by
  unfold escOf at h
  split at h
  · split at h
    · obtain rfl := (Made.made.injEq _ _).mp h
      exact .lit
    · simp only [Option.map] at h
      split at h <;> simp at h
      subst h
      exact .lit
  · cases h

theorem encodeOf_checkableA {ds : Decls} {enc : Bool} {s n v : Val}
    (h : encodeOf ds enc s n = .made v) : v.CheckableA := by
  unfold encodeOf at h
  split at h
  · split at h
    · simp only [Option.map] at h
      split at h <;> simp at h
      subst h
      exact .lit
    · split at h
      · simp only [Option.map] at h
        split at h <;> simp at h
        subst h
        exact .lit
      · cases h
  · cases h

theorem Decls.atData_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {d : Val}
    (h : d.CheckableA) : (ds.atData d).1.CheckableA := by
  unfold Decls.atData
  split
  · rename_i n
    split
    · exact normaliseD_checkableA hd h
    · rename_i v vs hbs
      have hall : ∀ w, w ∈ v :: vs → w.CheckableA := by
        intro w hw
        rw [← hbs] at hw
        simp only [Decls.bodies, List.mem_map, List.mem_filter] at hw
        obtain ⟨e, ⟨he, -⟩, rfl⟩ := hw
        exact hd e he
      have : ∀ (vs : List Val) (v : Val), v.CheckableA → (∀ w, w ∈ vs → w.CheckableA) →
          (vs.foldl Val.meet v).CheckableA := by
        intro vs
        induction vs with
        | nil => intro v hv _; exact hv
        | cons w vs ih =>
          intro v hv hws
          exact ih (.meet v w) (.meet hv (hws w (List.mem_cons_self)))
            (fun w' hw' => hws w' (List.mem_cons_of_mem _ hw'))
      exact normaliseD_checkableA hd (Val.checkableA_unident
        (this vs v (hall v (List.mem_cons_self)) (fun w hw => hall w (List.mem_cons_of_mem _ hw))))
  · exact normaliseD_checkableA hd h

theorem atIndex?_mem {xs : List Val} {k : String ⊕ ℤ} {w : Val} (h : atIndex? xs k = some w) :
    w ∈ xs := by
  cases k with
  | inl s =>
    simp only [atIndex?] at h
    obtain ⟨i, -, hi⟩ := Option.bind_eq_some_iff.mp h
    exact List.mem_of_getElem? hi
  | inr i =>
    simp only [atIndex?] at h
    split at h
    · exact List.mem_of_getElem? h
    · split at h
      · exact List.mem_of_getElem? h
      · cases h

theorem Val.atStep_checkableA {v w : Val} {k : String ⊕ ℤ} (h : v.CheckableA)
    (hs : v.atStep k = some w) : w.CheckableA := by
  have hu := Val.checkableA_bag h
  unfold Val.atStep at hs
  split at hs
  · rename_i fs _ _ hm
    rw [hm] at hu
    cases hu with
    | map hf _ =>
      obtain ⟨f, hf', rfl⟩ := Option.map_eq_some_iff.mp hs
      exact hf f.1 f.2.1 f.2.2 (List.mem_of_find?_eq_some hf')
  · rename_i items _ _ hm
    rw [hm] at hu
    cases hu with
    | list hi _ => exact hi w (List.mem_filter.mp (atIndex?_mem hs)).1
  · cases hs

theorem Decls.atSteps_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) :
    ∀ (ks : List (String ⊕ ℤ)) {v w : Val} {t u : Bool}, v.CheckableA →
      ds.atSteps (v, t) ks = some (w, u) → w.CheckableA
  | [], _, _, _, _, hv, h => by
    simp only [Decls.atSteps, Option.some.injEq, Prod.mk.injEq] at h
    obtain ⟨rfl, -⟩ := h
    exact hv
  | k :: ks, v, w, t, u, hv, h => by
    simp only [Decls.atSteps] at h
    obtain ⟨x, hx, h⟩ := Option.bind_eq_some_iff.mp h
    exact Decls.atSteps_checkableA hd ks (normaliseD_checkableA hd (Val.atStep_checkableA hv hx)) h

/-- The list `range` makes is a term the checker can read. -/
theorem rangeOf_checkableA {ds : Decls} {n v : Val} (hv : rangeOf ds n = .made v) : v.CheckableA := by
  have hl : ∀ m, (Val.list (rangeList m) none false).CheckableA := fun m =>
    .list (fun w hw => by
      obtain ⟨k, -, rfl⟩ := List.mem_map.mp hw
      split
      · exact .lit
      · exact .nothing) (fun _ hs => by cases hs)
  unfold rangeOf at hv
  split at hv
  · split at hv
    · cases hv; exact hl _
    · cases hv
  · split at hv
    · cases hv; exact hl _
    · cases hv
  · cases hv

theorem atOf_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {d : Val} {ks : List Val}
    {v : Val} (hd' : d.CheckableA) (h : atOf ds d ks = .made v) : v.CheckableA := by
  unfold atOf at h
  split at h
  · cases h
  · split at h
    · rename_i w t hw
      have hw' : w.CheckableA := Decls.atSteps_checkableA hd _ (Decls.atData_checkableA hd hd') hw
      have hc := (Val.checkableA_unident hw').unmark
      split at h
      · obtain rfl := (Made.made.injEq _ _).mp h
        refine .meet hc ?_
        unfold Val.restrict
        exact restrictF_checkableA _ _ (fun x hx => by rw [List.mem_singleton.mp hx]; exact hc)
      · obtain rfl := (Made.made.injEq _ _).mp h
        exact hc
    · cases h

theorem splitOf_checkableA {ds : Decls} {s sep v : Val}
    (h : splitOf ds s sep = .made v) : v.CheckableA := by
  unfold splitOf at h
  split at h
  all_goals try split at h
  all_goals first
    | (cases h; done)
    | (obtain rfl := (Made.made.injEq _ _).mp h
       refine .list (fun w hw => ?_) (fun _ hs => absurd hs (by simp))
       obtain ⟨_, _, rfl⟩ := List.mem_map.mp hw
       exact .lit)

theorem nomOf_checkableA {ds : Decls} {n v : Val} {a b : Option Val}
    (h : nomOf ds n a b = .made v) : v.CheckableA := by
  unfold nomOf at h
  split at h
  · split at h
    · cases h
      exact .lit
    · cases h
  · split at h
    · rename_i fs hm
      cases h
      refine .map (fun k o w hw => ?_) (fun _ hs => by cases hs)
      exact mapM_some_forall (P := fun y : String × Bool × Val => y.2.2.CheckableA)
        (fun _ _ y hy => by
          unfold nomField at hy
          simp only [Option.map] at hy
          split at hy <;> simp at hy
          subst hy
          exact .lit) hm (k, o, w) hw
    · cases h
  · cases h

theorem cmpNode_checkableA {c : Cmp} {props : Val} {xs : List Val} (hp : props.CheckableA)
    (hx : ∀ x, x ∈ xs → x.CheckableA) : (cmpNode c props xs).CheckableA := by
  refine .map (fun k o w hw => ?_) (fun _ hs => by cases hs)
  simp only [List.mem_cons, List.mem_nil_iff, or_false, Prod.mk.injEq] at hw
  rcases hw with ⟨-, -, rfl⟩ | ⟨-, -, rfl⟩ | ⟨-, -, rfl⟩
  · exact .lit
  · exact hp
  · exact .list hx (fun _ hs => by cases hs)

theorem lineNode_checkableA {s : String} : (lineNode s).CheckableA :=
  cmpNode_checkableA
    (.map (fun _ _ w hw => by simp at hw; obtain ⟨-, -, rfl⟩ := hw; exact .lit) (fun _ hs => by cases hs))
    (fun _ hx => by cases hx)

theorem Val.textProp_checkableA {v : Val} {t : String} (h : v.CheckableA) :
    (v.textProp t).CheckableA := by
  unfold Val.textProp; split
  · exact h
  · exact .lit

theorem cmpProps?_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {c : Cmp}
    {spec : Option Val} {p : Val} (hs : ∀ s, spec = some s → s.CheckableA)
    (h : cmpProps? ds c spec = some p) : p.CheckableA := by
  unfold cmpProps? at h
  split at h
  · cases h
    exact .map (fun _ _ _ hw => by cases hw) (fun _ hs => by cases hs)
  · rename_i s
    have hn := normaliseD_checkableA hd (hs s rfl)
    split at h
    · simp only [Option.map] at h
      split at h <;> simp at h
      subst h
      exact .map (fun _ _ w hw => by simp at hw; obtain ⟨-, -, rfl⟩ := hw; exact Val.textProp_checkableA hn)
        (fun _ hs => by cases hs)
    · cases h
      exact hn
    · split at h
      · cases h
        exact Val.operand_checkableA hn
      · cases h

theorem cmpKids_checkableA {c : Cmp} : ∀ {n : ℕ} {ks xs : List Val},
    (∀ k, k ∈ ks → k.CheckableA) → cmpKids c n ks = some xs → ∀ x, x ∈ xs → x.CheckableA
  | 0, _, _, _, h => by simp [cmpKids] at h
  | n + 1, ks, xs, hk, h => by
    unfold cmpKids at h
    obtain ⟨yss, hm, rfl⟩ := Option.map_eq_some_iff.mp h
    have hy := mapM_some_forall (P := fun ys : List Val => ∀ x, x ∈ ys → x.CheckableA)
      (fun k hkm ys hys => by
        split at hys
        · rename_i items _ _ hu
          have hl := Val.checkableA_unride (hk k hkm)
          rw [hu] at hl
          cases hl with
          | list hi _ => exact cmpKids_checkableA hi hys
        · split at hys
          · split at hys
            · cases hys
              intro x hx
              simp only [List.mem_singleton] at hx
              subst hx
              exact lineNode_checkableA
            · cases hys
          · split at hys
            · cases hys
              intro x hx
              simp only [List.mem_singleton] at hx
              subst hx
              exact hk _ hkm
            · cases hys) hm
    intro x hx
    obtain ⟨ys, hys, hx⟩ := List.mem_flatten.mp hx
    exact hy ys hys x hx

theorem cmpChildren_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {c : Cmp}
    {kids : Option Val} {xs : List Val} (hk : ∀ k, kids = some k → k.CheckableA)
    (h : cmpChildren ds c kids = some xs) : ∀ x, x ∈ xs → x.CheckableA := by
  unfold cmpChildren at h
  split at h
  · cases h
    intro x hx
    cases hx
  · rename_i k
    split at h
    · rename_i items _ _ hu
      have hl := Val.checkableA_unride (normaliseD_checkableA hd (hk k rfl))
      rw [hu] at hl
      cases hl with
      | list hi _ => exact cmpKids_checkableA hi h
    · cases h

theorem cmpOf_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {c : Cmp}
    {spec kids : Option Val} {v : Val} (hs : ∀ s, spec = some s → s.CheckableA)
    (hk : ∀ k, kids = some k → k.CheckableA) (h : cmpOf ds c spec kids = .made v) :
    v.CheckableA := by
  unfold cmpOf at h
  split at h
  · rename_i p xs hp hx
    split at h
    · split at h
      · cases h
        exact cmpNode_checkableA (cmpProps?_checkableA hd hs hp) (cmpChildren_checkableA hd hk hx)
      · cases h
    · cases h
  · cases h

theorem repOf_checkableA {ds : Decls} {s p r v : Val}
    (h : repOf ds s p r = .made v) : v.CheckableA := by
  unfold repOf at h
  split at h
  · split at h
    · simp only [Option.map] at h
      split at h <;> simp at h
      subst h
      exact .lit
    · cases h
  · cases h

theorem sortOf_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {b v : Val}
    {p d : Option Val} (hb : b.CheckableA) (h : sortOf ds b p d = .made v) : v.CheckableA := by
  unfold sortOf at h
  split at h
  · rename_i ms q desc hms _ _
    split at h
    · split at h
      · obtain rfl := (Made.made.injEq _ _).mp h
        refine .list (fun w hw => ?_) (fun _ hs => absurd hs (by simp))
        obtain ⟨⟨kw, mw⟩, hx, rfl⟩ := List.mem_map.mp hw
        obtain ⟨m₀, hm₀, rfl⟩ := List.mem_map.mp (List.of_mem_zip (List.mem_mergeSort.mp hx)).2
        exact Decls.memberNF_checkableA hd
          (Val.members_checkableA (normaliseD_checkableA hd hb) hms m₀ hm₀)
      · cases h
    · cases h
  · cases h

theorem Val.plusOperand_checkableA {v : Val} (h : v.CheckableA) : v.plusOperand.CheckableA := by
  have h' := Val.operand_checkableA h
  unfold Val.plusOperand
  split
  · exact .lit
  · exact .lit
  · exact h'

theorem plusOf_checkableA {a b v : Val} (ha : a.CheckableA) (hb : b.CheckableA)
    (h : plusOf a b = .made v) : v.CheckableA := by
  have ha' := Val.plusOperand_checkableA ha
  have hb' := Val.plusOperand_checkableA hb
  unfold plusOf at h
  split at h
  · rename_i xs _ _ ys _ _ hxa hyb
    obtain rfl := (Made.made.injEq _ _).mp h
    rw [hxa] at ha'
    rw [hyb] at hb'
    cases ha' with
    | list hi _ =>
      cases hb' with
      | list hj _ =>
        refine .list (fun w hw => ?_) (fun _ hs => absurd hs (by simp))
        rcases List.mem_append.mp hw with hw | hw
        · exact hi w hw
        · exact hj w hw
  all_goals
    first
    | (obtain rfl := (Made.made.injEq _ _).mp h; exact .lit)
    | (cases h)
    | skip
  all_goals
    simp only [Option.map] at h
    split at h <;> simp at h
    subst h
    exact .lit

/-- A call's outcome, as a term, is one the checker can read where its
arguments are and what it makes is. -/
theorem Made.term_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {f : Fn}
    {args : List Val} (h : ∀ a, a ∈ args → a.CheckableA) {m : Made}
    (hm : ∀ v, m = .made v → v.CheckableA) : (m.term ds f args).CheckableA := by
  cases m with
  | made v => exact hm v rfl
  | refused => exact .nil
  | waits =>
    refine .call fun w hw => ?_
    obtain ⟨a, ha, rfl⟩ := List.mem_map.mp hw
    exact normaliseD_checkableA hd (h a ha)

theorem abnfOf_checkableA {ds : Decls} {g v : Val} (h : abnfOf ds g = .made v) : v.CheckableA := by
  unfold abnfOf at h
  repeat' split at h
  all_goals first
    | (cases h; done)
    | (obtain rfl := (Made.made.injEq _ _).mp h; exact .lit)

theorem parseOf_checkableA {ds : Decls} {g : Val} {w : Option Val} {v : Val}
    (h : parseOf ds g w = .made v) : v.CheckableA := by
  unfold parseOf at h
  repeat' split at h
  all_goals first
    | (cases h; done)
    | (obtain rfl := (Made.made.injEq _ _).mp h; first | exact .grammar | exact Data.term_checkableA _)

theorem bndOf_checkableA {ds : Decls} {b : Bnd} {args : List Val} {v : Val} (h : bndOf ds b args = .made v) :
    v.CheckableA := by
  unfold bndOf at h
  simp only at h
  repeat' split at h
  all_goals first
    | (cases h; done)
    | (obtain rfl := (Made.made.injEq _ _).mp h; constructor)

theorem pathOf_checkableA {ds : Decls} {s v : Val} (h : pathOf ds s = .made v) : v.CheckableA := by
  unfold pathOf at h
  repeat' split at h
  all_goals first
    | (cases h; done)
    | (obtain rfl := (Made.made.injEq _ _).mp h; exact .addr)

theorem joinOf_checkableA {ds : Decls} {b : Val} {sep : Option Val} {v : Val}
    (h : joinOf ds b sep = .made v) : v.CheckableA := by
  unfold joinOf at h
  simp only at h
  repeat' split at h
  all_goals first
    | (cases h; done)
    | (obtain rfl := (Made.made.injEq _ _).mp h; exact .lit)

/-- `split` never waits: it makes its fields or refuses its arguments. -/
theorem splitOf_ne_waits {ds : Decls} {s sep : Val} : splitOf ds s sep ≠ .waits := by
  unfold splitOf
  split <;> (try split) <;> simp

/-- `rep` never waits: it makes its text or refuses its arguments. -/
theorem repOf_ne_waits {ds : Decls} {s p r : Val} : repOf ds s p r ≠ .waits := by
  unfold repOf
  split
  · split
    · cases replaceMatches _ _ _ _ <;> simp
    · simp
  · simp

theorem callTerm_split_checkableA {ds : Decls} {a b : Val} :
    (callTerm ds .split [a, b]).CheckableA := by
  show ((splitOf ds a b).term ds .split [a, b]).CheckableA
  cases h : splitOf ds a b with
  | made v => exact splitOf_checkableA h
  | refused => exact .nil
  | waits => exact absurd h splitOf_ne_waits

theorem callTerm_rep_checkableA {ds : Decls} {a b c : Val} :
    (callTerm ds .rep [a, b, c]).CheckableA := by
  show ((repOf ds a b c).term ds .rep [a, b, c]).CheckableA
  cases h : repOf ds a b c with
  | made v => exact repOf_checkableA h
  | refused => exact .nil
  | waits => exact absurd h repOf_ne_waits

theorem rideAll_checkableA {v : Val} (h : v.CheckableA) : ∀ ns, (rideAll ns v).CheckableA
  | [] => h
  | _ :: ns => .ride (rideAll_checkableA h ns)

/-- A term the checker can read reads with the moves it carries. -/
theorem rideMoves_checkableA {v : Val} {ns : List String} (h : v.CheckableA) : (v.rideMoves ns).CheckableA := by
  unfold Val.rideMoves
  split
  · cases h with
    | pref hx => exact .pref (rideAll_checkableA hx ns)
  · cases h with
    | or ha =>
      refine .or fun r b hm => ?_
      obtain ⟨a, hm', he⟩ := List.mem_map.mp hm
      simp only [Prod.mk.injEq] at he
      obtain ⟨rfl, rfl⟩ := he
      exact rideAll_checkableA (ha a.1 a.2 hm') ns
  · exact rideAll_checkableA h ns

/-- A `split` call read at a position reads to a term the checker can
read whatever its arguments are, a pattern among them, which the checker
cannot read, where neither waits on a reference that names nothing yet,
since `split` itself never waits. -/
theorem resolveD_expandF_split {ds : Decls} {bd : Option Val} {pos : List Step} {a b : Val} (k : ℕ)
    (hp : ∀ j, ∀ x, x ∈ [a, b] → (resolveD ds bd (some pos) (expandF ds j x)).pending ds = false) :
    (resolveD ds bd (some pos) (expandF ds k (.call .split [a, b]))).CheckableA := by
  cases k with
  | zero =>
    have ha := hp 0 a (by simp)
    have hb := hp 0 b (by simp)
    simp only [expandF] at ha hb
    simp only [expandF, resolveD, resolveItems, Option.isNone_some, Bool.false_and, Bool.false_eq_true,
      ite_false, List.any_cons, List.any_nil, ha, hb, Bool.or_false, Fn.holdsArg, callRest, resolveCall]
    split
    · exact .absent
    split
    · exact .nil
    · exact rideMoves_checkableA callTerm_split_checkableA
  | succ k =>
    have ha := hp k a (by simp)
    have hb := hp k b (by simp)
    simp only [expandF, List.map, Decls.dataArgs_of_not _ (show Fn.split.readsData = false by decide), Decls.tableUnfold_of_ne _ (show Fn.split ≠ Fn.emit by decide), Fn.tableArgs_of_ne _ (show Fn.split ≠ Fn.emit by decide), resolveD, resolveItems, Option.isNone_some, Bool.false_and,
      Bool.false_eq_true, ite_false, List.any_cons, List.any_nil, ha, hb, Bool.or_false, Fn.holdsArg, callRest, resolveCall]
    split
    · exact .absent
    split
    · exact .nil
    · exact rideMoves_checkableA callTerm_split_checkableA

/-- A `rep` call read at a position reads to a term the checker can read
whatever its arguments are, where none waits on a reference that names
nothing yet, since `rep` itself never waits. -/
theorem resolveD_expandF_rep {ds : Decls} {bd : Option Val} {pos : List Step} {a b c : Val} (k : ℕ)
    (hp : ∀ j, ∀ x, x ∈ [a, b, c] → (resolveD ds bd (some pos) (expandF ds j x)).pending ds = false) :
    (resolveD ds bd (some pos) (expandF ds k (.call .rep [a, b, c]))).CheckableA := by
  cases k with
  | zero =>
    have ha := hp 0 a (by simp)
    have hb := hp 0 b (by simp)
    have hc := hp 0 c (by simp)
    simp only [expandF] at ha hb hc
    simp only [expandF, resolveD, resolveItems, Option.isNone_some, Bool.false_and, Bool.false_eq_true,
      ite_false, List.any_cons, List.any_nil, ha, hb, hc, Bool.or_false, Fn.holdsArg, callRest, resolveCall]
    split
    · exact .absent
    split
    · exact .nil
    · exact rideMoves_checkableA callTerm_rep_checkableA
  | succ k =>
    have ha := hp k a (by simp)
    have hb := hp k b (by simp)
    have hc := hp k c (by simp)
    simp only [expandF, List.map, Decls.dataArgs_of_not _ (show Fn.rep.readsData = false by decide), Decls.tableUnfold_of_ne _ (show Fn.rep ≠ Fn.emit by decide), Fn.tableArgs_of_ne _ (show Fn.rep ≠ Fn.emit by decide), resolveD, resolveItems, Option.isNone_some, Bool.false_and,
      Bool.false_eq_true, ite_false, List.any_cons, List.any_nil, ha, hb, hc, Bool.or_false, Fn.holdsArg, callRest, resolveCall]
    split
    · exact .absent
    split
    · exact .nil
    · exact rideMoves_checkableA callTerm_rep_checkableA

/-- A call's term is one the checker can read where its arguments are. -/
theorem mem_preferFields :
    ∀ {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val},
      (k, o, w) ∈ preferFields fs → ∃ v, (k, o, v) ∈ fs ∧ w = v.prefer :=
  Iff.mp (mem_mapFields rfl fun _ _ _ _ => rfl)

theorem mem_preferItems : ∀ {vs : List Val} {w : Val}, w ∈ preferItems vs → ∃ v, v ∈ vs ∧ w = v.prefer :=
  Iff.mp (mem_mapItems rfl fun _ _ => rfl)

theorem mem_preferArms : ∀ {arms : List (ℕ × Val)} {r : ℕ} {x : Val},
    (r, x) ∈ preferArms arms → ∃ r' a, (r', a) ∈ arms ∧ (x = a ∨ x = a.prefer)
  | [], _, _, h => nomatch h
  | (r', a) :: arms, r, x, h => by
    simp only [preferArms, List.mem_cons] at h
    rcases h with h | h
    · split at h
      · exact ⟨r', a, List.mem_cons_self, .inr (Prod.mk.inj h).2⟩
      · exact ⟨r', a, List.mem_cons_self, .inl (Prod.mk.inj h).2⟩
    · obtain ⟨r'', b, hb, hx⟩ := mem_preferArms h
      exact ⟨r'', b, List.mem_cons_of_mem _ hb, hx⟩

theorem Val.prefOf?_checkableA {v x : Val} {s : ℕ} (h : v.CheckableA) (hp : v.prefOf? = some (s, x)) :
    x.CheckableA := by
  cases h <;> simp only [Val.prefOf?, reduceCtorEq, Option.some.injEq, Prod.mk.injEq] at hp
  obtain ⟨-, rfl⟩ := hp
  assumption

/-- `pref` of a term the checker can read is a term it can read. -/
theorem prefer_checkableA {v : Val} (h : v.CheckableA) : v.prefer.CheckableA := by
  induction h with
  | lit => simp only [Val.prefer]; exact .pref .lit
  | addr => simp only [Val.prefer]; exact .pref .addr
  | pref h _ => simp only [Val.prefer]; exact .pref h
  | @map fs spread closed _ hs ihf _ =>
    simp only [Val.prefer]
    refine .map (fun k o w hw => ?_) hs
    obtain ⟨v, hv, rfl⟩ := mem_preferFields hw
    exact ihf k o v hv
  | @list items spread closed _ hs ihi _ =>
    simp only [Val.prefer]
    refine .list (fun w hw => ?_) hs
    obtain ⟨v, hv, rfl⟩ := mem_preferItems hw
    exact ihi v hv
  | @or arms ha iha =>
    simp only [Val.prefer]
    refine .or fun r w hw => ?_
    obtain ⟨r', a, hm, hx | hx⟩ := mem_preferArms hw
    · rw [hx]; exact ha r' a hm
    · rw [hx]; exact iha r' a hm
  | meet _ _ iha ihb => simp only [Val.prefer]; exact .meet iha ihb
  | ride h ih =>
    simp only [Val.prefer]
    split
    · exact .pref (.ride h)
    · split
      · rename_i s x hp
        exact .pref (.ride (Val.prefOf?_checkableA h hp))
      · exact .ride ih
  | link h ht ih _ =>
    simp only [Val.prefer]
    split
    · exact .pref (.link h ht)
    · split
      · rename_i s x hp
        exact .pref (.link (Val.prefOf?_checkableA h hp) ht)
      · exact .link ih ht
  | path =>
    simp only [Val.prefer]
    refine .call fun a ha => ?_
    simp only [List.mem_cons, List.mem_nil_iff, or_false] at ha
    rw [ha]; exact .path
  | call hargs _ =>
    simp only [Val.prefer]
    refine .call fun a ha => ?_
    simp only [List.mem_cons, List.mem_nil_iff, or_false] at ha
    rw [ha]; exact .call hargs
  | len h _ => simp only [Val.prefer]; exact .len h
  | nof hn hcs _ _ => simp only [Val.prefer]; exact .nof hn hcs
  | must h _ => simp only [Val.prefer]; exact .must h
  | when hc ht he _ _ _ => simp only [Val.prefer]; exact .when hc ht he
  | contains hc hn _ _ => simp only [Val.prefer]; exact .contains hc hn
  | rest ht h1 h2 h3 _ _ _ _ => simp only [Val.prefer]; exact .rest ht h1 h2 h3
  | selectKey hp hr hd _ _ _ => simp only [Val.prefer]; exact .selectKey hp hr hd
  | selectLit hp hr hd _ _ _ => simp only [Val.prefer]; exact .selectLit hp hr hd
  | formatTyped h => simp only [Val.prefer]; exact .formatTyped h
  | _ => simp only [Val.prefer]; constructor


theorem Decls.argArm_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {a : Val}
    (h : a.CheckableA) : (ds.argArm a).CheckableA := by
  unfold Decls.argArm
  split
  · exact Val.settledArm_checkableA (normaliseD_checkableA hd h)
  · exact h

theorem Decls.argArms_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {f : Fn}
    {args : List Val} (h : ∀ a, a ∈ args → a.CheckableA) : ∀ a, a ∈ ds.argArms f args → a.CheckableA := by
  intro a ha
  unfold Decls.argArms at ha
  split at ha
  · obtain ⟨a₀, ha₀, rfl⟩ := List.mem_map.mp ha
    exact Decls.argArm_checkableA hd (h a₀ ha₀)
  · exact h a ha

theorem inverseOf_checkableA : ∀ k : Val, (inverseOf k).CheckableA
  | .lit (.str k) => by
    show (if isRelName k then Val.ride (.inverse k) .absent [] else Val.nil).CheckableA
    split
    · exact .ride .absent
    · exact .nil
  | .lit (.num _) | .lit (.bool _) | .lit .null | .lit (.typed _ _) => .nil
  | .integer | .float | .biginteger | .bigdecimal | .number | .string | .anyString | .boolean
  | .mapKind | .listKind | .pathKind | .typedKind _ | .min _ | .max _ | .above _ | .beneath _ | .neq _ | .mulof _
  | .len _ | .unique _ | .re _ | .format _ | .grammar _ | .any | .nil | .absent | .nothing
  | .map _ _ _ | .list _ _ _ | .or _ | .pref _ _ | .meet _ _ | .alias _ | .path _ | .addr _
  | .nof _ _ | .must _ _ | .when _ _ _ | .contains _ _ | .rest _ _ | .select _ _ _ | .filter _ _
  | .ride _ _ _ | .link _ _ | .key | .keyUp _ | .hole | .call _ _ => .nil

theorem genOf_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {a v : Val}
    (ha : a.CheckableA) (h : genOf ds a = .made v) : v.CheckableA := by
  unfold genOf at h
  split at h
  · cases h
    exact normaliseD_checkableA hd ha
  · split at h
    · cases h
      exact Val.annotation_checkableA _
    · cases h

theorem typedRead_checkableA {ds : Decls} {t : ScalarType} {g : String} {s v : Val}
    (h : typedRead ds t g s = .made v) : v.CheckableA := by
  unfold typedRead at h
  split at h <;> (try split at h) <;> first | (cases h; exact .lit) | cases h

theorem typedOf_checkableA {ds : Decls} {t : ScalarType} {s v : Val} {n : Option Val}
    (h : typedOf ds t s n = .made v) : v.CheckableA := by
  unfold typedOf at h
  split at h
  · exact typedRead_checkableA h
  · split at h
    · exact typedRead_checkableA h
    · cases h
  all_goals cases h

theorem typedFold?_checkableA {ds : Decls} {up : Bool} {b : Val} {r : Val} :
    (typedFold? ds up b).getD r = r ∨ ∃ t x, (typedFold? ds up b).getD r = .lit (.typed t x) := by
  unfold typedFold?
  cases (normaliseD ds b).members ds with
  | none => exact .inl rfl
  | some ms =>
    simp only [Option.bind_some]
    split
    · split
      · exact .inr ⟨_, _, rfl⟩
      · exact .inl rfl
    · exact .inl rfl

theorem restTerm_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {f : Fn}
    {args : List Val} (h : ∀ a, a ∈ args → a.CheckableA) : (restTerm ds f args).CheckableA := by
  unfold restTerm
  split
  · exact Made.term_checkableA hd h fun v hv => atOf_checkableA hd (h _ List.mem_cons_self) hv
  · exact Made.term_checkableA hd h fun v hv => rangeOf_checkableA hv
  · split
    · exact .lit
    · exact .call h

attribute [local irreducible] caseOf translateOf escOf encodeOf splitOf repOf nomOf abnfOf parseOf in
theorem callTerm_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {f : Fn}
    {args : List Val} (h : ∀ a, a ∈ args → a.CheckableA) : (callTerm ds f args).CheckableA := by
  unfold callTerm
  split <;> (try split) <;> first
    | exact restTerm_checkableA hd h
    | (rename_i a b
       have ha' := normaliseD_checkableA (ds := ds) hd (Val.operand_checkableA (h a (by simp)))
       have hb' := normaliseD_checkableA (ds := ds) hd (Val.operand_checkableA (h b (by simp)))
       exact Made.term_checkableA hd h fun v hv => plusOf_checkableA ha' hb' hv)
    | exact Made.term_checkableA hd h fun v hv => joinOf_checkableA hv
    | exact Made.term_checkableA hd h fun v hv => pickOf_checkableA hd (h _ (by simp)) hv
    | exact Made.term_checkableA hd h fun v hv => sortOf_checkableA hd (h _ (by simp)) hv
    | exact Made.term_checkableA hd h fun v hv => caseOf_checkableA hv
    | exact Made.term_checkableA hd h fun v hv => translateOf_checkableA hv
    | exact Made.term_checkableA hd h fun v hv => escOf_checkableA hv
    | exact Made.term_checkableA hd h fun v hv => encodeOf_checkableA hv
    | exact (h _ (by simp)).super
    | exact prefer_checkableA (h _ (by simp))
    | exact (normaliseD_checkableA (ds := ds) hd (h _ (by simp))).unmark.unseal
    | exact .link .alias .any
    | exact .link .alias (h _ (by simp))
    | exact .ride .absent
    | exact inverseOf_checkableA _
    | exact Made.term_checkableA hd h fun v hv => genOf_checkableA hd (h _ (by simp)) hv
    | exact Made.term_checkableA hd h fun v hv => splitOf_checkableA hv
    | exact Made.term_checkableA hd h fun v hv => repOf_checkableA hv
    | exact Made.term_checkableA hd h fun v hv => nomOf_checkableA hv
    | exact Made.term_checkableA hd h fun v hv => pathOf_checkableA hv
    | exact Made.term_checkableA hd h fun v hv => abnfOf_checkableA hv
    | exact Made.term_checkableA hd h fun v hv => parseOf_checkableA hv
    | exact Made.term_checkableA hd h fun v hv => cmpOf_checkableA hd
        (fun s hs => h s (List.mem_of_mem_head? hs))
        (fun k hk => h k (List.mem_of_mem_drop (List.mem_of_mem_head? hk))) hv
    | exact Made.term_checkableA hd h fun v hv => bndOf_checkableA hv
    | exact Made.term_checkableA hd h fun v hv => typedOf_checkableA hv
    | exact .typedKind
    | (rcases typedFold?_checkableA (ds := ds) (up := false) (b := ‹_›) (r := restTerm ds _ _) with
         e | ⟨_, _, e⟩ <;> rw [e]
       · exact restTerm_checkableA hd h
       · exact .lit)
    | (rcases typedFold?_checkableA (ds := ds) (up := true) (b := ‹_›) (r := restTerm ds _ _) with
         e | ⟨_, _, e⟩ <;> rw [e]
       · exact restTerm_checkableA hd h
       · exact .lit)
    | exact .call h

theorem mem_fillTopArms {ds : Decls} {w : Val} :
    ∀ {arms : List (ℕ × Val)} {r : ℕ} {x : Val},
      (r, x) ∈ fillTopArms ds w arms → ∃ a, (r, a) ∈ arms ∧ x = fillTop ds w a :=
  Iff.mp (mem_mapArms rfl fun _ _ _ => rfl)

/-- The top of `maybe`'s argument with its missing references read as a
term the checker can read is a term it can read. -/
theorem fillTop_checkableA {ds : Decls} {w : Val} (hw : w.CheckableA) {v : Val} (h : v.CheckableA) :
    (fillTop ds w v).CheckableA := by
  induction h with
  | alias =>
    unfold fillTop
    split
    · exact hw
    · exact .alias
  | meet _ _ iha ihb => simp only [fillTop]; exact .meet iha ihb
  | or _ ih =>
    simp only [fillTop]
    split
    · exact .nil
    refine .or fun r x hx => ?_
    obtain ⟨a, ha, rfl⟩ := mem_fillTopArms hx
    exact ih r a ha
  | ride _ ih => simp only [fillTop]; exact .ride ih
  | link _ ht ih _ => simp only [fillTop]; exact .link ih ht
  | _ => simp only [fillTop]; constructor <;> assumption

/-- What `maybe` makes of a term the checker can read is one it can read. -/
theorem maybeAtOf_checkableA {ds : Decls} {r lo hi : Val} (h : r.CheckableA) :
    (maybeAtOf ds r lo hi).CheckableA := by
  unfold maybeAtOf
  split
  · exact .call fun a ha => by
      simp only [List.mem_singleton] at ha
      exact ha ▸ h
  · split
    · exact .absent
    · exact fillTop_checkableA .nil h

theorem maybeOf_checkableA {ds : Decls} {v : Val} (h : v.CheckableA) : (maybeOf ds v).CheckableA := by
  unfold maybeOf
  split
  · exact .call fun a ha => by
      simp only [List.mem_singleton] at ha
      exact ha ▸ h
  · split
    · split
      · exact .absent
      · exact fillTop_checkableA .nil h
    · exact h

/-- A fold that extends a value step by step keeps a property each step
keeps. -/
theorem foldl_keeps {α β : Type} {Q : β → Prop} {f : β → α → β} :
    ∀ {ms : List α} {init : β}, Q init → (∀ a, a ∈ ms → ∀ o, Q o → Q (f o a)) → Q (ms.foldl f init)
  | [], _, h, _ => h
  | a :: ms, init, h, hf =>
    foldl_keeps (ms := ms) (init := f init a) (hf a List.mem_cons_self init h)
      fun a' ha' o ho => hf a' (List.mem_cons_of_mem _ ha') o ho

/-- A term that is neither a map nor a list makes no pieces read in an
`emit`, as a table or as a body. -/
theorem emitsA_of_none {ds : Decls} {v : Val}
    (ht : ∀ m here c k, emitTableD ds m here c k v = none) (hb : ∀ m here c, emitBodyD ds m here c v = none) :
    EmitsA ds v := by
  intro m here c k qs _ h
  rcases h with h | h
  · rw [ht] at h
    exact absurd h (by simp)
  · rw [hb] at h
    exact absurd h (by simp)

/-- A selection on a literal reads as a term the checker can read:
itself, the term that waits, or one of its arms' results. -/
theorem selectRead_checkableA {ds : Decls} {here : Option (List Step)} {x : Data} {sc : Scalar}
    {arms : List (Val × Val)} {d : Option Val} (hp : ∀ p r, (p, r) ∈ arms → p.CheckableA)
    (hr : ∀ p r, (p, r) ∈ arms → r.CheckableA) (hd : ∀ e, d = some e → e.CheckableA) :
    (selectRead ds here x (.lit sc) arms d).CheckableA := by
  unfold selectRead
  split
  · exact .selectLit hp hr hd
  · split
    · split
      · exact .selectLit hp hr hd
      · exact rideMoves_checkableA Val.waiting_checkableA
    · exact rideMoves_checkableA (selectArm_checkableA hr hd)

theorem callRest_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA)
    {here : Option (List Step)} {f : Fn} {rs : List Val} (h : ∀ a, a ∈ rs → a.CheckableA) :
    (callRest ds here f rs).CheckableA := by
  unfold callRest
  have hct : (callTerm ds f (ds.argArms f rs)).CheckableA := callTerm_checkableA hd (Decls.argArms_checkableA hd h)
  split
  · exact .call h
  split
  · exact .absent
  split
  · exact .call h
  split
  · exact .nil
  split
  · exact hct
  · exact rideMoves_checkableA hct

/-- A size or a count read by value is a term the checker can read where
the argument is. -/
theorem Decls.byValue_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {c : Val}
    (hc : c.CheckableA) : (ds.byValue c).CheckableA := by
  unfold Decls.byValue
  split
  · exact Val.operand_checkableA (normaliseD_checkableA hd hc)
  · exact hc

/-- A term the checker can read reads, for whatever node and wherever it
stands, as a term it can read, and the pieces it makes read in an
`emit` are terms it can read too. -/
theorem resolveD_emits_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {v : Val}
    (h : v.CheckableA) : ResolvesA ds v ∧ EmitsA ds v := by
  induction h with
  | len _ ih =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    replace ih := @And.left _ _ ih
    simp only [resolveD]; split
    · exact .nil
    refine waitOr_checkableA ?_
    split
    · exact .nothing
    · split
      · exact .nil
      · exact .len (Decls.byValue_checkableA hd (ih hb))
  | @map fs spread closed _ _ ihf ihs =>
    refine ⟨fun {b here} hb => ?_, ?_⟩
    · simp only [resolveD]
      refine .map (fun k o w hw => ?_) (fun s hs' => ?_)
      · obtain ⟨v, hv, rfl⟩ := mem_resolveFields hw
        exact (ihf k o v hv).1 hb
      · obtain ⟨s, hs, rfl⟩ := resolveSpread_some hs'
        exact (ihs s hs).1 fun _ h => nomatch h
    · intro m here c k qs hm h
      rcases h with h | h
      · rw [emitTableD.eq_2] at h
        exact emitFieldsD_checkableA hm (fun k' o v hv => (ihf k' o v hv).2) h
      · exact absurd h (by simp [emitBodyD])
  | @list items spread closed _ _ ihi ihs =>
    refine ⟨fun {b here} hb => ?_, ?_⟩
    · simp only [resolveD]
      split
      · exact .nil
      refine .list (fun w hw => ?_) (fun s hs' => ?_)
      · obtain ⟨v, hv, i, rfl⟩ := mem_resolveElems (List.mem_filter.mp hw).1
        exact (ihi v hv).1 hb
      · obtain ⟨s, hs, rfl⟩ := resolveSpread_some hs'
        exact (ihs s hs).1 fun _ h => nomatch h
    · intro m here c k qs hm h
      rcases h with h | h
      · rw [emitTableD.eq_1] at h
        exact emitPickD_checkableA hm (fun r hr => (ihi r hr).2) h
      · rw [emitBodyD.eq_1] at h
        exact emitElemsD_checkableA hd hm (fun e he => (ihi e he).1) h
  | or _ ih =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    replace ih := fun r a ha => @And.left _ _ (ih r a ha)
    simp only [resolveD]
    refine rideMoves_checkableA (.or fun r w hw => ?_)
    obtain ⟨r₀, a, ha, he⟩ := mem_resolveArms hw
    exact Decls.armStands_checkableA hd (ih r₀ a ha hb) (r, w) he
  | pref _ ih =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    replace ih := @And.left _ _ ih
    simp only [resolveD]; exact .pref (ih hb)
  | ride _ ih =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    replace ih := @And.left _ _ ih
    simp only [resolveD]; exact .ride (ih hb)
  | link _ ht ih _ =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    replace ih := @And.left _ _ ih
    simp only [resolveD]; exact .link (ih hb) ht
  | meet _ _ iha ihb =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    replace iha := @And.left _ _ iha
    replace ihb := @And.left _ _ ihb
    simp only [resolveD]; exact .meet (iha hb) (ihb hb)
  | nof _ _ ihn ihcs =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    replace ihn := @And.left _ _ ihn
    replace ihcs := fun c hc => @And.left _ _ (ihcs c hc)
    simp only [resolveD]
    split
    · exact .nil
    refine waitOr_checkableA ?_
    split
    · exact .nil
    refine .nof (Decls.byValue_checkableA hd (ihn hb)) fun c hc => ?_
    obtain ⟨c₁, hc₁, rfl⟩ := List.mem_map.mp hc
    obtain ⟨c₀, hc₀, rfl⟩ := mem_resolveItems hc₁
    exact Decls.tried_checkableA (ihcs c₀ hc₀ hb)
  | must _ ih =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    replace ih := @And.left _ _ ih
    simp only [resolveD]; split
    · exact .nil
    · exact waitOr_checkableA (.must (ih hb))
  | when _ _ _ ihc iht ihe =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    replace ihc := @And.left _ _ ihc
    replace iht := @And.left _ _ iht
    replace ihe := fun e' he => @And.left _ _ (ihe e' he)
    simp only [resolveD]
    refine waitOr_checkableA (.when (Decls.tried_checkableA (ihc hb)) (Decls.tried_checkableA (iht hb)) fun e he => ?_)
    obtain ⟨e₁, he₁, rfl⟩ := Option.map_eq_some_iff.mp he
    obtain ⟨e₀, he₀, rfl⟩ := resolveSpread_some he₁
    exact Decls.tried_checkableA (ihe e₀ he₀ hb)
  | contains _ _ ihc ihn =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    replace ihc := @And.left _ _ ihc
    replace ihn := @And.left _ _ ihn
    simp only [resolveD]; split
    · exact .nil
    · refine waitOr_checkableA ?_
      split
      · exact .nil
      · exact .contains (Decls.tried_checkableA (ihc hb)) (Decls.byValue_checkableA hd (ihn hb))
  | rest _ _ _ _ iht ih1 ih2 ih3 =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    replace iht := @And.left _ _ iht
    replace ih1 := fun c hc w hw => @And.left _ _ (ih1 c hc w hw)
    replace ih2 := fun c hc w hw => @And.left _ _ (ih2 c hc w hw)
    replace ih3 := fun c hc w hw => @And.left _ _ (ih3 c hc w hw)
    simp only [resolveD]
    refine waitOr_checkableA (.rest (iht hb) (fun c hc v hv => ?_) (fun c hc v hv => ?_) (fun c hc v hv => ?_))
    · obtain ⟨c₀, hc₀, h1, -, -⟩ := mem_resolveCovers hc
      rw [h1] at hv
      obtain ⟨w, hw, rfl⟩ := resolveSpread_some hv
      exact ih1 c₀ hc₀ w hw hb
    · obtain ⟨c₀, hc₀, -, h2, -⟩ := mem_resolveCovers hc
      rw [h2] at hv
      obtain ⟨w, hw, rfl⟩ := resolveSpread_some hv
      exact ih2 c₀ hc₀ w hw hb
    · obtain ⟨c₀, hc₀, -, -, h3⟩ := mem_resolveCovers hc
      rw [h3] at hv
      obtain ⟨w, hw, rfl⟩ := resolveSpread_some hv
      exact ih3 c₀ hc₀ w hw hb
  | @selectKey arms d _ _ _ ihp ihr ihd =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    replace ihp := fun p r hm => @And.left _ _ (ihp p r hm)
    replace ihr := fun p r hm => @And.left _ _ (ihr p r hm)
    replace ihd := fun e he => @And.left _ _ (ihd e he)
    simp only [resolveD]
    split
    · exact .nil
    show (match genD ds .key with
      | some x => selectRead ds here x .key (resolvePairs ds b here arms) (resolveSpread ds b here d)
      | none => if (normaliseD ds .key).isAbsent then .absent else if (normaliseD ds .key).dead then .nil
          else if Val.key.unbound || unboundPats (resolvePairs ds b here arms) ||
            callPairs (resolvePairs ds b here arms) || here.isNone && keyPairs (resolvePairs ds b here arms)
          then .select .key (resolvePairs ds b here arms) (resolveSpread ds b here d)
          else match certainArm ds .key (resolvePairs ds b here arms) (resolveSpread ds b here d) with
            | some r => r.rideMoves Val.key.moves
            | none => .select .key (resolvePairs ds b here arms) (resolveSpread ds b here d)).CheckableA
    have hg : genD ds .key = none := rfl
    rw [hg]
    dsimp only
    have hu : Val.key.unbound = true := by simp [Val.unbound, Val.holds, Val.isUnbound]
    split
    · exact .absent
    split
    · exact .nil
    simp only [hu, Bool.true_or, if_true]
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_resolvePairs hm
      exact ihp p₀ r₀ hm₀ hb
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_resolvePairs hm
      exact ihr p₀ r₀ hm₀ hb
    · obtain ⟨e₀, he₀, rfl⟩ := resolveSpread_some he
      exact ihd e₀ he₀ hb
  | @selectLit sc arms d _ _ _ ihp ihr ihd =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    replace ihp := fun p r hm => @And.left _ _ (ihp p r hm)
    replace ihr := fun p r hm => @And.left _ _ (ihr p r hm)
    replace ihd := fun e he => @And.left _ _ (ihd e he)
    simp only [resolveD]
    split
    · exact .nil
    show (match genD ds (.lit sc) with
      | some x => selectRead ds here x (.lit sc) (resolvePairs ds b here arms) (resolveSpread ds b here d)
      | none => if (normaliseD ds (.lit sc)).isAbsent then .absent else if (normaliseD ds (.lit sc)).dead then .nil
          else if (Val.lit sc).unbound || unboundPats (resolvePairs ds b here arms) ||
            callPairs (resolvePairs ds b here arms) || here.isNone && keyPairs (resolvePairs ds b here arms)
          then .select (.lit sc) (resolvePairs ds b here arms) (resolveSpread ds b here d)
          else match certainArm ds (.lit sc) (resolvePairs ds b here arms) (resolveSpread ds b here d) with
            | some r => r.rideMoves (Val.lit sc).moves
            | none => .select (.lit sc) (resolvePairs ds b here arms) (resolveSpread ds b here d)).CheckableA
    have hg : genD ds (.lit sc) = some sc.data := rfl
    rw [hg]
    dsimp only
    refine selectRead_checkableA (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_resolvePairs hm
      exact ihp p₀ r₀ hm₀ hb
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_resolvePairs hm
      exact ihr p₀ r₀ hm₀ hb
    · obtain ⟨e₀, he₀, rfl⟩ := resolveSpread_some he
      exact ihd e₀ he₀ hb
  | @call f args hargs ih =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    have ih1 : ∀ a, a ∈ args → ResolvesA ds a := fun a ha => @And.left _ _ (ih a ha)
    rw [resolveD.eq_3]
    unfold resolveCall
    have hrest : ∀ g, (callRest ds here g (resolveItems ds b here args)).CheckableA := fun g =>
      callRest_checkableA hd fun a ha => by
        obtain ⟨a₀, ha₀, rfl⟩ := mem_resolveItems ha
        exact ih1 a₀ ha₀ hb
    split
    · split
      · rename_i d t
        split
        · refine .call fun a ha => ?_
          simp only [List.mem_cons, List.mem_nil_iff, or_false] at ha
          rcases ha with h | h
          · rw [h]; exact ih1 d (by simp) hb
          · rw [h]; exact hargs t (by simp)
        split
        · rename_i ms hms
          split
          · exact .nil
          refine rideMoves_checkableA (.list (fun w hw => ?_) (fun _ hs => by cases hs))
          obtain ⟨m, hm, rfl⟩ := List.mem_map.mp (List.mem_filter.mp hw).1
          have hn := normaliseD_checkableA hd (ih1 d (by simp) (here := here) hb)
          have hmc : m.1.CheckableA := Val.members_checkableA (Val.armRead_checkableA hn) hms _ (List.fst_mem_of_mem_zipIdx hm)
          exact ih1 t (by simp) (b := some (Val.bindIn b m.1)) fun m' hm' => by
            obtain rfl := Option.some.inj hm'
            exact Val.bindIn_checkableA hb hmc
        · split
          · exact .absent
          split
          · refine .call fun a ha => ?_
            simp only [List.mem_cons, List.mem_nil_iff, or_false] at ha
            rcases ha with h | h
            · rw [h]; exact ih1 d (by simp) hb
            · rw [h]; exact hargs t (by simp)
          · exact .nil
      · exact hrest _
    · split
      · rename_i d t
        split
        · refine .call fun a ha => ?_
          simp only [List.mem_cons, List.mem_nil_iff, or_false] at ha
          rcases ha with h | h
          · rw [h]; exact ih1 d (by simp) hb
          · rw [h]; exact hargs t (by simp)
        split
        · rename_i ms hms
          refine rideMoves_checkableA (.map (fun k o w hw => ?_) (fun _ hs => by cases hs))
          obtain ⟨m, hm, hmw⟩ := List.mem_map.mp hw
          simp only [Prod.mk.injEq] at hmw
          obtain ⟨-, -, rfl⟩ := hmw
          have hn := normaliseD_checkableA hd (ih1 d (by simp) (here := here) hb)
          refine mergeKeys_checkableA (fun _ h => absurd h List.not_mem_nil) (fun p hp => ?_) m hm
          obtain ⟨m', hm', rfl⟩ := List.mem_map.mp hp
          have hmc : m'.2.CheckableA := Val.keyedMembers_checkableA (Val.armRead_checkableA hn) hms m' hm'
          exact ih1 t (by simp) (b := some (Val.bindIn b m'.2)) fun m'' hm'' => by
            obtain rfl := Option.some.inj hm''
            exact Val.bindIn_checkableA hb hmc
        · split
          · exact .absent
          split
          · refine .call fun a ha => ?_
            simp only [List.mem_cons, List.mem_nil_iff, or_false] at ha
            rcases ha with h | h
            · rw [h]; exact ih1 d (by simp) hb
            · rw [h]; exact hargs t (by simp)
          · exact .nil
      · rename_i d t k
        have hcall : (Val.call .pack [resolveD ds b here d, t, k]).CheckableA := by
          refine .call fun a ha => ?_
          simp only [List.mem_cons, List.mem_nil_iff, or_false] at ha
          rcases ha with h | h | h
          · rw [h]; exact ih1 d (by simp) hb
          · rw [h]; exact hargs t (by simp)
          · rw [h]; exact hargs k (by simp)
        split
        · exact hcall
        split
        · rename_i ms hms
          have hn := normaliseD_checkableA hd (ih1 d (by simp) (here := here) hb)
          split
          · exact Val.waiting_checkableA
          split
          · exact hcall
          split
          · rename_i ss hss
            refine rideMoves_checkableA (.map (fun k' o w hw => ?_) (fun _ hs => by cases hs))
            obtain ⟨m, hm, hmw⟩ := List.mem_map.mp hw
            simp only [Prod.mk.injEq] at hmw
            obtain ⟨-, -, rfl⟩ := hmw
            refine mergeKeys_checkableA (fun _ h => absurd h List.not_mem_nil) (fun p hp => ?_) m hm
            obtain ⟨m', hm', rfl⟩ := List.mem_map.mp hp
            have hmc : m'.1.2.CheckableA :=
              Val.segMembers_checkableA (Val.armRead_checkableA hn) hms m'.1 (List.of_mem_zip hm').1
            exact ih1 t (by simp) (b := some (Val.bindIn b m'.1.2)) fun m'' hm'' => by
              obtain rfl := Option.some.inj hm''
              exact Val.bindIn_checkableA hb hmc
          · exact .nil
        · split
          · exact .absent
          split
          · exact hcall
          · exact .nil
      · exact hrest _
    · split
      · rename_i v t
        have hcall : (Val.call .apply [resolveD ds b here v, t]).CheckableA := by
          refine .call fun a ha => ?_
          simp only [List.mem_cons, List.mem_nil_iff, or_false] at ha
          rcases ha with h | h
          · rw [h]; exact ih1 v (by simp) hb
          · rw [h]; exact hargs t (by simp)
        split
        · exact hcall
        split
        · exact .absent
        split
        · exact hcall
        · have hn := normaliseD_checkableA hd (ih1 v (by simp) (here := here) hb)
          exact ih1 t (by simp) (b := some _) (here := here) fun m' hm' => by
            obtain rfl := Option.some.inj hm'
            exact Val.bindIn_checkableA hb hn
      · exact hrest _
    · split
      · split
        · refine .call fun a ha => ?_
          simp only [List.mem_cons, List.mem_nil_iff, or_false] at ha
          rw [ha]; exact ih1 _ (by simp) hb
        split
        · exact .absent
        · exact maybeOf_checkableA (ih1 _ (by simp) hb)
      · rename_i v _
        split
        · refine .call fun a ha => ?_
          simp only [List.mem_singleton] at ha
          rw [ha]; exact ih1 v (by simp) hb
        split
        · exact maybeAtOf_checkableA (ih1 v (by simp) hb)
        · exact maybeOf_checkableA (ih1 v (by simp) hb)
      · refine .call fun a ha => ?_
        obtain ⟨a₀, ha₀, rfl⟩ := mem_resolveItems ha
        exact ih1 a₀ ha₀ hb
    · split
      · rename_i s t
        have hcall : (Val.call .emit [resolveD ds b here s, t]).CheckableA := by
          refine .call fun a ha => ?_
          simp only [List.mem_cons, List.mem_nil_iff, or_false] at ha
          rcases ha with h | h
          · rw [h]; exact ih1 s (by simp) hb
          · rw [h]; exact hargs t (by simp)
        split
        · exact hcall
        split
        · exact hcall
        split
        · rename_i ms hms
          have hn := normaliseD_checkableA hd (ih1 s (by simp) (here := here) hb)
          have hE := (ih t (by simp)).2
          have hTM : ∀ m, m.CheckableA → (resolveD ds (some (Val.bindIn b m)) none t).CheckableA := fun m hmc =>
            ih1 t (by simp) (b := some (Val.bindIn b m)) (here := none) fun m' hm' => by
              obtain rfl := Option.some.inj hm'
              exact Val.bindIn_checkableA hb hmc
          split
          · rename_i ps hps
            refine rideMoves_checkableA (.list (fun w hw => ?_) (fun _ hs => by cases hs))
            refine foldl_keeps (Q := fun o : Option (List Val) => ∀ ps, o = some ps → ∀ w, w ∈ ps → w.CheckableA)
              ?_ ?_ ps hps w hw
            · intro ps' h' w' hw'
              obtain rfl := Option.some.inj h'
              exact absurd hw' List.not_mem_nil
            · intro m hm o ho ps' hps'
              have hmc : m.CheckableA := Val.members_checkableA hn hms m hm
              cases o with
              | none => exact absurd hps' (by simp)
              | some pre =>
                have hpre := ho pre rfl
                dsimp only [Option.bind] at hps'
                split at hps'
                · rename_i k hk
                  obtain ⟨x, hx, rfl⟩ := Option.map_eq_some_iff.mp hps'
                  intro w' hw'
                  rcases List.mem_append.mp hw' with hw' | hw'
                  · exact hpre w' hw'
                  · exact hE (Val.bindIn b m) here pre.length k x (Val.bindIn_checkableA hb hmc) (.inl hx) w' hw'
                · rename_i qs hq
                  obtain rfl := Option.some.inj hps'
                  intro w' hw'
                  rcases List.mem_append.mp hw' with hw' | hw'
                  · exact hpre w' hw'
                  · exact emitPlan_checkableA hd (hTM m hmc) hq w' hw'
                · exact absurd hps' (by simp)
          · exact hcall
        · split
          · exact .absent
          · exact hcall
      · exact hrest _
    · exact indexHere_checkableA hargs
    · exact outerOf_checkableA hb hargs
    · exact hrest _
  | hole =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    simp only [resolveD]
    cases b with
    | none => exact .hole
    | some m => exact Val.bound_checkableA (hb m rfl)
  | keyUp =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    simp only [resolveD]
    cases here with
    | none => exact .keyUp
    | some pos => exact keyUpAt_checkableA pos _
  | @path p =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    simp only [resolveD]; exact nodeRef_checkableA (Val.mapBound_checkableA hb) p
  | formatTyped hg =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    simp only [resolveD]; exact .formatTyped hg
  | _ =>
    refine ⟨fun {b here} hb => ?_, emitsA_of_none (fun _ _ _ _ => by simp [emitTableD]) (fun _ _ _ => by simp [emitBodyD])⟩
    simp only [resolveD]; constructor

theorem resolveD_checkableA {ds : Decls} (hd : ∀ d, d ∈ ds → d.2.CheckableA) {v : Val}
    (h : v.CheckableA) : ∀ {b : Option Val} {here : Option (List Step)}, (∀ m, b = some m → m.CheckableA) →
      (resolveD ds b here v).CheckableA :=
  (resolveD_emits_checkableA hd h).1

/-- A document whose schema the checker can read reads as its expansion. -/
theorem readR_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) :
    (ds.readR S).CheckableA := by
  unfold Decls.readR
  exact Val.directed_checkableA
    (resolveD_checkableA hb (filled_checkableA (expand_checkableA hb hS)) fun _ h => nomatch h)

/-- A document read against data reads to a term the checker can read
wherever the document alone does. -/
theorem readJ_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : (ds.readR S).CheckableA) (j : Data) : (ds.readJ S j).CheckableA :=
  resolveD_checkableA hb (.meet (expandF_checkableA hb _ _ hS) (Data.term_checkableA j)) fun _ h => nomatch h

/-- A document whose schema the checker can read reads, with its keys as
written, as a term it can read too. -/
theorem readU_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) :
    (ds.readU S).CheckableA := by
  unfold Decls.readU
  exact Val.directed_checkableA
    (resolveD_checkableA hb (filled_checkableA (expand_checkableA hb hS)) fun _ h => nomatch h)

/-- The first pattern the scrutinee's value satisfies selects its result. -/
theorem selectArm_first {ds : Decls} {x : Data} {p r : Val} {arms : List (Val × Val)} {d : Option Val}
    (h : checkR ds (ds.ownLengths p) x = true) : selectArm ds x ((p, r) :: arms) d = r := by
  simp [selectArm, h]

/-- A pattern the value does not satisfy is passed over. -/
theorem selectArm_next {ds : Decls} {x : Data} {p r : Val} {arms : List (Val × Val)} {d : Option Val}
    (h : checkR ds (ds.ownLengths p) x = false) : selectArm ds x ((p, r) :: arms) d = selectArm ds x arms d := by
  simp [selectArm, h]

/-- The default answers where no pattern is satisfied, and where there is
none the selection is `nil`: an error, not an empty answer. -/
theorem selectArm_default {ds : Decls} {x : Data} {d : Option Val} : selectArm ds x [] d = d.getD .nil := rfl

/-- A `filter` read at a position over a list that holds no conflict
keeps the elements its condition takes as the terms they are, in their
order, but a marked one and absence, the condition read for each
element it tries, at the index the element takes among those kept,
carrying the moves its source holds. -/
theorem resolveD_filter_list {ds : Decls} {b : Option Val} {pos : List Step} {s c : Val}
    {items : List Val} {sp : Option Val} {cl : Bool}
    (hc : ds.clashes (resolveD ds b (some pos) s) = false)
    (hw : ds.filterWaits (resolveD ds b (some pos) s) c = false)
    (hl : (normaliseD ds (resolveD ds b (some pos) s)).unride = .list items sp cl) :
    resolveD ds b (some pos) (.filter s c) =
      (Val.list (keptTerms (fun i v =>
        filterTakes ds (ds.tried (stepped (some pos) (.seg (.idx i)))
          (resolveD ds (some (Val.bindIn b v)) (stepped (some pos) (.seg (.idx i))) c)) v) 0 (filterItems items))
        none false).rideMoves (resolveD ds b (some pos) s).moves := by
  rw [resolveD.eq_2]
  simp only [Option.isNone_some, Bool.false_and, Bool.false_eq_true, ite_false, hc, hw, hl]

/-- A `filter` read at a position over a scalar, which has no members, is
`nil`, an error, once its condition waits for no path. -/
theorem resolveD_filter_scalar {ds : Decls} {b : Option Val} {pos : List Step} {s c : Val}
    {x : Scalar} (hu : c.unread = false) (h : genD ds (resolveD ds b (some pos) s) = some x.data)
    (hn : (normaliseD ds (resolveD ds b (some pos) s)).unride = .lit x) :
    resolveD ds b (some pos) (.filter s c) = .nil := by
  have hw : ds.filterWaits (resolveD ds b (some pos) s) c = false := by
    simp [Decls.filterWaits, hu, h]
  rw [resolveD.eq_2]
  simp only [Option.isNone_some, Bool.false_and, Bool.false_eq_true, ite_false, hw, hn, h]
  split
  · rfl
  · cases x <;> rfl

/-! ## The folds

`sum` of an empty bag is the integer zero, and an empty bag has no
least member and no greatest. `least` answers a member no other is
below, and `greatest` one no other is above, by exact value. -/

theorem Number.sum_nil : Number.sum [] = some (.integer ⟨0, by decide⟩) := rfl

theorem Number.least_nil : Number.least [] = none := rfl

theorem Number.greatest_nil : Number.greatest [] = none := rfl

theorem Number.not_lt_iff {a b : Number} : ¬ a.lt b ↔ b.le a := Int.not_lt

theorem foldl_least_mem : ∀ (xs : List Number) (acc : Number),
    xs.foldl (fun acc y => if y.lt acc then y else acc) acc = acc ∨
      xs.foldl (fun acc y => if y.lt acc then y else acc) acc ∈ xs
  | [], _ => .inl rfl
  | y :: ys, acc => by
    simp only [List.foldl_cons]
    rcases foldl_least_mem ys (if y.lt acc then y else acc) with h | h
    · rw [h]; split
      · exact .inr List.mem_cons_self
      · exact .inl rfl
    · exact .inr (List.mem_cons_of_mem y h)

theorem foldl_least_le : ∀ (xs : List Number) (acc : Number),
    (xs.foldl (fun acc y => if y.lt acc then y else acc) acc).le acc ∧
      ∀ z ∈ xs, (xs.foldl (fun acc y => if y.lt acc then y else acc) acc).le z
  | [], acc => ⟨Int.le_refl _, fun _ h => absurd h List.not_mem_nil⟩
  | y :: ys, acc => by
    simp only [List.foldl_cons]
    obtain ⟨h₁, h₂⟩ := foldl_least_le ys (if y.lt acc then y else acc)
    by_cases hy : y.lt acc
    · simp only [hy, ↓reduceIte] at h₁ h₂ ⊢
      refine ⟨Number.le_trans h₁ (Number.le_of_lt hy), fun z hz => ?_⟩
      rcases List.mem_cons.mp hz with rfl | hz
      · exact h₁
      · exact h₂ z hz
    · simp only [hy, ↓reduceIte] at h₁ h₂ ⊢
      refine ⟨h₁, fun z hz => ?_⟩
      rcases List.mem_cons.mp hz with rfl | hz
      · exact Number.le_trans h₁ (Number.not_lt_iff.mp hy)
      · exact h₂ z hz

theorem foldl_greatest_mem : ∀ (xs : List Number) (acc : Number),
    xs.foldl (fun acc y => if acc.lt y then y else acc) acc = acc ∨
      xs.foldl (fun acc y => if acc.lt y then y else acc) acc ∈ xs
  | [], _ => .inl rfl
  | y :: ys, acc => by
    simp only [List.foldl_cons]
    rcases foldl_greatest_mem ys (if acc.lt y then y else acc) with h | h
    · rw [h]; split
      · exact .inr List.mem_cons_self
      · exact .inl rfl
    · exact .inr (List.mem_cons_of_mem y h)

theorem foldl_greatest_ge : ∀ (xs : List Number) (acc : Number),
    acc.le (xs.foldl (fun acc y => if acc.lt y then y else acc) acc) ∧
      ∀ z ∈ xs, z.le (xs.foldl (fun acc y => if acc.lt y then y else acc) acc)
  | [], acc => ⟨Int.le_refl _, fun _ h => absurd h List.not_mem_nil⟩
  | y :: ys, acc => by
    simp only [List.foldl_cons]
    obtain ⟨h₁, h₂⟩ := foldl_greatest_ge ys (if acc.lt y then y else acc)
    by_cases hy : acc.lt y
    · simp only [hy, ↓reduceIte] at h₁ h₂ ⊢
      refine ⟨Number.le_trans (Number.le_of_lt hy) h₁, fun z hz => ?_⟩
      rcases List.mem_cons.mp hz with rfl | hz
      · exact h₁
      · exact h₂ z hz
    · simp only [hy, ↓reduceIte] at h₁ h₂ ⊢
      refine ⟨h₁, fun z hz => ?_⟩
      rcases List.mem_cons.mp hz with rfl | hz
      · exact Number.le_trans (Number.not_lt_iff.mp hy) h₁
      · exact h₂ z hz

/-- `least` answers one of the members. -/
theorem Number.least_mem {xs : List Number} {x : Number} (h : Number.least xs = some x) : x ∈ xs := by
  cases xs with
  | nil => exact absurd h (by simp [Number.least])
  | cons y ys =>
    simp only [Number.least, Option.some.injEq] at h
    subst h
    rcases foldl_least_mem ys y with h | h
    · rw [h]; exact List.mem_cons_self
    · exact List.mem_cons_of_mem y h

/-- No member is below what `least` answers. -/
theorem Number.least_lowest {xs : List Number} {x y : Number} (h : Number.least xs = some x)
    (hy : y ∈ xs) : ¬ y.lt x := by
  cases xs with
  | nil => exact absurd hy List.not_mem_nil
  | cons z zs =>
    simp only [Number.least, Option.some.injEq] at h
    subst h
    obtain ⟨h₁, h₂⟩ := foldl_least_le zs z
    apply Number.not_lt_iff.mpr
    rcases List.mem_cons.mp hy with rfl | hy
    · exact h₁
    · exact h₂ y hy

/-- `greatest` answers one of the members. -/
theorem Number.greatest_mem {xs : List Number} {x : Number} (h : Number.greatest xs = some x) :
    x ∈ xs := by
  cases xs with
  | nil => exact absurd h (by simp [Number.greatest])
  | cons y ys =>
    simp only [Number.greatest, Option.some.injEq] at h
    subst h
    rcases foldl_greatest_mem ys y with h | h
    · rw [h]; exact List.mem_cons_self
    · exact List.mem_cons_of_mem y h

/-- No member is above what `greatest` answers. -/
theorem Number.greatest_highest {xs : List Number} {x y : Number} (h : Number.greatest xs = some x)
    (hy : y ∈ xs) : ¬ x.lt y := by
  cases xs with
  | nil => exact absurd hy List.not_mem_nil
  | cons z zs =>
    simp only [Number.greatest, Option.some.injEq] at h
    subst h
    obtain ⟨h₁, h₂⟩ := foldl_greatest_ge zs z
    apply Number.not_lt_iff.mpr
    rcases List.mem_cons.mp hy with rfl | hy
    · exact h₁
    · exact h₂ y hy

/-! ## Ill-formed terms -/

mutual
/-- Whether a term holds a hole that nothing binds where it is written,
`h` naming the declarations whose bodies hold one (`Decls.holeNames`):
the hole or such a name, at any depth, but in the template of a
generator or an `apply` and in a `filter`'s condition, whose holes
those bind, where only what `Val.tmplFree` finds counts, and in an
`emit`'s table that is a name, which `emit` reads as its rules
(ruling 34). -/
def Val.freeHole (h : String → Bool) : Val → Bool
  | .hole => true
  | .call .outer args => levelOf args == some 0
  | .alias n => h n
  | .call .each (d :: ts) | .call .pack (d :: ts) | .call .apply (d :: ts) => d.freeHole h || tmplItems h ts
  | .call .emit [d, .alias _] => d.freeHole h
  | .call .emit (d :: ts) => d.freeHole h || tmplItems h ts
  | .call _ args => freeItems h args
  | .filter s c => s.freeHole h || c.tmplFree h
  | .map fs spread _ => freeFields h fs || freeOpt h spread
  | .list items spread _ => freeItems h items || freeOpt h spread
  | .meet a b => a.freeHole h || b.freeHole h
  | .or arms => freeArms h arms
  | .pref _ x => x.freeHole h
  | .ride _ v _ => v.freeHole h
  | .link v t => v.freeHole h || t.freeHole h
  | .len c => c.freeHole h
  | .nof n cs => n.freeHole h || freeItems h cs
  | .must c _ => c.freeHole h
  | .when c t e => c.freeHole h || t.freeHole h || freeOpt h e
  | .contains c n => c.freeHole h || n.freeHole h
  | .rest t cs => t.freeHole h || freeCovers h cs
  | .select s arms d => s.freeHole h || freePairs h arms || freeOpt h d
  | _ => false

/-- Whether a template holds what its binder does not bind: a name whose
body holds a hole nothing binds, since a hole binds only where it is
written, and a hole in a spread's template, which binds none and which
no generator reaches, at any depth; but not a hole written elsewhere in
it, nor an `emit`'s table that is a name. -/
def Val.tmplFree (h : String → Bool) : Val → Bool
  | .alias n => h n
  | .call .emit [d, .alias _] => d.tmplFree h
  | .call _ args => tmplItems h args
  | .filter s c => s.tmplFree h || c.tmplFree h
  | .map fs spread _ => tmplFields h fs || freeOpt h spread
  | .list items spread _ => tmplItems h items || freeOpt h spread
  | .meet a b => a.tmplFree h || b.tmplFree h
  | .or arms => tmplArms h arms
  | .pref _ x => x.tmplFree h
  | .ride _ v _ => v.tmplFree h
  | .link v t => v.tmplFree h || t.tmplFree h
  | .len c => c.tmplFree h
  | .nof n cs => n.tmplFree h || tmplItems h cs
  | .must c _ => c.tmplFree h
  | .when c t e => c.tmplFree h || t.tmplFree h || tmplOpt h e
  | .contains c n => c.tmplFree h || n.tmplFree h
  | .rest t cs => t.tmplFree h || tmplCovers h cs
  | .select s arms d => s.tmplFree h || tmplPairs h arms || tmplOpt h d
  | _ => false

def freeItems (h : String → Bool) : List Val → Bool
  | [] => false
  | v :: vs => v.freeHole h || freeItems h vs

def freeFields (h : String → Bool) : List (String × Bool × Val) → Bool
  | [] => false
  | (_, _, v) :: fs => v.freeHole h || freeFields h fs

def freeOpt (h : String → Bool) : Option Val → Bool
  | none => false
  | some s => s.freeHole h

def freeArms (h : String → Bool) : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => a.freeHole h || freeArms h arms

def freePairs (h : String → Bool) : List (Val × Val) → Bool
  | [] => false
  | (p, r) :: ps => p.freeHole h || r.freeHole h || freePairs h ps

def freeCovers (h : String → Bool) : List Cover → Bool
  | [] => false
  | (c, k, m) :: cs => freeOpt h c || freeOpt h k || freeOpt h m || freeCovers h cs

def tmplItems (h : String → Bool) : List Val → Bool
  | [] => false
  | v :: vs => v.tmplFree h || tmplItems h vs

def tmplFields (h : String → Bool) : List (String × Bool × Val) → Bool
  | [] => false
  | (_, _, v) :: fs => v.tmplFree h || tmplFields h fs

def tmplOpt (h : String → Bool) : Option Val → Bool
  | none => false
  | some s => s.tmplFree h

def tmplArms (h : String → Bool) : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => a.tmplFree h || tmplArms h arms

def tmplPairs (h : String → Bool) : List (Val × Val) → Bool
  | [] => false
  | (p, r) :: ps => p.tmplFree h || r.tmplFree h || tmplPairs h ps

def tmplCovers (h : String → Bool) : List Cover → Bool
  | [] => false
  | (c, k, m) :: cs => tmplOpt h c || tmplOpt h k || tmplOpt h m || tmplCovers h cs
end

mutual
/-- Whether a term holds an `outer(n)` that names no generator (ruling
91), `d` the generators around it that bind `_`: a count not written as
one (`levelOf`), or one that reaches past them, which in a name's body
(`body`) is past the body's own, `outer(0)` there being `_`; or a name
`o` holds as one whose body holds such an `outer`. Each template of a
generator, of an `apply` and of a `filter` is a level, an `emit`'s table
among them, and the count starts again in a spread's template, which
binds none. -/
def Val.outerFree (o : String → Bool) (body : Bool) (d : ℕ) : Val → Bool
  | .call .outer args =>
    match levelOf args with
    | some k => d ≤ k && (!body || 0 < k)
    | none => true
  | .alias n => o n
  | .call .each (x :: ts) | .call .pack (x :: ts) | .call .apply (x :: ts) | .call .emit (x :: ts) =>
    x.outerFree o body d || outerItems o body (d + 1) ts
  | .call _ args => outerItems o body d args
  | .filter s c => s.outerFree o body d || c.outerFree o body (d + 1)
  | .map fs spread _ => outerFields o body d fs || outerOpt o false 0 spread
  | .list items spread _ => outerItems o body d items || outerOpt o false 0 spread
  | .meet a b => a.outerFree o body d || b.outerFree o body d
  | .or arms => outerArms o body d arms
  | .pref _ x => x.outerFree o body d
  | .ride _ v _ => v.outerFree o body d
  | .link v t => v.outerFree o body d || t.outerFree o body d
  | .len c => c.outerFree o body d
  | .nof n cs => n.outerFree o body d || outerItems o body d cs
  | .must c _ => c.outerFree o body d
  | .when c t e => c.outerFree o body d || t.outerFree o body d || outerOpt o body d e
  | .contains c n => c.outerFree o body d || n.outerFree o body d
  | .rest t cs => t.outerFree o body d || outerCovers o body d cs
  | .select s arms e => s.outerFree o body d || outerPairs o body d arms || outerOpt o body d e
  | _ => false

def outerItems (o : String → Bool) (body : Bool) (d : ℕ) : List Val → Bool
  | [] => false
  | v :: vs => v.outerFree o body d || outerItems o body d vs

def outerFields (o : String → Bool) (body : Bool) (d : ℕ) : List (String × Bool × Val) → Bool
  | [] => false
  | (_, _, v) :: fs => v.outerFree o body d || outerFields o body d fs

def outerOpt (o : String → Bool) (body : Bool) (d : ℕ) : Option Val → Bool
  | none => false
  | some s => s.outerFree o body d

def outerArms (o : String → Bool) (body : Bool) (d : ℕ) : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => a.outerFree o body d || outerArms o body d arms

def outerPairs (o : String → Bool) (body : Bool) (d : ℕ) : List (Val × Val) → Bool
  | [] => false
  | (p, r) :: ps => p.outerFree o body d || r.outerFree o body d || outerPairs o body d ps

def outerCovers (o : String → Bool) (body : Bool) (d : ℕ) : List Cover → Bool
  | [] => false
  | (c, k, m) :: cs => outerOpt o body d c || outerOpt o body d k || outerOpt o body d m || outerCovers o body d cs
end

theorem mem_stagedFields {ds : Decls} {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val}
    (h : (k, o, w) ∈ stagedFields ds fs) : ∃ v, (k, o, v) ∈ fs ∧ w = v.stagedMeets ds := by
  induction fs with
  | nil => simp [stagedFields] at h
  | cons f fs ih =>
    obtain ⟨k', o', v'⟩ := f
    simp only [stagedFields, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨rfl, rfl, rfl⟩ | h
    · exact ⟨v', .head _, rfl⟩
    · obtain ⟨v, hv, rfl⟩ := ih h
      exact ⟨v, .tail _ hv, rfl⟩

theorem mem_stagedItems {ds : Decls} {items : List Val} {w : Val} (h : w ∈ stagedItems ds items) :
    ∃ v, v ∈ items ∧ w = v.stagedMeets ds := by
  induction items with
  | nil => simp [stagedItems] at h
  | cons v vs ih =>
    simp only [stagedItems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨v, .head _, rfl⟩
    · obtain ⟨u, hu, rfl⟩ := ih h
      exact ⟨u, .tail _ hu, rfl⟩

theorem mem_stagedArms {ds : Decls} {arms : List (ℕ × Val)} {p : ℕ × Val} (h : p ∈ stagedArms ds arms) :
    ∃ a, (p.1, a) ∈ arms ∧ p.2 = a.stagedMeets ds := by
  induction arms with
  | nil => simp [stagedArms] at h
  | cons q arms ih =>
    obtain ⟨r, a⟩ := q
    simp only [stagedArms, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨a, .head _, rfl⟩
    · obtain ⟨b, hb, he⟩ := ih h
      exact ⟨b, .tail _ hb, he⟩

theorem mem_withRecordArms {r : Record} {arms : List (ℕ × Val)} {p : ℕ × Val}
    (h : p ∈ withRecordArms r arms) : ∃ a, (p.1, a) ∈ arms ∧ p.2 = a.withRecord r := by
  induction arms with
  | nil => simp [withRecordArms] at h
  | cons q arms ih =>
    obtain ⟨n, a⟩ := q
    simp only [withRecordArms, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨a, .head _, rfl⟩
    · obtain ⟨b, hb, he⟩ := ih h
      exact ⟨b, .tail _ hb, he⟩

theorem recordArms_checkableA {arms : List (ℕ × Val)} (h : ∀ p, p ∈ arms → p.2.CheckableA) :
    (recordArms arms).CheckableA := by
  unfold recordArms
  split
  · exact .or fun r a hm => h (r, a) hm
  · split
    · exact .nil
    · exact mkOr_checkableA fun p hp => h p (List.mem_filter.mp hp).1

/-- Meeting a record in keeps a term the checker reads one it reads. -/
theorem withRecord_checkableA {r : Record} {v : Val} (h : v.CheckableA) :
    (v.withRecord r).CheckableA := by
  induction h with
  | @or arms _ ih =>
    simp only [Val.withRecord]
    refine recordArms_checkableA fun p hp => ?_
    obtain ⟨a, ha, he⟩ := mem_withRecordArms hp
    rw [he]
    exact ih p.1 a ha
  | pref _ ih => simp only [Val.withRecord]; exact .pref ih
  | @ride k v s hv ih =>
    cases k <;> simp only [Val.withRecord] <;>
      first
      | exact .ride ih
      | (split
         · exact .ride hv
         · exact .nil)
  | link _ ht ih _ => simp only [Val.withRecord]; exact .link ih ht
  | _ => simp only [Val.withRecord]; exact .ride (by constructor <;> assumption)

/-- Reading the meets keeps a term the checker reads one it reads. -/
theorem stagedMeets_checkableA {ds : Decls} {v : Val} (h : v.CheckableA) :
    (v.stagedMeets ds).CheckableA := by
  induction h with
  | meet _ _ iha ihb =>
    simp only [Val.stagedMeets]
    split
    · exact .nil
    · exact .meet iha ihb
  | @map fs spread closed _ hs ihf _ =>
    simp only [Val.stagedMeets]
    refine .map (fun k o w hw => ?_) hs
    obtain ⟨v, hv, rfl⟩ := mem_stagedFields hw
    exact ihf k o v hv
  | @list items spread closed _ hs ihi _ =>
    simp only [Val.stagedMeets]
    refine .list (fun w hw => ?_) hs
    obtain ⟨v, hv, rfl⟩ := mem_stagedItems hw
    exact ihi v hv
  | @or arms _ ih =>
    simp only [Val.stagedMeets]
    split
    · exact .nil
    refine mkOr_checkableA fun p hp => ?_
    obtain ⟨q, hq, hpq⟩ := List.mem_flatMap.mp (List.mem_filter.mp hp).1
    obtain ⟨a, ha, he⟩ := mem_stagedArms hq
    have hq' : q.2.CheckableA := by rw [he]; exact ih q.1 a ha
    exact flattenArm_checkableA hq' p hpq
  | pref _ ih => simp only [Val.stagedMeets]; exact .pref ih
  | @ride k v r _ ih =>
    cases k <;> simp only [Val.stagedMeets] <;> first | exact .ride ih | exact withRecord_checkableA ih
  | link _ ht ih _ => simp only [Val.stagedMeets]; exact .link ih ht
  | _ => simp only [Val.stagedMeets]; constructor <;> assumption

theorem mem_heldFields {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val}
    (h : (k, o, w) ∈ heldFields fs) : ∃ v, (k, o, v) ∈ fs ∧ w = v.held := by
  induction fs with
  | nil => simp [heldFields] at h
  | cons f fs ih =>
    obtain ⟨k', o', v'⟩ := f
    simp only [heldFields, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨rfl, rfl, rfl⟩ | h
    · exact ⟨v', .head _, rfl⟩
    · obtain ⟨v, hv, rfl⟩ := ih h
      exact ⟨v, .tail _ hv, rfl⟩

theorem mem_heldItems {items : List Val} {w : Val} (h : w ∈ heldItems items) :
    ∃ v, v ∈ items ∧ w = v.held := by
  induction items with
  | nil => simp [heldItems] at h
  | cons v vs ih =>
    simp only [heldItems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨v, .head _, rfl⟩
    · obtain ⟨u, hu, rfl⟩ := ih h
      exact ⟨u, .tail _ hu, rfl⟩

theorem mem_heldArms {arms : List (ℕ × Val)} {p : ℕ × Val} (h : p ∈ heldArms arms) :
    ∃ a, (p.1, a) ∈ arms ∧ p.2 = a.held := by
  induction arms with
  | nil => simp [heldArms] at h
  | cons q arms ih =>
    obtain ⟨n, a⟩ := q
    simp only [heldArms, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨a, .head _, rfl⟩
    · obtain ⟨b, hb, he⟩ := ih h
      exact ⟨b, .tail _ hb, he⟩

/-- Holding each value to its record keeps a term the checker reads one
it reads. -/
theorem held_checkableA {v : Val} (h : v.CheckableA) : v.held.CheckableA := by
  induction h with
  | meet _ _ iha ihb => simp only [Val.held]; exact .meet iha ihb
  | @map fs spread closed _ hs ihf _ =>
    simp only [Val.held]
    refine .map (fun k o w hw => ?_) hs
    obtain ⟨v, hv, rfl⟩ := mem_heldFields hw
    exact ihf k o v hv
  | @list items spread closed _ hs ihi _ =>
    simp only [Val.held]
    refine .list (fun w hw => ?_) hs
    obtain ⟨v, hv, rfl⟩ := mem_heldItems hw
    exact ihi v hv
  | @or arms _ ih =>
    simp only [Val.held]
    refine recordArms_checkableA fun p hp => ?_
    obtain ⟨a, ha, he⟩ := mem_heldArms hp
    rw [he]
    exact ih p.1 a ha
  | pref _ ih => simp only [Val.held]; exact .pref ih
  | @ride k v r _ ih =>
    cases k <;> simp only [Val.held] <;> first | exact .ride ih | exact Val.heldTo_checkableA ih
  | link _ ht ih _ => simp only [Val.held]; exact .link ih ht
  | _ => simp only [Val.held]; constructor <;> assumption

/-- Staging keeps a term the checker reads one it reads. -/
theorem staged_checkableA {ds : Decls} {v : Val} (h : v.CheckableA) : (v.staged ds).CheckableA :=
  held_checkableA (stagedMeets_checkableA h)

/-- Whether a term holds an `ident()`, at any depth. -/
def Val.idents : Val → Bool := Val.holds fun | .ride .ident _ _ => true | _ => false

/-- Whether an `ident()` stands where none may: anywhere in the
document's term, or in a declaration's body but at its top or on a term
of its top meet (`Val.unident`). The place is the text's, so a
declaration no reference reads is held to it as well, as both ports
refuse it with `ident_place` (decision 14 of the design note's §7). -/
def Decls.identMisplaced (ds : Decls) (S : Val) : Bool :=
  S.idents || ds.any fun d => d.2.unident.idents

/-- Whether a list's element holds a position or not as written: a
literal, a kind, a map, a list or absence, under any rider. A name, a
path, a call or a meet could be absence or carry a mark that only a
reading shows, and neither takes a position. -/
def Val.evident : Val → Bool
  | .lit _ | .map _ _ _ | .list _ _ _ | .absent | .any => true
  | .integer | .float | .biginteger | .bigdecimal | .number | .string | .anyString | .boolean => true
  | .mapKind | .listKind | .pathKind => true
  | .ride _ v _ => v.evident
  | _ => false

mutual
/-- A declaration's body with each `key(n)` that reads a step inside it
read as that step's text (`keyUpIn`, ruling 88), `pos` the steps from
the body's top down: a member under its key, an element at the index it
takes among those the list holds a position for, and a spread's
template at the member the spread holds. A key is one text at every use
where its step is the body's own, so the body is held to it used or
not. An element past one whose position only a reading shows
(`Val.evident`) stands at an index no one knows yet, so its keys are
read from the element down. The template of an `each` or a `pack`, an
`emit`'s table, a `filter`'s condition and a link's template stand
where their instances land, so their keys stay as written. With `top`,
`pos` starts at the document's top and the term stands there, so a key
that climbs past the top reads as it does at a place (`keyUpAt`): the
term at a path as a call reads it for data (ruling 93). -/
def Val.keysIn (pos : List Step) (top : Bool := false) : Val → Val
  | .keyUp n => if top then keyUpAt pos n else keyUpIn pos n
  | .call .index args => if top then indexAt pos args else indexIn pos args
  | .map fs spread closed => .map (keysInFields pos top fs) (keysInSpread (pos ++ [.spread]) top spread) closed
  | .list items spread closed =>
    .list (keysInElems pos top true 0 items) (keysInSpread (pos ++ [.spread]) top spread) closed
  | .meet a b => .meet (a.keysIn pos top) (b.keysIn pos top)
  | .or arms => .or (keysInArms pos top arms)
  | .pref r x => .pref r (x.keysIn pos top)
  | .ride k v r => .ride k (v.keysIn pos top) r
  | .link v lt => .link (v.keysIn pos top) lt
  | .call f args =>
    .call f (match f with
      | .each | .pack | .emit | .apply => keysInHead pos top args
      | _ => keysInItems pos top args)
  | .len c => .len (c.keysIn pos top)
  | .must c m => .must (c.keysIn pos top) m
  | .nof n cs => .nof (n.keysIn pos top) (keysInItems pos top cs)
  | .when c t e => .when (c.keysIn pos top) (t.keysIn pos top) (keysInSpread pos top e)
  | .contains c n => .contains (c.keysIn pos top) (n.keysIn pos top)
  | .select s arms d => .select (s.keysIn pos top) (keysInPairs pos top arms) (keysInSpread pos top d)
  | .filter s c => .filter (s.keysIn pos top) c
  | v => v

def keysInFields (pos : List Step) (top : Bool) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.keysIn (pos ++ [.seg (.key k)]) top) :: keysInFields pos top fs

def keysInElems (pos : List Step) (top : Bool) : Bool → ℕ → List Val → List Val
  | _, _, [] => []
  | known, i, v :: vs =>
    v.keysIn (if known then pos ++ [.seg (.idx i)] else []) (top && known) ::
      keysInElems pos top (known && v.evident) (if v.isAbsent || v.marked then i else i + 1) vs

def keysInItems (pos : List Step) (top : Bool) : List Val → List Val
  | [] => []
  | v :: vs => v.keysIn pos top :: keysInItems pos top vs

def keysInHead (pos : List Step) (top : Bool) : List Val → List Val
  | [] => []
  | v :: vs => v.keysIn pos top :: vs

def keysInArms (pos : List Step) (top : Bool) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: arms => (r, a.keysIn pos top) :: keysInArms pos top arms

def keysInPairs (pos : List Step) (top : Bool) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.keysIn pos top, r.keysIn pos top) :: keysInPairs pos top ps

def keysInSpread (pos : List Step) (top : Bool) : Option Val → Option Val
  | none => none
  | some s => some (s.keysIn pos top)
end

mutual
/-- A term with each part that waits for a place read as what any place
could make of it: a hole as `any`, a `key(n)` as any string, since a
key is text wherever it lands, and a call or a trial that holds either,
or a name `w` reads as waiting, as `any`. A name itself stays, so that
it reads its own body so read, what that body fixes kept. Such a call
reads as `nil` instead where it takes another count of arguments
(`Fn.takes`), or where an argument both ports read as written doesn't
stand by `ill`: any of a call's but the template of an `each` or a
`pack` and an `emit`'s table, a size, the count of `nof` and
`contains`, the condition of `must`, and the scrutinee or source of
`match` and `filter`. -/
def Val.unplaced (w : String → Bool) (ill : Val → Bool) : Val → Val
  | .hole => .any
  | .keyUp _ => .anyString
  | .call .index args => if levelOf args = none then .nil else .integer
  | .map fs spread closed => .map (unplacedFields w ill fs) spread closed
  | .list items spread closed => .list (unplacedItems w ill items) spread closed
  | .meet a b => .meet (a.unplaced w ill) (b.unplaced w ill)
  | .or arms => .or (unplacedArms w ill arms)
  | .pref r x => .pref r (x.unplaced w ill)
  | .ride k v r => .ride k (v.unplaced w ill) r
  | .link v lt => .link (v.unplaced w ill) lt
  | .call f args =>
    if !(Val.call f args).waits w then .call f args
    else if !f.takes args.length || (match f with
      | .each | .pack | .emit | .apply => headIll w ill args
      | _ => argsIll w ill args) then .nil else .any
  | .len c => if !c.waits w then .len c else if ill (c.unplaced w ill) then .nil else .any
  | .must c m => if !c.waits w then .must c m else if ill (c.unplaced w ill) then .nil else .any
  | .nof n cs =>
    if !(Val.nof n cs).waits w then .nof n cs else if ill (n.unplaced w ill) then .nil else .any
  | .contains c n =>
    if !(Val.contains c n).waits w then .contains c n else if ill (n.unplaced w ill) then .nil else .any
  | .select s arms d =>
    if !(Val.select s arms d).waits w then .select s arms d
    else if ill (s.unplaced w ill) then .nil else .any
  | .filter s c =>
    if !(Val.filter s c).waits w then .filter s c else if ill (s.unplaced w ill) then .nil else .any
  | .alias n => .alias n
  | v => if v.waits w then .any else v

def unplacedFields (w : String → Bool) (ill : Val → Bool) :
    List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.unplaced w ill) :: unplacedFields w ill fs

def unplacedItems (w : String → Bool) (ill : Val → Bool) : List Val → List Val
  | [] => []
  | v :: vs => v.unplaced w ill :: unplacedItems w ill vs

def unplacedArms (w : String → Bool) (ill : Val → Bool) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: arms => (r, a.unplaced w ill) :: unplacedArms w ill arms

def argsIll (w : String → Bool) (ill : Val → Bool) : List Val → Bool
  | [] => false
  | v :: vs => ill (v.unplaced w ill) || argsIll w ill vs

def headIll (w : String → Bool) (ill : Val → Bool) : List Val → Bool
  | [] => false
  | v :: _ => ill (v.unplaced w ill)
end

/-- The names whose bodies wait for the place a use gives them, a body
that names one of them waiting too, read to a fixed point: each round
adds the names whose bodies wait given the names found so far. -/
def Decls.waitNames (ds : Decls) : List String :=
  (List.range ds.length).foldl
    (fun ws _ => (ds.filter fun d => d.2.waits fun n => ws.contains n).map (·.1)) []

/-- Whether a declaration's body does not stand, read where no place is
yet (`Decls.readU`), as the name and as the body itself, so that a dead
or ill-formed body makes the document an error whether or not anything
reads it, a recursive one among them, as both ports answer (decision 17
of the design note's §7). Each body is read with the parts that wait
for the use that places them, a hole or a `key(n)`, read as what any
place could make of them (`Val.unplaced`), and so is a name whose body
waits (`Decls.waitNames`), so that what stands beside them is read. A
`key(n)` that reads a step inside the body is one text at every place,
so it is read as that text first (`Val.keysIn`, ruling 88), and only a
key that reaches the body's own top or above waits. A
waiting call is `nil` where it takes another count of arguments or an
argument it reads as written doesn't stand, read against the bodies
with each waiting part so read (`d0`). A name a source publishes is
read where a destructure takes it, so not here. -/
def Decls.bodyIll (ds : Decls) : Bool :=
  let ks : Decls := ds.map fun d => (d.1, d.2.keysIn [])
  let ws := ks.waitNames
  let w : String → Bool := fun n => ws.contains n
  let d0 : Decls := ks.map fun d => (d.1, d.2.unplaced w fun _ => false)
  let ill : Val → Bool := fun t => ((normaliseD d0 (d0.readU t)).staged d0).illFormed
  let du : Decls := ks.map fun d => (d.1, d.2.unplaced w ill)
  du.any fun d => d.1.toList.head? != some '!' &&
    (((normaliseD du (du.readU (.alias d.1))).staged du).illFormed || ((normaliseD du (du.readU d.2)).staged du).illFormed)

/-- The names whose bodies hold a hole that nothing binds where it is
written, a body that names one of them holding one too, read to a fixed
point as `Decls.waitNames` reads the names that wait. -/
def Decls.holeNames (ds : Decls) : List String :=
  (List.range ds.length).foldl
    (fun hs _ => (ds.filter fun d => d.2.freeHole fun n => hs.contains n).map (·.1)) []

/-- The names whose bodies hold an `outer(n)` that names no generator
(`Val.outerFree`), read to a fixed point as `Decls.holeNames` reads
them. -/
def Decls.outerNames (ds : Decls) : List String :=
  (List.range ds.length).foldl
    (fun os _ => (ds.filter fun d => d.2.outerFree (fun n => os.contains n) true 0).map (·.1)) []

/-- Whether a term writes a call with a count of arguments its function
doesn't take (`Fn.takes`), at any depth, a spread's template among them. -/
def Val.miscounts : Val → Bool := Val.holds fun | .call f args => !f.takes args.length | _ => false

/-- Whether a term writes an `index` whose level isn't written as an
integer of no sign (`levelOf`), at any depth, a reference among them,
which both ports refuse as they read the document (ruling 90). -/
def Val.badIndex : Val → Bool := Val.holds fun | .call .index args => levelOf args == none | _ => false

/-- Whether a document does not stand: an `ident()` out of its place, a
declaration's body that does not stand, a call written with a count of
arguments its function doesn't take or an `index` whose level isn't
written as one (`Val.badIndex`), in the schema or a body and
wherever it stands, an unreached template among them, as both ports
refuse one as they read the document (decision 77 of the design note's
§7), a hole that nothing binds where
it is written, in the schema as written or in the body of a name it
reads, in a trial, an arm or a spread's template alike (ruling 34), an
`outer(n)` that names no generator (`Val.outerFree`, ruling 91), or
the schema with a normal form that does not stand. -/
def Decls.illFormedR (ds : Decls) (S : Val) : Bool :=
  ds.identMisplaced S || ds.bodyIll || S.miscounts || ds.any (·.2.miscounts) ||
    S.badIndex || ds.any (·.2.badIndex) ||
    S.freeHole (fun n => ds.holeNames.contains n) ||
    S.outerFree (fun n => ds.outerNames.contains n) false 0 ||
    ((normaliseD ds (ds.readR S)).staged ds).illFormed

/-! ## The value a document gives with its trials unread

Both ports try a container when no member can still arrive, so a trial
or a size refuses a container at generation, after the fills, where a
scalar it refuses at the meet. The definition reads that moment as the
value the normal form would single out with every trial and size unread
on a map or a list, and asks whether the normal form, read whole,
refuses it. A trial or a size still reads a leaf, so an address it
refuses leaves nothing to single out, which reads `incomplete`
(decision 23 of the design note's §7). -/

/-- What reads a leaf and leaves a map or a list unread: any map, any
list, or what `v` admits. -/
def Val.onLeaves (v : Val) : Val := .or [(0, .mapKind), (0, .listKind), (0, v)]

mutual
/-- A term with its trials and sizes unread on a map or a list: each
`contains`, `rest` and `unique`, a selection and a `filter` as `any`,
and each `len`, `nof`, `must` and `when` read on a leaf alone. -/
def Val.untried : Val → Val
  | .contains _ _ | .rest _ _ | .select _ _ _ | .filter _ _ | .unique _ => .any
  | .len c => (Val.len c).onLeaves
  | .nof n cs => (Val.nof n cs).onLeaves
  | .must c m => (Val.must c m).onLeaves
  | .when c y n => (Val.when c y n).onLeaves
  | .map fs spread closed => .map (untriedFields fs) (untriedSpread spread) closed
  | .list items spread closed => .list (untriedItems items) (untriedSpread spread) closed
  | .or arms => .or (untriedArms arms)
  | .pref r x => .pref r x.untried
  | .meet a b => .meet a.untried b.untried
  | .ride k v r => .ride k v.untried r
  | .link v lt => .link v.untried lt
  | v => v

def untriedFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.untried) :: untriedFields fs

def untriedItems : List Val → List Val
  | [] => []
  | v :: vs => v.untried :: untriedItems vs

def untriedSpread : Option Val → Option Val
  | none => none
  | some s => some s.untried

def untriedArms : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.untried) :: untriedArms as
end

theorem mem_untriedFields {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ untriedFields fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.untried :=
  mem_mapFields rfl fun _ _ _ _ => rfl

theorem mem_untriedItems {items : List Val} {w : Val} :
    w ∈ untriedItems items ↔ ∃ v, v ∈ items ∧ w = v.untried :=
  mem_mapItems rfl fun _ _ => rfl

theorem untriedSpread_eq {spread : Option Val} {t : Val} :
    untriedSpread spread = some t ↔ ∃ s, spread = some s ∧ t = s.untried :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_untriedArms {arms : List (ℕ × Val)} {r : ℕ} {b : Val} :
    (r, b) ∈ untriedArms arms ↔ ∃ a, (r, a) ∈ arms ∧ b = a.untried :=
  mem_mapArms rfl fun _ _ _ => rfl

/-- A term the checker can read stays one with its trials unread. -/
theorem onLeaves_checkableA {v : Val} (h : v.CheckableA) : v.onLeaves.CheckableA := by
  refine .or fun r b hm => ?_
  simp only [List.mem_cons, Prod.mk.injEq, List.mem_nil_iff, or_false] at hm
  rcases hm with ⟨-, rfl⟩ | ⟨-, rfl⟩ | ⟨-, rfl⟩
  · exact .mapKind
  · exact .listKind
  · exact h

theorem untried_checkableA {v : Val} (h : v.CheckableA) : v.untried.CheckableA := by
  induction h with
  | unique | contains _ _ _ _ | rest _ _ _ _ _ _ _ _ => exact .any
  | len hc _ => exact onLeaves_checkableA (.len hc)
  | nof hn hcs _ _ => exact onLeaves_checkableA (.nof hn hcs)
  | must hc _ => exact onLeaves_checkableA (.must hc)
  | when hc ht he _ _ _ => exact onLeaves_checkableA (.when hc ht he)
  | @map fs spread closed _ _ ihf ihs =>
    refine .map ?_ ?_
    · intro k o w hm
      obtain ⟨v, hv, rfl⟩ := mem_untriedFields.mp hm
      exact ihf k o v hv
    · intro t ht
      obtain ⟨s, hs, rfl⟩ := untriedSpread_eq.mp ht
      exact ihs s hs
  | @list items spread closed _ _ ihi ihs =>
    refine .list ?_ ?_
    · intro w hm
      obtain ⟨v, hv, rfl⟩ := mem_untriedItems.mp hm
      exact ihi v hv
    · intro t ht
      obtain ⟨s, hs, rfl⟩ := untriedSpread_eq.mp ht
      exact ihs s hs
  | @or arms _ ih =>
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_untriedArms.mp hm
    exact ih r a ha
  | pref _ ih => exact .pref ih
  | meet _ _ iha ihb => exact .meet iha ihb
  | ride _ ih => exact .ride ih
  | link _ ht ih _ => exact .link ih ht
  | call h _ => simp only [Val.untried]; exact .call h
  | formatTyped h => simp only [Val.untried]; exact .formatTyped h
  | _ => simp only [Val.untried]; constructor

/-- A refusal at generation: with its trials and sizes unread, the term
singles out a value that it, read whole, refuses. -/
def RefusedAt (ds : Decls) (root : Data) (v : Val) : Prop :=
  ∃ c, Gen ds.envE root v.untried c ∧ Refuses ds.envE root v c

/-- Whether a term refuses the value it gives with its trials unread,
computed. -/
def refusedAt (ds : Decls) (v : Val) : Bool :=
  match genD ds v.untried with
  | some c => !checkR ds v c
  | none => false

theorem refusedAt_iff {ds : Decls} {root : Data} (hg : ds.Guarded) (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    {v : Val} (hv : v.CheckableA) : refusedAt ds v = true ↔ RefusedAt ds root v := by
  have hgen : ∀ c, genD ds v.untried = some c ↔ Gen ds.envE root v.untried c :=
    fun c => genWith_iff (untried_checkableA hv) (fun _ j hw _ => checkR_iff hg hb hw j) c
  unfold refusedAt
  constructor
  · intro h
    split at h
    · rename_i c hc
      exact ⟨c, (hgen c).mp hc, (checkR_iff hg hb hv c).mp (by simpa using h)⟩
    · exact nomatch h
  · rintro ⟨c, hc, hr⟩
    rw [(hgen c).mpr hc]
    simp only
    rw [(checkR_iff hg hb hv c).mpr hr]
    rfl

/-! ## The verdict -/

/-- Whether the schema read against the data fails: dead, or holding a
call the reading could not make, where the data's value lies outside
the call's domain, as `add(_, 1)` against `"a"`, which the data's own
refusal is. -/
def Val.fails (v : Val) : Bool := v.dead || v.illFormed

instance (ds : Decls) (S : Val) : Decidable (ds.Declares S) := decidable_of_iff _ Decls.declaresB_iff

instance (ds : Decls) : Decidable ds.Guarded := decidable_of_iff _ Decls.guardedB_iff

/-- The verdict `vet` gives the data `j` against the schema `S` under
the declarations `ds` and the mode `m`, the schema read as its
expansion with its selections made: `error` where the document refers to a name it does not
declare, where its names break the alias-cycle rule, where an
`ident()` stands out of its place, or where the schema's normal form,
staged, does not stand, a hole that nothing binds among what doesn't
(ruling 34); `invalid` where the schema read against the data
(`Decls.readJ`), staged (`Val.staged`) so that a conflict the meet finds
is `nil` and an arm holding one drops, fails, dead or holding a call the
data leaves it unable to make (`Val.fails`), or refuses, read whole, the
value it gives
with its trials and sizes unread; `valid` where it singles out a
value, and without the fill where the data as written is an instance of
the visible part of the schema's normal form, staged, too, or where
`--partial` lets the unresolved pass; and `incomplete` otherwise. -/
def Vet (m : Mode) (ds : Decls) (S : Val) (j : Data) : Verdict → Prop
  | .error => ¬ ds.Declares S ∨ ¬ ds.Guarded ∨ ds.illFormedR S = true
  | .invalid =>
    ds.Declares S ∧ ds.Guarded ∧ ds.illFormedR S = false ∧
      (((normaliseD ds (ds.readJ S j)).staged ds).fails = true ∨
        RefusedAt ds j ((normaliseD ds (ds.readJ S j)).staged ds))
  | .valid =>
    ds.Declares S ∧ ds.Guarded ∧ ds.illFormedR S = false ∧
      ((normaliseD ds (ds.readJ S j)).staged ds).fails = false ∧
      ¬ RefusedAt ds j ((normaliseD ds (ds.readJ S j)).staged ds) ∧
      (m.lax = true ∨
        ∃ j', Gen ds.envE j ((normaliseD ds (ds.readJ S j)).staged ds).visible j' ∧
          (m.fill = true ∨ Admits ds.envE j ((normaliseD ds (ds.readR S)).staged ds).visible j))
  | .incomplete =>
    ds.Declares S ∧ ds.Guarded ∧ ds.illFormedR S = false ∧
      ((normaliseD ds (ds.readJ S j)).staged ds).fails = false ∧
      ¬ RefusedAt ds j ((normaliseD ds (ds.readJ S j)).staged ds) ∧
      m.lax = false ∧
      ¬ ∃ j', Gen ds.envE j ((normaliseD ds (ds.readJ S j)).staged ds).visible j' ∧
        (m.fill = true ∨ Admits ds.envE j ((normaliseD ds (ds.readR S)).staged ds).visible j)

/-- The verdict, computed. -/
def vet (m : Mode) (ds : Decls) (S : Val) (j : Data) : Verdict :=
  if !(ds.declaresB S && ds.guardedB) then .error
  else if ds.illFormedR S then .error
  else if ((normaliseD ds (ds.readJ S j)).staged ds).fails then .invalid
  else if refusedAt ds ((normaliseD ds (ds.readJ S j)).staged ds) then .invalid
  else if m.lax then .valid
  else
    match genD ds ((normaliseD ds (ds.readJ S j)).staged ds).visible with
    | some _ => if m.fill || checkR ds ((normaliseD ds (ds.readR S)).staged ds).visible j then .valid else .incomplete
    | none => .incomplete

section
variable {env : Env} {root : Data}

/-! ## The data is an instance of its own term -/

theorem termMembers_mem {fs : List (String × Data)} {k : String} {o : Bool} {v : Val} :
    (k, o, v) ∈ termMembers fs ↔ ∃ x, (k, x) ∈ fs ∧ o = false ∧ v = x.term := by
  induction fs with
  | nil => simp [termMembers]
  | cons f fs ih =>
    obtain ⟨k', x'⟩ := f
    rw [termMembers, List.mem_cons, ih]
    constructor
    · rintro (h | ⟨x, hm, rfl, rfl⟩)
      · simp only [Prod.mk.injEq] at h
        obtain ⟨rfl, rfl, rfl⟩ := h
        exact ⟨x', List.mem_cons_self, rfl, rfl⟩
      · exact ⟨x, List.mem_cons_of_mem _ hm, rfl, rfl⟩
    · rintro ⟨x, hm, rfl, rfl⟩
      rcases List.mem_cons.mp hm with h | hm'
      · simp only [Prod.mk.injEq] at h
        obtain ⟨rfl, rfl⟩ := h
        exact .inl rfl
      · exact .inr ⟨x, hm', rfl, rfl⟩

theorem termElems_length : ∀ xs : List Data, (termElems xs).length = xs.length
  | [] => rfl
  | _ :: xs => by rw [termElems, List.length_cons, List.length_cons, termElems_length xs]

theorem termElems_getElem? : ∀ (xs : List Data) (i : ℕ), (termElems xs)[i]? = xs[i]?.map Data.term
  | [], _ => by simp [termElems]
  | x :: xs, 0 => by simp [termElems]
  | x :: xs, i + 1 => by
    rw [termElems, List.getElem?_cons_succ, List.getElem?_cons_succ]
    exact termElems_getElem? xs i

mutual
theorem term_admits_self : ∀ j : Data, j.WellFormed → Admits env root j.term j
  | .num _, _ => .num
  | .str _, _ => .str
  | .bool _, _ => .bool
  | .null, _ => .null
  | .addr a, _ => .addr (Addr.opens_refl a)
  | .typed _ _, _ => .typed
  | .map fs, h => by
    cases h with
    | map hn hw =>
      refine .map ?_ ?_ (fun _ h => nomatch h) (fun h => nomatch h)
      · intro k o v x hm hl
        obtain ⟨y, hmem, -, rfl⟩ := termMembers_mem.mp hm
        rw [lookup_eq_some_of_nodup hn hmem] at hl
        obtain rfl := Option.some.inj hl
        exact members_admit_self fs hw k y hmem
      · intro k o v hm hl
        obtain ⟨y, hmem, -, -⟩ := termMembers_mem.mp hm
        rw [lookup_eq_some_of_nodup hn hmem] at hl
        exact nomatch hl
  | .list xs, h => by
    cases h with
    | list hw =>
      refine .list (by rw [termElems_length]; exact Nat.le_refl _) (fun h => nomatch h) ?_
        (fun _ h => nomatch h)
      intro i v x hv hx
      rw [termElems_getElem?, hx] at hv
      obtain rfl := Option.some.inj hv
      exact elems_admit_self xs hw x (List.mem_of_getElem? hx)

theorem members_admit_self : ∀ fs : List (String × Data), (∀ k x, (k, x) ∈ fs → x.WellFormed) →
    ∀ k x, (k, x) ∈ fs → Admits env root x.term x
  | [], _, _, _, hm => absurd hm (List.not_mem_nil)
  | (k', y) :: fs, hw, k, x, hm => by
    rcases List.mem_cons.mp hm with h | hm'
    · simp only [Prod.mk.injEq] at h
      obtain ⟨rfl, rfl⟩ := h
      exact term_admits_self _ (hw _ _ (List.mem_cons_self))
    · exact members_admit_self fs (fun k x hm => hw k x (List.mem_cons_of_mem _ hm)) k x hm'

theorem elems_admit_self : ∀ xs : List Data, (∀ x, x ∈ xs → x.WellFormed) →
    ∀ x, x ∈ xs → Admits env root x.term x
  | [], _, _, hm => absurd hm (List.not_mem_nil)
  | y :: xs, hw, x, hm => by
    rcases List.mem_cons.mp hm with rfl | hm'
    · exact term_admits_self _ (hw _ (List.mem_cons_self))
    · exact elems_admit_self xs (fun x hm => hw x (List.mem_cons_of_mem _ hm)) x hm'
end


mutual
/-- A term made of data expands to itself: it names nothing. -/
theorem expandF_term {ds : Decls} : ∀ (k : ℕ) (j : Data), expandF ds k j.term = j.term
  | 0, _ => rfl
  | _ + 1, .num _ | _ + 1, .str _ | _ + 1, .bool _ | _ + 1, .null | _ + 1, .addr _
  | _ + 1, .typed _ _ => rfl
  | k + 1, .map fs => by
    simp only [Data.term, expandF, Option.map, expandF_termMembers k fs]
  | k + 1, .list xs => by
    simp only [Data.term, expandF, Option.map, expandF_termElems k xs]

theorem expandF_termMembers {ds : Decls} (k : ℕ) : ∀ fs : List (String × Data),
    (termMembers fs).map (fun f => (f.1, f.2.1, expandF ds k f.2.2)) = termMembers fs
  | [] => rfl
  | (_, x) :: fs => by
    simp only [termMembers, List.map_cons, expandF_term k x, expandF_termMembers k fs]

theorem expandF_termElems {ds : Decls} (k : ℕ) : ∀ xs : List Data,
    (termElems xs).map (expandF ds k) = termElems xs
  | [] => rfl
  | x :: xs => by
    simp only [termElems, List.map_cons, expandF_term k x, expandF_termElems k xs]
end

theorem keptPairs_mem : ∀ {keep : ℕ → Data → Bool} {i : ℕ} {ps : List (Val × Data)} {v : Val},
    v ∈ keptPairs keep i ps → ∃ x, (v, x) ∈ ps
  | _, _, [], _, h => nomatch h
  | keep, i, (w, x) :: ps, v, h => by
    unfold keptPairs at h
    split at h
    · rcases List.mem_cons.mp h with rfl | h'
      · exact ⟨x, List.mem_cons_self⟩
      · obtain ⟨y, hy⟩ := keptPairs_mem h'
        exact ⟨y, List.mem_cons_of_mem _ hy⟩
    · obtain ⟨y, hy⟩ := keptPairs_mem h
      exact ⟨y, List.mem_cons_of_mem _ hy⟩

theorem keptFields_checkableA {nf : Val} (hn : nf.CheckableA) (kept : List (String × Data)) :
    (keptFields nf kept).CheckableA := by
  cases hn
  case map fs _ _ hf _ =>
    refine .map (fun k o v hv => ?_) (fun _ h => nomatch h)
    obtain ⟨m, _, hm⟩ := List.mem_map.mp hv
    simp only [Prod.mk.injEq] at hm
    obtain ⟨_, _, rfl⟩ := hm
    cases hfind : fs.find? (·.1 == m.1) with
    | none => exact Data.term_checkableA _
    | some f => exact hf f.1 f.2.1 f.2.2 (List.mem_of_find?_eq_some hfind)
  all_goals exact Data.term_checkableA _

theorem keptElems_checkableA {nf : Val} (hn : nf.CheckableA) (keep : ℕ → Data → Bool) (xs : List Data) :
    (keptElems nf keep xs).CheckableA := by
  cases hn
  case list items _ _ hi _ =>
    simp only [keptElems]
    split
    · refine .list (fun v hv => ?_) (fun _ h => nomatch h)
      obtain ⟨x, hx⟩ := keptPairs_mem hv
      exact hi v (List.of_mem_zip hx).1
    · exact Data.term_checkableA _
  all_goals exact Data.term_checkableA _

theorem keptTerms_mem : ∀ {keep : ℕ → Val → Bool} {i : ℕ} {vs : List Val} {v : Val},
    v ∈ keptTerms keep i vs → v ∈ vs
  | _, _, [], _, h => nomatch h
  | keep, i, w :: vs, v, h => by
    unfold keptTerms at h
    split at h
    · rcases List.mem_cons.mp h with rfl | h'
      · exact List.mem_cons_self
      · exact List.mem_cons_of_mem _ (keptTerms_mem h')
    · exact List.mem_cons_of_mem _ (keptTerms_mem h)

theorem filterFields_mem {ds : Decls} {fs : List (String × Bool × Val)} {k : String} {v : Val}
    (h : (k, v) ∈ filterFields ds fs) : ∃ o, (k, o, v) ∈ fs := by
  simp only [filterFields, List.mem_map, List.mem_filter] at h
  obtain ⟨f, ⟨hf, _⟩, hfk⟩ := h
  simp only [Prod.mk.injEq] at hfk
  obtain ⟨rfl, rfl⟩ := hfk
  exact ⟨f.2.1, hf⟩

/-- A `filter` whose source generates a value reads to a term the
checker can read where the source's normal form is one, whatever its
condition holds but a path not read yet: the members it takes, or
`nil`. -/
theorem resolveD_filter_checkableA {ds : Decls} {b : Option Val} {pos : List Step} {s c : Val}
    (hu : c.unread = false) (h : (genD ds (resolveD ds b (some pos) s)).isSome)
    (hn : (normaliseD ds (resolveD ds b (some pos) s)).unride.CheckableA) :
    (resolveD ds b (some pos) (.filter s c)).CheckableA := by
  obtain ⟨x, hx⟩ := Option.isSome_iff_exists.mp h
  have hw : ds.filterWaits (resolveD ds b (some pos) s) c = false := by
    simp [Decls.filterWaits, hu, hx]
  rw [resolveD.eq_2]
  simp only [Option.isNone_some, Bool.false_and, Bool.false_eq_true, ite_false, hw]
  split
  · exact .nil
  split
  · next fs sp cl heq =>
    rw [heq] at hn
    cases hn
    case map hf _ =>
      refine rideMoves_checkableA (.map (fun k o v hv => ?_) (fun _ h => nomatch h))
      obtain ⟨m, hm, hmv⟩ := List.mem_filterMap.mp hv
      split at hmv
      · simp only [Option.some.injEq, Prod.mk.injEq] at hmv
        obtain ⟨rfl, _, rfl⟩ := hmv
        obtain ⟨o', ho⟩ := filterFields_mem (k := m.1) (v := m.2) hm
        exact hf _ _ _ ho
      · exact nomatch hmv
  · next items sp cl heq =>
    rw [heq] at hn
    cases hn
    case list hi _ =>
      refine rideMoves_checkableA (.list (fun v hv => ?_) (fun _ h => nomatch h))
      exact hi v (List.mem_filter.mp (keptTerms_mem hv)).1
  · rw [hx]
    cases x <;> first
      | exact rideMoves_checkableA (keptFields_checkableA hn _)
      | exact rideMoves_checkableA (keptElems_checkableA hn _ _)
      | exact .nil

/-! ## One verdict, and the computed one -/

/-- The four answers exclude one another. -/
theorem vet_unique {m : Mode} {ds : Decls} {S : Val} {j : Data} {v v' : Verdict}
    (h : Vet m ds S j v) (h' : Vet m ds S j v') : v = v' := by
  cases v <;> cases v' <;> simp only [Vet] at h h'
  case valid.valid | invalid.invalid | incomplete.incomplete | error.error => rfl
  case error.valid | error.invalid | error.incomplete =>
    rcases h with hD | hG | hi
    · exact absurd h'.1 hD
    · exact absurd h'.2.1 hG
    · exact absurd (h'.2.2.1.symm.trans hi) Bool.false_ne_true
  case valid.error | invalid.error | incomplete.error =>
    rcases h' with hD | hG | hi
    · exact absurd h.1 hD
    · exact absurd h.2.1 hG
    · exact absurd (h.2.2.1.symm.trans hi) Bool.false_ne_true
  case invalid.valid | invalid.incomplete =>
    rcases h.2.2.2 with hd | hr
    · exact absurd (h'.2.2.2.1.symm.trans hd) Bool.false_ne_true
    · exact absurd hr h'.2.2.2.2.1
  case valid.invalid | incomplete.invalid =>
    rcases h'.2.2.2 with hd | hr
    · exact absurd (h.2.2.2.1.symm.trans hd) Bool.false_ne_true
    · exact absurd hr h.2.2.2.2.1
  case valid.incomplete =>
    rcases h.2.2.2.2.2 with hp | hex
    · exact absurd (h'.2.2.2.2.2.1.symm.trans hp) Bool.false_ne_true
    · exact absurd hex h'.2.2.2.2.2.2
  case incomplete.valid =>
    rcases h'.2.2.2.2.2 with hp | hex
    · exact absurd (h.2.2.2.2.2.1.symm.trans hp) Bool.false_ne_true
    · exact absurd hex h.2.2.2.2.2.2

/-- The computed verdict is a verdict: `vet` answers as `Vet` says,
wherever the bodies, and the schema as read with its selections made,
hold no path, no pattern, no format and no selection a value has not
settled, which `decide` settles for any closed document. -/
theorem vet_sound {m : Mode} {ds : Decls} {S : Val} {j : Data} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : (ds.readR S).CheckableA) : Vet m ds S j (vet m ds S j) := by
  unfold vet
  cases hok : (ds.declaresB S && ds.guardedB) with
  | false =>
    simp only [Bool.not_false, ↓reduceIte]
    rcases Bool.and_eq_false_iff.mp hok with hd | hg
    · exact .inl fun h => Bool.false_ne_true (hd.symm.trans (Decls.declaresB_iff.mpr h))
    · exact .inr (.inl fun h => Bool.false_ne_true (hg.symm.trans (Decls.guardedB_iff.mpr h)))
  | true =>
    simp only [Bool.not_true, Bool.false_eq_true, ↓reduceIte]
    rw [Bool.and_eq_true] at hok
    obtain ⟨hdB, hgB⟩ := hok
    have hD := Decls.declaresB_iff.mp hdB
    have hG := Decls.guardedB_iff.mp hgB
    have hS' : ((normaliseD ds (ds.readR S)).staged ds).visible.CheckableA :=
      (staged_checkableA (ds := ds) (normaliseD_checkableA hb hS)).visible
    have hM' := staged_checkableA (ds := ds) (normaliseD_checkableA hb (readJ_checkableA hb hS j))
    cases hi : ds.illFormedR S with
    | true => exact .inr (.inr hi)
    | false =>
      rw [if_neg Bool.false_ne_true]
      cases hd : ((normaliseD ds (ds.readJ S j)).staged ds).fails with
      | true => exact ⟨hD, hG, hi, .inl hd⟩
      | false =>
        rw [if_neg Bool.false_ne_true]
        cases hr : refusedAt ds ((normaliseD ds (ds.readJ S j)).staged ds) with
        | true => exact ⟨hD, hG, hi, .inr ((refusedAt_iff hG hb hM').mp hr)⟩
        | false =>
          rw [if_neg Bool.false_ne_true]
          have hnr : ¬ RefusedAt ds j ((normaliseD ds (ds.readJ S j)).staged ds) := fun h => by
            rw [(refusedAt_iff hG hb hM').mpr h] at hr
            exact nomatch hr
          cases hp : m.lax with
          | true => exact ⟨hD, hG, hi, hd, hnr, .inl hp⟩
          | false =>
            rw [if_neg Bool.false_ne_true]
            cases ho : genD ds ((normaliseD ds (ds.readJ S j)).staged ds).visible with
            | some j' =>
              have hout : Gen ds.envE j ((normaliseD ds (ds.readJ S j)).staged ds).visible j' :=
                (genWith_iff hM'.visible (fun _ j hw _ => checkR_iff hG hb hw j) j').mp ho
              cases hc : (m.fill || checkR ds ((normaliseD ds (ds.readR S)).staged ds).visible j) with
              | true =>
                rw [if_pos rfl]
                refine ⟨hD, hG, hi, hd, hnr, .inr ⟨j', hout, ?_⟩⟩
                rcases Bool.or_eq_true_iff.mp hc with hf | hk
                · exact .inl hf
                · exact .inr ((checkR_iff hG hb hS' j).mp hk)
              | false =>
                rw [if_neg Bool.false_ne_true]
                refine ⟨hD, hG, hi, hd, hnr, hp, ?_⟩
                rintro ⟨j'', -, hf | hA⟩
                · rw [hf] at hc
                  exact nomatch hc
                · rw [(checkR_iff hG hb hS' j).mpr hA, Bool.or_true] at hc
                  exact nomatch hc
            | none =>
              refine ⟨hD, hG, hi, hd, hnr, hp, ?_⟩
              rintro ⟨j', hout, -⟩
              have hg' : genD ds ((normaliseD ds (ds.readJ S j)).staged ds).visible = some j' :=
                (genWith_iff hM'.visible (fun _ j hw _ => checkR_iff hG hb hw j) j').mpr hout
              rw [hg'] at ho
              exact nomatch ho

/-- `vet` computes `Vet`. -/
theorem vet_iff {m : Mode} {ds : Decls} {S : Val} {j : Data} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : (ds.readR S).CheckableA) (v : Verdict) : vet m ds S j = v ↔ Vet m ds S j v :=
  ⟨fun h => h ▸ vet_sound hb hS, fun h => vet_unique (vet_sound hb hS) h⟩

/-- `vet` answers `error` exactly where `Vet` does, whatever the checker
can read: the class reads only the names, the alias-cycle rule and the
schema's form. -/
theorem vet_error_iff {m : Mode} {ds : Decls} {S : Val} {j : Data} :
    vet m ds S j = .error ↔ Vet m ds S j .error := by
  show _ ↔ (¬ ds.Declares S ∨ ¬ ds.Guarded ∨ ds.illFormedR S = true)
  rw [← Decls.declaresB_iff, ← Decls.guardedB_iff]
  unfold vet
  cases ds.declaresB S <;> cases ds.guardedB <;> cases ds.illFormedR S <;>
    simp only [Bool.and_true, Bool.and_false, Bool.not_true, Bool.not_false, Bool.false_eq_true,
      ↓reduceIte, not_true_eq_false, not_false_eq_true, or_true, or_false, iff_false] <;>
    (repeat' split) <;> simp

/-! ## Data as written -/

/-- The verdict `vet` gives data as written (`DataText`): `error` where
the schema doesn't stand, whatever the data; `invalid` where the mode
reads a number the data writes as no number (`DataText.read`, decisions
70 and 71); and otherwise `Vet` on the data read. -/
def VetText (m : Mode) (ds : Decls) (S : Val) (t : DataText) : Verdict → Prop :=
  match t.read m.exact with
  | some j => Vet m ds S j
  | none => fun v =>
    (v = .error ∧ (¬ ds.Declares S ∨ ¬ ds.Guarded ∨ ds.illFormedR S = true)) ∨
      (v = .invalid ∧ ds.Declares S ∧ ds.Guarded ∧ ds.illFormedR S = false)

/-- The verdict on data as written, computed. -/
def vetText (m : Mode) (ds : Decls) (S : Val) (t : DataText) : Verdict :=
  match t.read m.exact with
  | some j => vet m ds S j
  | none => if vet m ds S .null = .error then .error else .invalid

/-- `vetText` computes `VetText`. -/
theorem vetText_iff {m : Mode} {ds : Decls} {S : Val} {t : DataText}
    (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : (ds.readR S).CheckableA) (v : Verdict) :
    vetText m ds S t = v ↔ VetText m ds S t v := by
  unfold vetText VetText
  cases t.read m.exact with
  | some j => exact vet_iff hb hS v
  | none =>
    dsimp only
    have he : vet m ds S .null = .error ↔
        (¬ ds.Declares S ∨ ¬ ds.Guarded ∨ ds.illFormedR S = true) := vet_error_iff
    by_cases h : vet m ds S .null = .error
    · have hE := he.mp h
      rw [if_pos h]
      constructor
      · intro hv
        exact .inl ⟨hv.symm, hE⟩
      · rintro (⟨rfl, -⟩ | ⟨rfl, hd, hg, hi⟩)
        · rfl
        · rcases hE with h' | h' | h'
          · exact absurd hd h'
          · exact absurd hg h'
          · rw [hi] at h'
            exact absurd h' (by decide)
    · have hE : ¬ (¬ ds.Declares S ∨ ¬ ds.Guarded ∨ ds.illFormedR S = true) :=
        fun h' => h (he.mpr h')
      rw [if_neg h]
      constructor
      · intro hv
        refine .inr ⟨hv.symm, ?_, ?_, ?_⟩
        · exact Decidable.byContradiction fun hd => hE (.inl hd)
        · exact Decidable.byContradiction fun hg => hE (.inr (.inl hg))
        · cases hi : ds.illFormedR S
          · rfl
          · exact absurd (.inr (.inr hi)) hE
      · rintro (⟨rfl, h'⟩ | ⟨rfl, -⟩)
        · exact absurd h' hE
        · rfl

/-! ## What the verdicts say -/

/-- Without the fill, `valid` is `Instance`: the data as written is an
instance of the visible part of the schema as read. -/
theorem vet_strict_valid_instance {m : Mode} {ds : Decls} {S : Val} {j : Data} (hf : m.fill = false)
    (hp : m.lax = false) (hj : j.WellFormed) (h : Vet m ds S j .valid) :
    Instance ds.envE ((normaliseD ds (ds.readR S)).staged ds).visible j := by
  obtain ⟨-, -, -, -, -, hp' | ⟨_, -, hf' | hA⟩⟩ := h
  · rw [hp] at hp'
    exact nomatch hp'
  · rw [hf] at hf'
    exact nomatch hf'
  · exact ⟨hj, hA⟩

/-- With the fill, `valid` singles out a value, the data filled, which
is an instance of the visible part of the schema met with the data. -/
theorem vet_valid_filled {m : Mode} {ds : Decls} {S : Val} {j : Data} (hp : m.lax = false)
    (h : Vet m ds S j .valid) :
    ∃ j', Gen ds.envE j ((normaliseD ds (ds.readJ S j)).staged ds).visible j' ∧ Admits ds.envE j ((normaliseD ds (ds.readJ S j)).staged ds).visible j' := by
  obtain ⟨-, -, -, -, -, hp' | ⟨j', hout, -⟩⟩ := h
  · rw [hp] at hp'
    exact nomatch hp'
  · exact ⟨j', hout, gen_admits _ _ hout⟩

/-- `invalid` refuses: the normal form of the schema read against the
data, the conflicts the meet finds read (`Val.staged`), refuses the data
as written, or, its trials and sizes unread, the value it would single
out, or holds a call the data leaves the reading unable to make. -/
theorem vet_invalid_refuses {m : Mode} {ds : Decls} {S : Val} {j : Data} (h : Vet m ds S j .invalid) :
    Refuses ds.envE j ((normaliseD ds (ds.readJ S j)).staged ds) j ∨
      RefusedAt ds j ((normaliseD ds (ds.readJ S j)).staged ds) ∨
      ((normaliseD ds (ds.readJ S j)).staged ds).illFormed = true := by
  obtain ⟨-, -, -, hd | hr⟩ := h
  · rcases Bool.or_eq_true_iff.mp hd with hd | hi
    · exact .inl (dead_refuses _ hd j)
    · exact .inr (.inr hi)
  · exact .inr (.inl hr)

end

end Aontu
