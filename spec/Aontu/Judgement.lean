import Aontu.Answer

/-!
# Places, alternatives and claims

What the chapters on the language speak of. Terms stand at a place. They read as *alternatives*, the
ways the choices among them can go, and each alternative is a list of *parts* that all hold. A place
is known by the alternative its container takes and its key there. A `Claim` is one statement about
the terms at a place, and each chapter after this one gives rules by which claims hold.

Reference: docs/reference-language.md, "Conjunction `&`", "Disjunction `|`", "Preference / default
`*`", "Optional keys `?`", "Spreads `&:`", "References and paths", "The root of a file: `$` and
`$$`", "Checked links: `relate(t?)`", "Marks: `type` and `hide`" and "Closed values: `close` /
`open`". Examples of theirs, read by the declarations below:

- In `c: { &: { x: 2 }, y: { k: 3 } }` both `{ k: 3 }` and `{ x: 2 }` are standing at `c.y`.
- `*1 | number` reads as two alternatives: `1`, with the default `1` of rank 1, and `number`.
- In a file landed at `v`, `Path.Names` takes `$.a` to the place `v.a` and `$$.a` to the place `a`.
-/

namespace Aontu

/-! ## Parts -/

/-- What is cleared of what a term reads as. `marks` is a reference's copy, which loses its marks;
`template` a spread's template, which loses its own and keeps those of its members; `seals` is
`open(v)`, and `all` is `copy(v)`, which loses both. `whole` is a term that asks which value it is,
an arm or a pattern: each list in it, however it came there, is its own length. -/
inductive Clear | marks | template | seals | all | whole
  deriving DecidableEq

/-- A term with what it reads from where it is written, or what a term reads as. -/
inductive Part where
  /-- A term, with the file that writes it, the place that file landed, and what `_`, `outer(1)`
  and so on stand for in it, the innermost first. -/
  | term (file : String) (root : Place) (given : List (List Part)) (v : Val)
  /-- A map: its fields, each with whether it is optional, and its spread. -/
  | map (fields : List (String × Bool × Part)) (spread : Option Part)
  /-- A list: its items and its spread. A `whole` list with no spread is its own length. -/
  | list (items : List Part) (spread : Option Part) (whole : Bool)
  /-- The parent type of a part. -/
  | super (p : Part)
  /-- A part, cleared. -/
  | clear (c : Clear) (p : Part)
  /-- A seal: no member that these do not declare. -/
  | within (ps : List Part)
  /-- What `open(v)` leaves: a seal from above stops here. -/
  | held
  /-- What `maybe` makes of a path that names nothing. -/
  | absent

/-- The functions whose call stays as written until a value is tried on it. -/
def Fn.checks : List Fn :=
  [.min, .max, .above, .beneath, .re, .format, .len, .empty, .unique, .neq, .mulof, .must, .nof,
   .when, .contains, .rest, .gen, .acyclic, .inverse, .relate]

/-- The part reads as itself. A map or a list literal does not: it reads as `map` or `list`. -/
def Part.Plain : Part → Prop
  | .term _ _ _ (.lit (.map _)) | .term _ _ _ (.lit (.list _)) => False
  | .term _ _ _ (.lit _) | .term _ _ _ (.kind _) | .term _ _ _ .any | .term _ _ _ .nil => True
  | .term _ _ _ (.call .parse [_]) | .term _ _ _ (.call .close [])
  | .term _ _ _ (.call .open_ []) => True
  | .term _ _ _ (.call f _) => f ∈ Fn.checks
  | .term _ _ _ _ | .super _ | .clear _ _ => False
  | .map _ _ | .list _ _ _ | .within _ | .held | .absent => True

/-- The part is the call `f()`, with no argument. -/
def Part.isBare (f : Fn) : Part → Bool
  | .term _ _ _ (.call g []) => f = g
  | _ => false

/-- The part is a seal. -/
def Part.isSeal : Part → Bool
  | .within _ => true
  | _ => false

/-- What a part declares at the key `k`, each with whether it is optional. -/
def Part.declared (k : String) : Part → List (Bool × Part)
  | .map fs _ => (fs.filter fun f => f.1 = k).map (·.2)
  | .list xs _ _ => (xs.zipIdx.filter fun x => toString x.2 = k).map fun x => (false, x.1)
  | _ => []

