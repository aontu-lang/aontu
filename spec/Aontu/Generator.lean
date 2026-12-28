import Aontu.Reference
import Aontu.Call

/-!
# Generators

`match` selects a result by what a value already satisfies, and `filter` the members that already
satisfy a condition. `each`, `pack`, `apply` and `emit` make instances of a template, `at` reads a
member, and `maybe` makes absence of a path that names nothing. Nothing is substituted: an instance
is the template, read where it lands, with what `_` stands for there.

Reference: docs/reference-language.md, "Key patterns: `keyed`", "Generating children: `pack` and
`each`", "Selecting: `filter` and `match`", "The placeholder `_`", "Transforming: `emit`", "The
member at a key: `at`" and "Optional input: `maybe`". Examples of theirs, read by the rules below:

- `filter([{}, {b: 1}], *{b: 1} | {})` keeps both, for the arm `{}` changes neither.
- `filter({x: 1 | 2}, 1)` keeps `x`, and `filter({x: *1 | 2}, 1)` drops it.
- `match(integer, 1, "one", integer, "number", "unknown")` waits: data of `1` takes the first arm.

As the text is read, `keyed` is a `match` (see the abstract syntax); `at(d, a, b)` is
`at(at(d, a), b)`; and a relative path of one dot in the body of an `emit` template, outside any
template within that body, reads the node, so `.pin` is `at(_, "pin")`. For these the reference
alone speaks: `replace` and `esc`; a `key()` in a list that
is spliced; an optional key in an `emit` pattern; a pattern written as a path, which it reads where
the target stands; and a `match` that reads its own place, which gets no reading here.
-/

-- Lean refuses the judgement built on these rules where a rule binds a parameter of a premise.
set_option inductive.autoPromoteIndices false

namespace Aontu

/-- `_`. -/
def Val.hole : Val := .call .outer [.lit (.num ⟨.integer, 0⟩)]

/-! ## Members -/

/-- `ks` are in order: a map's by code point, a list's by position. -/
def Alt.Ordered (w : Alt) (ks : List String) : Prop :=
  (w.HasMap ∧ ks.Pairwise (· < ·)) ∨ (w.HasList ∧ ks = (List.range ks.length).map toString)

/-- `Hands M S E ps qs`: `_` stands for `qs` in an instance made from the terms `ps` at `E`. -/
inductive Hands (M : Setting) (S : Claim → Prop) : Env → List Part → List Part → Prop
  /-- Terms with a value hand that, so a path in them is read at the source and not again. -/
  | value {E ps us d} : S (.alts E ps us) → (∀ u, u ∈ us → u.defaults = []) →
      S (.gives E ps (.value d)) → Hands M S E ps [.term "" [] [] (.lit d)]
  /-- A default is handed on as written, for the instance may override it. -/
  | default {E ps us u} : S (.alts E ps us) → u ∈ us → u.defaults ≠ [] → Hands M S E ps ps
  /-- So are terms with no value. -/
  | valueless {E ps} : S (.gives E ps .nothing) → Hands M S E ps ps

/-- `p` has been read: it waits for nothing, and is not absent. -/
inductive Ready (M : Setting) (S : Claim → Prop) : Env → Part → Prop
  /-- No alternative of it waits or is absent. -/
  | mk {E p ws} : S (.alts E [p] ws) → (∀ w, w ∈ ws → ¬ w.Waits ∧ ¬ w.Absent) → Ready M S E p

/-! ## Already satisfies -/

/-- `h` picks the data the terms may come to: their value, or with none, all that they admit. -/
inductive Ranges (M : Setting) (S : Claim → Prop) :
    Env → List Part → (Data → Bool) → Prop
  /-- The value alone. A default is taken for it. -/
  | value {E ps h d} : S (.gives E ps (.value d)) → (∀ j, h j = true ↔ j = d) → Ranges M S E ps h
  /-- Every datum admitted. -/
  | every {E ps h} : S (.gives E ps .nothing) →
      (∀ j, j.WellFormed M.host → S (.judges (h j) E ps j)) →
      (∀ j, h j = true → j.WellFormed M.host) → Ranges M S E ps h

