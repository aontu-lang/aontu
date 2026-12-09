import Oracle.Base

/-! The oracle's cases for two templates that meet at one bag. -/

open Aontu
open Case

/-- Ruling 129: two templates that meet at one bag and share no value
are the schema's error, whatever the data: two element templates, two
member templates, two that hold maps, three that meet, two choices with
no arm in common, and templates a level down and at a member. Two that
share a value stand, as do two choices with an arm in common, two maps
with no field in common, and two in an arm a choice drops. A template
that is a conflict in itself is read only against an element: alone,
beside a bare `close()`, and met with one written alike but for the
order of a meet's terms and of a map's members, at any depth; met with
a third that shares no value, it is the schema's error. Two templates
inside a template meet only at its member, and a template a level down
that is a conflict in itself is read only against its own element,
where two a level down that share no value are the schema's error. A
template the reading leaves `nil` on its own, as a
`must` over a conflict, is read only against a member as well: alone,
met with one written alike, and beside a bare `close()`; met with
another template, it is the schema's error. A template written `nil`
takes in the template it meets (ruling 54), so it too is read only
against a member. -/
def templatesMetCases : List (Decls × Val × Data) :=
  let lt (t : Val) : Val := .list [] (some t) false
  let lc (t : Val) : Val := .list [] (some t) true
  let a (v : Val) : Val := m [("a", v)]
  let on (k : String) (d : Data) : Data := dm [(k, d)]
  let cf : Val := .meet .integer .string
  let sl : Val := .ride .seals .any []
  let o12 : Val := .or [(0, int 1), (0, int 2)]
  let x12 : Val := m [("x", .meet (int 1) (int 2))]
  let mu : Val := .must (.meet (int 1) (int 2)) "m"
  let v (t : Val) : Val := m [("v", t)]
  let ov : Data := on "v" (dm [])
  let e0 : Val := .list [] none false
  let x21 : Val := m [("x", .meet (int 2) (int 1))]
  let xy : Val := m [("x", .meet (int 1) (int 2)), ("y", .integer)]
  let yx : Val := m [("y", .integer), ("x", .meet (int 1) (int 2))]
  [([], a (.meet (lt .integer) (lt .string)), dm []),
    ([], a (.meet (lt .integer) (lt .string)), on "a" (jl [j 1])),
    ([], a (.meet (tmpl .integer) (tmpl .string)), dm []),
    ([], a (.meet (lt (m [("x", .integer)])) (lt (m [("x", .string)]))), dm []),
    ([], a (.meet (.meet (lt .integer) (lt (.min (nb 5)))) (lt (.max (nb 3)))), on "a" (jl [])),
    ([], a (.meet (lt o12) (lt (.or [(0, int 3), (0, int 4)]))), dm []),
    ([], a (.meet (lt (lt .integer)) (lt (lt .string))), dm []),
    ([], a (.meet (m [("b", lt .integer)]) (m [("b", lt .string)])), dm []),
    ([], a (.meet (lt .integer) (lt .number)), on "a" (jl [j 1])),
    ([], a (.meet (lt o12) (lt (.or [(0, int 2), (0, int 3)]))), on "a" (jl [j 2])),
    ([], a (.meet (lt (m [("x", .integer)])) (lt (m [("y", .string)]))),
      on "a" (jl [dm [("x", j 1), ("y", js "q")]])),
    ([], a (.or [(0, .meet (lc .integer) (lc .string)), (0, .string)]), on "a" (jl [])),
    ([], a (.or [(0, .meet (lc .integer) (lc .string)), (0, lc .number)]), on "a" (jl [j 1])),
    ([], a (.or [(0, .meet (tmpl .integer) (tmpl .string)), (0, m [("x", int 1)])]),
      on "a" (on "x" (j 1))),
    ([], a (lt (.meet (int 1) (int 2))), on "a" (jl [])),
    ([], a (.meet sl (lt cf)), dm []), ([], a (.meet sl (lt cf)), on "a" (jl [])),
    ([], a (.meet sl (lt cf)), on "a" (jl [j 1])),
    ([], a (.meet (lt cf) (lt cf)), dm []), ([], a (.meet (lt cf) (lt cf)), on "a" (jl [j 1])),
    ([], a (.meet (lt (.meet .string .integer)) (lt cf)), dm []),
    ([], a (.meet (tmpl x12) (tmpl x12)), dm []),
    ([], a (.meet (lt .integer) (lt .integer)), dm []),
    ([], a (tmpl (.meet (lt .integer) (lt .string))), on "a" (on "x" (jl []))),
    ([], a (tmpl (.meet (lt .integer) (lt .string))), on "a" (dm [])),
    ([], a (.meet (.meet (lt cf) (lt cf)) (lt .number)), dm []),
    ([], v (tmpl mu), ov), ([], v (tmpl mu), on "v" (dm [("a", j 1)])),
    ([], v (.meet (tmpl mu) (tmpl mu)), ov), ([], v (.meet (tmpl mu) sl), ov),
    ([], v (tmpl Val.void), ov), ([], v (.meet (tmpl mu) (tmpl .integer)), ov),
    ([], v (.meet (tmpl Val.void) (tmpl (m [("x", int 1)]))), ov),
    ([], v (.meet (tmpl Val.void) (tmpl (m [("x", int 1)]))), on "v" (dm [("a", j 1)])),
    ([], a (.meet (lt (lt mu)) (lt e0)), dm []), ([], a (.meet (lt (lt mu)) (lt e0)), on "a" (jl [])),
    ([], a (.meet (lt (lt mu)) (lt e0)), on "a" (jl [jl [j 1]])),
    ([], a (.meet (lt (m [("x", lt mu)])) (lt (m [("x", e0)]))), dm []),
    ([], a (.meet (lt (lt mu)) (lt (lt .integer))), dm []),
    ([], a (.meet (lt xy) (lt yx)), dm []), ([], a (.meet (lt xy) (lt yx)), on "a" (jl [])),
    ([], a (.meet (lt x12) (lt x21)), dm []),
    ([], a (.meet (lt (m [("x", xy)])) (lt (m [("x", yx)]))), dm [])]

set_option maxRecDepth 8192 in
theorem templatesMetCases_checkable : ∀ c ∈ templatesMetCases.map readCase,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem templates_met_verdict_exact : ∀ c ∈ templatesMetCases.map readCase, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (templatesMetCases_checkable c hc).1 (templatesMetCases_checkable c hc).2 v
