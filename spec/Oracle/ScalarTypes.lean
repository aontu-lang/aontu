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

/-! ## Dates, times and durations

The rows of decisions 152 and 153 of the design note's §7, over `date`,
`time`, `datetime` and `duration`: their calls, with each canonical text
and each refusal, the calls that read their values as text or by their
order, their output, their order through the bounds, their meets with
the other kinds and the formats of their grammars, and the order between
the terms of `duration`. -/

/-- A scalar type's call on a text. -/
def dtCall (t : ScalarType) (s : String) : Val := .call (.typed t) [.lit (.str s)]

/-- A value of a scalar type, which the printer writes as the call that
makes it. -/
def dtVal (t : ScalarType) (s : String) : Val := .lit (.typed t s)

/-- A bound's end that is a value of a scalar type. -/
def dtEnd (t : ScalarType) (s : String) : Bound := .typed t s

/-- A value of a scalar type as data, which aontu writes as the call. -/
def dtData (t : ScalarType) (s : String) : Data := .typed t s

/-- The calls of the four types, for the `verdict` rows tc0 on of the
calls: dates of a leap day and of none, year 0 a leap year; a time moved
across midnight either way by its offset, its fraction without trailing
zeros, in lower case, and a leap second in the minute that is 23:59 in
UTC and out of it; datetimes carried across the end of a day, a month, a
year and February, leap and common, and refused where the instant in UTC
leaves the years 0000 to 9999; durations folded to their months and
seconds, written from the first unit to the last, in lower case, and
refused where the grammar reads no duration; and a value of another
type. -/
def dtCallCases : List (Val × Data) :=
  let d0 : Data := .map []
  let ok (t : ScalarType) (s c : String) : Val × Data := (dtCall t s, dtData t c)
  let no (t : ScalarType) (s : String) : Val × Data := (x (dtCall t s), d0)
  [ok .date "2024-02-29" "2024-02-29", ok .date "2000-02-29" "2000-02-29", ok .date "0000-02-29" "0000-02-29",
    no .date "2023-02-29", no .date "1900-02-29", no .date "2024-13-01", no .date "2024-1-01",
    (dtCall .date "2024-02-29", .str "2024-02-29"),
    ok .time "12:00:00Z" "12:00:00Z", ok .time "00:30:00+01:00" "23:30:00Z",
    ok .time "23:30:00-01:00" "00:30:00Z", ok .time "12:00:00.500Z" "12:00:00.5Z",
    ok .time "12:00:00.000+00:00" "12:00:00Z", ok .time "12:00:00z" "12:00:00Z",
    ok .time "23:59:60Z" "23:59:60Z", ok .time "00:59:60+01:00" "23:59:60Z",
    (dtCall .time "00:30:00+01:00", .str "23:30:00Z"),
    no .time "23:59:60+01:00", no .time "24:00:00Z", no .time "12:00:00", no .time "12:00:00.Z",
    ok .datetime "2024-01-01T00:30:00+01:00" "2023-12-31T23:30:00Z",
    ok .datetime "2024-03-01T00:30:00+01:00" "2024-02-29T23:30:00Z",
    ok .datetime "2023-03-01T00:30:00+01:00" "2023-02-28T23:30:00Z",
    ok .datetime "2100-03-01T00:30:00+01:00" "2100-02-28T23:30:00Z",
    ok .datetime "0000-03-01T00:30:00+01:00" "0000-02-29T23:30:00Z",
    ok .datetime "2024-02-28T23:30:00-01:00" "2024-02-29T00:30:00Z",
    ok .datetime "2024-04-30T23:30:00-01:00" "2024-05-01T00:30:00Z",
    ok .datetime "2023-12-31T23:30:00-01:00" "2024-01-01T00:30:00Z",
    ok .datetime "2024-06-30t23:59:60z" "2024-06-30T23:59:60Z",
    ok .datetime "2024-01-01T12:00:00.100Z" "2024-01-01T12:00:00.1Z",
    no .datetime "0000-01-01T00:30:00+01:00", no .datetime "9999-12-31T23:30:00-01:00",
    ok .datetime "0000-01-01T00:30:00Z" "0000-01-01T00:30:00Z",
    ok .datetime "9999-12-31T23:30:00+01:00" "9999-12-31T22:30:00Z",
    no .datetime "2024-01-01 12:00:00Z", no .datetime "2023-02-29T00:00:00Z",
    ok .duration "PT60M" "PT1H", ok .duration "P1W" "P7D", ok .duration "P12M" "P1Y",
    ok .duration "PT24H" "P1D", ok .duration "PT36H" "P1DT12H", ok .duration "P0D" "PT0S",
    ok .duration "p1y2m3dt4h5m6s" "P1Y2M3DT4H5M6S", ok .duration "P1Y0M2D" "P1Y0M2D",
    ok .duration "PT90061S" "P1DT1H1M1S", ok .duration "P13MT3600S" "P1Y1MT1H",
    ok .duration "P400Y" "P400Y", ok .duration "P146097D" "P146097D",
    (dtCall .duration "P400Y", dtData .duration "P146097D"), (dtCall .duration "P1M", dtData .duration "P30D"),
    no .duration "P1Y2D", no .duration "PT", no .duration "P", no .duration "P1WT1H", no .duration "P1.5Y",
    (x (.call (.typed .duration) [dtVal .date "2024-01-01"]), d0),
    (.call (.typed .duration) [dtCall .duration "PT60M"], dtData .duration "PT1H")]