/-- `Shares M S E ps c x`: of what `ps` may come to, the condition `c` admits all where `x` is
`some true`, nothing where it is `some false`, and a part where it is `none`. -/
inductive Shares (M : Setting) (S : Claim → Prop) :
    Env → List Part → Part → Option Bool → Prop
  /-- `c` admits all of it, so meeting `c` changes nothing, or refuses all of it. -/
  | whole {E ps c h b} : Ranges M S E ps h → (∀ j, h j = true → S (.judges b E [c] j)) →
      Shares M S E ps c (some b)
  /-- `c` admits some and refuses some. -/
  | part {E ps c h i j} : Ranges M S E ps h → h i = true → h j = true → S (.judges true E [c] i) →
      S (.judges false E [c] j) → Shares M S E ps c none

/-- A condition leaves the alternatives `us` unchanged where it does one arm, for a choice stands
for any one of them, or where there is a default, every arm. -/
def Unchanged (us : List Alt) (x : Alt → Option Bool) : Prop :=
  (∃ u, u ∈ us ∧ u.IsArm ∧ x u = some true) ∧
    ((∃ u, u ∈ us ∧ u.defaults ≠ []) → ∀ u, u ∈ us → u.IsArm → x u = some true)

/-! ## `match` -/

/-- `as` are the arguments of a `match` on `s` with these arms. A default is an arm for `any`. -/
def Arms (as : List Val) (s : Val) (arms : List (Val × Val)) : Prop :=
  ∃ bs : List (Val × Val), ∃ d : List Val, d.length ≤ 1 ∧ arms = bs ++ d.map (.any, ·) ∧
    as = s :: bs.flatMap (fun b => [b.1, b.2]) ++ d

/-- `Picks M S E c s w arms ws`: with these arms left to try on `s`, in order, the `match` reads as
`ws`. `c` makes an argument the term it is where the call stands, and `w` is the call as written. -/
inductive Picks (M : Setting) (S : Claim → Prop) :
    Env → (Val → Part) → Val → Alt → List (Val × Val) → List Alt → Prop
  /-- With no arm left, the call is refused. -/
  | none {E c s w} : Picks M S E c s w [] []
  /-- The first pattern that `s` already satisfies selects its result, and no other is read. -/
  | here {E c s w p x as ws} : Shares M S E [c s] (c p) (some true) → S (.alts E [c x] ws) →
      Picks M S E c s w ((p, x) :: as) ws
  /-- An arm that shares nothing with `s` is passed over. -/
  | next {E c s w p x as ws} : Shares M S E [c s] (c p) (some false) → Picks M S E c s w as ws →
      Picks M S E c s w ((p, x) :: as) ws
  /-- At any other arm the data has to decide, and the call stays as written. -/
  | waits {E c s w p x as} : Shares M S E [c s] (c p) none → Picks M S E c s w ((p, x) :: as) [w]

/-! ## `filter`, `each` and `emit` -/

/-- `Keeps M S E w c n ms ks`: of the members `ms` of `w`, `ks` satisfy the condition `c`, where `n`
are kept already. A member is tried at the place it takes in the result, with nothing beside it. -/
inductive Keeps (M : Setting) (S : Claim → Prop) : Env → Alt → (List Part → Part) →
    Nat → List (String × List Part) → List (String × List Part) → Prop
  /-- No member is left. -/
  | nil {E w c n} : Keeps M S E w c n [] []
  /-- A member that already satisfies `c` is kept, and any other is dropped. -/
  | cons {E w c n k ps ms ks F b} : (w.HasMap ∧ F = ⟨.unit, k⟩) ∨
        (w.HasList ∧ F = ⟨.of (.list [] none false), toString n⟩) →
      S (.takes b (F :: E) ps (c ps)) → Keeps M S E w c (if b then n + 1 else n) ms ks →
      Keeps M S E w c n ((k, ps) :: ms) (if b then (k, ps) :: ks else ks)

