import Aontu.Call

/-!
# References

What a name, a path, a variable, a load, and the calls `key`, `index`, `outer` and `path` read as.

A name's bodies are read where it is used. A path is read in two steps: `finds` says what stands at
the place it names, read there, and the path reads as a copy of that, its members read where the
copy stands. A recursive definition needs no rule of its own, for a copy holds its members unread. A
path that has to be read before it can be, as `a: $.a` has, gets no reading: that is a cycle.

Reference: docs/reference-language.md, "References and paths", "The root of a file: `$` and `$$`",
"Recursive references (fixpoints)", "Variables `$name`", "Aliases `%`", "Publishing a name:
`export`", "Taking a name: the destructure", "The placeholder `_`", "A position as an integer:
`index`", "First-class paths: `path(p?)`" and "Source loading". Examples of theirs:

- With `a: {x: 2, b: {v: ..x}}` and `c: {x: 3, d: $.a.b}`, `c.d` is a copy of the map at `a.b`. Its
  `v` is read at `c.d.v`, so `..x` names `c.x`, and `c.d.v` is 3.
- Under `a:b:c`, `key()` is `"b"`, `key(0)` is `"c"`, and `key(3)`, past the top, is `""`.
- In a file landed at `v`, `path($.a)` is the address `$.v.a`, and `path(.a)` is `.a`.

Not derived: a target that computes with both a `key()` and a relative path, as `key() + .s` does.
The rules read both where the copy stands, and the reference reads the path where the target does.
A name whose body uses it, as in `%T = type({n?: %T})`, takes a seal here and none there.
-/

namespace Aontu

-- Lean refuses the judgement built on these rules where a rule binds a parameter of a premise.
set_option inductive.autoPromoteIndices false

/-! ## Names -/

/-- `p` is a body of the name `n`, as a file landed at `r` reads the name. A body stays a term of
the file that writes it. -/
inductive Binds (D : Doc) (f : String) (r : Place) (n : String) : Part → Prop
  /-- What the file declares. -/
  | own {F v} : D.files f = some F → (n, v) ∈ F.decls → Binds D f r n (.term f r [] v)
  /-- What the file takes, by name or with `{%}`, which takes every name as it is. A file publishes
  only names it declares itself. -/
  | taken {F G h t m v} : D.files f = some F → (h, t) ∈ F.takes →
      t = some (n, m) ∨ t = none ∧ m = n → D.files h = some G → m ∈ G.exports →
      (m, v) ∈ G.decls → Binds D f r n (.term h r [] v)

/-- `bs` lists the bodies of the name `n`, each once. -/
def Declares (D : Doc) (f : String) (r : Place) (n : String) (bs : List Part) : Prop :=
  bs.Nodup ∧ ∀ p, p ∈ bs ↔ Binds D f r n p

/-! ## Places and copies -/