set_option maxRecDepth 8192 in
theorem dtCallCases_checkable : ∀ c ∈ dtCallCases, (vetDoc c).1.CheckableA := by decide

theorem dt_call_verdict_exact : ∀ c ∈ dtCallCases, ∀ (m : Mode) (v : Verdict),
    vet m [] (vetDoc c).1 (vetDoc c).2 = v ↔ Vet m [] (vetDoc c).1 (vetDoc c).2 v :=
  fun c hc _ v => vet_iff (fun _ h => absurd h (List.not_mem_nil))
    (readR_checkableA (fun _ h => absurd h (List.not_mem_nil)) (dtCallCases_checkable c hc)) v

/-- The calls that read values of the four types as text or by their
order, for the `verdict` rows tx0 on of the calls: `+` and `join` by
the canonical text, `upper` refusing a value; `least` and `greatest` by
the total preorder where every member is placed with the answer, a tie
the first written, and refused where one is not; and `sort` by it where
neighbours are placed, refused where two are not, a tie of mean lengths
among them. -/
def dtTextCases : List (Val × Data) :=
  let d0 : Data := .map []
  let ds (xs : List String) : Val := lst (xs.map (dtCall .duration))
  let dd (xs : List String) : Data := jl (xs.map (dtData .duration))
  [(c .plus [dtCall .time "00:30:00+01:00", str ""], .str "23:30:00Z"),
    (c .plus [str "at ", dtCall .datetime "2024-03-01T00:30:00+01:00"], .str "at 2024-02-29T23:30:00Z"),
    (c .join [ds ["PT60M", "P1W"], str ","], .str "PT1H,P7D"),
    (x (c .upper [dtCall .date "2024-01-01"]), d0),
    (c .least [ds ["P1M", "P28D"]], dtData .duration "P28D"),
    (c .greatest [ds ["P1M", "P28D"]], dtData .duration "P1M"),
    (x (c .least [ds ["P1M", "P30D"]]), d0),
    (c .greatest [ds ["P1M", "P30D", "P31D"]], dtData .duration "P31D"),
    (c .least [ds ["P1M", "P30D", "P27D"]], dtData .duration "P27D"),
    (c .least [ds ["P400Y", "P146097D"]], dtData .duration "P400Y"),
    (c .greatest [ds ["P146097D", "P400Y"]], dtData .duration "P146097D"),
    (x (c .least [ds ["P1M", "P30DT10H29M6S"]]), d0),
    (c .sort [ds ["P1M", "P32D", "P27D"]], dd ["P27D", "P1M", "P32D"]),
    (x (c .sort [ds ["P1M", "P30D"]]), d0),
    (x (c .sort [ds ["P1M", "P30DT10H29M6S"]]), d0),
    (c .sort [ds ["P400Y", "P146097D"]], dd ["P400Y", "P146097D"]),
    (c .sort [ds ["P1Y", "P364D", "P367D"], str "", str "desc"], dd ["P367D", "P1Y", "P364D"]),
    (c .sort [lst [dtCall .time "12:00:00.5Z", dtCall .time "12:00:00.05Z", dtCall .time "11:00:00-02:00"]],
      jl [dtData .time "12:00:00.05Z", dtData .time "12:00:00.5Z", dtData .time "13:00:00Z"]),
    (c .greatest [lst [dtCall .time "23:59:60Z", dtCall .time "23:59:59.9Z"]], dtData .time "23:59:60Z"),
    (c .least [lst [dtCall .datetime "2024-01-01T00:30:00+01:00", dtCall .datetime "2023-12-31T23:45:00Z"]],
      dtData .datetime "2023-12-31T23:30:00Z"),
    (c .sort [lst [dtCall .date "2024-03-01", dtCall .date "2024-02-29"]],
      jl [dtData .date "2024-02-29", dtData .date "2024-03-01"]),
    (x (c .least [lst [dtCall .date "2024-03-01", dtCall .time "12:00:00Z"]]), d0)]

