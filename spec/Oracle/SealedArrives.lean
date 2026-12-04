import Oracle.Base

/-! The oracle's cases for a seal on a term that is no literal map or list. -/

open Aontu
open Case

/-- Ruling 119: `close()` seals what arrives as it seals what is
written. A sealed list whose template is a name, a path, a meet of two
names, a name beside a literal, a call, a name of a name, a name whose
body holds a template of its own and a template of a template, each
against an element with a key more and one that fits; a template that
names a level beneath, a scalar and a list; one held open, where it is
written, in the name's own body and a level beneath, and one that is a
choice, which no seal reaches; and a template beside a member the
sealed container declares, which meets it sealed. A member that
arrives is sealed the same way, in a map and in a list, with the
templates its body holds. `close(v)` written over such a term seals its
own level whatever holds it open and stops beneath where `open()`
holds, and `open() & close(v)` in one meet is the conflict of ruling
97. A path's copy of a sealed place is sealed where the copy stands,
the template with it, and `open()` over the place lifts the seal on a
member that arrives and leaves the template's, as it leaves a written
one's. A sealed template and the open one are two arms of a choice and
meet as the sealed one, whichever is written first, by a name and
written there, in a list and in a map. -/
def sealedArrivesCases : List (Decls × Val × Data) :=
  let a : Val := m [("a", .integer)]
  let b : Val := m [("b", .integer)]
  let T : Decls := [("T", a)]
  let AB : Decls := [("A", a), ("B", b)]
  let deep : Decls := [("T", m [("a", m [("b", .integer)])])]
  let h (t : Val) : Val := .ride (.sealed false) t []
  let c (t : Val) : Val := .ride (.sealed true) t []
  let o (t : Val) : Val := .ride .opened t []
  let lt (t : Val) : Val := .list [] (some t) true
  let v (t : Val) : Val := m [("v", t)]
  let d (x : Data) : Data := dm [("v", x)]
  let w (x : Data) : Data := dm [("c", x)]
  let fit : Data := dm [("a", j 1)]
  let extra : Data := dm [("a", j 1), ("b", j 2)]
  let three : Data := dm [("a", j 1), ("b", j 2), ("c", j 3)]
  let under : Data := dm [("a", dm [("b", j 1), ("c", j 2)])]
  let beside : Data := dm [("a", dm [("b", j 1)]), ("z", j 2)]
  let t : Val := .alias "T"
  let ab : Val := .meet (.alias "A") (.alias "B")
  let byPath (x : Val) : Val := m [("t", hide a), ("v", x)]
  let copyOf (x : Val) (ks : List String) : Val := m [("e", hide a), ("v", hide x), ("c", p ks)]
  let held : Decls := [("T", m [("a", o (m [("b", .integer)]))])]
  let itemsLit : Decls := [("T", m [("items", .list [] (some a) false)])]
  let itemsName : Decls := [("E", a), ("T", m [("items", .list [] (some (.alias "E")) false)])]
  let ol (x : Val) : Val := .list [] (some x) false
  let om (x : Val) : Val := .map [] (some x) false
  let sl : Val := o (lt (h t))
  let sw : Val := o (lt (cl [("a", .integer)]))
  let sm : Val := o (.map [] (some (h t)) true)
  let two (x y : Val) : Val := .or [(0, x), (0, y)]
  [(T, v (lt (h t)), d (jl [extra])), (T, v (lt (h t)), d (jl [fit])), (T, v (lt (h t)), d (jl [])),
    ([], byPath (lt (h (p ["t"]))), d (jl [extra])), ([], byPath (lt (h (p ["t"]))), d (jl [fit])),
    (AB, v (lt (h ab)), d (jl [three])), (AB, v (lt (h ab)), d (jl [extra])),
    (T, v (lt (h (.meet t b))), d (jl [three])), (T, v (lt (h (.meet t b))), d (jl [extra])),
    ([], v (lt (h (.call .copy [a]))), d (jl [extra])), ([], v (lt (h (.call .copy [a]))), d (jl [fit])),
    ([("U", a), ("T", .alias "U")], v (lt (h t)), d (jl [extra])),
    ([("E", a), ("T", .list [] (some (.alias "E")) false)], v (c t), d (jl [extra])),
    ([("E", a), ("T", .list [] (some (.alias "E")) false)], v (c t), d (jl [fit])),
    (T, v (lt (lt (h t))), d (jl [jl [extra]])), (T, v (lt (lt (h t))), d (jl [jl [fit]])),
    (T, v (lt (cl [("x", h t)])), d (jl [dm [("x", extra)]])),
    (T, v (lt (cl [("x", h t)])), d (jl [dm [("x", fit)]])),
    (deep, v (lt (h t)), d (jl [under])), (deep, v (lt (h t)), d (jl [beside])),
    ([("N", .integer)], v (lt (h (.alias "N"))), d (jl [j 1, j 2])),
    ([("N", .integer)], v (lt (h (.alias "N"))), d (jl [j 1, js "x"])),
    ([("R", .list [.integer, .integer] none false)], v (lt (h (.alias "R"))), d (jl [jl [j 1, j 2, j 3]])),
    ([("R", .list [.integer, .integer] none false)], v (lt (h (.alias "R"))), d (jl [jl [j 1, j 2]])),
    (T, v (lt (o t)), d (jl [extra])),
    ([("T", a), ("U", o t)], v (lt (h (.alias "U"))), d (jl [extra])),
    (held, v (lt (h t)), d (jl [under])), (held, v (lt (h t)), d (jl [beside])),
    (T, v (lt (.or [(0, t), (0, .string)])), d (jl [extra])),
    (T, v (.map [("m", false, cl [("a", int 1)])] (some (h t)) true), d (dm [("m", extra)])),
    (T, v (.map [("m", false, cl [("a", int 1)])] (some (h t)) true), d (dm [("m", fit)])),
    (T, v (.list [cl [("a", int 1)]] (some (h t)) true), d (jl [extra])),
    (T, v (.list [cl [("a", int 1)]] (some (h t)) true), dm []),
    (T, v (.list [cl [("a", int 1), ("b", int 2)]] (some (h t)) true), dm []),
    (T, v (cl [("k", h t)]), d (dm [("k", extra)])), (T, v (cl [("k", h t)]), d (dm [("k", fit)])),
    ([], byPath (cl [("k", h (p ["t"]))]), d (dm [("k", extra)])),
    (T, v (cl [("k", o t)]), d (dm [("k", extra)])),
    (T, v (.list [h t] none true), d (jl [extra])), (T, v (.list [h t] none true), d (jl [fit])),
    (itemsLit, v (cl [("k", h t)]), d (dm [("k", dm [("items", jl [extra])])])),
    (itemsName, v (cl [("k", h t)]), d (dm [("k", dm [("items", jl [extra])])])),
    (itemsName, v (cl [("k", h t)]), d (dm [("k", dm [("items", jl [fit])])])),
    (T, v (c t), d extra), (T, v (c t), d fit),
    ([], byPath (c (p ["t"])), d extra), ([], byPath (c (p ["t"])), d fit),
    (AB, v (c ab), d three), (AB, v (c ab), d extra),
    (T, v (c (o t)), d extra), (T, v (c (o t)), d fit),
    (deep, v (c (o t)), d under), (deep, v (c (o t)), d beside),
    (deep, v (c t), d under),
    ([("T", .or [(0, a), (0, .string)])], v (c t), d extra),
    ([("N", .integer)], v (c (.alias "N")), d (j 1)),
    ([("R", .list [.integer, .integer] none false)], v (c (.alias "R")), d (jl [j 1, j 2, j 3])),
    ([("R", .list [.integer, .integer] none false)], v (c (.alias "R")), d (jl [j 1, j 2])),
    (T, v (o (c t)), d extra),
    (T, v (.meet (.ride .lifts .any []) (c t)), d fit),
    ([], copyOf (lt (h (p ["e"]))) ["v"], w (jl [extra])), ([], copyOf (lt (h (p ["e"]))) ["v"], w (jl [fit])),
    ([], copyOf (cl [("k", h (p ["e"]))]) ["v", "k"], w extra),
    ([], copyOf (cl [("k", h (p ["e"]))]) ["v", "k"], w fit),
    ([], copyOf (c (p ["e"])) ["v"], w extra), ([], copyOf (c (p ["e"])) ["v"], w fit),
    (T, v (o (lt (h t))), d (jl [extra])), (T, v (o (cl [("k", h t)])), d (dm [("k", extra)])),
    (T, m [("v", hide (o (cl [("k", h t)]))), ("c", p ["v", "k"])], w extra),
    (T, m [("v", hide (cl [("k", h t)])), ("c", o (p ["v"]))], w (dm [("k", extra)])),
    (T, m [("v", hide (lt (h t))), ("c", o (p ["v"]))], w (jl [extra])),
    (T, v (two sl (ol t)), d (jl [extra])), (T, v (two (ol t) sl), d (jl [extra])),
    (T, v (.meet (ol t) sl), d (jl [extra])), (T, v (.meet sl (ol t)), d (jl [extra])),
    (T, v (.meet sl (ol t)), d (jl [fit])),
    ([], v (two sw (ol a)), d (jl [extra])), ([], v (two (ol a) sw), d (jl [extra])),
    ([], v (.meet (ol a) sw), d (jl [extra])), ([], v (.meet sw (ol a)), d (jl [extra])),
    (T, v (two sm (om t)), d (dm [("k", extra)])), (T, v (two (om t) sm), d (dm [("k", extra)])),
    (T, v (.meet (om t) sm), d (dm [("k", extra)])), (T, v (.meet sm (om t)), d (dm [("k", extra)]))]

set_option maxRecDepth 8192 in
theorem sealedArrivesCases_checkable : ∀ c ∈ sealedArrivesCases.map readCase,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem sealed_arrives_verdict_exact : ∀ c ∈ sealedArrivesCases.map readCase, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (sealedArrivesCases_checkable c hc).1 (sealedArrivesCases_checkable c hc).2 v