/-- The position `n` of the list that the call `c` makes, while it is being made. -/
def Frame.item (c : Part) (n : Nat) : Frame := ⟨{ parts := [.list [] none false, c] }, toString n⟩

/-- `Lands M S E c flat n es qs`: the instances `es` make the items `qs` of the list a call makes,
from position `n` on. `c` is the call as written, and where it is `flat` a list is spliced. -/
inductive Lands (M : Setting) (S : Claim → Prop) :
    Env → Part → Prop → Nat → List Part → List Part → Prop
  /-- No instance is left. -/
  | nil {E c flat n} : Lands M S E c flat n [] []
  /-- An instance that is marked or absent holds no position. -/
  | spared {E c flat n e es qs vs} : S (.alts (.item c n :: E) [e] vs) → LeftOut vs →
      Lands M S E c flat n es qs → Lands M S E c flat n (e :: es) qs
  /-- Any other is an item. -/
  | item {E c flat n e es qs vs} : S (.alts (.item c n :: E) [e] vs) → ¬ LeftOut vs →
      (flat → ∀ v, vs = [v] → ¬ v.HasList) → Lands M S E c flat (n + 1) es qs →
      Lands M S E c flat n (e :: es) (e :: qs)
  /-- A list that is spliced gives its items. -/
  | splice {E c flat n e es qs v xs sp whole} : flat → S (.alts (.item c n :: E) [e] [v]) →
      ¬ LeftOut [v] → v.parts = [.list xs sp whole] → Lands M S E c flat (n + xs.length) es qs →
      Lands M S E c flat n (e :: es) (xs ++ qs)

/-- The templates of an `emit` table: each a pattern and the elements of a body, made for a node. -/
abbrev Templates := List ((List Part → Part) × (List Part → List Part))

/-- `ts` are the templates of a table, which is read as written. -/
inductive Table (D : Doc) : Part → Templates → Prop
  /-- A map with a `match` and a `body` is a table of one. -/
  | one {f r g fs sp p xs whole} : ("match", false, p) ∈ fs →
      ("body", false, .list xs none whole) ∈ fs →
      Table D (.term f r g (.map fs sp))
        [(fun ps => .term f r (ps :: g) p, fun ps => xs.map (.term f r (ps :: g)))]
  /-- A list of tables is their templates in order. -/
  | list {f r g vs whole} {tss : List Templates} : tss.length = vs.length →
      (∀ (i : Nat) v ts, vs[i]? = some v → tss[i]? = some ts → Table D (.term f r g v) ts) →
      Table D (.term f r g (.list vs none whole)) tss.flatten
  /-- `emit(_, t)` as a table is the table `t`. -/
  | call {f r g t ts} : Table D (.term f r g t) ts →
      Table D (.term f r g (.call .emit [.hole, t])) ts
  /-- A name is the table its body is, so a table may name itself. -/
  | name {f r g n p ts} : Binds D f r n p → Table D p ts → Table D (.term f r g (.name n)) ts

/-- `Bodies M S E ts ms es`: `es` are the elements, in order, of the bodies the nodes `ms` take. -/
inductive Bodies (M : Setting) (S : Claim → Prop) :
    Env → Templates → List (String × List Part) → List Part → Prop
  /-- No node is left. -/
  | nil {E ts} : Bodies M S E ts [] []
  /-- A node takes the first template whose pattern it already satisfies. -/
  | cons {E ts k ps ms es us t vs} : ts = us ++ t :: vs →
      (∀ u, u ∈ us → S (.takes false E ps (u.1 ps))) → S (.takes true E ps (t.1 ps)) →
      Bodies M S E ts ms es → Bodies M S E ts ((k, ps) :: ms) (t.2 ps ++ es)

/-! ## `at` and `maybe` -/

