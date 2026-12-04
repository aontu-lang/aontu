import Oracle.Base

/-! The oracle's cases for a `key()` and an `index()` in an `emit`'s `replace` value. -/

open Aontu
open Case

/-- A `key(n)` in a template's `replace` value reads where the replace
map stands, at the emit's place, nested or not (decision 119): `key(0)`
is the replacement's own key, `key(1)` the emit's own key or position
and `key(2)` the key above it; alone and inside `each`. An `index(n)`
there reads the same levels, so `index(0)`, a map's key, and the map
levels above an emit under keys are the schema's error, and `index(1)`
is the emit's position in a list. Each document comes with the data the
definition generates and with data it refuses. -/
def replaceKeyCases : List (Decls × Val × Data) :=
  let tm (mt v : Val) : Val := m [("match", mt), ("replace", m [("K", v)]), ("body", lst [str "K"])]
  let em (v : Val) : Val := .call .emit [lst [m []], tm (m []) v]
  let ix (n : ℤ) (h : IntegerLeaf n := by decide) : Val := .call .index [int n h]
  let ea (v : Val) : Val := .call .each [lst [int 1, int 2], .call .emit [lst [m []], tm .any v]]
  let inA (v : Val) : Val := m [("a", m [("o", em v)])]
  let outA (s : String) : Data := dm [("a", dm [("o", jl [js s])])]
  let outX (s t : String) : Data := dm [("x", jl [jl [js s], jl [js t]])]
  [([], inA (.keyUp 0), outA "K"),
    ([], inA (.keyUp 0), outA "0"),
    ([], inA (.keyUp 1), outA "o"),
    ([], inA (.keyUp 1), outA "K"),
    ([], inA (.keyUp 2), outA "a"),
    ([], inA (.keyUp 2), outA "o"),
    ([], m [("a", lst [em (.keyUp 1)])], dm [("a", jl [jl [js "0"]])]),
    ([], m [("x", ea (.keyUp 0))], outX "K" "K"),
    ([], m [("x", ea (.keyUp 0))], outX "0" "0"),
    ([], m [("x", ea (.keyUp 1))], outX "0" "1"),
    ([], m [("x", ea (.keyUp 1))], outX "K" "K"),
    ([], m [("x", ea (.keyUp 2))], outX "x" "x"),
    ([], m [("x", ea (.keyUp 2))], outX "0" "1"),
    ([], inA (ix 0), outA "K"),
    ([], inA (ix 1), outA "0"),
    ([], inA (ix 2), outA "0"),
    ([], m [("a", lst [em (ix 1)])], dm [("a", jl [jl [js "0"]])]),
    ([], m [("a", lst [em (ix 1)])], dm [("a", jl [jl [js "1"]])]),
    ([], m [("x", ea (ix 1))], outX "0" "1"),
    ([], m [("x", ea (ix 1))], outX "1" "1"),
    ([], m [("x", ea (ix 0))], outX "0" "1")]

/-- The rows of a `key()` and an `index()` in a `replace` value, numbered
from rq0, in `oracle paths`. -/
def replaceKeyRows : IO Unit := do
  IO.println "# A key(n) in an emit template's replace value reads where the replace map"
  IO.println "# stands, at the emit's place (decision 119), in rows rq0 on: key(0) the"
  IO.println "# replacement's own key, key(1) the emit's key or position and key(2) the key"
  IO.println "# above, alone and inside each; and index(n) at the same levels, a map's key"
  IO.println "# the schema's error and the emit's position in a list its index."
  pathRows "rq" replaceKeyCases
