import Aontu.Preference

/-!
# Generation

What the terms at a place come to: a value, no value where one is needed, or, for a member, no place
in the output at all. A place settles on its strongest alternatives, and what those build is its
value where every part admits it. An alternative that cannot stand drops out, and does not keep the
others from a value. Where none can stand, the document is broken: see the chapter on documents.

Beside another that can stand, an alternative that waits, or whose constraint reads a value that is
not there yet, has no rule here: whether it can stand is not known.

Reference: docs/reference-language.md, "Generation", "Disjunction `|`", "Optional keys `?`", "Marks:
`type` and `hide`", "Optional input: `maybe`", "First-class paths: `path(p?)`" (rule 4), "Preference
/ default `*`" and "Recursive references (fixpoints)". How a value is written out, with its output
options, is "Output options: `gen`" there. Examples of theirs, read by the rules below:

- `{y?: number, z: *3} & {}` comes to `{z: 3}`: `number` builds no value, and `y` is optional.
- `(1 | 2) & *integer` settles in two ways, on `1` and on `2`, so it comes to nothing.
- `(integer & string) | 1` comes to `1`, for the other arm cannot stand.
- `%T = {n?: %T}` and `x: %T` come to nothing at `x`, which no data has reached. `x: %T & {}` comes
  to `{}`, where the `%T` at `x.n` comes to nothing in its turn, and `n` is optional.
-/

namespace Aontu

/-! ## Recursion

A recursion is read from the text: a definition is recursive where what it writes refers back to it.
A map's member, a list's item and a template are a step down. -/

/-- `Under v ks u`: the term `u` is written in `v`, `ks` steps down. An address that `path` captures
is no reference, and what a constraint tries is no part of the value. -/
inductive Val.Under : Val → Place → Val → Prop
  /-- A term is written in itself. -/
  | here {v} : Under v [] v
  /-- A member of a map. -/
  | field {fs sp k b x ks u} : (k, b, x) ∈ fs → Under x ks u → Under (.map fs sp) (k :: ks) u
  /-- An item of a list. -/
  | item {xs sp whole x ks u} {i : Nat} : xs[i]? = some x → Under x ks u →
      Under (.list xs sp whole) (toString i :: ks) u
  /-- A map's template, at any key. -/
  | spread {fs t k ks u} : Under t ks u → Under (.map fs (some t)) (k :: ks) u
  /-- A list's template, at any position. -/
  | listSpread {xs whole t k ks u} : Under t ks u → Under (.list xs (some t) whole) (k :: ks) u
  /-- An arm of a `|`. -/
  | arm {as n a ks u} : (n, a) ∈ as → Under a ks u → Under (.or as) ks u
  /-- The value of a `*`. -/
  | pref {n x ks u} : Under x ks u → Under (.pref n x) ks u
  /-- A side of a `&`. -/
  | meet {a b c ks u} : c ∈ [a, b] → Under c ks u → Under (.meet a b) ks u
  /-- An argument of a call. -/
  | arg {f as a ks u} : f ≠ .path → f ∉ Fn.checks → a ∈ as → Under a ks u → Under (.call f as) ks u

/-- `Lands M f r`: the file `f` lands at `r`. -/
inductive Setting.Lands (M : Setting) : String → Place → Prop
  /-- The entry document lands at the top. -/
  | entry : Lands M M.doc.entry []
  /-- A loaded file lands where the load stands. -/
  | load {f r F ks t h} : Lands M f r → M.doc.files f = some F → F.body.Under ks (.load t) →
      M.host.file f t = some h → Lands M h (r ++ ks)

/-- Where the text of a target stands. The body of a name stands at a place of its own. -/
def Target.at : Target → Place
  | .name _ n => ["%" ++ n]
  | .place q  => q

