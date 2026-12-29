import Aontu.Meaning

/-!
# The document

When a document can be used, and what it outputs. The chapters before this one say what holds of the
terms at a place. This one says it of a whole document: that it is written as the language asks, that
every place it writes has a reading, that no place is broken, and that its links lead somewhere. A link
sends a template to its target and a `move` hides its source, so what stands at a place can depend on
another. `Linked` says when each has been sent.

Reference: docs/reference-language.md, "Preference / default `*`", "The placeholder `_`",
"Recursive references (fixpoints)", "Taking a name: the destructure", "Identity: `ident`",
"Marks: `type` and `hide`" (`move`), "Checked links: `relate(t?)`", "Constraints flow through links"
and "Declared relations".
Examples of theirs, read by the declarations below:

- `a: $.a` has a place with no reading, so the document is an error. So is `x: match($.k, 2, {a: $.y},
  {a: 1})` beside `k: integer` and `y: $.x.a`, for the result that data could still pick.
- `a: *1 | *7` holds two defaults of one rank that cannot both hold, and `a` is broken.
- `{k?: 1 & 2}` is broken, and `{k?: nil}` forbids `k` and stands.
- `a: p: 1` beside `b: relate({r: 3}) & path($.a)` outputs `{a: {p: 1, r: 3}, b: "$.a"}`.

Not derived, where these rules answer otherwise than the reference: `n: $.n.a | 3`, whose first arm
names nothing, and a cycle split over the results of two calls of `match` that choose alike, or closed
by a spread in a result, which are cycles here; `*nil` and `nil | nil`, which are conflicts there; an
address that a constraint refuses, which waits there for a longer one; and a conflict in a marked item
of a list, as in `[hide(1 & 2), 3]`, which is an error there and leaves with its item here.

For these the reference alone speaks: a link's template that holds a `key()`, a path that climbs past
it, or the link itself; and a `move` in an arm that is no default, in an instance of a template, in
the result of a `match`, with a mark around its path, or of an item of a list.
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
  ∃ n as, v.Within n (.call .outer as) ∧ ∀ m : Nat, Level as m → n ≤ m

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

/-- A `nil` is written in `w`, or in what a required member of it comes to. No value meets it, but
it is no conflict: the data fails. -/
inductive Setting.Nils (M : Setting) : Env → Alt → Prop
  /-- In `w` itself. -/
  | here {E w f r g} : .term f r g .nil ∈ w.parts → Nils M E w
  /-- In a member. -/
  | member {E w k u} : w.Requires k → Means M (.alts (⟨w, k⟩ :: E) (M.standing E w k) [u]) →
      Nils M (⟨w, k⟩ :: E) u.settled → Nils M E w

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
  /-- It refuses every datum, and no written `nil` is why. -/
  | empty {E w} : (∀ j, j.WellFormed M.host → Means M (.holds false E w j)) →
      ¬ M.Nils E w → Dead M E w
  /-- A member is broken. A conflict under an optional key is one too, but a `nil` written there only
  forbids the key. -/
  | member {E w k} : w.Declares k → ¬ w.Forbids k →
      Broken M (⟨w, k⟩ :: E) (M.standing E w k) → Dead M E w
  /-- The templates can give no member a value, though each alone could. -/
  | template {E w} : w.templates ≠ [] →
      (∀ k t, t ∈ w.templates → ∃ j, Means M (.judges true (⟨w, k⟩ :: E) [t] j)) →
      (∀ k, Broken M (⟨w, k⟩ :: E) w.templates) → Dead M E w
end

/-! ## What the output takes -/

/-- The terms `ps` at `E` settle on `l`, which can stand, and data has reached them if they recur. -/
def Setting.Settles (M : Setting) (E : Env) (ps : List Part) (l : Alt) : Prop :=
  ¬ Unmet M E ps ∧ ¬ Dead M E l ∧
    ∃ bs k, Chosen M (Means M) E ps bs ∧ Settlement bs k ∧ l = k.settled

/-- The document takes the alternative `w` of the terms `ps` at `E`, marked or not. The body of a name
is taken at its own place, used or not. -/
inductive Setting.Takes (M : Setting) : Env → List Part → Alt → Prop
  /-- Where it starts. -/
  | start {E ps w} : M.Starts E ps → M.Settles E ps w → Takes M E ps w
  /-- At each member of what it takes. -/
  | member {E ps w k u} : Takes M E ps w → w.Declares k →
      M.Settles (⟨w, k⟩ :: E) (M.standing E w k) u →
      Takes M (⟨w, k⟩ :: E) (M.standing E w k) u

