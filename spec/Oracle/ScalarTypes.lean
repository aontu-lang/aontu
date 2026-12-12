import Oracle.Base

/-! The oracle's cases: ScalarTypes, split out of `Oracle.lean` so that each area builds on its own. -/

open Aontu
open Case

/-! ## A scalar type: `semver`

The rows of decision 137 of the design note's §7, over `semver`, the one
scalar type: its call, its order through the bounds, its meets with every
other kind, its output, `vet` against data, and the order between its
terms. -/

/-- `semver(s)`, the call. -/
def svCall (s : String) : Val := .call (.typed .semver) [.lit (.str s)]

/-- A value of `semver`, which the printer writes as the call that makes it. -/
def svVal (s : String) : Val := .lit (.typed .semver s)

/-- A bound's end that is a value of `semver`. -/
def svEnd (s : String) : Bound := .typed .semver s

/-- A value of `semver` as data, which aontu writes as the call. -/
def svData (s : String) : Data := .typed .semver s

/-- `semver` handed each kind of argument, for the `verdict` rows sc0 on of
the calls: a text its grammar reads, the value of that text, which no
data string is; texts it refuses; any other scalar, a container and a path
value, refused; no argument, the kind; a value of the type, itself; a
constraint, the kind and a disjunction, which wait; a lone default, read
by value; a conflict; a string a call computes; and two arguments. -/
def typedCallCases : List (Val × Data) :=
  let sc (args : List Val) : Val := .call (.typed .semver) args
  let d0 : Data := .map []
  [(svCall "1.2.3", svData "1.2.3"), (svCall "1.2.3", .str "1.2.3"), (svCall "1.2.3", svData "1.2.4"),
    (svCall "1.0.0-alpha.1+build.5", svData "1.0.0-alpha.1+build.5"),
    (svCall "18446744073709551616.0.0", svData "18446744073709551616.0.0"),
    (x (svCall "1.2.3"), d0),
    (x (svCall "01.2.3"), d0), (x (svCall "1.02.3"), d0), (x (svCall "1.2.03"), d0),
    (x (svCall "1.2.3-01"), d0), (x (svCall "1.2"), d0), (x (svCall "1.2.3.4"), d0),
    (x (svCall "1.2.3-"), d0), (x (svCall "1.2.3-a..b"), d0), (x (svCall "1.2.3+"), d0),
    (x (svCall "v1.2.3"), d0), (x (svCall " 1.2.3"), d0), (x (svCall ""), d0),
    (x (sc [int 1]), d0), (x (sc [.lit (.bool true)]), d0), (x (sc [.lit .null]), d0),
    (x (sc [lst [str "1.2.3"]]), d0), (x (sc [m [("a", str "1.2.3")]]), d0),
    (x (sc [addrAt 0 ["a"]]), d0),
    (x (sc []), d0), (sc [], svData "1.2.3"), (sc [], .str "1.2.3"),
    (sc [svCall "1.2.3"], svData "1.2.3"),
    (x (sc [.string]), d0), (x (sc [sc []]), d0), (x (sc [.pathKind]), d0),
    (x (sc [.or [(0, str "1.2.3"), (0, str "2.0.0")]]), d0),
    (sc [.pref 1 (str "1.2.3")], svData "1.2.3"),
    (x (sc [.meet (str "1.2.3") (str "1.2.4")]), d0),
    (sc [.call .plus [str "1.2", str ".3"]], svData "1.2.3"),
    (sc [.call .upper [str "1.0.0-rc.1"]], svData "1.0.0-RC.1"),
    (x (sc [str "1.2.3", str "1.2.4"]), d0)]

set_option maxRecDepth 8192 in
theorem typedCallCases_checkable : ∀ c ∈ typedCallCases, (vetDoc c).1.CheckableA := by decide