/-- The template of a part, which its spread writes. -/
def Part.template : Part → Option Part
  | .map _ sp | .list _ sp _ => sp
  | _ => none

/-- A template, where the container it is in is cleared. It keeps the seals written in it. -/
def Clear.spread (c : Clear) (t : Part) : Part :=
  match c with
  | .seals => t
  | .all => .clear .marks t
  | c => .clear c t

/-- A container with each member and its template cleared. Any other part is as it was. -/
def Part.inside (c : Clear) : Part → Part
  | .map fs sp => .map (fs.map fun f => (f.1, f.2.1, .clear c f.2.2)) (sp.map c.spread)
  | .list xs sp whole => .list (xs.map (.clear c)) (sp.map c.spread) (whole || c = .whole)
  | p => p

/-! ## Alternatives -/

/-- One way the terms at a place read: plain parts that all hold, the defaults taken to get there,
each with its rank, and the marks. `lifted` says that it is the parent type a lone `*x` also stands
for. -/
structure Alt where
  parts    : List Part
  defaults : List (Nat × Part) := []
  marks    : List Fn := []
  lifted   : Bool := false

/-- What nothing written reads as: no part, which every datum satisfies. -/
def Alt.unit : Alt := { parts := [] }

/-- The alternative of one part. -/
def Alt.of (p : Part) : Alt := { parts := [p] }

/-- Two alternatives together: the parts, defaults and marks of both. -/
def Alt.meet (u v : Alt) : Alt :=
  ⟨u.parts ++ v.parts, u.defaults ++ v.defaults, u.marks ++ v.marks, u.lifted || v.lifted⟩

/-- `&` distributes over `|`: each alternative of one side with each of the other. -/
def Alt.meets (us vs : List Alt) : List Alt := us.flatMap fun u => vs.map u.meet

/-- All of the alternatives together. -/
def Alt.join (cs : List Alt) : Alt := cs.foldr Alt.meet Alt.unit

/-- The alternative as the parent type of a lone default. -/
def Alt.lift (u : Alt) : Alt := { u with lifted := true }

/-- `u` as the default `p` of rank `n`. A default within it is `n` ranks weaker, as `*(*1)` is
`**1`, and rank `0`, an arm that is no default, changes nothing. -/
def Alt.ranked (n : Nat) (p : Part) (u : Alt) : Alt :=
  { u with defaults := match n, u.defaults with
      | 0, ds => ds
      | n, [] => [(n, p)]
      | n, ds => ds.map fun d => (d.1 + n, d.2) }

/-- What the arms of a disjunction come to, where `uss` lists what each reads as. An arm takes no
parent type of a lone default. -/
def Alt.arms (f : String) (r : Place) (g : List (List Part)) (arms : List (Nat × Val))
    (uss : List (List Alt)) : List Alt :=
  (List.zipWith (fun a us => (us.filter (!·.lifted)).map (Alt.ranked a.1 (.term f r g a.2)))
    arms uss).flatten

/-- How many defaults of rank `r` the alternative takes. -/
def Alt.count (r : Nat) (u : Alt) : Nat := u.defaults.countP (·.1 = r)

/-- What the parts declare at the key `k`, each with whether it is optional. -/
def Alt.declared (w : Alt) (k : String) : List (Bool × Part) := w.parts.flatMap (·.declared k)

/-- The templates of the parts. -/
def Alt.templates (w : Alt) : List Part := w.parts.filterMap Part.template

/-- The seal that a seal lays on the member at `k`: closing reaches every level. Where the sealed
container has a template, the member is held to what the template declares. -/
def Part.sealAt (k : String) : Part → Option Part
  | .within ps => some (.within (match Alt.templates { parts := ps } with
      | [] => (Alt.declared { parts := ps } k).map (·.2)
      | ts => ts))
  | _ => none