/-- The integer `-m` counts from the end of the list `w` to the position `i`. -/
def Alt.FromEnd (w : Alt) (d : Data) (i : Nat) : Prop :=
  w.HasList ∧ ∃ m : Nat, 0 < m ∧ d = .num ⟨.integer, ((-m : Int) : Rat)⟩ ∧
    ∀ j : Nat, w.Declares (toString j) ↔ j < i + m

/-- The key `d` names the member `s` of `w`, if there is one. -/
def Alt.Names (w : Alt) (d : Data) (s : String) : Prop :=
  (∃ i, w.FromEnd d i ∧ s = toString i) ∨ ((∀ i, ¬ w.FromEnd d i) ∧ d.SpellsKey s)

/-- The terms whose failure to name anything `maybe` can forgive. -/
def Val.Forgivable : Val → Prop
  | .path _ | .meet _ _ => True
  | .call f _ => f ∈ [.at_, .type, .hide]
  | _ => False

/-- `Missing M S E c v`: the one thing wrong with `v` is that a path at the top of it names
nothing. -/
inductive Missing (M : Setting) (S : Claim → Prop) :
    Env → (Val → Part) → Val → Prop
  /-- A path that names nothing. -/
  | path {E c p} : S (.alts E [c (.path p)] []) → Missing M S E c (.path p)
  /-- An `at` that names nothing, where its data is not refused and its key is a key. -/
  | at_ {E c d k ws x s} : S (.alts E [c (.call .at_ [d, k])] []) →
      S (.alts E [c (.call .maybe [d])] ws) → ws ≠ [] →
      Comes M S E (c k) (.value x) → x.SpellsKey s → Missing M S E c (.call .at_ [d, k])
  /-- A side of a meet. -/
  | meet {E c a b v} : v ∈ [a, b] → Missing M S E c v → Missing M S E c (.meet a b)
  /-- The value under a mark. -/
  | mark {E c h v} : h = .type ∨ h = .hide → Missing M S E c v → Missing M S E c (.call h [v])

/-! ## The rules -/

/-- The call of `h` on `as` reads the argument `a` before it answers. -/
def Fn.Needs (h : Fn) (as : List Val) (a : Val) : Prop :=
  (h ∈ [.each, .pack, .apply, .filter, .emit] ∧ as.head? = some a) ∨ (h = .at_ ∧ a ∈ as) ∨
    (h = .match_ ∧ ∃ s arms, Arms as s arms ∧ (a = s ∨ ∃ x, (a, x) ∈ arms))