theorem typed_call_verdict_exact : ∀ c ∈ typedCallCases, ∀ (m : Mode) (v : Verdict),
    vet m [] (vetDoc c).1 (vetDoc c).2 = v ↔ Vet m [] (vetDoc c).1 (vetDoc c).2 v :=
  fun c hc _ v => vet_iff (fun _ h => absurd h (List.not_mem_nil))
    (readR_checkableA (fun _ h => absurd h (List.not_mem_nil)) (typedCallCases_checkable c hc)) v

/-- The calls that read a value of `semver` as its text or by its order,
for the `verdict` rows st0 on of the calls: `join`, `+` either side, a
number and a second value beside it, and `emit`'s replacement, where
`upper`, a call on strings, refuses one; `least`,
`greatest` and `sort` by precedence, a tie keeping the order written, and
a list that mixes the type with a string, a number or a map refused. -/
def typedTextCases : List (Val × Data) :=
  let d0 : Data := .map []
  let vs (xs : List String) : Val := lst (xs.map svCall)
  let emitV : Val := c .emit [lst [m [("v", svCall "1.2.3")]],
    m [("match", m []), ("replace", m [("V", .path [.node, .key "v"])]), ("body", lst [str "v=V"])]]
  [(c .join [vs ["1.0.0", "2.0.0-rc.1"], str ","], .str "1.0.0,2.0.0-rc.1"),
    (c .plus [svCall "1.2.3", str "-x"], .str "1.2.3-x"), (c .plus [str "v", svCall "1.2.3"], .str "v1.2.3"),
    (c .plus [svCall "1.2.3", int 1], .str "1.2.31"),
    (c .plus [svCall "1.2.3", svCall "1.0.0"], .str "1.2.31.0.0"),
    (c .plus [svCall "1.2.3", str "-x"], svData "1.2.3-x"),
    (emitV, jl [js "v=1.2.3"]), (x (c .upper [svCall "1.0.0-rc.1"]), d0),
    (c .least [vs ["1.10.0", "1.9.0"]], svData "1.9.0"),
    (c .greatest [vs ["1.0.0-beta.2", "1.0.0-beta.11"]], svData "1.0.0-beta.11"),
    (c .least [vs ["1.0.0+b", "1.0.0+a"]], svData "1.0.0+b"),
    (c .least [vs ["1.0.0+b", "1.0.0+a"]], svData "1.0.0+a"),
    (c .greatest [vs ["1.0.0+b", "1.0.0+a"]], svData "1.0.0+b"),
    (c .least [m [("a", svCall "2.0.0"), ("b", svCall "1.0.0")]], svData "1.0.0"),
    (x (c .least [lst [svCall "1.0.0", str "1.0.0"]]), d0),
    (x (c .greatest [lst [svCall "1.0.0", int 1]]), d0), (x (c .least [lst [svCall "1.0.0", m []]]), d0),
    (c .sort [vs ["1.10.0", "1.0.0", "1.0.0-rc.1", "1.9.0"]],
      jl [svData "1.0.0-rc.1", svData "1.0.0", svData "1.9.0", svData "1.10.0"]),
    (c .sort [vs ["1.0.0+b", "1.0.0+a"]], jl [svData "1.0.0+b", svData "1.0.0+a"]),
    (c .sort [vs ["1.0.0+b", "1.0.0+a"]], jl [svData "1.0.0+a", svData "1.0.0+b"]),
    (c .sort [vs ["1.0.0", "2.0.0"], str "", str "desc"], jl [svData "2.0.0", svData "1.0.0"]),
    (x (c .sort [lst [svCall "1.0.0", str "1.0.0"]]), d0)]

set_option maxRecDepth 8192 in
theorem typedTextCases_checkable : ∀ c ∈ typedTextCases, (vetDoc c).1.CheckableA := by decide

