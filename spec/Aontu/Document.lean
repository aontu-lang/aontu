import Aontu.Meaning

/-!
# The document

When a document can be used, and what it outputs. The chapters before this one say what holds of the
terms at a place. This one says it of a whole document: that it is written as the language asks, that
every place it writes has a reading, and that no place is broken.

Reference: docs/reference-language.md, "Preference / default `*`", "The placeholder `_`",
"Recursive references (fixpoints)", "Taking a name: the destructure" and "Identity: `ident`".
Examples of theirs, read by the declarations below:

- `a: $.a` has a place with no reading, so the document is an error. So is `x: match($.k, 2, {a: $.y},
  {a: 1})` beside `k: integer` and `y: $.x.a`, for the result that data could still pick.
- `a: *1 | *7` holds two defaults of one rank that cannot both hold, and `a` is broken.
- `{k?: 1 & 2}` is broken, and `{k?: nil}` forbids `k` and stands.

Not derived, where the rules find a cycle and the reference none: `n: $.n.a | 3`, whose first arm
names nothing; and a cycle split over the results of two calls of `match` that choose alike, or
closed by a spread in a result. Nor is `*nil` or `nil | nil`, which the reference counts a conflict.
-/

namespace Aontu

/-! ## What is written -/

/-- How many more generators bind a hole in the argument `i` of `f` than one around the call: the
template of a generator, the key of `pack`, and the record of `gen`, whose `custom` binds one. -/
def Fn.binds (f : Fn) (i : Nat) : Nat :=
  if f = .gen ∨ i ≠ 0 ∧ f ∈ [.each, .pack, .emit, .apply, .filter] then 1 else 0

/-- `Child v n u`: the term `u` is written directly in `v`, within `n` more generators. -/
inductive Val.Child : Val → Nat → Val → Prop
  /-- A member of a map. -/
  | field {fs sp k b x} : (k, b, x) ∈ fs → Child (.map fs sp) 0 x
  /-- The spread of a map. -/
  | spread {fs t} : Child (.map fs (some t)) 0 t
  /-- An item of a list. -/
  | item {xs sp whole x} : x ∈ xs → Child (.list xs sp whole) 0 x
  /-- The spread of a list. -/
  | listSpread {xs t whole} : Child (.list xs (some t) whole) 0 t
  /-- An arm of a `|`. -/
  | arm {as n a} : (n, a) ∈ as → Child (.or as) 0 a
  /-- The value of a `*`. -/
  | pref {n v} : Child (.pref n v) 0 v
  /-- A side of a `&`. -/
  | meet {a b c} : c ∈ [a, b] → Child (.meet a b) 0 c
  /-- An argument of a call. -/
  | arg {f as a} {i : Nat} : as[i]? = some a → Child (.call f as) (f.binds i) a

/-- `Within v n u`: the term `u` is written in `v`, at any depth, within `n` generators. -/
inductive Val.Within : Val → Nat → Val → Prop
  /-- A term is written in itself. -/
  | here {v} : Within v 0 v
  /-- What is written in a child is written in the term. -/
  | child {v m x n u} : v.Child m x → Within x n u → Within v (m + n) u

/-- A hole in `v` has no generator to bind it, or its count is no level. -/
def Val.Unbound (v : Val) : Prop :=
  ∃ n as, v.Within n (.call .outer as) ∧ ∀ m, Level as m → n ≤ m

/-- `v` is a term the file writes: its value, or the body of a name. -/
def File.Holds (F : File) (v : Val) : Prop := v = F.body ∨ ∃ n, (n, v) ∈ F.decls

/-- The document is read from the file `F`, named `f`: the entry document, or one a load names. -/
inductive Setting.Uses (M : Setting) : String → File → Prop
  /-- The entry document. -/
  | entry {F} : M.doc.files M.doc.entry = some F → Uses M M.doc.entry F
  /-- A file that a file in use loads. -/
  | load {f F v n t h G} : Uses M f F → F.Holds v → v.Within n (.load t) →
      M.host.file f t = some h → M.doc.files h = some G → Uses M h G