set_option maxRecDepth 8192 in
theorem dtTextCases_checkable : ∀ c ∈ dtTextCases, (vetDoc c).1.CheckableA := by decide

theorem dt_text_verdict_exact : ∀ c ∈ dtTextCases, ∀ (m : Mode) (v : Verdict),
    vet m [] (vetDoc c).1 (vetDoc c).2 = v ↔ Vet m [] (vetDoc c).1 (vetDoc c).2 v :=
  fun c hc _ v => vet_iff (fun _ h => absurd h (List.not_mem_nil))
    (readR_checkableA (fun _ h => absurd h (List.not_mem_nil)) (dtTextCases_checkable c hc)) v

/-- Values of the four types alone and among others, for the `gens` rows
tg0 on: a value generates its canonical text as a JSON string, met with
its kind or a bound that admits it, as a default over the kind, and in a
map and a list; a value a bound refuses generates nothing. A bound and a
value of durations whose months differ stay out, since the kernel cannot
place them in the proof below: rows tb0 on hold them. -/
def dtGenVals : List Val :=
  let du := dtVal .duration
  let de (s : String) : Bound := dtEnd .duration s
  [dtVal .date "2024-02-29", dtVal .time "23:30:00Z", dtVal .datetime "2024-02-29T23:30:00Z",
    du "P1Y2M3DT4H5M6S", du "PT0S", .meet (dtVal .time "23:59:60Z") (.typedKind .time),
    .meet (.min (de "P1M")) (du "P1M1D"), .meet (.max (de "P30D")) (du "P31D"),
    .meet (.above (dtEnd .time "23:59:59.9Z")) (dtVal .time "23:59:60Z"),
    .meet (.beneath (dtEnd .datetime "2024-03-01T00:00:00Z")) (dtVal .datetime "2024-02-29T23:59:60Z"),
    .or [(1, du "PT1H"), (0, .typedKind .duration)],
    m [("a", dtVal .date "2024-01-01"), ("b", dtVal .datetime "2024-01-01T00:00:00Z")],
    lst [du "P1M", du "P30D"]]

set_option maxRecDepth 8192 in
theorem dtGenVals_checkable : ∀ v ∈ dtGenVals, (normalise v).Checkable := by decide

theorem dt_output_exact : ∀ v ∈ dtGenVals, ∀ (env : Env) (root j : Data),
    output v = some j ↔ Output env root v j :=
  fun v hv _ _ j => output_iff (dtGenVals_checkable v hv) j

/-- The terms of `duration`'s order, for the `verdict` rows tb0 on of the
bounds: its kind, a value, and bounds at P1M, P28D, P31D, P1Y, P146097D
and P400Y1M, closed and strict, a `neq`, two lower bounds kept beside
each other, a range whose ends are unplaced, and a range around P1M. -/
def durBoundVals : List Val :=
  let de (s : String) : Bound := dtEnd .duration s
  [.typedKind .duration, dtVal .duration "P1M", .min (de "P1M"), .above (de "P28D"),
    .max (de "P31D"), .beneath (de "P1M"), .min (de "P1Y"), .max (de "P1Y"),
    .min (de "P146097D"), .above (de "P146097D"), .min (de "P400Y1M"), .max (de "P400Y1M"),
    .neq [de "P400Y"], .meet (.min (de "P1M")) (.min (de "P30D")),
    .meet (.min (de "P1M")) (.max (de "P30D")), .meet (.above (de "P28D")) (.beneath (de "P31D"))]