theorem typed_text_verdict_exact : ∀ c ∈ typedTextCases, ∀ (m : Mode) (v : Verdict),
    vet m [] (vetDoc c).1 (vetDoc c).2 = v ↔ Vet m [] (vetDoc c).1 (vetDoc c).2 v :=
  fun c hc _ v => vet_iff (fun _ h => absurd h (List.not_mem_nil))
    (readR_checkableA (fun _ h => absurd h (List.not_mem_nil)) (typedTextCases_checkable c hc)) v

/-- The terms of `semver`'s order, for the `verdict` rows sb0 on of the
bounds: the kind, a value, and a bound at each end, each strict and
closed, set where §11's precedence decides: `1.9.0` below `1.10.0`, a
pre-release below its release, `beta.2` below `beta.11`, `alpha.1`
below `alpha.beta`, `alpha` below `alpha.1`, `Beta` below `beta`,
numbers past `2 ^ 64`, and the build no part of it, so that a strict
bound refuses a value level with its end and `neq` reads the whole text;
then bounds met, a tighter one and one level with another, and an
interval that holds only a level text or nothing. -/
def typedBoundVals : List Val :=
  [.typedKind .semver, svVal "1.0.0", .min (svEnd "1.10.0"), .max (svEnd "1.9.0"),
    .beneath (svEnd "1.0.0"), .above (svEnd "1.0.0-beta.2"), .above (svEnd "1.0.0-alpha.1"),
    .above (svEnd "1.0.0-alpha"), .beneath (svEnd "1.0.0-beta"),
    .above (svEnd "18446744073709551616.0.0"), .max (svEnd "1.0.0"), .above (svEnd "1.0.0+a"),
    .neq [svEnd "1.0.0+a"], .meet (.min (svEnd "1.0.0")) (.min (svEnd "2.0.0")),
    .meet (.min (svEnd "1.0.0+a")) (.min (svEnd "1.0.0+b")),
    .meet (.min (svEnd "1.0.0")) (.max (svEnd "1.0.0+x")),
    .meet (.above (svEnd "1.0.0")) (.beneath (svEnd "1.0.0+x"))]

/-- The instances that tell them apart: values of `semver` about each end,
a string and a number. -/
def typedInstances : List Data :=
  ["1.9.0", "1.10.0", "1.0.0-alpha", "1.0.0-alpha.1", "1.0.0-alpha.beta", "1.0.0-Beta", "1.0.0-beta",
    "1.0.0-beta.2", "1.0.0-beta.11", "1.0.0-rc.1", "1.0.0", "1.0.0+a", "1.0.0+b", "1.5.0", "2.0.0",
    "18446744073709551616.0.0", "18446744073709551617.0.0"].map svData ++ [.str "1.0.0", .integer 1]

theorem typedBoundVals_checkable : ∀ v ∈ typedBoundVals, v.Checkable := by decide

theorem typedInstances_wellFormed : ∀ j ∈ typedInstances, j.WellFormed := by decide

/-- Every such row is the definition's, as `verdict_exact` makes the first
fragment's. -/
theorem typed_bound_verdict_exact {v : Val} (hv : v ∈ typedBoundVals) {j : Data}
    (hj : j ∈ typedInstances) : check v j = true ↔ Instance Env.empty v j :=
  ⟨fun h => ⟨typedInstances_wellFormed j hj, (check_iff (typedBoundVals_checkable v hv) j).mp h⟩,
    fun h => (check_iff (typedBoundVals_checkable v hv) j).mpr h.2⟩