/-- What holds of the text of a file, before any of it is read. A name or a variable that nothing
gives a value is no fault here: it names nothing, and an arm that holds it drops. -/
structure File.Formed (M : Setting) (f : String) (F : File) : Prop where
  /-- Every call has as many arguments as its function takes. -/
  counts : ∀ v n g as, F.Holds v → v.Within n (.call g as) → g.Count as.length
  /-- Every hole is bound. One in the body of a name is bound by none, and harms only a term that uses
  the name, which has no reading. -/
  holes : ¬ F.body.Unbound
  /-- Every load names a file there is. -/
  loads : ∀ v n t, F.Holds v → v.Within n (.load t) →
    ∃ h G, M.host.file f t = some h ∧ M.doc.files h = some G
  /-- Every name taken is one that its file declares and publishes. -/
  takes : ∀ h a b, (h, some (a, b)) ∈ F.takes →
    ∃ G v, M.doc.files h = some G ∧ b ∈ G.exports ∧ (b, v) ∈ G.decls
  /-- An `ident` is the body of a name, or a term of the meet that is one. -/
  idents : (∀ n as, ¬ F.body.Within n (.call .ident as)) ∧
    ∀ k v u m x n as, (k, v) ∈ F.decls → v.Operand u → (∀ a b, u ≠ .meet a b) → u.Child m x →
      ¬ x.Within n (.call .ident as)

/-! ## The places a document writes -/

/-- The terms a document starts from: those at its root, and the body of each name, which stands at a
place of its own beside the root's members, used or not. One with an unbound hole harms nothing. -/
inductive Setting.Starts (M : Setting) : Env → List Part → Prop
  /-- The root. -/
  | root : Starts M [] M.root
  /-- The body of a name. -/
  | body {f r F n v ws w} : M.Lands f r → M.doc.files f = some F → (n, v) ∈ F.decls →
      ¬ v.Unbound → Means M (.alts [] M.root ws) → w ∈ ws →
      Starts M [⟨w.settled, "%" ++ n⟩] [.term f r [] v]

/-- The document writes the terms `ps` at `E`, in one alternative or another. -/
inductive Setting.Writes (M : Setting) : Env → List Part → Prop
  /-- Where it starts. -/
  | start {E ps} : M.Starts E ps → Writes M E ps
  /-- At each member of each alternative there. -/
  | member {E ps ws w k} : Writes M E ps → Means M (.alts E ps ws) → w ∈ ws →
      w.settled.Declares k → Writes M (⟨w.settled, k⟩ :: E) (M.standing E w.settled k)