/-- The durations that tell them apart: P1M beside P27D to P32D and its
mean length, P1Y beside P364D to P367D and P365DT12H, P400Y beside
P146097D, and P400Y1M beside P146125D to P146128D; and a string. -/
def durInstances : List Data :=
  ["P27D", "P28D", "P29D", "P30D", "P31D", "P32D", "P1M", "P1M1D", "P30DT10H29M6S", "P364D", "P365D",
    "P366D", "P367D", "P365DT12H", "P1Y", "P400Y", "P146097D", "P400Y1M", "P146125D", "P146126D",
    "P146127D", "P146128D"].map (dtData .duration) ++ [.str "P1M"]

theorem durBoundVals_checkable : ∀ v ∈ durBoundVals, v.Checkable := by decide

theorem durInstances_wellFormed : ∀ j ∈ durInstances, j.WellFormed := by decide

/-- Every such row is the definition's, as `verdict_exact` makes the first
fragment's. -/
theorem dur_bound_verdict_exact {v : Val} (hv : v ∈ durBoundVals) {j : Data}
    (hj : j ∈ durInstances) : check v j = true ↔ Instance Env.empty v j :=
  ⟨fun h => ⟨durInstances_wellFormed j hj, (check_iff (durBoundVals_checkable v hv) j).mp h⟩,
    fun h => (check_iff (durBoundVals_checkable v hv) j).mpr h.2⟩

/-- The terms of the orders of `date`, `time` and `datetime`, for the
`verdict` rows tm0 on of the bounds: each kind, bounds at a leap day, at
the second before a leap second, at the instant after one and at a
fraction, and a range whose ends cross. -/
def clockBoundVals : List Val :=
  [.typedKind .date, .typedKind .time, .typedKind .datetime, .min (dtEnd .date "2024-02-29"),
    .above (dtEnd .time "23:59:59Z"), .beneath (dtEnd .datetime "2024-03-01T00:00:00Z"),
    .max (dtEnd .time "12:00:00.5Z"), .meet (.min (dtEnd .date "2024-01-01")) (.max (dtEnd .date "2023-12-31"))]

/-- The values that tell them apart, and a string. -/
def clockInstances : List Data :=
  [dtData .date "2024-02-28", dtData .date "2024-02-29", dtData .date "2024-03-01",
    dtData .time "23:59:59.5Z", dtData .time "23:59:60Z", dtData .time "12:00:00.05Z",
    dtData .time "12:00:00.55Z", dtData .datetime "2024-02-29T23:59:60Z",
    dtData .datetime "2024-03-01T00:00:00Z", .str "2024-02-29"]

theorem clockBoundVals_checkable : ∀ v ∈ clockBoundVals, v.Checkable := by decide

theorem clockInstances_wellFormed : ∀ j ∈ clockInstances, j.WellFormed := by decide

theorem clock_bound_verdict_exact {v : Val} (hv : v ∈ clockBoundVals) {j : Data}
    (hj : j ∈ clockInstances) : check v j = true ↔ Instance Env.empty v j :=
  ⟨fun h => ⟨clockInstances_wellFormed j hj, (check_iff (clockBoundVals_checkable v hv) j).mp h⟩,
    fun h => (check_iff (clockBoundVals_checkable v hv) j).mpr h.2⟩