/-- `semver` and a value of it met with every other kind, for the
`verdict` rows st0 on of the first fragment: each a conflict, a value of
the type met with a string that spells it, with `string & empty()`, with
a value of another text, one level in precedence among them, and a bound
of another domain; and met with itself, its kind and `any`, which
stand. -/
def typedMeetCases : List (Val × Data) :=
  let k : Val := .typedKind .semver
  let v : Val := svCall "1.2.3"
  let d0 : Data := .map []
  [(x (.meet k .string), d0), (x (.meet .string k), d0), (x (.meet k (str "1.2.3")), d0),
    (x (.meet k (int 1)), d0), (x (.meet k .number), d0), (x (.meet k .integer), d0),
    (x (.meet k .boolean), d0), (x (.meet k .pathKind), d0), (x (.meet k (.lit .null)), d0),
    (x (.meet k (.lit (.bool true))), d0), (x (.meet k (m [])), d0), (x (.meet k (lst [])), d0),
    (x (.meet k .mapKind), d0), (x (.meet k .listKind), d0), (x (.meet k (.format "semver")), d0),
    (x (.meet k (.min (.str "a"))), d0), (x (.meet k (.min (nb 1))), d0), (x (.meet k (.len (int 5))), d0),
    (x (.meet v .string), d0), (x (.meet v (str "1.2.3")), d0), (x (.meet (str "1.2.3") v), d0),
    (x (.meet v (int 1)), d0), (x (.meet v (.format "semver")), d0), (x (.meet v (.min (.str "1"))), d0),
    (x (.meet v (svCall "1.2.4")), d0), (x (.meet (svCall "1.0.0+a") (svCall "1.0.0+b")), d0),
    (x (.meet (.min (svEnd "1.0.0")) (.min (.str "1.0.0"))), d0),
    (x (.meet (.min (svEnd "1.0.0")) (str "1.0.0")), d0),
    (x (.meet (.min (svEnd "1.0.0")) (.max (svEnd "0.9.0"))), d0),
    (x (.meet k .anyString), d0), (x (.meet v .anyString), d0),
    (x (.meet k k), d0), (x (.meet v k), d0), (x (.meet k v), d0), (x (.meet v v), d0),
    (x (.meet k .any), d0), (x (.meet (.min (svEnd "1.0.0")) k), d0)]

set_option maxRecDepth 8192 in
theorem typedMeetCases_checkable : ∀ c ∈ typedMeetCases, (vetDoc c).1.CheckableA := by decide

theorem typed_meet_verdict_exact : ∀ c ∈ typedMeetCases, ∀ (m : Mode) (v : Verdict),
    vet m [] (vetDoc c).1 (vetDoc c).2 = v ↔ Vet m [] (vetDoc c).1 (vetDoc c).2 v :=
  fun c hc _ v => vet_iff (fun _ h => absurd h (List.not_mem_nil))
    (readR_checkableA (fun _ h => absurd h (List.not_mem_nil)) (typedMeetCases_checkable c hc)) v

/-- Values of `semver` alone and among others, for the `gens` rows sg0 on:
a value generates its canonical text as a JSON string, met with its kind
or a bound that admits it, as a default over the kind, and in a map and
a list. -/
def typedGenVals : List Val :=
  [svVal "1.2.3", svVal "1.0.0-rc.1+build.5", .meet (svVal "1.2.3") (.typedKind .semver),
    .meet (.min (svEnd "1.0.0")) (svVal "1.5.0"), .meet (svVal "1.0.0+b") (.max (svEnd "1.0.0")),
    .or [(1, svVal "1.0.0"), (0, .typedKind .semver)],
    m [("a", svVal "1.0.0"), ("b", svVal "2.0.0")], lst [svVal "1.0.0", svVal "18446744073709551616.0.0"]]

theorem typedGenVals_checkable : ∀ v ∈ typedGenVals, (normalise v).Checkable := by decide

theorem typed_output_exact : ∀ v ∈ typedGenVals, ∀ (env : Env) (root j : Data),
    output v = some j ↔ Output env root v j :=
  fun v hv _ _ j => output_iff (typedGenVals_checkable v hv) j