/-- `Refers D f r q v t`: the term `v`, in the file `f` landed at `r`, stands at `q` and is a
reference to `t`. -/
inductive Val.Refers (D : Doc) (f : String) (r q : Place) : Val → Target → Prop
  /-- A name the file declares. -/
  | name {n} : Refers D f r q (.name n) (.name f n)
  /-- A name the file takes from another. -/
  | taken {F h t n m} : D.files f = some F → (h, t) ∈ F.takes →
      t = some (n, m) ∨ t = none ∧ m = n → Refers D f r q (.name n) (.name h m)
  /-- A path. -/
  | path {p t} : p.Names D r q t → Refers D f r q (.path p) (.place t)

/-- `Writes M t f r v`: the text of `t` holds the term `v`, from the file `f` landed at `r`. -/
inductive Target.Writes (M : Setting) : Target → String → Place → Val → Prop
  /-- A name holds the body its file declares. -/
  | name {f r F n v} : M.Lands f r → M.doc.files f = some F → (n, v) ∈ F.decls →
      Writes M (.name f n) f r v
  /-- A place holds what a file writes there. -/
  | place {f r F ks v} : M.Lands f r → M.doc.files f = some F → F.body.Under ks v →
      Writes M (.place (r ++ ks)) f r v
  /-- It holds what a reference written there brings, too. -/
  | copy {q f r v t f' r' x ks u} : Writes M (.place q) f r v → v.Refers M.doc f r q t →
      Writes M t f' r' x → x.Under ks u → Writes M (.place (q ++ ks)) f' r' u

/-- What `t` writes refers to `u`. -/
def Target.Mentions (M : Setting) (t u : Target) : Prop :=
  ∃ f r v ks x, t.Writes M f r v ∧ v.Under ks x ∧ x.Refers M.doc f r (t.at ++ ks) u

/-- The definition reaches itself, by itself or through others. -/
def Target.Recursive (M : Setting) (t : Target) : Prop := Relation.TransGen (Target.Mentions M) t t

/-- The part, standing at `q`, is no more than references to recursive definitions. -/
inductive Part.Unmet (M : Setting) (q : Place) : Part → Prop
  /-- A reference to one. -/
  | ref {f r g v t} : v.Refers M.doc f r q t → t.Recursive M → Unmet M q (.term f r g v)
  /-- Two of them met. -/
  | meet {f r g a b} : Unmet M q (.term f r g a) → Unmet M q (.term f r g b) →
      Unmet M q (.term f r g (.meet a b))
  /-- One as a default. -/
  | pref {f r g n v} : Unmet M q (.term f r g v) → Unmet M q (.term f r g (.pref n v))
  /-- One in a call that leaves its first argument where it stands. -/
  | call {f r g h v as} : h ∈ [.copy, .move, .type, .hide, .open_, .close, .pref, .super, .meta_,
      .deprecate, .ident] → Unmet M q (.term f r g v) → Unmet M q (.term f r g (.call h (v :: as)))
  /-- One in a template, or a copy. -/
  | clear {c p} : Unmet M q p → Unmet M q (.clear c p)
  /-- A seal beside one brings nothing for it to meet. -/
  | seal {ps} : Unmet M q (.within ps)
  /-- The parent type of one. -/
  | super {p} : Unmet M q p → Unmet M q (.super p)

/-- A recursion that nothing has met: only recursive references stand here. -/
def Unmet (M : Setting) (E : Env) (ps : List Part) : Prop :=
  ps ≠ [] ∧ ∀ p, p ∈ ps → p.Unmet M (Env.place E)

/-! ## Members and literals -/

/-- The map or the list with nothing in it. -/
def Data.IsEmpty (j : Data) : Prop := j = .map [] ∨ j = .list []

/-- The alternative has the literal `d` among its parts. -/
def Alt.HasLit (w : Alt) (d : Data) : Prop := ∃ f r g, Part.term f r g (.lit d) ∈ w.parts

/-! ## The rules -/

