import Aontu.Call

/-!
# Marks and annotations

The calls that say something about a value. `type` and `hide` mark it, and a marked member is no
member of the output. `copy` clears the marks and seals of what it copies. `meta`, `deprecate` and
`ident` set records beside a value, and `gen` says how it is written. `relate` says that the paths a
field holds are links, `acyclic` and `inverse` what holds of the graph they make.

A meet carries the marks of both its sides (`Alt.meet`), and a copy clears them (`Alt.cleared`).
That `move` hides its source, where an `ident` may stand, where a link has to lead and what its
graph is held to are for the chapter on documents. Left
to the reference: how records unite, that two of `gen` must agree, which types take which options,
and that a record is written with no spread, optional key or preference.

Reference: docs/reference-language.md, "Marks: `type` and `hide`", "Annotations: `meta`",
"Identity: `ident`", "Output options: `gen`", "Checked links: `relate(t?)`" and "Declared
relations"; docs/reference-functions.md, the entries of the
calls. Examples of theirs, read by the rules below:

- `{x: 1, y: 2} & {x: hide(any)}` gives `{y: 2}`: the terms at `x` meet, and carry the mark.
- With `x: type({y: 1})`, `a: copy($.x)` gives `{y: 1}` at `a`, open and with no mark.
- `x: gen({significant: 2})` refuses `"ada"`, for no option of a string is `significant`.
-/

namespace Aontu

-- Lean refuses the judgement built on these rules where a rule binds a parameter of a premise.
set_option inductive.autoPromoteIndices false

/-- `w` with one more mark. -/
def Alt.mark (h : Fn) (w : Alt) : Alt := { w with marks := h :: w.marks }

/-- A record of `gen` less its `custom`, which holds an expression and no data. -/
def Val.options : Val → Val
  | .map fs sp => .map (fs.filter (·.1 ≠ "custom")) sp
  | v => v

/-- The datum is an address, or a list or a map of these at any depth: what `relate` takes. -/
inductive Data.Links : Data → Prop
  /-- An address. -/
  | addr {a} : Links (.addr a)
  /-- A list of them. -/
  | list {xs} : (∀ x, x ∈ xs → Links x) → Links (.list xs)
  /-- A map of them. -/
  | map {fs} : (∀ k x, (k, x) ∈ fs → Links x) → Links (.map fs)

/-- The rules of marks and annotations, where `S` holds of the claims already known. -/
inductive MarkRule (M : Setting) (S : Claim → Prop) : Claim → Prop
  /-- `hide(v)` is `v`, marked. -/
  | hide {E f r g v ws} : S (.alts E [.term f r g v] ws) →
      MarkRule M S (.alts E [.term f r g (.call .hide [v])] (ws.map (Alt.mark .hide)))
  /-- `type(v)` is `v`, marked as a definition, whose copies are sealed. -/
  | type {E f r g v w} : S (.alts E [.term f r g v] [w]) →
      MarkRule M S (.alts E [.term f r g (.call .type [v])] [w.mark .type])
  /-- The seal of a type stops at a choice and at a default, so these are marked as `hide` marks. -/
  | typeChoice {E f r g v ws} : S (.alts E [.term f r g v] ws) → ws.length ≠ 1 →
      MarkRule M S (.alts E [.term f r g (.call .type [v])] (ws.map (Alt.mark .hide)))
  /-- `copy(v)` is `v` with no mark and no seal, at every depth. -/
  | copy {E f r g v ws} : S (.alts E [.clear .all (.term f r g v)] ws) →
      MarkRule M S (.alts E [.term f r g (.call .copy [v])] ws)
  /-- `move(v)` reads as `v`. -/
  | move {E f r g v ws} : S (.alts E [.term f r g v] ws) →
      MarkRule M S (.alts E [.term f r g (.call .move [v])] ws)
  /-- `meta`, `deprecate` and `ident` read as their first argument, the rest being records. -/
  | record {E f r g h v rs ws} {ds : List (List (String × Data))} :
      h ∈ [.meta_, .deprecate, .ident] → S (.alts E [.term f r g v] ws) →
      ds.length = rs.length → (∀ (i : Nat) a fs, rs[i]? = some a → ds[i]? = some fs →
        Comes M S E (.term f r g a) (.value (.map fs))) →
      MarkRule M S (.alts E [.term f r g (.call h (v :: rs))] ws)
  /-- With an argument that is no record the call is refused. -/
  | recordNot {E f r g h v rs a x} : h ∈ [.meta_, .deprecate, .ident] → a ∈ rs →
      Comes M S E (.term f r g a) x → (∀ fs, x ≠ .value (.map fs)) →
      MarkRule M S (.alts E [.term f r g (.call h (v :: rs))] [])
  /-- `gen(d)` admits the values of the types whose options take the record `d`: the reference's
  table, cited as what `gen` answers. A string is the record's `form`. -/
  | gen {E f r g v d j} : Comes M S E (.term f r g v.options) (.value d) →
      M.host.cited .gen [d] j → MarkRule M S (.tries true E (.term f r g (.call .gen [v])) j)
  /-- It refuses every other datum, and with no record it refuses them all. -/
  | genNot {E f r g v x j} : Comes M S E (.term f r g v.options) x →
      (∀ d, x = .value d → ¬ M.host.cited .gen [d] j) →
      MarkRule M S (.tries false E (.term f r g (.call .gen [v])) j)
  /-- `relate(t)` admits addresses, by themselves or in lists and maps, and nothing else. -/
  | relate {E f r g as j b} : (b = true ↔ j.Links) →
      MarkRule M S (.tries b E (.term f r g (.call .relate as)) j)
  /-- `acyclic()` and `inverse(k)` ask nothing of the value itself. -/
  | graph {E f r g h as j} : h = .acyclic ∨ h = .inverse →
      MarkRule M S (.tries true E (.term f r g (.call h as)) j)

end Aontu