/-- Schemas of `semver` against data, for the `verdict` rows sv0 on: a data
string against the kind and against a bound, each refused, since no
string is a value of the type; a string against `format("semver")`,
which reads the type's grammar, one it reads and one it refuses, and a
value of the type against it, refused; and values against values, the
kind and bounds, `neq` reading the whole text. -/
def typedVetCases : List (Val × Data) :=
  let k : Val := .typedKind .semver
  [(k, .str "1.2.3"), (k, svData "1.2.3"), (k, .integer 1), (x k, .map []),
    (.min (svEnd "1.10.0"), .str "1.10.0"), (.min (svEnd "1.10.0"), svData "1.9.0"),
    (.min (svEnd "1.10.0"), svData "1.10.0"),
    (.format "semver", .str "1.0.0-rc.1+b"), (.format "semver", .str "01.2.3"),
    (.format "semver", svData "1.2.3"),
    (svCall "1.2.3", svData "1.2.3"), (svCall "1.2.3", svData "1.2.4"),
    (svCall "1.0.0+a", svData "1.0.0+b"),
    (.max (svEnd "1.0.0"), svData "1.0.0+build"), (.beneath (svEnd "1.0.0"), svData "1.0.0+build"),
    (.neq [svEnd "1.0.0+a"], svData "1.0.0+b"), (.neq [svEnd "1.0.0+a"], svData "1.0.0+a"),
    (.neq [svEnd "1.0.0", .str "1.0.0"], .str "1.0.0"), (x (.neq [svEnd "1.0.0", .str "1.0.0"]), .map [])]

set_option maxRecDepth 8192 in
theorem typedVetCases_checkable : ∀ c ∈ typedVetCases, (vetDoc c).1.CheckableA := by decide

theorem typed_verdict_exact : ∀ c ∈ typedVetCases, ∀ (m : Mode) (v : Verdict),
    vet m [] (vetDoc c).1 (vetDoc c).2 = v ↔ Vet m [] (vetDoc c).1 (vetDoc c).2 v :=
  fun c hc _ v => vet_iff (fun _ h => absurd h (List.not_mem_nil))
    (readR_checkableA (fun _ h => absurd h (List.not_mem_nil)) (typedVetCases_checkable c hc)) v

/-- The terms of `semver` the `subsumption` rows st0 on compare: the kind
above each value and bound, a bound above the values it admits and the
bounds inside it, two bounds level in precedence above each other, a
value below only itself, and `string`, a string and `any` beside them. -/
def typedSubVals : List Val :=
  [.typedKind .semver, svVal "1.0.0", svVal "1.0.0+a", svVal "2.0.0", .min (svEnd "1.0.0"),
    .min (svEnd "1.0.0+b"), .min (svEnd "2.0.0"), .above (svEnd "1.0.0"), .max (svEnd "2.0.0"),
    .beneath (svEnd "2.0.0"), .neq [svEnd "1.0.0"], .string, .any, str "1.0.0"]

/-- The instances that may tell two of them apart: values of `semver`
about each end, and a string. -/
def typedSubInstances : List Data :=
  ["0.9.0", "1.0.0", "1.0.0+a", "1.0.0+b", "1.5.0", "2.0.0", "2.0.0+z", "3.0.0"].map svData ++
    [.str "1.0.0"]

theorem typedSubVals_checkable : ∀ v ∈ typedSubVals, v.Checkable := by decide

theorem typedSubInstances_wellFormed : ∀ j ∈ typedSubInstances, j.WellFormed := by decide

/-- Every such row is the definition's, as `subsume_rows_exact` makes the
others. -/
theorem typed_subsume_rows_exact : ∀ g ∈ typedSubVals, ∀ s ∈ typedSubVals,
    ((leDecF .empty 64 s g).isSome = true → s ⊑[.empty] g) ∧
    (∀ j ∈ typedSubInstances, check s j = true → check g j = false → ¬ s ⊑[.empty] g) := by
  intro g hg s hs
  exact ⟨leDecF_sound, fun j hj h1 h2 =>
    not_le_of_witness (typedSubVals_checkable s hs) (typedSubVals_checkable g hg)
      (typedSubInstances_wellFormed j hj) h1 h2⟩