/-- `Nearest E q E' w ks`: `E'` is the innermost place around `E` that `q` lies in, `w` the
alternative the reader stands in there, so that a path in an arm reads that arm, and `ks` the steps
left. -/
inductive Env.Nearest : Env → Place → Env → Alt → Place → Prop
  /-- `q` lies in the place just around. -/
  | here {F E q ks} : q = Env.place E ++ ks → Nearest (F :: E) q E F.alt ks
  /-- `q` lies outside it, and further out is asked. -/
  | out {F E q E' w ks} : (∀ ks', q ≠ Env.place E ++ ks') → Nearest E q E' w ks →
      Nearest (F :: E) q E' w ks

/-- The term is read again by each copy of the place it stands at. Any other term is read where it
stands, and the copy takes what it reads as. -/
inductive Val.Again : Val → Prop
  /-- `key()` and `index()` read the copy's own place, and `pref(v)` is a default. -/
  | call {f as} : f ∈ [.key, .index, .pref] → Again (.call f as)
  /-- A default. -/
  | pref {n v} : Again (.pref n v)
  /-- A choice with a default, or with an arm that is read again. -/
  | arm {as n v} : (n, v) ∈ as → (n = 0 → Again v) → Again (.or as)
  /-- A meet with a side that is read again. -/
  | meet {a b c} : c ∈ [a, b] → Again c → Again (.meet a b)
  /-- A call on values, or a mark, one of whose arguments is. -/
  | arg {f as a} : f.OnValues as ∨ f ∈ [.type, .hide] → a ∈ as → Again a → Again (.call f as)

/-- The part is a term read again by each copy. -/
def Part.Again : Part → Prop
  | .term _ _ _ v => v.Again
  | .clear _ p => p.Again
  | _ => False

/-- The copy of `w`, where `u` is how its parts read where the copy stands. -/
def Alt.copied (w u : Alt) : Alt := ({ w with parts := [] }.meet u).cleared .marks

/-! ## Levels and addresses -/

/-- The arguments of `key`, `index` or `outer` write the level `n`: an integer or a big integer, as
written there, and `1` where it is left out. -/
def Level : List Val → Int → Prop
  | [], n => n = 1
  | [.lit (.num x)], n => (x.leaf = .integer ∨ x.leaf = .biginteger) ∧ x.val = (n : Rat)
  | _, _ => False

/-- The address can be spelled: it has a step, and each step is of letters, digits, `-` and `_`. -/
def Addr.Spellable (a : Addr) : Prop :=
  a.steps ≠ [] ∧ ∀ k, k ∈ a.steps → k ≠ "" ∧ ∀ c, c ∈ k.toList → c.isAlphanum ∨ c = '-' ∨ c = '_'

/-- `s` spells the address `a`. With no `$` or dot before it, it is relative: `auth` is `.auth`. -/
def Addr.SpeltBy (a : Addr) (s : String) : Prop :=
  a.Spellable ∧ (a.text = s ∨ a.up = 1 ∧ a.text = "." ++ s)

/-- `v`, as the argument of `path` in a file landed at `root`, writes the address `a`. An address
from the file's root is told from the root of the entry document, so it names its node in the
output. -/
inductive Val.Captures (D : Doc) (root : Place) : Val → Addr → Prop
  /-- `path($.a)`. -/
  | file {ks qs} : Step.Spells D ks qs → Captures D root (.path ⟨.file, ks⟩) ⟨0, root ++ qs⟩
  /-- `path($$.a)`. -/
  | global {ks qs} : Step.Spells D ks qs → Captures D root (.path ⟨.global, ks⟩) ⟨0, qs⟩
  /-- `path(.a)`, which keeps its dots. -/
  | up {n ks qs} : Step.Spells D ks qs → Captures D root (.path ⟨.up n, ks⟩) ⟨n, qs⟩
  /-- `path("$.a")` is `path($.a)`. -/
  | rootText {s ks} : Addr.SpeltBy ⟨0, ks⟩ s → Captures D root (.lit (.str s)) ⟨0, root ++ ks⟩
  /-- `path(".a")` is `path(.a)`. -/
  | upText {s n ks} : n ≠ 0 → Addr.SpeltBy ⟨n, ks⟩ s → Captures D root (.lit (.str s)) ⟨n, ks⟩

/-- `path` reads the argument as written, and takes the value of any other. -/
def Val.Written : Val → Prop
  | .path _ | .lit _ => True
  | _ => False

/-! ## The rules -/

/-- What the terms that point elsewhere read as, and what stands below a place. A reference to
nothing reads as no alternative: an arm that holds one drops, and one that stands alone refuses
every datum. -/
inductive ReferenceRule (M : Setting) (S : Claim → Prop) : Claim → Prop
  /-- A name reads as all its bodies together, at the place that uses it. -/
  | name {E f r g n bs ws} : Declares M.doc f r n bs → bs ≠ [] → S (.alts E bs ws) →
      ReferenceRule M S (.alts E [.term f r g (.name n)] (ws.map (Alt.cleared .marks)))
  /-- A name with no declaration. -/
  | nameNone {E f r g n} : Declares M.doc f r n [] →
      ReferenceRule M S (.alts E [.term f r g (.name n)] [])
  /-- A path reads as a copy of what it finds, its parts read where the copy stands. -/
  | path {E f r g p q E' w ks ws} {uss : List (List Alt)} : p.Names M.doc r (Env.place E) q →
      E.Nearest q E' w ks → S (.finds E' w ks (.stands ws)) → uss.length = ws.length →
      (∀ (i : Nat) v us, ws[i]? = some v → uss[i]? = some us → S (.alts E v.settled.parts us)) →
      ReferenceRule M S (.alts E [.term f r g (.path p)]
        (List.zipWith (fun v us => us.map v.settled.copied) ws uss).flatten)
  /-- A path to a place where nothing stands. -/
  | pathNone {E f r g p q E' w ks} : p.Names M.doc r (Env.place E) q → E.Nearest q E' w ks →
      S (.finds E' w ks .nothing) → ReferenceRule M S (.alts E [.term f r g (.path p)] [])
  /-- A path that names no place, as one that climbs past the top. -/
  | pathOff {E f r g p} : (∀ q, ¬ p.Names M.doc r (Env.place E) q) →
      ReferenceRule M S (.alts E [.term f r g (.path p)] [])
  /-- A path into a term that has no value yet stays as written. -/
  | pathWaits {E f r g p q E' w ks} : p.Names M.doc r (Env.place E) q → E.Nearest q E' w ks →
      S (.finds E' w ks .waits) →
      ReferenceRule M S (.alts E [.term f r g (.path p)] [.of (.term f r g (.path p))])
  /-- A variable reads as the value the calling program gives it. -/
  | var {E f r g n d ws} : M.doc.vars n = some d → S (.alts E [.term f r g (.lit d)] ws) →
      ReferenceRule M S (.alts E [.term f r g (.var n)] ws)
  /-- A variable the program gives no value. -/
  | varNone {E f r g n} : M.doc.vars n = none →
      ReferenceRule M S (.alts E [.term f r g (.var n)] [])
  /-- A load reads as the value of its file, which lands here. -/
  | load {E f r g t h F ws} : M.host.file f t = some h → M.doc.files h = some F →
      S (.alts E [.term h (Env.place E) [] F.body] ws) →
      ReferenceRule M S (.alts E [.term f r g (.load t)] ws)
  /-- With no step left, `w` itself stands there. -/
  | here {E w} : ReferenceRule M S (.finds E w [] (.stands [w]))
  /-- At the last step stands what the terms `ps` there read as, beside the terms `qs` that the copy
  reads. -/
  | last {E w k ps qs ws} : w.Declares k → (ps ++ qs).Perm (M.standing E w k) →
      (∀ p, p ∈ ps → ¬ p.Again) → (∀ q, q ∈ qs → q.Again) → S (.alts (⟨w, k⟩ :: E) ps ws) →
      ReferenceRule M S (.finds E w [k]
        (.stands (ws.map fun v => { v with parts := v.parts ++ qs })))
  /-- An earlier step goes on from the one alternative left. Every other there admits nothing. -/
  | step {E w k ks ws v r} : ks ≠ [] → w.Declares k →
      S (.alts (⟨w, k⟩ :: E) (M.standing E w k) ws) → v ∈ ws →
      (∀ u, u ∈ ws → u ≠ v → ∀ j, j.WellFormed M.host →
        S (.holds false (⟨w, k⟩ :: E) u.settled j)) →
      S (.finds (⟨w, k⟩ :: E) v.settled ks r) → ReferenceRule M S (.finds E w (k :: ks) r)
  /-- A path into a choice still open, or into a lone default, finds nothing. -/
  | split {E w k ks ws u v i j} : ks ≠ [] → w.Declares k →
      S (.alts (⟨w, k⟩ :: E) (M.standing E w k) ws) → u ∈ ws → v ∈ ws → u ≠ v →
      S (.holds true (⟨w, k⟩ :: E) u.settled i) → S (.holds true (⟨w, k⟩ :: E) v.settled j) →
      ReferenceRule M S (.finds E w (k :: ks) .nothing)
  /-- So does one into a place where nothing can stand. -/
  | dead {E w k ks ws} : ks ≠ [] → w.Declares k → S (.alts (⟨w, k⟩ :: E) (M.standing E w k) ws) →
      (∀ u, u ∈ ws → ∀ j, j.WellFormed M.host → S (.holds false (⟨w, k⟩ :: E) u.settled j)) →
      ReferenceRule M S (.finds E w (k :: ks) .nothing)
  /-- Nothing is declared at the step, and nothing more can declare it. -/
  | nothing {E w k ks} : ¬ w.Declares k → ¬ w.Waits →
      ReferenceRule M S (.finds E w (k :: ks) .nothing)
  /-- Nothing is declared at the step, but a term there has no value yet. -/
  | waits {E w k ks} : ¬ w.Declares k → w.Waits → ReferenceRule M S (.finds E w (k :: ks) .waits)
  /-- `key(n)` is the key `n` levels up, `0` for the place itself, and `""` past the top. -/
  | key {E f r g as} {n : Nat} : Level as n → ReferenceRule M S (.alts E [.term f r g (.call .key as)]
      [.of (.term f r g (.lit (.str ((E[n]?.map Frame.key).getD ""))))])
  /-- A level below the place itself names no key either, so `key(-1)` is `""`. -/
  | keyBelow {E f r g as n} : Level as n → n < 0 →
      ReferenceRule M S (.alts E [.term f r g (.call .key as)] [.of (.term f r g (.lit (.str "")))])
  /-- `index(n)` is that key as an integer, where it is a position in a list. -/
  | index {E f r g as F} {n i : Nat} : Level as n → E[n]? = some F → F.alt.HasList →
      F.key = toString i → ReferenceRule M S (.alts E [.term f r g (.call .index as)]
        [.of (.term f r g (.lit (.num ⟨.integer, i⟩)))])
  /-- A key of a map is no position, and nor is a level past the top or below the place itself. -/
  | indexNot {E f r g as n} : Level as n → (∀ (m : Nat) F, n = m → E[m]? = some F → ¬ F.alt.HasList) →
      ReferenceRule M S (.alts E [.term f r g (.call .index as)] [])
  /-- `key` and `index` refuse any argument that writes no level. -/
  | levelNot {E f r g h as} : h = .key ∨ h = .index → (∀ n, ¬ Level as n) →
      ReferenceRule M S (.alts E [.term f r g (.call h as)] [])
  /-- `outer(n)` is the member that the generator `n` levels out is at, and `outer(0)` is `_`. -/
  | outer {E f r g as ps ws} {n : Nat} : Level as n → g[n]? = some ps → S (.alts E ps ws) →
      ReferenceRule M S (.alts E [.term f r g (.call .outer as)] ws)
  /-- `path()` is the kind of addresses. -/
  | pathKind {E f r g} : ReferenceRule M S (.alts E [.term f r g (.call .path [])]
      [.of (.term f r g (.kind .path))])
  /-- `path(p)` is the address `p` writes, whether or not anything stands there. -/
  | capture {E f r g v a} : v.Captures M.doc r a → a.Spellable →
      ReferenceRule M S (.alts E [.term f r g (.call .path [v])]
        [.of (.term f r g (.lit (.addr a)))])
  /-- What is written there, or where the file landed, spells no address. -/
  | captureNot {E f r g v} : v.Written → (∀ a, v.Captures M.doc r a → ¬ a.Spellable) →
      ReferenceRule M S (.alts E [.term f r g (.call .path [v])] [])
  /-- Any other argument comes to a value first, read as one the entry document writes there. -/
  | computed {E f r g v d ws} : ¬ v.Written → Comes M S E (.term f r g v) (.value d) →
      S (.alts E [.term f [] g (.call .path [.lit d])] ws) →
      ReferenceRule M S (.alts E [.term f r g (.call .path [v])] ws)
  /-- Until it has a value the call stays as written. On an absent argument the call is absent, and
  on any other it is refused. -/
  | computedNot {E f r g v x ws} : ¬ v.Written → Comes M S E (.term f r g v) x →
      (x, ws) ∈ [(.waits, [.of (.term f r g (.call .path [v]))]), (.absent, [.of .absent]),
        (.choice, []), (.constraint, []), (.broken, [])] →
      ReferenceRule M S (.alts E [.term f r g (.call .path [v])] ws)

end Aontu
