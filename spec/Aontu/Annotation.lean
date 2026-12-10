import Aontu.Output

/-!
# The output annotation

`gen(r)` says how the value it meets is written where a document is
generated, and nothing of what the value is. It is `any` carrying the
record `r` (`Val.annotation`), so the record rides whatever its value
becomes, and both ports hold it to the standard options of the value's
type, which the bundled model `aontu:gen` lists, once that type is
known.

- A **type** is one of seven (`Shape`): a number, a string, a boolean,
  `null`, an address, a map and a list; or a scalar type, each its own.
- A type **takes** an option where its standard set holds the name and
  the value is one the name allows (`Shape.takes`).
- A term's type is **known** where the term is a literal, a kind alone,
  a map, a list or an address (`Val.shape?`). A bound, a pattern, and a
  kind beside either leave it open, as both ports read them.
- A value is **held to** a record where the verdict stages the normal
  form (`Val.heldTo`, `Val.held`): a value whose type is known and
  doesn't take the record is a conflict, and one whose type is open
  admits the values of the types that take it (`takers`). Either way it
  admits what the value admits of the types that take the record
  (`admits_heldTo`), and `gen(r)` alone the values of those types
  (`admits_annotation`).
- Two records **unify** as maps (`Record.unify`): the members of both,
  a key both hold unified in turn, two lists element by element, and
  anything else only with itself. Records that don't unify are a
  conflict, found where the verdict stages the normal form too
  (`Val.withRecord` in `Aontu/Verdict.lean`).
- The **argument** is one map of concrete data, or one string, which is
  the `form` (`Val.record?`).

What an option writes is `Aontu/Writing.lean`'s, and `custom`, an
expression, the record holds quoted (`Aontu/Quote.lean`).
-/

namespace Aontu

/-! ## The types and their options -/

/-- The types `gen` tells apart, each with its own options. -/
inductive Shape where
  | number | string | boolean | null | path | map | list
  | typed (t : ScalarType)
  deriving DecidableEq

/-- Every type. -/
def Shape.all : List Shape :=
  [.number, .string, .boolean, .null, .path, .map, .list] ++ ScalarType.all.map .typed

theorem Shape.mem_all (s : Shape) : s ∈ Shape.all := by
  cases s <;> simp [Shape.all, ScalarType.mem_all]

/-- The type a value is of. -/
def Data.shape : Data → Shape
  | .num _ => .number
  | .str _ => .string
  | .bool _ => .boolean
  | .null => .null
  | .addr _ => .path
  | .map _ => .map
  | .list _ => .list
  | .typed t _ => .typed t

/-- The term that admits the values of a type, and no others: `number`,
`string & empty()`, `boolean`, `null`, `path`, `map`, `list`, and a
scalar type's kind. -/
def Shape.term : Shape → Val
  | .number => .number
  | .string => .anyString
  | .boolean => .boolean
  | .null => .lit .null
  | .path => .pathKind
  | .map => .mapKind
  | .list => .listKind
  | .typed t => .typedKind t

/-- Whether data is one of the strings named. -/
def Data.oneOf (names : List String) : Data → Bool
  | .str s => names.contains s
  | _ => false

/-- Whether data is a count an option takes: `"all"`, or a number of
the `integer` leaf from `lo` up, and no more than `hi` where one is
given. -/
def Data.count (lo : ℤ) (hi : Option ℤ) : Data → Bool
  | .str s => s == "all"
  | .num (.integer n) => decide (lo ≤ n.value) && hi.all fun h => decide (n.value ≤ h)
  | _ => false

/-- The styles `keys` writes a map's keys in. -/
def keyStyles : List String :=
  ["verbatim", "camel", "dot", "kebab", "pascal", "path", "snake", "text", "title", "upper"]

