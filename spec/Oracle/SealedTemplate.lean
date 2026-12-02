import Oracle.Base

/-! The oracle's cases for the template of a spread under `close()`. -/

open Aontu
open Case

/-- Ruling 105: `close()` seals every level it holds, a spread's
template among them. A sealed list whose template is a map, against an
element with a key the template lacks, one that fits and no element;
the same template in a sealed map under `open()`, which lifts the map's
seal and leaves the template's; a template that is a list, a map
holding a map, a list with a template of its own, and a map whose member
has one, each a level of its own; a template with an optional key and
one with `key()`; and a template that is a kind, which no seal changes.
A member the sealed bag declares meets the sealed template too: one
with a key the template lacks is an error with any data, in a map, in a
list and a level down, and one with the template's keys takes data that
fits and refuses a key more. The seal travels with the value: through a
path, a name, an arm of a disjunction, a default, whose parent type
keeps it, `super`, `copy`, and a bare `open()` beside a path. A template
or a member held by `open()` stays open, as a member is. -/
def sealedTemplateCases : List (Decls × Val × Data) :=
  let a : Val := cl [("a", .integer)]
  let lt (t : Val) : Val := .list [] (some t) true
  let mt (fs : List (String × Val)) (t : Val) : Val :=
    .map (fs.map fun f => (f.1, false, f.2)) (some t) true
  let la : Val := lt a
  let v (t : Val) : Val := m [("v", t)]
  let d (x : Data) : Data := dm [("v", x)]
  let fit : Data := dm [("a", j 1)]
  let extra : Data := dm [("a", j 1), ("b", j 2)]
  let svc : Val := m [("svc", .ride .opened (mt [] (cl [("port", .integer)])) [])]
  let inner : Val := cl [("m", mt [] a)]
  let ax (fs : List (String × Val)) : Val := cl [("a", cl fs)]
  let opt : Val := lt (.map [("a", false, .integer), ("b", true, .string)] none true)
  let keyed : Val := lt (.map [("n", false, .keyUp 1), ("a", false, .integer)] none true)
  let viaPath : Val := m [("v", la), ("w", p ["v"])]
  let lifted : Val := m [("v", inner), ("w", .meet (.ride .lifts .any []) (p ["v"]))]
  let copied : Val := m [("v", inner), ("w", .call .copy [p ["v"]])]
  let w (x : Data) : Data := dm [("w", x)]
  let km (x : Data) : Data := dm [("m", dm [("k", x)])]
  [([], v la, d (jl [extra])), ([], v la, d (jl [fit])), ([], v la, d (jl [])),
    ([], svc, dm [("svc", dm [("a", dm [("port", j 1), ("extra", j 2)])])]),
    ([], svc, dm [("svc", dm [("a", dm [("port", j 1)])])]),
    ([], v (lt (.list [.integer] none true)), d (jl [jl [j 1, j 2]])),
    ([], v (lt (.list [.integer] none true)), d (jl [jl [j 1]])),
    ([], v (lt (cl [("m", a)])), d (jl [dm [("m", extra)]])),
    ([], v (lt (cl [("m", a)])), d (jl [dm [("m", fit)]])),
    ([], v (lt la), d (jl [jl [extra]])), ([], v (lt la), d (jl [jl [fit]])),
    ([], v (lt inner), d (jl [km extra])), ([], v (lt inner), d (jl [km fit])),
    ([], v (lt inner), d (jl [dm [("m", dm [])]])),
    ([], v opt, d (jl [fit])), ([], v opt, d (jl [dm [("a", j 1), ("b", js "s")]])),
    ([], v opt, d (jl [dm [("a", j 1), ("c", j 2)]])),
    ([], v keyed, d (jl [fit])),
    ([], v (lt .integer), d (jl [j 1, j 2])), ([], v (lt .integer), d (jl [j 1, js "s"])),
    ([], v (mt [("k", cl [("b", int 2)])] a), dm []),
    ([], v (mt [("k", cl [("b", int 2)])] a), d (dm [("k", fit)])),
    ([], v (mt [("k", cl [("a", int 1), ("b", int 2)])] a), dm []),
    ([], v (mt [("k", cl [("a", int 1)])] a), dm []),
    ([], v (mt [("k", cl [("a", int 1)])] a), d (dm [("k", extra)])),
    ([], v (mt [("k", cl [("a", int 1)])] a), d (dm [("j", fit)])),
    ([], v (.list [cl [("a", int 1)]] (some a) true), d (jl [fit, dm [("a", j 2)]])),
    ([], v (.list [cl [("a", int 1)]] (some a) true), d (jl [fit, dm [("a", j 2), ("b", j 3)]])),
    ([], v (.list [cl [("a", int 1), ("b", int 2)]] (some a) true), dm []),
    ([], v (mt [("k", ax [("x", int 1), ("y", int 2)])] (ax [("x", .integer)])), dm []),
    ([], v (mt [("k", ax [("x", int 1)])] (ax [("x", .integer)])), dm []),
    ([], viaPath, w (jl [extra])), ([], viaPath, w (jl [fit])),
    ([("C", la)], m [("w", .alias "C")], w (jl [extra])),
    ([("C", la)], m [("w", .alias "C")], w (jl [fit])),
    ([], v (.or [(0, la), (0, .string)]), d (jl [extra])),
    ([], v (.or [(0, la), (0, .string)]), d (jl [fit])),
    ([], v (.or [(0, la), (0, .string)]), d (js "s")),
    ([], v (.pref 1 la), d (jl [extra])), ([], v (.pref 1 la), d (jl [fit])),
    ([], v (.pref 1 (cl [("m", la)])), d (dm [("m", jl [extra])])),
    ([], v (.call .super [la]), d (jl [extra])), ([], v (.call .super [la]), d (jl [fit])),
    ([], lifted, w (km extra)), ([], lifted, w (km fit)),
    ([], copied, w (km extra)), ([], copied, w (km fit)),
    ([], v (lt (.ride .opened (m [("a", .integer)]) [])), d (jl [extra])),
    ([], v (cl [("m", .ride .opened (.list [] (some (m [("a", .integer)])) false) [])]),
      d (dm [("m", jl [extra])]))]

set_option maxRecDepth 8192 in
theorem sealedTemplateCases_checkable : ∀ c ∈ sealedTemplateCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem sealed_template_verdict_exact : ∀ c ∈ sealedTemplateCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (sealedTemplateCases_checkable c hc).1 (sealedTemplateCases_checkable c hc).2 v