/-- The rules of generators. -/
inductive GeneratorRule (M : Setting) (S : Claim → Prop) : Claim → Prop
  /-- Terms already satisfy a condition that leaves their alternatives unchanged. -/
  | takes {E ps c us b} {x : Alt → Option Bool} : S (.alts E ps us) →
      (∀ u, u ∈ us → u.IsArm → Shares M S E u.parts c (x u)) → (b = true ↔ Unchanged us x) →
      GeneratorRule M S (.takes b E ps c)
  /-- The members of a source are those its output has, or would have if they had values. -/
  | members {E p w ms} {o : String → Outcome} : S (.alts E [p] [w]) → ¬ w.Waits →
      w.Ordered (ms.map Prod.fst) → (∀ k, w.Declares k → S (.leaves E w.settled k (o k))) →
      (∀ k, k ∈ ms.map Prod.fst ↔ w.Declares k ∧ o k ≠ .absent) →
      (∀ k qs, (k, qs) ∈ ms →
        Hands M S (⟨w.settled, k⟩ :: E) (M.standing E w.settled k) qs) →
      GeneratorRule M S (.members E p ms)
  /-- A call on an argument that names nothing is refused, one on an absent argument is absent, and
  one on an argument that waits stays as written. -/
  | unread {E f r g h as a us ws} : h.Needs as a → S (.alts E [.term f r g a] us) →
      (us = [] ∧ ws = []) ∨ ((∃ u, us = [u] ∧ u.Absent) ∧ ws = [.of .absent]) ∨
        ((∃ u, u ∈ us ∧ u.Waits) ∧ ws = [.of (.term f r g (.call h as))]) →
      GeneratorRule M S (.alts E [.term f r g (.call h as)] ws)
  /-- A source that is no map or list is refused, a choice of them among these. -/
  | noSource {E f r g h d as ws} : h ∈ [.each, .pack, .filter, .emit] →
      S (.alts E [.term f r g d] ws) →
      (∀ w, w ∈ ws → ¬ w.Waits ∧ (ws = [w] → ¬ w.HasMap ∧ ¬ w.HasList ∧ ¬ w.Absent)) →
      GeneratorRule M S (.alts E [.term f r g (.call h (d :: as))] [])
  /-- `match` tries its arms in order, once every pattern has been read. -/
  | match_ {E f r g as s arms ws} : Arms as s arms →
      (∀ p x, (p, x) ∈ arms → Ready M S E (.term f r g p)) →
      Picks M S E (.term f r g) s (.of (.term f r g (.call .match_ as))) arms ws →
      GeneratorRule M S (.alts E [.term f r g (.call .match_ as)] ws)
  /-- `filter(d, c)` is the members of `d` that already satisfy `c`, as `d` has them. -/
  | filter {E f r g d c w ms ks p} : S (.alts E [.term f r g d] [w]) →
      S (.members E (.term f r g d) ms) → Keeps M S E w (fun ps => .term f r (ps :: g) c) 0 ms ks →
      (w.HasMap ∧ p = .map (ks.map fun m => (m.1, false, .term f r (m.2 :: g) .hole)) none) ∨
        (w.HasList ∧ p = .list (ks.map fun m => .term f r (m.2 :: g) .hole) none false) →
      GeneratorRule M S (.alts E [.term f r g (.call .filter [d, c])] [.of p])
  /-- `each(d, t)` is the list of the instances of `t`, one for each member. -/
  | each {E f r g d t ms qs} : S (.members E (.term f r g d) ms) →
      Lands M S E (.term f r g (.call .each [d, t])) False 0
        (ms.map fun m => .term f r (m.2 :: g) t) qs →
      GeneratorRule M S (.alts E [.term f r g (.call .each [d, t])] [.of (.list qs none false)])
  /-- `pack(d, t)` keys each instance by its member's own key, or in a list by the member. -/
  | pack {E f r g d t k w ws} : S (.alts E [.term f r g d] [w]) →
      (w.HasMap ∧ k = .call .key [.lit (.num ⟨.integer, 0⟩)]) ∨ (w.HasList ∧ k = .hole) →
      S (.alts E [.term f r g (.call .pack [d, t, k])] ws) →
      GeneratorRule M S (.alts E [.term f r g (.call .pack [d, t])] ws)
  /-- `pack(d, t, k)` keys each by the string `k` comes to at the member's own key. Instances of one
  key meet. -/
  | packKey {E f r g d t k ms} {ss : List String} : S (.members E (.term f r g d) ms) →
      ss.length = ms.length → (∀ (i : Nat) m s, ms[i]? = some m → ss[i]? = some s →
        Comes M S (⟨.of (.term f r g (.call .pack [d, t, k])), m.1⟩ :: E) (.term f r (m.2 :: g) k)
          (.value (.str s))) →
      GeneratorRule M S (.alts E [.term f r g (.call .pack [d, t, k])]
        [.of (.map (List.zipWith (fun s m => (s, false, .term f r (m.2 :: g) t)) ss ms) none)])
  /-- A key that comes to no string is refused. -/
  | packKeyNot {E f r g d t k ms m x} : S (.members E (.term f r g d) ms) → m ∈ ms →
      Comes M S (⟨.of (.term f r g (.call .pack [d, t, k])), m.1⟩ :: E) (.term f r (m.2 :: g) k) x →
      (∀ s, x ≠ .value (.str s)) →
      GeneratorRule M S (.alts E [.term f r g (.call .pack [d, t, k])] [])
  /-- `apply(v, t)` is the one instance of `t` made from `v`, where the call stands. -/
  | apply {E f r g v t qs ws} : Ready M S E (.term f r g v) → Hands M S E [.term f r g v] qs →
      S (.alts E [.term f r (qs :: g) t] ws) →
      GeneratorRule M S (.alts E [.term f r g (.call .apply [v, t])] ws)
  /-- `emit(d, t)` is one list of what the bodies hold, a list in a body spliced. -/
  | emit {E f r g d t ts ms es qs} : S (.members E (.term f r g d) ms) →
      Table M.doc (.term f r g t) ts → Bodies M S E ts ms es →
      Lands M S E (.term f r g (.call .emit [d, t])) True 0 es qs →
      GeneratorRule M S (.alts E [.term f r g (.call .emit [d, t])] [.of (.list qs none false)])
  /-- A node that satisfies no pattern is refused. -/
  | emitNone {E f r g d t ts ms m} : S (.members E (.term f r g d) ms) →
      Table M.doc (.term f r g t) ts → m ∈ ms → (∀ u, u ∈ ts → S (.takes false E m.2 (u.1 m.2))) →
      GeneratorRule M S (.alts E [.term f r g (.call .emit [d, t])] [])
  /-- `at(d, k)` is a copy of the member of `d` that `k` names, as a path's is. -/
  | at_ {E f r g d k w x s vs} {uss : List (List Alt)} : S (.alts E [.term f r g d] [w]) →
      ¬ w.Waits → Comes M S E (.term f r g k) (.value x) → w.Names x s →
      S (.finds E w.settled [s] (.stands vs)) → uss.length = vs.length →
      (∀ (i : Nat) v us, vs[i]? = some v → uss[i]? = some us → S (.alts E v.settled.parts us)) →
      GeneratorRule M S (.alts E [.term f r g (.call .at_ [d, k])]
        (List.zipWith (fun v us => us.map v.settled.copied) vs uss).flatten)
  /-- A key with no member under it names nothing. -/
  | atNone {E f r g d k w x s} : S (.alts E [.term f r g d] [w]) → ¬ w.Absent →
      Comes M S E (.term f r g k) (.value x) → w.Names x s → S (.finds E w.settled [s] .nothing) →
      GeneratorRule M S (.alts E [.term f r g (.call .at_ [d, k])] [])
  /-- Nor does any key into a choice. -/
  | atChoice {E f r g d k ws} : S (.alts E [.term f r g d] ws) →
      (∀ w, w ∈ ws → ws ≠ [w] ∧ ¬ w.Waits) → Ready M S E (.term f r g k) →
      GeneratorRule M S (.alts E [.term f r g (.call .at_ [d, k])] [])
  /-- What is no string or integer is refused as a key. -/
  | atKeyNot {E f r g d k x} : Ready M S E (.term f r g d) → Ready M S E (.term f r g k) →
      Comes M S E (.term f r g k) x → (∀ y s, x = .value y → ¬ y.SpellsKey s) →
      GeneratorRule M S (.alts E [.term f r g (.call .at_ [d, k])] [])
  /-- `maybe(v)` is `v`, where that names something. -/
  | maybe {E f r g v ws} : S (.alts E [.term f r g v] ws) → ws ≠ [] →
      GeneratorRule M S (.alts E [.term f r g (.call .maybe [v])] ws)
  /-- It is absence where all that is wrong with `v` is a path that names nothing. -/
  | maybeAbsent {E f r g v} : Missing M S E (.term f r g) v →
      GeneratorRule M S (.alts E [.term f r g (.call .maybe [v])] [.of .absent])
  /-- A call that is refused, or an empty choice, is not forgiven. -/
  | maybeNot {E f r g v} : ¬ v.Forgivable → S (.alts E [.term f r g v] []) →
      GeneratorRule M S (.alts E [.term f r g (.call .maybe [v])] [])

end Aontu