/-- Whether a type's standard options take the option `name: d`, as the
bundled model `aontu:gen` lists them: a number's `significant`, a count
from one, its `places`, a count from none to 4096, and its `as`; a
string's `case`; a boolean's `as`; an address's `form`; a map's `keys`;
and `empty` for a string, `null`, a map and a list. Every type takes
`custom`, and a scalar type nothing else, its text being its canonical
one (decision 138 of the design note's §7). -/
def Shape.takes : Shape → String → Data → Bool
  | _, "custom", _ => true
  | .number, "significant", d => d.count 1 none
  | .number, "places", d => d.count 0 (some 4096)
  | .number, "as", d => d.oneOf ["number", "string"]
  | .string, "case", d => d.oneOf ["verbatim", "upper", "lower"]
  | .boolean, "as", d => d.oneOf ["boolean", "number", "string"]
  | .path, "form", d => d.oneOf ["verbatim", "absolute", "pointer", "key"]
  | .map, "keys", d => d.oneOf keyStyles
  | .string, "empty", d | .null, "empty", d | .map, "empty", d | .list, "empty", d =>
    d.oneOf ["keep", "omit"]
  | _, _, _ => false

/-- Whether a type takes every option of a record. -/
def Shape.takesAll (s : Shape) (r : Record) : Bool := r.all fun m => s.takes m.1 m.2

/-- The term that admits the values of the types listed: for none of
them `nothing`, which stands and admits nothing, for one its own term,
and for more a disjunction of theirs. -/
def Shape.anyOf : List Shape → Val
  | [] => .nothing
  | [s] => s.term
  | ss => .or (ss.map fun s => (0, s.term))

/-- The term that admits the values of each type whose options take the
record: `any` where every type does, and where none does a term that
stands and admits nothing, so that a record no type takes waits for a
value before it refuses one. -/
def takers (r : Record) : Val :=
  if Shape.all.all (·.takesAll r) then .any else Shape.anyOf (Shape.all.filter (·.takesAll r))

/-- `gen(r)` as a term: `any` carrying the record, so that it leaves
the value it meets as it is and rides what that becomes. An empty
record says nothing, so `gen({})` is `any`. -/
def Val.annotation : Record → Val
  | [] => .any
  | r => .ride .gen .any r

/-- The type of a term's values, where the term makes it known: a
literal's, a kind's, a map's, a list's and an address's. A bound, a
pattern, a trial and a meet of terms leave it open, a kind beside a
bound among them, as both ports hold a record to a type only where the
value is one of these. -/
def Val.shape? : Val → Option Shape
  | .lit s => some s.data.shape
  | .integer | .float | .biginteger | .bigdecimal | .number => some .number
  | .string | .anyString => some .string
  | .boolean => some .boolean
  | .mapKind | .map _ _ _ => some .map
  | .listKind | .list _ _ _ => some .list
  | .pathKind | .addr _ => some .path
  | .typedKind t => some (.typed t)
  | _ => none

/-- A value held to the record it carries: `nil` where its type is
known and doesn't take the record, the conflict both ports report as
`gen_option`; and where its type is open the value beside the types
that take the record, which is those types alone where the value is
`any`. -/
def Val.heldTo (t : Record) (v : Val) : Val :=
  match v.shape? with
  | some s => if s.takesAll t then .ride .gen v t else .nil
  | none => .ride .gen (if v.isAny then takers t else .meet v (takers t)) t

section
variable {env : Env} {root : Data}

/-- A type's term admits exactly the values of the type. -/
theorem admits_shape_term {s : Shape} {j : Data} : Admits env root s.term j ↔ j.shape = s := by
  constructor
  · intro h
    cases s <;> simp only [Shape.term] at h <;> cases h <;> rfl
  · rintro rfl
    cases j <;> first | exact admits_lit_iff.mpr rfl | constructor

/-- The term for a list of types admits exactly the values of those
types. -/
theorem admits_anyOf {ss : List Shape} {j : Data} :
    Admits env root (Shape.anyOf ss) j ↔ j.shape ∈ ss := by
  match ss with
  | [] => exact ⟨fun h => (nomatch (h : Admits env root .nothing j)), fun h => (nomatch h)⟩
  | [s] =>
    show Admits env root s.term j ↔ _
    rw [admits_shape_term, List.mem_singleton]
  | s :: t :: ss =>
    show Admits env root (.or ((s :: t :: ss).map fun s => (0, s.term))) j ↔ _
    rw [admits_or_iff]
    constructor
    · rintro ⟨r, a, hm, ha⟩
      obtain ⟨s', hs', he⟩ := List.mem_map.mp hm
      cases he
      rw [admits_shape_term.mp ha]
      exact hs'
    · intro h
      exact ⟨0, j.shape.term, List.mem_map.mpr ⟨j.shape, h, rfl⟩, admits_shape_term.mpr rfl⟩

/-- `takers r` admits exactly the values of the types whose options
take `r`. -/
theorem admits_takers {r : Record} {j : Data} :
    Admits env root (takers r) j ↔ j.shape.takesAll r = true := by
  unfold takers
  split
  · rename_i h
    exact ⟨fun _ => List.all_eq_true.mp h _ (Shape.mem_all _), fun _ => admits_any_iff.mpr trivial⟩
  · rw [admits_anyOf, List.mem_filter]
    exact ⟨fun h => h.2, fun h => ⟨Shape.mem_all _, h⟩⟩

/-- A term whose type is known admits only values of that type. -/
theorem Val.shape?_sound {v : Val} {s : Shape} {j : Data} (hs : v.shape? = some s)
    (h : Admits env root v j) : j.shape = s := by
  cases v <;> simp only [Val.shape?, Option.some.injEq, reduceCtorEq] at hs <;> subst hs <;>
    cases h <;> rfl

/-- **A value held to a record** admits what the value admits, of the
types whose standard options take every option of the record. -/
theorem admits_heldTo {t : Record} {v : Val} {j : Data} :
    Admits env root (v.heldTo t) j ↔ Admits env root v j ∧ j.shape.takesAll t = true := by
  unfold Val.heldTo
  split
  · rename_i s hs
    split
    · rename_i ht
      exact ⟨fun h => ⟨judge_ride_iff.mp h, by rw [Val.shape?_sound hs (judge_ride_iff.mp h)]; exact ht⟩,
        fun h => judge_ride_iff.mpr h.1⟩
    · rename_i ht
      exact ⟨fun h => (nomatch h), fun h => absurd (Val.shape?_sound hs h.1 ▸ h.2) ht⟩
  · refine judge_ride_iff.trans ?_
    split
    · rename_i ha
      rw [isAny_eq ha]
      exact admits_takers.trans ⟨fun h => ⟨admits_any_iff.mpr trivial, h⟩, fun h => h.2⟩
    · exact admits_meet_iff.trans (and_congr Iff.rfl admits_takers)

/-- **What `gen(r)` admits**, held to its record: the values of each
type whose standard options take every option of `r`. It says nothing
else of the value. -/
theorem admits_annotation {r : Record} {j : Data} :
    Admits env root ((Val.any).heldTo r) j ↔ j.shape.takesAll r = true := by
  rw [admits_heldTo]
  exact ⟨fun h => h.2, fun h => ⟨admits_any_iff.mpr trivial, h⟩⟩

end

theorem Shape.term_checkableA (s : Shape) : s.term.CheckableA := by
  cases s <;> constructor

theorem Shape.anyOf_checkableA (ss : List Shape) : (Shape.anyOf ss).CheckableA := by
  match ss with
  | [] => exact .nothing
  | [s] => exact s.term_checkableA
  | s :: t :: ss =>
    refine .or fun r a h => ?_
    obtain ⟨s', _, he⟩ := List.mem_map.mp h
    cases he
    exact s'.term_checkableA

theorem takers_checkableA (r : Record) : (takers r).CheckableA := by
  unfold takers
  split
  · exact .any
  · exact Shape.anyOf_checkableA _

/-- The annotation is a term the checker can read. -/
theorem Val.annotation_checkableA (r : Record) : (Val.annotation r).CheckableA := by
  cases r with
  | nil => exact .any
  | cons m r => exact .ride .any

/-- Holding a value to a record keeps a term the checker reads one it
reads. -/
theorem Val.heldTo_checkableA {t : Record} {v : Val} (h : v.CheckableA) : (v.heldTo t).CheckableA := by
  unfold Val.heldTo
  split
  · split
    · exact .ride h
    · exact .nil
  · split
    · exact .ride (takers_checkableA _)
    · exact .ride (.meet h (takers_checkableA _))

/-! ## Two records unify -/

mutual
/-- Two pieces of data unified, as two records meet: two maps are the
members of both, a key both hold unified in turn; two lists of one
length unify element by element; and anything else unifies only with
itself, so a number only with the same number of the same leaf. -/
def Data.unify : Data → Data → Option Data
  | .map fs, .map gs => (unifyMembers fs gs).map .map
  | .list xs, .list ys => (unifyElems xs ys).map .list
  | x, y => if x = y then some x else none

/-- The members of two maps unified: each member of the first with the
second's member of its key, where it has one, then the second's other
members. -/
def unifyMembers : List (String × Data) → List (String × Data) → Option (List (String × Data))
  | [], gs => some gs
  | (k, x) :: fs, gs =>
    match lookup k gs with
    | some y =>
      match x.unify y, unifyMembers fs (gs.filter fun m => m.1 != k) with
      | some z, some rest => some ((k, z) :: rest)
      | _, _ => none
    | none =>
      match unifyMembers fs gs with
      | some rest => some ((k, x) :: rest)
      | none => none

/-- The elements of two lists unified, each with the other's at its
position; none where the lengths differ. -/
def unifyElems : List Data → List Data → Option (List Data)
  | [], [] => some []
  | x :: xs, y :: ys =>
    match x.unify y, unifyElems xs ys with
    | some z, some rest => some (z :: rest)
    | _, _ => none
  | _, _ => none
end

mutual
/-- Data with the members of each map in it in key order, so that one
record is one term whatever order it is written in. -/
def Data.sorted : Data → Data
  | .map fs => .map (sortMembers (sortedMembers fs))
  | .list xs => .list (sortedElems xs)
  | x => x

def sortedMembers : List (String × Data) → List (String × Data)
  | [] => []
  | (k, x) :: fs => (k, x.sorted) :: sortedMembers fs

def sortedElems : List Data → List Data
  | [] => []
  | x :: xs => x.sorted :: sortedElems xs
end

/-- Two records unified as maps, the result in key order; none where
they disagree. Two `custom` expressions agree only where they are one
expression, which the record holds quoted (`Aontu/Quote.lean`). -/
def Record.unify (r s : Record) : Option Record :=
  match lookup "custom" r, lookup "custom" s with
  | some x, some y => if x = y then (unifyMembers r s).map fun fs => sortMembers (sortedMembers fs) else none
  | _, _ => (unifyMembers r s).map fun fs => sortMembers (sortedMembers fs)

/-! ## The argument -/

mutual
/-- A term as the data it spells out, read through the riders around
it: a literal, an address, a map whose members are each required and
such data, and a list of such data, neither with a spread. Anything
else spells out none: a kind, a preference, an optional member. -/
def Val.spelt? : Val → Option Data
  | .lit s => some s.data
  | .addr a => some (.addr a)
  | .map fs none _ => (speltFields? fs).map .map
  | .list items none _ => (speltItems? items).map .list
  | .ride _ v _ => v.spelt?
  | _ => none

def speltFields? : List (String × Bool × Val) → Option (List (String × Data))
  | [] => some []
  | (k, false, v) :: fs =>
    match v.spelt?, speltFields? fs with
    | some x, some rest => some ((k, x) :: rest)
    | _, _ => none
  | (_, true, _) :: _ => none

def speltItems? : List Val → Option (List Data)
  | [] => some []
  | v :: vs =>
    match v.spelt?, speltItems? vs with
    | some x, some rest => some (x :: rest)
    | _, _ => none
end

/-- The record `gen` reads from its argument in normal form: the
members of one map of concrete data, in key order, or `form` alone
where the argument is one string. -/
def Val.record? (v : Val) : Option Record :=
  match v.spelt? with
  | some (.map fs) => some (sortMembers (sortedMembers fs))
  | some (.str s) => some [("form", .str s)]
  | _ => none

/-! ## How the records on one value meet

A rider's record rides the value it annotates, and where two records of
one kind reach one value they meet as their union (rule 052, ruling
100): each key holds every value either record holds, each once, the
keys and each key's values in the code-point order of their text. The
union never refuses, is the same in either order, and is unchanged when
a record arrives twice. A value is told apart and ordered by a text,
`text` here, which the kind of rider gives (`Rider.recordText`): its
canon text, which `Data.canon?` states for the values the definition
can spell so far, but for a `deprecate` record, which holds strings
alone (`Record.deprecation`) and reads each as the string it is. -/

/-- A list with each element once, the first of each kept. -/
def uniq {α : Type} [DecidableEq α] : List α → List α
  | [] => []
  | a :: l => a :: (uniq l).filter fun b => b ≠ a

theorem mem_uniq {α : Type} [DecidableEq α] {a : α} : ∀ {l : List α}, a ∈ uniq l ↔ a ∈ l
  | [] => by simp [uniq]
  | b :: l => by
    simp only [uniq, List.mem_cons, List.mem_filter, decide_eq_true_eq]
    constructor
    · rintro (h | ⟨h, _⟩)
      · exact .inl h
      · exact .inr (mem_uniq.mp h)
    · rintro (h | h)
      · exact .inl h
      · by_cases hab : a = b
        · exact .inl hab
        · exact .inr ⟨mem_uniq.mpr h, hab⟩

theorem nodup_uniq {α : Type} [DecidableEq α] : ∀ (l : List α), (uniq l).Nodup
  | [] => by simp [uniq]
  | b :: l => by
    simp only [uniq, List.nodup_cons, List.mem_filter, decide_eq_true_eq]
    exact ⟨fun h => h.2 rfl, List.Nodup.sublist List.filter_sublist (nodup_uniq l)⟩

/-- The order on strings is antisymmetric, total and transitive, by the
order on their characters (`lt_total_chars`). -/
theorem strLe_antisymm {a b : String} (hab : a ≤ b) (hba : b ≤ a) : a = b :=
  match lt_total_chars a.data b.data with
  | .inl h => absurd h hba
  | .inr (.inl h) => match a, b, h with | ⟨_⟩, ⟨_⟩, rfl => rfl
  | .inr (.inr h) => absurd h hab

theorem strLe_total (a b : String) : a ≤ b ∨ b ≤ a :=
  match lt_total_chars a.data b.data with
  | .inl h => .inl (String.le_of_lt h)
  | .inr (.inl h) => .inl (match a, b, h with | ⟨_⟩, ⟨_⟩, rfl => String.lt_irrefl _)
  | .inr (.inr h) => .inr (String.le_of_lt h)

theorem strLe_trans {a b c : String} (hab : a ≤ b) (hbc : b ≤ c) : a ≤ c :=
  fun h => String.none_between hab hbc h

/-- Two lists of strings in order, each string once, that hold the same
strings are one list. -/
theorem sorted_nodup_ext : ∀ {l₁ l₂ : List String}, l₁.Pairwise (fun a b => a ≤ b) →
    l₂.Pairwise (fun a b => a ≤ b) → l₁.Nodup → l₂.Nodup → (∀ a, a ∈ l₁ ↔ a ∈ l₂) → l₁ = l₂
  | [], [], _, _, _, _, _ => rfl
  | [], b :: _, _, _, _, _, h => nomatch (h b).mpr List.mem_cons_self
  | a :: _, [], _, _, _, _, h => nomatch (h a).mp List.mem_cons_self
  | a :: t₁, b :: t₂, s₁, s₂, n₁, n₂, h => by
    have s₁' := List.pairwise_cons.mp s₁
    have s₂' := List.pairwise_cons.mp s₂
    have n₁' := List.nodup_cons.mp n₁
    have n₂' := List.nodup_cons.mp n₂
    have hab : a = b := by
      rcases List.mem_cons.mp ((h a).mp List.mem_cons_self) with e | ha
      · exact e
      · rcases List.mem_cons.mp ((h b).mpr List.mem_cons_self) with e | hb
        · exact e.symm
        · exact strLe_antisymm (s₁'.1 b hb) (s₂'.1 a ha)
    subst hab
    have ht : ∀ x, x ∈ t₁ ↔ x ∈ t₂ := fun x => by
      constructor
      · intro hx
        rcases List.mem_cons.mp ((h x).mp (List.mem_cons_of_mem _ hx)) with e | hx'
        · exact absurd (e ▸ hx) n₁'.1
        · exact hx'
      · intro hx
        rcases List.mem_cons.mp ((h x).mpr (List.mem_cons_of_mem _ hx)) with e | hx'
        · exact absurd (e ▸ hx) n₂'.1
        · exact hx'
    rw [sorted_nodup_ext s₁'.2 s₂'.2 n₁'.2 n₂'.2 ht]

/-- Some strings, each once, in code-point order. -/
def sortedSet (l : List String) : List String := (uniq l).mergeSort fun a b => decide (a ≤ b)

theorem mem_sortedSet {a : String} {l : List String} : a ∈ sortedSet l ↔ a ∈ l := by
  unfold sortedSet
  rw [List.mem_mergeSort]
  exact mem_uniq

/-- The set in order depends on the strings alone, whatever order they
come in and however often. -/
theorem sortedSet_ext {l₁ l₂ : List String} (h : ∀ a, a ∈ l₁ ↔ a ∈ l₂) : sortedSet l₁ = sortedSet l₂ := by
  have hle : ∀ a b c : String, decide (a ≤ b) = true → decide (b ≤ c) = true → decide (a ≤ c) = true :=
    fun a b c hab hbc => decide_eq_true (strLe_trans (of_decide_eq_true hab) (of_decide_eq_true hbc))
  have htot : ∀ a b : String, (decide (a ≤ b) || decide (b ≤ a)) = true := fun a b => by
    rcases strLe_total a b with h | h
    · rw [decide_eq_true h, Bool.true_or]
    · rw [decide_eq_true h, Bool.or_true]
  have hs : ∀ l : List String, (sortedSet l).Pairwise (fun a b => a ≤ b) := fun l =>
    (List.sorted_mergeSort hle htot _).imp of_decide_eq_true
  have hn : ∀ l : List String, (sortedSet l).Nodup := fun l =>
    (List.mergeSort_perm _ _).nodup_iff.mpr (nodup_uniq l)
  exact sorted_nodup_ext (hs l₁) (hs l₂) (hn l₁) (hn l₂) fun a => by
    rw [mem_sortedSet, mem_sortedSet]; exact h a

/-- The keys some records hold, each once, in code-point order. -/
def Record.keysOf (rs : List Record) : List String := sortedSet (rs.flatMap fun r => r.map (·.1))

/-- The values some records hold under a key, as written. -/
def Record.valuesUnder (k : String) (rs : List Record) : List Data :=
  rs.flatMap fun r => (r.filter fun e => e.1 == k).map (·.2)

/-- The texts of the values some records hold under a key, each once, in
code-point order. -/
def Record.textsAt (text : Data → String) (k : String) (rs : List Record) : List String :=
  sortedSet ((Record.valuesUnder k rs).map text)

/-- The union of some records as a reader finds it written: each key
with the text of every value any of them holds under it, each once, the
keys and the texts in code-point order. -/
def Record.unionTexts (text : Data → String) (rs : List Record) : List (String × List String) :=
  (Record.keysOf rs).map fun k => (k, Record.textsAt text k rs)

/-- The union of some records: each key with every value any of them
holds under it, each once by its text, in the order of that text. -/
def Record.union (text : Data → String) (rs : List Record) : List (String × List Data) :=
  (Record.keysOf rs).map fun k =>
    (k, (Record.textsAt text k rs).filterMap fun t => (Record.valuesUnder k rs).find? fun d => text d == t)

/-- The records a union is written as: the first holds each key's first
value, the second each key's second, so that reading them back unions to
the same. -/
def Record.layers {α : Type} (u : List (String × List α)) : List (List (String × α)) :=
  (List.range ((u.map fun p => p.2.length).foldl max 0)).map fun i =>
    u.filterMap fun p => p.2[i]?.map fun v => (p.1, v)

theorem Record.keysOf_comm (rs ss : List Record) : Record.keysOf (rs ++ ss) = Record.keysOf (ss ++ rs) :=
  sortedSet_ext fun a => by
    simp only [List.flatMap_append, List.mem_append]; exact Or.comm

theorem Record.textsAt_comm (text : Data → String) (k : String) (rs ss : List Record) :
    Record.textsAt text k (rs ++ ss) = Record.textsAt text k (ss ++ rs) :=
  sortedSet_ext fun a => by
    simp only [Record.valuesUnder, List.flatMap_append, List.map_append, List.mem_append]; exact Or.comm

/-- The union is the same in either order. -/
theorem Record.unionTexts_comm (text : Data → String) (rs ss : List Record) :
    Record.unionTexts text (rs ++ ss) = Record.unionTexts text (ss ++ rs) := by
  unfold Record.unionTexts
  rw [Record.keysOf_comm]
  exact List.map_congr_left fun k _ => by rw [Record.textsAt_comm]

/-- The union is unchanged when the records arrive twice. -/
theorem Record.unionTexts_idem (text : Data → String) (rs : List Record) :
    Record.unionTexts text (rs ++ rs) = Record.unionTexts text rs := by
  have hk : Record.keysOf (rs ++ rs) = Record.keysOf rs := sortedSet_ext fun a => by
    simp only [List.flatMap_append, List.mem_append, or_self]
  have ht : ∀ k, Record.textsAt text k (rs ++ rs) = Record.textsAt text k rs := fun k =>
    sortedSet_ext fun a => by
      simp only [Record.valuesUnder, List.flatMap_append, List.map_append, List.mem_append, or_self]
  unfold Record.unionTexts
  rw [hk]
  exact List.map_congr_left fun k _ => by rw [ht]

/-- The union holds, under each key, a value for each text and no
other: its values read as the union's texts. -/
theorem Record.union_texts (text : Data → String) (rs : List Record) :
    (Record.union text rs).map (fun p => (p.1, p.2.map text)) = Record.unionTexts text rs := by
  unfold Record.union Record.unionTexts
  rw [List.map_map]
  refine List.map_congr_left fun k _ => ?_
  have key : ∀ (ts : List String), (∀ t ∈ ts, t ∈ (Record.valuesUnder k rs).map text) →
      (ts.filterMap fun t => (Record.valuesUnder k rs).find? fun d => text d == t).map text = ts := by
    intro ts
    induction ts with
    | nil => intro _; rfl
    | cons t ts ih =>
      intro h
      obtain ⟨d, hd, hdt⟩ := List.mem_map.mp (h t List.mem_cons_self)
      have hsome : ((Record.valuesUnder k rs).find? fun d => text d == t).isSome = true :=
        List.find?_isSome.mpr ⟨d, hd, beq_iff_eq.mpr hdt⟩
      match hf : (Record.valuesUnder k rs).find? fun d => text d == t with
      | none => rw [hf] at hsome; exact nomatch hsome
      | some d' =>
        have hp : (text d' == t) = true := List.find?_some (p := fun d => text d == t) hf
        have ht' : text d' = t := beq_iff_eq.mp hp
        simp only [List.filterMap_cons, hf, List.map_cons, ht']
        rw [ih fun u hu => h u (List.mem_cons_of_mem _ hu)]
  exact congrArg (Prod.mk k) (key (Record.textsAt text k rs) fun t ht => mem_sortedSet.mp ht)

/-- The records a term carries under one kind of rider, outermost first:
through the riders and links around its value. -/
def Val.riderRecords (k : Rider) : Val → List Record
  | .ride k' v r => if k' == k then r :: v.riderRecords k else v.riderRecords k
  | .link v _ => v.riderRecords k
  | _ => []

/-- One character of a string as JSON writes it. -/
def jsonChar (c : Char) : String :=
  if c = '"' then "\\\"" else if c = '\\' then "\\\\" else if c = '\n' then "\\n"
  else if c = '\r' then "\\r" else if c = '\t' then "\\t" else if c.toNat = 8 then "\\b"
  else if c.toNat = 12 then "\\f"
  else if c.toNat < 32 then
    let ds := Nat.toDigits 16 c.toNat
    "\\u" ++ String.mk (List.replicate (4 - ds.length) '0' ++ ds)
  else c.toString

/-- A string as JSON writes it. -/
def jsonText (s : String) : String := "\"" ++ String.join (s.toList.map jsonChar) ++ "\""

mutual
/-- The canon text of a record's value, where the definition states it:
an integer's digits, a string as JSON writes it, `true`, `false` and
`null`, a list of such, and a map of such with its members in the
code-point order of their keys. A number of another leaf, an address and
a value of a scalar type have no text here yet. -/
def Data.canon? : Data → Option String
  | .num (.integer x) => some (toString x.value)
  | .num _ => none
  | .str s => some (jsonText s)
  | .bool b => some (if b then "true" else "false")
  | .null => some "null"
  | .list xs => (canonItems? xs).map fun ts => "[" ++ ",".intercalate ts ++ "]"
  | .map fs =>
    (canonMembers? fs).map fun ms =>
      "{" ++ ",".intercalate ((ms.mergeSort fun a b => decide (a.1 ≤ b.1)).map fun m => jsonText m.1 ++ ":" ++ m.2) ++ "}"
  | .addr _ | .typed _ _ => none

def canonItems? : List Data → Option (List String)
  | [] => some []
  | x :: xs =>
    match x.canon?, canonItems? xs with
    | some t, some ts => some (t :: ts)
    | _, _ => none

def canonMembers? : List (String × Data) → Option (List (String × String))
  | [] => some []
  | (k, x) :: fs =>
    match x.canon?, canonMembers? fs with
    | some t, some ms => some ((k, t) :: ms)
    | _, _ => none
end

/-- The canon text of a record's value, empty where the definition
states none yet. -/
def Data.canonText (d : Data) : String := d.canon?.getD ""

/-- What a `deprecate` record holds: its `msg`, `use` and `since`, each
where it is a string. Whatever else is written there is dropped, as both
ports drop it. -/
def Record.deprecation (r : Record) : Record :=
  r.filter fun e =>
    (e.1 == "msg" || e.1 == "use" || e.1 == "since") &&
      match e.2 with
      | .str _ => true
      | _ => false

/-- The text a record's value is told apart and ordered by: a
`deprecate` record's string itself, and any other value's canon text.
The two orders differ where JSON escapes a character: the strings `"q`
and `Z` stand in that order, and their canon texts in the other. -/
def Rider.recordText : Rider → Data → String
  | .deprecate, .str s => s
  | _, d => d.canonText

/-- The records of one kind of rider as they meet: a `deprecate` record
as what it holds, any other as it is written. -/
def Rider.records (k : Rider) (rs : List Record) : List Record :=
  if k == .deprecate then rs.map Record.deprecation else rs

/-- The record a term carries under one kind of rider: the union of the
records around its value. -/
def Val.recordOf (k : Rider) (v : Val) : List (String × List Data) :=
  Record.union k.recordText (k.records (v.riderRecords k))

end Aontu