/-- The four kinds and their values met with the other kinds, and the
formats of their grammars, for the `verdict` rows tk0 on of the first
fragment: each kind a conflict with every other kind among them and
with `semver`, a value with a string that spells it and with a value of
another type, a bound of another type, and with itself, its kind and
`any`, which stand; then `format("date")`, `format("time")`,
`format("date-time")` and `format("duration")` against a string each
reads, one each refuses, and a value of its type, which is no text, as
it is to `len`, a string bound and `string & empty()`. -/
def dtMeetCases : List (Val × Data) :=
  let d0 : Data := .map []
  let ks : List ScalarType := [.date, .time, .datetime, .duration]
  let k (t : ScalarType) : Val := .typedKind t
  (ks.flatMap fun t => (ks.filter (· ≠ t)).map fun u => (x (.meet (k t) (k u)), d0)) ++
  [(x (.meet (k .date) (k .semver)), d0), (x (.meet (k .duration) .string), d0),
    (x (.meet (k .time) .number), d0),
    (x (.meet (dtCall .date "2024-01-01") (str "2024-01-01")), d0),
    (x (.meet (dtCall .time "12:00:00Z") (dtCall .datetime "2024-01-01T12:00:00Z")), d0),
    (x (.meet (dtCall .duration "PT1H") (.min (dtEnd .time "00:00:00Z"))), d0),
    (x (.meet (dtCall .duration "PT60M") (dtCall .duration "PT1H")), d0),
    (x (.meet (dtCall .duration "P1M") (dtCall .duration "P30D")), d0),
    (x (.meet (dtCall .duration "P400Y") (dtCall .duration "P146097D")), d0),
    (x (.meet (dtCall .time "00:30:00+01:00") (k .time)), d0), (x (.meet (k .datetime) .any), d0),
    (x (.meet (.min (dtEnd .duration "P1M")) (.max (dtEnd .duration "P30D"))), d0),
    (x (.meet (.above (dtEnd .duration "P1Y")) (.beneath (dtEnd .duration "P365DT12H"))), d0),
    (x (.meet (.min (dtEnd .duration "P1M")) (.max (dtEnd .duration "P31D"))), d0),
    (.format "date", .str "2024-02-29"), (.format "date", .str "2023-02-29"),
    (.format "date", dtData .date "2024-02-29"),
    (.format "time", .str "00:59:60+01:00"), (.format "time", .str "23:59:60+01:00"),
    (.format "date-time", .str "2024-01-01t00:00:00z"), (.format "date-time", .str "2024-01-01 00:00:00Z"),
    (.format "date-time", .str "0000-01-01T00:30:00+01:00"),
    (.format "duration", .str "p1y2m"), (.format "duration", .str "P1Y2D"),
    (.format "duration", dtData .duration "P1Y"), (.len (int 10), dtData .date "2024-01-01"),
    (.min (.str "P"), dtData .duration "P1D"), (.anyString, dtData .time "12:00:00Z")]

set_option maxRecDepth 8192 in
theorem dtMeetCases_checkable : ∀ c ∈ dtMeetCases, (vetDoc c).1.CheckableA := by decide

theorem dt_meet_verdict_exact : ∀ c ∈ dtMeetCases, ∀ (m : Mode) (v : Verdict),
    vet m [] (vetDoc c).1 (vetDoc c).2 = v ↔ Vet m [] (vetDoc c).1 (vetDoc c).2 v :=
  fun c hc _ v => vet_iff (fun _ h => absurd h (List.not_mem_nil))
    (readR_checkableA (fun _ h => absurd h (List.not_mem_nil)) (dtMeetCases_checkable c hc)) v

/-- The terms of `duration` the `subsumption` rows ts0 on compare: the
kind, bounds that the order places and that it does not, values, and
the bounds level with each other at P400Y and P146097D. -/
def durSubVals : List Val :=
  let de (s : String) : Bound := dtEnd .duration s
  [.typedKind .duration, .min (de "P1M"), .min (de "P30D"), .min (de "P28D"), .above (de "P28D"),
    .max (de "P31D"), dtVal .duration "P1M", dtVal .duration "P31D", .min (de "P146097D"),
    .min (de "P400Y")]

/-- The instances that may tell two of them apart. -/
def durSubInstances : List Data :=
  ["P27D", "P28D", "P29D", "P30D", "P31D", "P32D", "P1M", "P1M1D", "P400Y", "P146097D",
    "P146098D"].map (dtData .duration)

theorem durSubVals_checkable : ∀ v ∈ durSubVals, v.Checkable := by decide

theorem durSubInstances_wellFormed : ∀ j ∈ durSubInstances, j.WellFormed := by decide

theorem dur_subsume_rows_exact : ∀ g ∈ durSubVals, ∀ s ∈ durSubVals,
    ((leDecF .empty 64 s g).isSome = true → s ⊑[.empty] g) ∧
    (∀ j ∈ durSubInstances, check s j = true → check g j = false → ¬ s ⊑[.empty] g) := by
  intro g hg s hs
  exact ⟨leDecF_sound, fun j hj h1 h2 =>
    not_le_of_witness (durSubVals_checkable s hs) (durSubVals_checkable g hg)
      (durSubInstances_wellFormed j hj) h1 h2⟩