/-- `Decides M M'`: `M'` is `M` with each of some calls of `match`, which wait in `M` for data, given
one of the results it could take. -/
inductive Setting.Decides : Setting → Setting → Prop
  /-- Every call may be left waiting. -/
  | none {M} : Decides M M
  /-- A result stands at the place of its call. No call takes two. -/
  | take {M M' E ps ws w f r g as s arms p x} : M.Writes E ps → Means M (.alts E ps ws) →
      w ∈ ws → .term f r g (.call .match_ as) ∈ w.parts → Arms as s arms → (p, x) ∈ arms →
      ¬ Shares M (Means M) E [.term f r g s] (.clear .whole (.term f r g p)) (some false) →
      (∀ q y, (q, y) ∈ arms → (Env.place E, .term f r g y) ∉ M.sent) →
      Decides { M with sent := (Env.place E, .term f r g x) :: M.sent } M' → Decides M M'

/-! ## What is broken -/

/-- `P` holds of `w`, or of what a required member of it comes to, at any depth. -/
inductive Setting.Needs (M : Setting) (P : Env → Alt → Prop) : Env → Alt → Prop
  /-- Of `w` itself. -/
  | here {E w} : P E w → Needs M P E w
  /-- Of a member. -/
  | member {E w k u} : w.Requires k → Means M (.alts (⟨w, k⟩ :: E) (M.standing E w k) [u]) →
      Needs M P (⟨w, k⟩ :: E) u.settled → Needs M P E w

/-- A `nil` is written here. No value meets it, but it is no conflict: it is data that fails. -/
def Alt.Nil (w : Alt) : Prop := ∃ f r g, Part.term f r g .nil ∈ w.parts

/-- `a` is the address that stands here, the longest of those that meet. -/
def Alt.Address (H : Host) (w : Alt) (a : Addr) : Prop :=
  w.HasLit (.addr a) ∧ ∀ d, w.HasLit d → (Atom.is d).Holds H (.addr a)

/-- An address stands here beside constraints that each admit some address. It waits, though they
refuse it, for a longer one. -/
def Setting.Short (M : Setting) (E : Env) (w : Alt) : Prop :=
  (∃ a, w.Address M.host a) ∧ ∀ p, p ∈ w.parts → ∃ b, Means M (.tries true E p (.addr b))

/-- Two defaults of one rank clash: each that the place settles among can stand, and together they
cannot. -/
def RankClash (M : Setting) (E : Env) (ps : List Part) : Prop :=
  ∃ bs, Chosen M (Means M) E ps bs ∧
    (∀ b, b ∈ bs → b.defaults ≠ [] ∧ ∃ j, Means M (.holds true E b.settled j)) ∧
    ∀ l, Settlement bs l → ∀ j, j.WellFormed M.host → Means M (.holds false E l.settled j)

mutual
/-- Nothing can ever stand here. An arm that conflicts drops, and a place is broken where every arm
does. -/
inductive Broken (M : Setting) : Env → List Part → Prop
  /-- Every alternative is dead, as where there is none. -/
  | dead {E ps ws} : Means M (.alts E ps ws) → (∀ w, w ∈ ws → Dead M E w.settled) → Broken M E ps
  /-- The defaults clash. -/
  | clash {E ps} : RankClash M E ps → Broken M E ps
/-- The alternative conflicts. -/
inductive Dead (M : Setting) : Env → Alt → Prop
  /-- It refuses every datum, and neither a written `nil` nor a short address is why. -/
  | empty {E w} : (∀ j, j.WellFormed M.host → Means M (.holds false E w j)) →
      ¬ M.Needs (fun E w => w.Nil ∨ M.Short E w) E w → Dead M E w
  /-- A member is broken. A conflict under an optional key is one too, but a `nil` written there only
  forbids the key. -/
  | member {E w k} : w.Declares k → ¬ w.Forbids k →
      Broken M (⟨w, k⟩ :: E) (M.standing E w k) → Dead M E w
  /-- The templates can give no member a value, though each alone could. -/
  | template {E w} : w.templates ≠ [] →
      (∀ k t, t ∈ w.templates → ∃ j, Means M (.judges true (⟨w, k⟩ :: E) [t] j)) →
      (∀ k, Broken M (⟨w, k⟩ :: E) w.templates) → Dead M E w
end

/-! ## What stands -/

/-- The document can be used: it is well formed, and stands wherever it starts. -/
structure Setting.Stands (M : Setting) : Prop where
  /-- There is an entry document. -/
  entry : ∃ F, M.doc.files M.doc.entry = some F
  /-- Each file is written as the language asks. -/
  formed : ∀ f F, M.Uses f F → F.Formed M f
  /-- Each place it writes has a reading, whichever results its calls of `match` take. A place without
  one is on a cycle: it has to be read before it can be. -/
  reads : ∀ M', M.Decides M' → ∀ E ps, M'.Writes E ps → ∃ ws, Means M' (.alts E ps ws)
  /-- Nothing it starts from is broken. -/
  whole : ∀ E ps, M.Starts E ps → ¬ Broken M E ps

end Aontu