/-- A bare `open()` drops every seal; then a bare `close()` lays one of all that stands here. -/
def Alt.settled (w : Alt) : Alt :=
  let ps := if w.parts.any (·.isBare .open_) then w.parts.filter (!·.isSeal) else w.parts
  { w with parts := if ps.any (·.isBare .close) then ps ++ [.within ps] else ps }

/-- A part, open at every depth. An opened seal bars nothing and stays for the sake of the templates
within it: they keep the seal `close` gave them. -/
def Part.opened : Part → Part
  | .within ps => .within (.held :: (ps.filter (!·.isBare .close)).map (Part.inside .seals))
  | p => p.inside .seals

/-- `w`, open at every depth, and held open against a seal from above. -/
def Alt.opened (w : Alt) : Alt :=
  { w with parts := .held :: (w.settled.parts.filter (!·.isBare .close)).map Part.opened }

/-- The alternative, cleared. The copy of a `type` is held to what the type declares. -/
def Alt.cleared (c : Clear) (w : Alt) : Alt :=
  let unsealed := w.parts.filter (!·.isSeal)
  match c with
  | .template => { w with marks := [] }
  | .marks => ⟨w.parts.map (Part.inside .marks) ++
      (if .type ∈ w.marks then [.within w.parts] else []), w.defaults, [], w.lifted⟩
  | .seals => w.opened
  | .all => ⟨unsealed.map (Part.inside .all), w.defaults, [], w.lifted⟩
  | .whole => { w with parts := w.parts.map (Part.inside .whole) }

/-- Something is declared at `k`. -/
def Alt.Declares (w : Alt) (k : String) : Prop := w.declared k ≠ []

/-- Some declaration at `k` is not optional. -/
def Alt.Requires (w : Alt) (k : String) : Prop := ∃ p, (false, p) ∈ w.declared k

/-- A `nil` is written at `k`. -/
def Alt.Forbids (w : Alt) (k : String) : Prop :=
  ∃ b f r g, (b, Part.term f r g .nil) ∈ w.declared k

/-- Something here still waits for a value. -/
def Alt.Waits (w : Alt) : Prop := ∃ p, p ∈ w.parts ∧ ¬ p.Plain

/-- Nothing stands here but the absence `maybe` makes. -/
def Alt.Absent (w : Alt) : Prop := w.parts ≠ [] ∧ ∀ p, p ∈ w.parts → p = .absent

/-- The alternative carries a mark. -/
def Alt.Marked (w : Alt) : Prop := w.marks ≠ []

/-- What is declared at a key reads as `vs`, and the output leaves the member out: each way it reads
is marked, or is an absence. An absence that is a default is a default with no value. -/
def LeftOut (vs : List Alt) : Prop :=
  vs ≠ [] ∧ ∀ v, v ∈ vs → v.Marked ∨ v.Absent ∧ v.defaults = []

/-- The alternative has a map among its parts. -/
def Alt.HasMap (w : Alt) : Prop := ∃ fs sp, Part.map fs sp ∈ w.parts

/-- The alternative has a list among its parts. -/
def Alt.HasList (w : Alt) : Prop := ∃ xs sp whole, Part.list xs sp whole ∈ w.parts

/-! ## Places -/

/-- An enclosing place: the alternative its container takes, and the key stepped by. -/
structure Frame where
  alt : Alt
  key : String

/-- Where terms stand: the enclosing places, the innermost first. -/
abbrev Env := List Frame

/-- The keys that lead there from the root of the entry document. -/
def Env.place (E : Env) : Place := (E.map Frame.key).reverse

/-- The steps of a path spell the keys of a place. -/
inductive Step.Spells (D : Doc) : List Step → Place → Prop
  /-- No step spells no key. -/
  | nil : Spells D [] []
  /-- A written key is itself. -/
  | text {s ks qs} : Spells D ks qs → Spells D (.text s :: ks) (s :: qs)
  /-- `$n` is the text the variable holds. -/
  | var {n s ks qs} : D.vars n = some (.str s) → Spells D ks qs → Spells D (.var n :: ks) (s :: qs)