/-- `Below M E w E' u`: `u` is `w`, taken at `E`, or what is taken at `E'`, a place below. -/
inductive Setting.Below (M : Setting) (E : Env) (w : Alt) : Env → Alt → Prop
  /-- The place itself. -/
  | here : Below M E w E w
  /-- A member of what is below. -/
  | member {E' u k v} : Below M E w E' u → u.Declares k →
      M.Settles (⟨u, k⟩ :: E') (M.standing E' u k) v → Below M E w (⟨u, k⟩ :: E') v

/-! ## Links and moves -/

/-- `a` is the address that stands here, the longest of those that meet. -/
def Alt.Address (H : Host) (w : Alt) (a : Addr) : Prop :=
  w.HasLit (.addr a) ∧ ∀ d, w.HasLit d → (Atom.is d).Holds H (.addr a)

/-- The address, told from the place `p`, names the place `q`: from the top, or from as many places
up as it has leading dots. -/
def Addr.Leads (a : Addr) (p q : Place) : Prop :=
  (a.up = 0 ∧ q = a.steps) ∨ (a.up ≠ 0 ∧ ∃ b c, p = b ++ c ∧ c.length = a.up ∧ q = b ++ a.steps)

/-- The field at `E` holds a link to `q`: it has a `relate`, whose template is in `ts` if it has one,
and its value is an address that names `q` from the field, or a list or a map that holds one. -/
def Setting.Link (M : Setting) (E : Env) (ts : List Part) (q : Place) : Prop :=
  ∃ ps w f r g as E' u a, M.Takes E ps w ∧ .term f r g (.call .relate as) ∈ w.parts ∧
    ts = as.map (.term f r g) ∧ M.Below E w E' u ∧ u.Address M.host a ∧ a.Leads (Env.place E) q

/-- `v.Moves p`: the term `v` holds a `move` of the path `p`. -/
inductive Val.Moves : Val → Path → Prop
  /-- `move(p)`. -/
  | path {p} : Moves (.call .move [.path p]) p
  /-- A meet holds what a side does. -/
  | meet {a b c p} : c ∈ [a, b] → Moves c p → Moves (.meet a b) p
  /-- A call moves what it reads, though not a template or a result. -/
  | arg {f as a p} : f.OnValues as ∧ a ∈ as ∨ as.head? = some a → Moves a p → Moves (.call f as) p

/-- `Sends M s`: a link or a `move` that the document takes sends the part `s.2` to the place `s.1`. -/
inductive Setting.Sends (M : Setting) : Place × Part → Prop
  /-- A link sends its template, less the mark on it, to its target, and it is read there. -/
  | link {E ts t q} : M.Link E ts q → t ∈ ts → Sends M (q, .clear .template t)
  /-- A `move` that stands at a place, or in the default taken there, hides its source. -/
  | move {E ps w f r g v p q} : M.Takes E ps w →
      .term f r g v ∈ ps ∨ (∃ n, (n, .term f r g v) ∈ w.defaults) → v.Moves p →
      p.Names M.doc r (Env.place E) q → Sends M (q, .term "" [] [] (.call .hide [.any]))

/-- `Linked M M'`: `M'` is `M` with all that it sends sent, one part at a time, so that no link stands
on its own word. -/
inductive Linked : Setting → Setting → Prop
  /-- All is sent. -/
  | done {M} : (∀ s, M.Sends s → s ∈ M.sent) → Linked M M
  /-- A part not yet sent is. -/
  | send {M M' s} : M.Sends s → s ∉ M.sent → Linked { M with sent := s :: M.sent } M' → Linked M M'

/-! ## Declared relations -/

/-- The relation `k` has an edge from `a` to `b`: the field `k` of `a` holds a link to `b`. -/
def Setting.Edge (M : Setting) (k : String) (a b : Place) : Prop :=
  ∃ w E ts, M.Link (⟨w, k⟩ :: E) ts b ∧ a = Env.place E

/-- A field `k` declares what holds of the relation `k`: `none` is `acyclic()`, and `some x` is
`inverse(v)`, where `v` has `x`. -/
inductive Setting.Declares (M : Setting) (k : String) : Option Given → Prop
  /-- `acyclic()`. -/
  | acyclic {w E ps u f r g} : M.Takes (⟨w, k⟩ :: E) ps u →
      .term f r g (.call .acyclic []) ∈ u.parts → Declares M k none
  /-- `inverse(v)`. -/
  | inverse {w E ps u f r g v x} : M.Takes (⟨w, k⟩ :: E) ps u →
      .term f r g (.call .inverse [v]) ∈ u.parts →
      Comes M (Means M) (⟨w, k⟩ :: E) (.term f r g v) x → Declares M k (some x)

/-- The graph the links make is as declared: a relation declared `acyclic()` has no cycle, and one
declared `inverse(n)` has each of its edges, reversed, under `n`. -/
def Setting.GraphHolds (M : Setting) : Prop :=
  (∀ k, M.Declares k none → ∀ a, ¬ Relation.TransGen (M.Edge k) a a) ∧
  ∀ k n, M.Declares k (some (.value (.str n))) → ∀ a b, M.Edge k a b → M.Edge n b a

/-! ## What a document outputs -/

/-- The document can be used: it is well formed, and stands wherever it starts. -/
structure Setting.Usable (M : Setting) : Prop where
  /-- There is an entry document. -/
  entry : ∃ F, M.doc.files M.doc.entry = some F
  /-- Each file is written as the language asks. -/
  formed : ∀ f F, M.Uses f F → F.Formed M f
  /-- Each place it writes has a reading, whichever results its calls of `match` take. A place without
  one is on a cycle: it has to be read before it can be. -/
  reads : ∀ M', M.Decides M' → ∀ E ps, M'.Writes E ps → ∃ ws, Means M' (.alts E ps ws)
  /-- Nothing it starts from is broken. -/
  whole : ∀ E ps, M.Starts E ps → ¬ Broken M E ps
  /-- Each link leads to a place the document takes. -/
  leads : ∀ E ts q, M.Link E ts q → ∃ E' ps w, M.Takes E' ps w ∧ Env.place E' = q
  /-- Each `inverse` names a relation. -/
  names : ∀ k x, M.Declares k (some x) → ∃ n, x = .value (.str n)

/-- The document outputs `d`. -/
def Output (H : Host) (D : Doc) (d : Data) : Prop :=
  ∃ M, Linked { host := H, doc := D } M ∧ M.Usable ∧ M.GraphHolds ∧ M.Generates d

end Aontu