/-- The rules of generation, where `S` holds of the claims already known. -/
inductive GenerationRule (M : Setting) (S : Claim → Prop) : Claim → Prop
  -- What a place comes to.
  /-- A place comes to the value that every way to settle builds, where each part admits it. -/
  | value {E ps bs j} : ¬ Unmet M E ps → Chosen M S E ps bs →
      (∀ l, Settlement bs l → S (.builds E l.settled (.value j))) →
      (∀ l, Settlement bs l → ∀ p, p ∈ l.settled.parts → S (.tries true E p j)) →
      GenerationRule M S (.gives E ps (.value j))
  /-- It is absent where every way to settle is. -/
  | absent {E ps bs} : ¬ Unmet M E ps → Chosen M S E ps bs →
      (∀ l, Settlement bs l → S (.builds E l.settled .absent)) →
      GenerationRule M S (.gives E ps .absent)
  /-- A recursion that nothing has met comes to nothing. -/
  | unmet {E ps} : Unmet M E ps → GenerationRule M S (.gives E ps .nothing)
  /-- So does a place where one way to settle builds nothing, and can stand. -/
  | stuck {E ps bs l i} : ¬ Unmet M E ps → Chosen M S E ps bs → Settlement bs l →
      S (.builds E l.settled .nothing) → S (.holds true E l.settled i) →
      GenerationRule M S (.gives E ps .nothing)
  /-- So does one where the only alternative left builds nothing: no other can stand. -/
  | lone {E ps ws l} : ¬ Unmet M E ps → S (.alts E ps ws) → l ∈ ws →
      (∀ w, w ∈ ws → w ≠ l → ∀ j, j.WellFormed M.host → S (.holds false E w.settled j)) →
      S (.builds E l.settled .nothing) → GenerationRule M S (.gives E ps .nothing)
  /-- So does one where two ways to settle build different values, each admitted. -/
  | differ {E ps bs l l' i j} : ¬ Unmet M E ps → Chosen M S E ps bs → Settlement bs l →
      Settlement bs l' → S (.builds E l.settled (.value i)) → S (.builds E l'.settled (.value j)) →
      (∀ p, p ∈ l.settled.parts → S (.tries true E p i)) →
      (∀ p, p ∈ l'.settled.parts → S (.tries true E p j)) → ¬ i.Same j →
      GenerationRule M S (.gives E ps .nothing)
  /-- So does one where one way is absent and another builds a value, admitted. -/
  | mixed {E ps bs l l' j} : ¬ Unmet M E ps → Chosen M S E ps bs → Settlement bs l →
      Settlement bs l' → S (.builds E l.settled .absent) → S (.builds E l'.settled (.value j)) →
      (∀ p, p ∈ l'.settled.parts → S (.tries true E p j)) →
      GenerationRule M S (.gives E ps .nothing)
  /-- So does an address that a constraint here refuses, where each part admits some address: a
  longer one could still pass. -/
  | address {E ps bs l a p} {h : Part → Addr} : ¬ Unmet M E ps → Chosen M S E ps bs →
      Settlement bs l → S (.builds E l.settled (.value (.addr a))) →
      (∀ d, l.settled.HasLit d → (Atom.is d).Holds M.host (.addr a)) →
      (∀ q, q ∈ l.settled.parts → S (.tries true E q (.addr (h q)))) → p ∈ l.settled.parts →
      S (.tries false E p (.addr a)) → GenerationRule M S (.gives E ps .nothing)
  /-- So does any other value that a part here refuses, where the alternative admits another. -/
  | short {E ps bs l p i j} : ¬ Unmet M E ps → Chosen M S E ps bs → Settlement bs l →
      S (.builds E l.settled (.value j)) → S (.holds true E l.settled i) → p ∈ l.settled.parts →
      S (.tries false E p j) → GenerationRule M S (.gives E ps .nothing)
  -- What one alternative builds.
  /-- A literal is its own value. -/
  | lit {E w d} : w.HasLit d → GenerationRule M S (.builds E w (.value d))
  /-- A map is built of the members that come to a value. Every other is out of the output. -/
  | map {E w fs} : w.HasMap → (fs.map Prod.fst).Nodup →
      (∀ k x, (k, x) ∈ fs → S (.leaves E w k (.value x))) →
      (∀ k, w.Declares k → (∀ x, (k, x) ∉ fs) → S (.leaves E w k .absent)) →
      GenerationRule M S (.builds E w (.value (.map fs)))
  /-- A list is built of its items, each of which comes to a value. -/
  | list {E w xs} : w.HasList →
      (∀ k, w.Declares k → ∃ i : Nat, i < xs.length ∧ k = toString i) →
      (∀ (i : Nat) x, xs[i]? = some x → S (.leaves E w (toString i) (.value x))) →
      GenerationRule M S (.builds E w (.value (.list xs)))
  /-- An absence builds an absence. -/
  | absence {E w} : w.Absent → w.defaults = [] → GenerationRule M S (.builds E w .absent)
  /-- As a default it supplies no value. -/
  | defaulted {E w} : w.Absent → w.defaults ≠ [] → GenerationRule M S (.builds E w .nothing)
  /-- Kinds and constraints by themselves build nothing. -/
  | untold {E w} : (∀ d, ¬ w.HasLit d) → ¬ w.HasMap → ¬ w.HasList → ¬ w.Absent →
      GenerationRule M S (.builds E w .nothing)
  /-- So does a container with a member that comes to nothing where a value is needed. -/
  | lacks {E w k} : (∀ d, ¬ w.HasLit d) → S (.leaves E w k .nothing) →
      GenerationRule M S (.builds E w .nothing)
  /-- So does whatever stands beside a part that waits. -/
  | waits {E w} : w.Waits → GenerationRule M S (.builds E w .nothing)
  /-- So does whatever stands beside a constraint on a value that is not there yet. -/
  | unread {E w f r g h as a} : .term f r g (.call h as) ∈ w.parts →
      h ∈ [.min, .max, .above, .beneath, .neq, .mulof, .re, .format, .parse, .unique] → a ∈ as →
      S (.gives E [.term f r g a] .nothing) → GenerationRule M S (.builds E w .nothing)
  -- What becomes of a member.
  /-- A member is in the output with the value that its place comes to. An optional one whose value
  is an empty container is not. -/
  | written {E w k vs x} : S (.alts (⟨w, k⟩ :: E) (M.written E w k) vs) → ¬ LeftOut vs →
      w.Declares k → (w.Requires k ∨ ¬ x.IsEmpty) →
      S (.gives (⟨w, k⟩ :: E) (M.standing E w k) (.value x)) →
      GenerationRule M S (.leaves E w k (.value x))
  /-- A marked member and an absent one are left out, whatever else they wait for. -/
  | leftOut {E w k vs} : S (.alts (⟨w, k⟩ :: E) (M.written E w k) vs) → LeftOut vs →
      w.Declares k → GenerationRule M S (.leaves E w k .absent)
  /-- So is an optional one with no value, or whose value is an empty container. -/
  | unfilled {E w k o} : w.Declares k → ¬ w.Requires k →
      o = .nothing ∨ (∃ x, o = .value x ∧ x.IsEmpty) →
      S (.gives (⟨w, k⟩ :: E) (M.standing E w k) o) → GenerationRule M S (.leaves E w k .absent)
  /-- So is one whose place comes to an absence, as where the only arm left does. -/
  | gone {E w k} : w.Declares k → S (.gives (⟨w, k⟩ :: E) (M.standing E w k) .absent) →
      GenerationRule M S (.leaves E w k .absent)
  /-- So is one that a written `nil` forbids. -/
  | forbidden {E w k} : w.Forbids k → ¬ w.Requires k → GenerationRule M S (.leaves E w k .absent)
  /-- A required member with no value leaves its container without one. -/
  | lacking {E w k vs} : S (.alts (⟨w, k⟩ :: E) (M.written E w k) vs) → ¬ LeftOut vs →
      w.Requires k → S (.gives (⟨w, k⟩ :: E) (M.standing E w k) .nothing) →
      GenerationRule M S (.leaves E w k .nothing)

end Aontu