/-- `Names D root here p q`: the path `p`, written in a file that landed at `root` and standing at
`here`, names the place `q`. A climb past the top names none. -/
inductive Path.Names (D : Doc) (root here : Place) : Path → Place → Prop
  /-- `$` starts where the file landed. -/
  | file {ks qs} : Step.Spells D ks qs → Names D root here ⟨.file, ks⟩ (root ++ qs)
  /-- `$$` starts at the root of the entry document. -/
  | global {ks qs} : Step.Spells D ks qs → Names D root here ⟨.global, ks⟩ qs
  /-- `n` leading dots start `n` places up. -/
  | up {n ks qs q t} : Step.Spells D ks qs → here = q ++ t → t.length = n →
      Names D root here ⟨.up n, ks⟩ (q ++ qs)

/-- What a reference is written to: a name of a file, or a place. -/
inductive Target | name (file n : String) | place (q : Place)

/-- What a document is read against: the host, the data `vet` sets beside it, and what its links and
moves send, each with the place it lands. -/
structure Setting where
  host : Host
  doc  : Doc
  data : Option Data := none
  sent : List (Place × Part) := []

/-- What is written at the member `k` of `w`: what is declared there, and what links and moves send. Its
marks are the member's own. -/
def Setting.written (M : Setting) (E : Env) (w : Alt) (k : String) : List Part :=
  (w.declared k).map (·.2) ++ (M.sent.filter fun s => s.1 = Env.place E ++ [k]).map (·.2)

/-- What stands at the member `k` of `w`: what is written there, the templates, and the seals. -/
def Setting.standing (M : Setting) (E : Env) (w : Alt) (k : String) : List Part :=
  M.written E w k ++ w.templates.map (.clear .template) ++ w.parts.filterMap (Part.sealAt k)

/-- What stands at the root: the entry document, the data, and what links send there. -/
def Setting.root (M : Setting) : List Part :=
  (M.doc.files M.doc.entry).toList.map (fun F => .term M.doc.entry [] [] F.body) ++
    M.data.toList.map (fun d => .term M.doc.entry [] [] (.lit d)) ++
    (M.sent.filter fun s => s.1 = []).map (·.2)

/-! ## Claims -/

/-- What a place comes to in the output: a value, no value where one is needed, or no member. -/
inductive Outcome | value (d : Data) | nothing | absent

/-- What a path finds: what stands there, nothing, or a term that has to come to a value first. -/
inductive Found | stands (ws : List Alt) | nothing | waits

/-- The claims. `E` is the place the claim is made at, and where a claim carries `b`, `true` is that
it holds of the datum and `false` that it fails. A claim with no rule for either is undecided. -/
inductive Claim where
  /-- The terms `ps` read as the alternatives `ws`. With none, they admit nothing. -/
  | alts (E : Env) (ps : List Part) (ws : List Alt)
  /-- `r` is what the steps `ks` find below the alternative `w`. -/
  | finds (E : Env) (w : Alt) (ks : Place) (r : Found)
  /-- The terms `ps` admit `j`, or refuse it. -/
  | judges (b : Bool) (E : Env) (ps : List Part) (j : Data)
  /-- The alternative `w` admits `j`, members and all, or refuses it. -/
  | holds (b : Bool) (E : Env) (w : Alt) (j : Data)
  /-- The plain part `p`, by itself, admits `j`, or refuses it. A container asks nothing here of the
  members. -/
  | tries (b : Bool) (E : Env) (p : Part) (j : Data)
  /-- The part `p` is the atom `a`, its arguments having come to values. -/
  | settles (E : Env) (p : Part) (a : Atom)
  /-- The terms `ps` already satisfy the condition `c`, or do not. -/
  | takes (b : Bool) (E : Env) (ps : List Part) (c : Part)
  /-- `ms` are the members a generator reads in `p`, each with its key and what stands there. -/
  | members (E : Env) (p : Part) (ms : List (String × List Part))
  /-- The terms `ps` come to `o`. -/
  | gives (E : Env) (ps : List Part) (o : Outcome)
  /-- The alternative `w`, once its place has settled on it, comes to `o`. -/
  | builds (E : Env) (w : Alt) (o : Outcome)
  /-- The member of `w` at `k` comes to `o` in the output. -/
  | leaves (E : Env) (w : Alt) (k : String) (o : Outcome)

end Aontu
