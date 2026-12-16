import Oracle.ScalarTypes

/-! The oracle's cases: the identifiers, bytes and a kind's word where a
call takes a name, split out of `Oracle.lean` so that each area builds
on its own. -/

open Aontu
open Case

/-! ## Identifiers: `uuid`, `uri`, `ipv4`, `ipv6` and `email`

The rows of decision 154 of the design note's §7: each type's call, with
each canonical text and each refusal, the calls that read their values
as text or by their order, their order through the bounds, their output,
their meets with the other kinds and the formats of their grammars. -/

/-- The calls of the five types, for the `verdict` rows ic0 on of the
calls: a UUID in lower case; an IPv4 address with no leading zero; an
IPv6 address with no leading zero and in lower case, its longest run of
zero groups, the first of runs as long, written `::` and a lone zero
group not, and its last two groups a dotted quad where it is
IPv4-mapped and only there; a URI with its scheme and host in lower
case, a percent-encoded unreserved character decoded and every other
percent-encoding in upper case, an IPv6 host as `ipv6` writes it, and
the dot segments of a path that begins with `/` removed, a path with no
authority that would begin `//` begun `/.`, and nothing that depends on
the scheme; a mailbox with its domain in lower case, a quoted local part
written bare where it is a dot-string, and an address literal as `ipv4`
and `ipv6` write it; each type's refusals; and a value of another type,
a value of the type, a number, two arguments and none. -/
def identCallCases : List (Val × Data) :=
  let d0 : Data := .map []
  let ok (t : ScalarType) (s c : String) : Val × Data := (dtCall t s, dtData t c)
  let no (t : ScalarType) (s : String) : Val × Data := (x (dtCall t s), d0)
  [ok .uuid "123E4567-E89B-12D3-A456-426614174000" "123e4567-e89b-12d3-a456-426614174000",
    ok .uuid "FFFFFFFF-FFFF-FFFF-FFFF-FFFFFFFFFFFF" "ffffffff-ffff-ffff-ffff-ffffffffffff",
    (dtCall .uuid "123e4567-e89b-12d3-a456-426614174000", .str "123e4567-e89b-12d3-a456-426614174000"),
    no .uuid "123e4567e89b12d3a456426614174000", no .uuid "123e4567-e89b-12d3-a456-42661417400",
    no .uuid "{123e4567-e89b-12d3-a456-426614174000}", no .uuid "g23e4567-e89b-12d3-a456-426614174000",
    ok .ipv4 "192.0.2.1" "192.0.2.1", ok .ipv4 "0.0.0.0" "0.0.0.0", ok .ipv4 "255.255.255.255" "255.255.255.255",
    no .ipv4 "192.0.2.01", no .ipv4 "256.0.0.1", no .ipv4 "1.2.3", no .ipv4 "1.2.3.4.5", no .ipv4 " 1.2.3.4",
    ok .ipv6 "2001:0DB8:0000:0000:0000:0000:0000:0001" "2001:db8::1",
    ok .ipv6 "2001:db8:0:0:1:0:0:1" "2001:db8::1:0:0:1", ok .ipv6 "1:0:0:2:0:0:0:3" "1:0:0:2::3",
    ok .ipv6 "2001:db8:0:1:1:1:1:1" "2001:db8:0:1:1:1:1:1", ok .ipv6 "1:2:3:4:5:6:7::" "1:2:3:4:5:6:7:0",
    ok .ipv6 "::FFFF:C000:0201" "::ffff:192.0.2.1", ok .ipv6 "::ffff:192.0.2.1" "::ffff:192.0.2.1",
    ok .ipv6 "::192.0.2.1" "::c000:201", ok .ipv6 "0:0:0:0:0:0:0:0" "::", ok .ipv6 "::1" "::1",
    no .ipv6 "1:2:3:4:5:6:7:8:9", no .ipv6 "1::2::3", no .ipv6 "12345::", no .ipv6 "1:2:3:4:5:6:7",
    no .ipv6 "1:2:3:4:5:6:7:8::", no .ipv6 "::1.2.3.04",
    ok .uri "HTTP://Ex%2fAmple.COM%41/" "http://ex%2Fample.coma/",
    ok .uri "HTTP://Example.com/a/../%7euser" "http://example.com/~user",
    ok .uri "https://example.com/a/./b/../c" "https://example.com/a/c",
    ok .uri "https://example.com/a/%2E%2E/b" "https://example.com/b",
    ok .uri "http://[2001:DB8:0:0:0:0:0:1]:8080/" "http://[2001:db8::1]:8080/",
    ok .uri "http://User:Pass@Example.com:80/" "http://User:Pass@example.com:80/",
    ok .uri "https://example.com" "https://example.com", ok .uri "https://example.com:/" "https://example.com:/",
    ok .uri "x:/..//a" "x:/.//a", ok .uri "urn:a/../b" "urn:a/../b",
    ok .uri "mailto:Joe@Example.COM" "mailto:Joe@Example.COM",
    ok .uri "http://example.com/?Q=%7e#F%7E" "http://example.com/?Q=~#F~",
    ok .uri "http://[v1.FE]/" "http://[v1.fe]/",
    no .uri "example.com", no .uri "1http://x", no .uri "http://exa mple.com", no .uri "http://[::1",
    no .uri "http://x/%zz", no .uri "",
    ok .email "Joe@EXAMPLE.COM" "Joe@example.com", ok .email "\"joe.q\"@example.com" "joe.q@example.com",
    ok .email "\"j\\o\\\"e\"@example.com" "\"jo\\\"e\"@example.com",
    ok .email "\"joe q\"@example.com" "\"joe q\"@example.com", ok .email "\"\"@example.com" "\"\"@example.com",
    ok .email "joe@[ipv6:2001:DB8:0:0:0:0:0:1]" "joe@[IPv6:2001:db8::1]",
    ok .email "joe@[IPv6:1:2:3:4:5:6:1.2.3.4]" "joe@[IPv6:1:2:3:4:5:6:102:304]",
    ok .email "joe@[192.000.002.001]" "joe@[192.0.2.1]",
    no .email "joe", no .email "joe@", no .email "@example.com", no .email "a..b@example.com",
    no .email "joe@-example.com", no .email "joe@exa_mple.com", no .email "joe@[IPv6:1:2:3:4:5:6:7::]",
    no .email "joe@[256.0.0.1]", no .email "joe@[0001.2.3.4]",
    (x (.call (.typed .ipv6) [dtCall .ipv4 "192.0.2.1"]), d0),
    (.call (.typed .uri) [dtCall .uri "HTTP://X/"], dtData .uri "http://x/"),
    (x (.call (.typed .uuid) [int 1]), d0), (x (.call (.typed .email) [str "a@b.c", str "email"]), d0),
    (.call (.typed .ipv4) [], dtData .ipv4 "192.0.2.1")]

set_option maxRecDepth 8192 in
theorem identCallCases_checkable : ∀ c ∈ identCallCases, (vetDoc c).1.CheckableA := by decide

theorem ident_call_verdict_exact : ∀ c ∈ identCallCases, ∀ (m : Mode) (v : Verdict),
    vet m [] (vetDoc c).1 (vetDoc c).2 = v ↔ Vet m [] (vetDoc c).1 (vetDoc c).2 v :=
  fun c hc _ v => vet_iff (fun _ h => absurd h (List.not_mem_nil))
    (readR_checkableA (fun _ h => absurd h (List.not_mem_nil)) (identCallCases_checkable c hc)) v

/-- The calls that read values of the five types as text or by their
order, for the `verdict` rows ix0 on of the calls: `+` and `join` by the
canonical text, `upper` refusing a value; `least`, `greatest` and `sort`
by each type's order, an IPv4 and an IPv6 address by their numbers, a
UUID by its bits and a mailbox and a URI by code point, a tie in the
order written; and a list that mixes two types, or a type and a string,
refused. -/
def identTextCases : List (Val × Data) :=
  let d0 : Data := .map []
  let u9 := "9fffffff-ffff-ffff-ffff-ffffffffffff"
  let ua := "a0000000-0000-0000-0000-000000000000"
  [(c .plus [str "ip:", dtCall .ipv6 "2001:0DB8::0001"], .str "ip:2001:db8::1"),
    (c .plus [dtCall .uri "HTTP://X.COM/", str "#a"], .str "http://x.com/#a"),
    (c .join [lst [dtCall .uuid "123E4567-E89B-12D3-A456-426614174000", dtCall .ipv4 "10.0.0.1"], str " "],
      .str "123e4567-e89b-12d3-a456-426614174000 10.0.0.1"),
    (c .join [lst [dtCall .email "\"joe.q\"@EXAMPLE.COM"], str ","], .str "joe.q@example.com"),
    (x (c .upper [dtCall .uuid "123e4567-e89b-12d3-a456-426614174000"]), d0),
    (x (c .upper [dtCall .email "joe@example.com"]), d0),
    (c .least [lst [dtCall .ipv4 "10.0.0.1", dtCall .ipv4 "9.255.255.255"]], dtData .ipv4 "9.255.255.255"),
    (c .greatest [lst [dtCall .uuid u9, dtCall .uuid ua]], dtData .uuid ua),
    (c .sort [lst [dtCall .ipv6 "::10", dtCall .ipv6 "1::", dtCall .ipv6 "::9", dtCall .ipv6 "::ffff:255.255.255.255"]],
      jl [dtData .ipv6 "::9", dtData .ipv6 "::10", dtData .ipv6 "::ffff:255.255.255.255", dtData .ipv6 "1::"]),
    (c .least [lst [dtCall .email "b@x.org", dtCall .email "B@x.org", dtCall .email "a@x.org"]],
      dtData .email "B@x.org"),
    (c .sort [lst [dtCall .uri "http://b/a", dtCall .uri "HTTP://B/", dtCall .uri "http://b/"]],
      jl [dtData .uri "http://b/", dtData .uri "http://b/", dtData .uri "http://b/a"]),
    (c .sort [lst [dtCall .ipv4 "9.0.0.1", dtCall .ipv4 "10.0.0.1"], str "", str "desc"],
      jl [dtData .ipv4 "10.0.0.1", dtData .ipv4 "9.0.0.1"]),
    (c .least [m [("a", dtCall .ipv4 "10.0.0.10"), ("b", dtCall .ipv4 "10.0.0.2")]], dtData .ipv4 "10.0.0.2"),
    (x (c .least [lst [dtCall .ipv4 "10.0.0.1", dtCall .ipv6 "::1"]]), d0),
    (x (c .sort [lst [dtCall .uuid ua, str ua]]), d0)]

set_option maxRecDepth 8192 in
theorem identTextCases_checkable : ∀ c ∈ identTextCases, (vetDoc c).1.CheckableA := by decide

theorem ident_text_verdict_exact : ∀ c ∈ identTextCases, ∀ (m : Mode) (v : Verdict),
    vet m [] (vetDoc c).1 (vetDoc c).2 = v ↔ Vet m [] (vetDoc c).1 (vetDoc c).2 v :=
  fun c hc _ v => vet_iff (fun _ h => absurd h (List.not_mem_nil))
    (readR_checkableA (fun _ h => absurd h (List.not_mem_nil)) (identTextCases_checkable c hc)) v

/-- The terms of the five types' orders, for the `verdict` rows ib0 on
of the bounds: an IPv4 address's kind, a value and bounds at each end,
where the order is by number and not by text, a range with no address
inside it, which stands, and one whose ends cross; IPv6 bounds by
number, a UUID's by its bits, a URI's and a mailbox's by code point, a
capital below a small letter, and `neq`. -/
def identBoundVals : List Val :=
  let i4 (s : String) : Bound := dtEnd .ipv4 s
  [.typedKind .ipv4, dtVal .ipv4 "10.0.0.1", .min (i4 "10.0.0.1"), .above (i4 "9.255.255.255"),
    .beneath (i4 "10.0.0.2"), .meet (.above (i4 "10.0.0.1")) (.beneath (i4 "10.0.0.2")),
    .meet (.min (i4 "10.0.0.2")) (.max (i4 "10.0.0.1")), .max (dtEnd .ipv6 "::10"),
    .above (dtEnd .ipv6 "::ffff:255.255.255.255"), .min (dtEnd .uuid "a0000000-0000-0000-0000-000000000000"),
    .beneath (dtEnd .uri "http://b/"), .max (dtEnd .email "joe@example.com"),
    .neq [dtEnd .email "joe@example.com"]]

/-- The values that tell them apart, about each end, a string and a
number. -/
def identInstances : List Data :=
  [dtData .ipv4 "9.255.255.255", dtData .ipv4 "10.0.0.1", dtData .ipv4 "10.0.0.2", dtData .ipv4 "10.0.0.10",
    dtData .ipv6 "::9", dtData .ipv6 "::10", dtData .ipv6 "::ffff:255.255.255.255", dtData .ipv6 "1::",
    dtData .uuid "9fffffff-ffff-ffff-ffff-ffffffffffff", dtData .uuid "a0000000-0000-0000-0000-000000000000",
    dtData .uri "http://a/", dtData .uri "http://b/", dtData .uri "http://b/a",
    dtData .email "Joe@example.com", dtData .email "joe@example.com", dtData .email "zoe@example.com",
    .str "10.0.0.1", .integer 1]

theorem identBoundVals_checkable : ∀ v ∈ identBoundVals, v.Checkable := by decide

theorem identInstances_wellFormed : ∀ j ∈ identInstances, j.WellFormed := by decide

theorem ident_bound_verdict_exact {v : Val} (hv : v ∈ identBoundVals) {j : Data}
    (hj : j ∈ identInstances) : check v j = true ↔ Instance Env.empty v j :=
  ⟨fun h => ⟨identInstances_wellFormed j hj, (check_iff (identBoundVals_checkable v hv) j).mp h⟩,
    fun h => (check_iff (identBoundVals_checkable v hv) j).mpr h.2⟩

/-- The five kinds and `bytes` met with the other kinds, and the formats
of their grammars, for the `verdict` rows ik0 on of the first fragment:
each kind a conflict with every other among them, with `semver`, `date`,
`string`, a number, `path` and `map`; a kind with a string, a value with
a string that spells it, values of two types, among them an
IPv4-mapped IPv6 address and the IPv4 address it maps, and two values
of one type, which stand where their canonical texts are one; a bound
of another type; a range with no address inside it, which stands, and
ranges whose ends cross; `len` with `bytes`, which stands, and with a
value of it, which reads its bytes, and with a UUID, which has no size;
then each format of a grammar against a string it reads, one it
refuses, and a value, which is no text, as it is to `len`, a string
bound, `string` and `string & empty()`. -/
def identMeetCases : List (Val × Data) :=
  let d0 : Data := .map []
  let ks : List ScalarType := [.uuid, .uri, .ipv4, .ipv6, .email, .bytes]
  let k (t : ScalarType) : Val := .typedKind t
  let ua := "123e4567-e89b-12d3-a456-426614174000"
  (ks.flatMap fun t => (ks.filter (· ≠ t)).map fun u => (x (.meet (k t) (k u)), d0)) ++
  [(x (.meet (k .uuid) (k .semver)), d0), (x (.meet (k .ipv6) (k .date)), d0), (x (.meet (k .uri) .string), d0),
    (x (.meet (k .ipv4) .number), d0), (x (.meet (k .email) .pathKind), d0), (x (.meet (k .bytes) .mapKind), d0),
    (x (.meet (k .uri) (str "http://x/")), d0), (x (.meet (k .bytes) (str "aGk=")), d0),
    (x (.meet (k .bytes) (int 1)), d0), (x (.meet (dtCall .ipv4 "192.0.2.1") (str "192.0.2.1")), d0),
    (x (.meet (dtCall .ipv6 "::ffff:192.0.2.1") (dtCall .ipv4 "192.0.2.1")), d0),
    (x (.meet (dtCall .uri "mailto:a@b.c") (dtCall .email "a@b.c")), d0),
    (x (.meet (dtCall .ipv6 "::FFFF:C000:0201") (dtCall .ipv6 "::ffff:192.0.2.1")), d0),
    (x (.meet (dtCall .uuid "123E4567-E89B-12D3-A456-426614174000") (dtCall .uuid ua)), d0),
    (x (.meet (dtCall .email "joe@x.org") (dtCall .email "Joe@x.org")), d0),
    (x (.meet (k .email) (dtCall .email "a@b.c")), d0), (x (.meet (k .uri) .any), d0),
    (x (.meet (dtCall .ipv4 "10.0.0.1") (.min (dtEnd .ipv6 "::1"))), d0),
    (x (.meet (.above (dtEnd .ipv4 "10.0.0.1")) (.beneath (dtEnd .ipv4 "10.0.0.2"))), d0),
    (x (.meet (.min (dtEnd .ipv4 "10.0.0.2")) (.max (dtEnd .ipv4 "10.0.0.1"))), d0),
    (x (.meet (.min (dtEnd .uuid "a0000000-0000-0000-0000-000000000000"))
      (.max (dtEnd .uuid "9fffffff-ffff-ffff-ffff-ffffffffffff"))), d0),
    (x (.meet (dtCall .uuid ua) (.len (int 36))), d0), (x (.meet (k .uuid) (.len (int 36))), d0),
    (.format "uuid", .str "123E4567-E89B-12D3-A456-426614174000"),
    (.format "uuid", .str "123e4567e89b12d3a456426614174000"), (.format "uuid", dtData .uuid ua),
    (.format "uri", .str "http://x/a?b#c"), (.format "uri", .str "x"),
    (.format "ipv4", .str "192.0.2.1"), (.format "ipv4", .str "192.0.2.01"),
    (.format "ipv6", .str "::ffff:192.0.2.1"), (.format "ipv6", .str "::1.2.3.04"),
    (.format "email", .str "\"joe q\"@example.com"), (.format "email", .str "joe@[IPv6:1:2:3:4:5:6:7::]"),
    (.format "email", dtData .email "joe@example.com"),
    (.len (int 9), dtData .ipv4 "10.0.0.1"), (.min (.str "a"), dtData .email "a@b.c"),
    (.anyString, dtData .uri "http://x/"), (.string, dtData .ipv6 "::1")]

set_option maxRecDepth 8192 in
theorem identMeetCases_checkable : ∀ c ∈ identMeetCases, (vetDoc c).1.CheckableA := by decide

theorem ident_meet_verdict_exact : ∀ c ∈ identMeetCases, ∀ (m : Mode) (v : Verdict),
    vet m [] (vetDoc c).1 (vetDoc c).2 = v ↔ Vet m [] (vetDoc c).1 (vetDoc c).2 v :=
  fun c hc _ v => vet_iff (fun _ h => absurd h (List.not_mem_nil))
    (readR_checkableA (fun _ h => absurd h (List.not_mem_nil)) (identMeetCases_checkable c hc)) v

/-- Values of the five types and of `bytes` alone and among others, for
the `gens` rows ig0 on: a value generates its canonical text as a JSON
string, met with its kind, a bound or a `len` that admits it, as a
default over the kind, and in a map and a list; a value a bound refuses
generates nothing. Then each canonical text the calls of rows ic0 and
bc0 on make that no row before holds alone: the call rows meet a call
with the value it makes, so these rows, a value generating its own
text, pin each text to the definition's. -/
def identGenVals : List Val :=
  [dtVal .uuid "123e4567-e89b-12d3-a456-426614174000", dtVal .ipv6 "::ffff:192.0.2.1",
    dtVal .uri "http://[2001:db8::1]:8080/", dtVal .email "\"joe q\"@example.com", dtVal .bytes "aGk=",
    dtVal .bytes "", .meet (dtVal .ipv4 "10.0.0.2") (.typedKind .ipv4),
    .meet (.min (dtEnd .ipv4 "10.0.0.1")) (dtVal .ipv4 "10.0.0.10"),
    .meet (.min (dtEnd .ipv4 "10.0.0.2")) (dtVal .ipv4 "10.0.0.1"),
    .meet (dtVal .bytes "aGVsbG8=") (.len (int 5)),
    .or [(1, dtVal .email "joe@example.com"), (0, .typedKind .email)],
    m [("a", dtVal .uri "urn:a/../b"), ("b", dtVal .bytes "/w==")], lst [dtVal .bytes "AA==", dtVal .bytes "AAA="]] ++
  ["ffffffff-ffff-ffff-ffff-ffffffffffff"].map (dtVal .uuid) ++
  ["192.0.2.1", "0.0.0.0", "255.255.255.255"].map (dtVal .ipv4) ++
  ["2001:db8::1", "2001:db8::1:0:0:1", "1:0:0:2::3", "2001:db8:0:1:1:1:1:1", "1:2:3:4:5:6:7:0", "::c000:201", "::",
    "::1"].map (dtVal .ipv6) ++
  ["http://ex%2Fample.coma/", "http://example.com/~user", "https://example.com/a/c", "https://example.com/b",
    "http://User:Pass@example.com:80/", "https://example.com", "https://example.com:/", "x:/.//a", "urn:a/../b",
    "mailto:Joe@Example.COM", "http://example.com/?Q=~#F~", "http://[v1.fe]/", "http://x/"].map (dtVal .uri) ++
  ["Joe@example.com", "joe.q@example.com", "\"jo\\\"e\"@example.com", "\"\"@example.com", "joe@[IPv6:2001:db8::1]",
    "joe@[IPv6:1:2:3:4:5:6:102:304]", "joe@[192.0.2.1]"].map (dtVal .email) ++
  ["aGVsbG8=", "+/8=", "/w==", "AAA=", "aA=="].map (dtVal .bytes)

set_option maxRecDepth 8192 in
theorem identGenVals_checkable : ∀ v ∈ identGenVals, (normalise v).Checkable := by decide

theorem ident_output_exact : ∀ v ∈ identGenVals, ∀ (env : Env) (root j : Data),
    output v = some j ↔ Output env root v j :=
  fun v hv _ _ j => output_iff (identGenVals_checkable v hv) j

/-- The terms the `subsumption` rows is0 on compare: an IPv4 address's
kind, a value and lower bounds; `bytes`, a value of it, `len` at its
size and at its text's length, the kind met with a `len`, and a lower
bound; a value of `semver` and of `date`, which have no size; and
`string` and `any` beside them. -/
def identSubVals : List Val :=
  [.typedKind .ipv4, dtVal .ipv4 "10.0.0.1", .min (dtEnd .ipv4 "10.0.0.1"), .min (dtEnd .ipv4 "9.0.0.1"),
    .typedKind .bytes, dtVal .bytes "aGVsbG8=", .len (int 5), .len (int 8),
    .meet (.typedKind .bytes) (.len (int 2)), .min (dtEnd .bytes "AA=="), dtVal .semver "1.2.3",
    dtVal .date "2024-01-01", .string, .any]

/-- The instances that may tell two of them apart. -/
def identSubInstances : List Data :=
  [dtData .ipv4 "9.0.0.1", dtData .ipv4 "9.255.255.255", dtData .ipv4 "10.0.0.1", dtData .ipv4 "10.0.0.2",
    dtData .bytes "aGVsbG8=", dtData .bytes "", dtData .bytes "AA==", dtData .bytes "/w==", dtData .bytes "aGk=",
    dtData .semver "1.2.3", dtData .date "2024-01-01", .str "hello", .str "ab"]

theorem identSubVals_checkable : ∀ v ∈ identSubVals, v.Checkable := by decide

theorem identSubInstances_wellFormed : ∀ j ∈ identSubInstances, j.WellFormed := by decide

theorem ident_subsume_rows_exact : ∀ g ∈ identSubVals, ∀ s ∈ identSubVals,
    ((leDecF .empty 64 s g).isSome = true → s ⊑[.empty] g) ∧
    (∀ j ∈ identSubInstances, check s j = true → check g j = false → ¬ s ⊑[.empty] g) := by
  intro g hg s hs
  exact ⟨leDecF_sound, fun j hj h1 h2 =>
    not_le_of_witness (identSubVals_checkable s hs) (identSubVals_checkable g hg)
      (identSubInstances_wellFormed j hj) h1 h2⟩

/-! ## Bytes

The rows of decision 155 of the design note's §7: the call `bytes`, its
second argument naming one of three encodings, the calls that read its
values, and its order. -/

/-- A scalar type's call on a text and the name of the encoding it reads
it by. -/
def dtCall2 (t : ScalarType) (s n : String) : Val := .call (.typed t) [.lit (.str s), .lit (.str n)]

/-- The calls of `bytes`, for the `verdict` rows bc0 on of the calls:
padded base64 by default; hex in either case, base64url without padding
and base64 where a second argument names it, each written in base64 with
its padding; bytes that are no UTF-8 and the empty value in each
encoding; texts each encoding refuses; a name that is no encoding,
refused before the text is read and beside a value of the type too; a
value of the type with a name, itself; a number, a kind and a value of
another type as the argument or the name, a lone default read by value,
a name a call computes, three arguments and none; and `semver`, which
takes no second argument. -/
def bytesCallCases : List (Val × Data) :=
  let d0 : Data := .map []
  let b (s : String) : Data := dtData .bytes s
  let no (s : String) : Val × Data := (x (dtCall .bytes s), d0)
  let no2 (s n : String) : Val × Data := (x (dtCall2 .bytes s n), d0)
  let bc (args : List Val) : Val := .call (.typed .bytes) args
  [(dtCall .bytes "aGVsbG8=", b "aGVsbG8="), (dtCall2 .bytes "68656c6c6f" "hex", b "aGVsbG8="),
    (dtCall2 .bytes "68656C6c6F" "hex", b "aGVsbG8="), (dtCall2 .bytes "aGVsbG8" "base64url", b "aGVsbG8="),
    (dtCall2 .bytes "aGVsbG8=" "base64", b "aGVsbG8="), (dtCall2 .bytes "-_8" "base64url", b "+/8="),
    (dtCall2 .bytes "ff" "hex", b "/w=="), (dtCall2 .bytes "0000" "hex", b "AAA="),
    (dtCall .bytes "", b ""), (dtCall2 .bytes "" "hex", b ""), (dtCall2 .bytes "" "base64url", b ""),
    (dtCall .bytes "aGVsbG8=", .str "aGVsbG8="),
    no "aGk", no "aG==", no "aGl=", no "aGk =", no "-_8=", no "aGk=aGk=", no2 "aGk=" "base64url",
    no2 "+/8" "base64url", no2 "abc" "hex", no2 "0x00" "hex", no2 "zz" "hex",
    no2 "aGk=" "base32", no2 "aGk=" "HEX", no2 "aGk=" "", no2 "not base64" "base32",
    (x (bc [dtCall .bytes "aGk=", str "base32"]), d0),
    (bc [dtCall2 .bytes "ff" "hex", str "base64url"], b "/w=="),
    (x (bc [str "aGk=", int 1]), d0), (x (bc [str "aGk=", .string]), d0),
    (x (bc [int 1]), d0), (x (bc [.lit (.bool true)]), d0), (x (bc [dtCall .semver "1.2.3"]), d0),
    (x (bc [.typedKind .bytes]), d0), (x (bc [.string]), d0),
    (x (bc [str "aGk=", str "hex", str "base64"]), d0),
    (bc [], b "aGk="), (bc [.pref 1 (str "aGk=")], b "aGk="), (bc [str "6869", .pref 1 (str "hex")], b "aGk="),
    (bc [c .encode [str "hi", str "hex"], str "hex"], b "aGk="),
    (bc [str "68", c .plus [str "he", str "x"]], b "aA=="),
    (x (.call (.typed .semver) [str "1.2.3", str "semver"]), d0)]

set_option maxRecDepth 8192 in
theorem bytesCallCases_checkable : ∀ c ∈ bytesCallCases, (vetDoc c).1.CheckableA := by decide

theorem bytes_call_verdict_exact : ∀ c ∈ bytesCallCases, ∀ (m : Mode) (v : Verdict),
    vet m [] (vetDoc c).1 (vetDoc c).2 = v ↔ Vet m [] (vetDoc c).1 (vetDoc c).2 v :=
  fun c hc _ v => vet_iff (fun _ h => absurd h (List.not_mem_nil))
    (readR_checkableA (fun _ h => absurd h (List.not_mem_nil)) (bytesCallCases_checkable c hc)) v

/-- The calls that read values of `bytes`, for the `verdict` rows bx0 on
of the calls: `encode` writing a value's bytes in each encoding, and
refusing a name that is no encoding, a value of another type and the
kind; `decode`, which reads text, refusing a value; `+` and `join` by
the canonical text, base64 with its padding, and `upper` refusing a
value; and `least`, `greatest` and `sort` byte by byte, unsigned, a
sequence below a longer one it begins and the empty one least, two
spellings of one value a tie in the order written, and a list that
mixes a value with a string or a number refused. -/
def bytesTextCases : List (Val × Data) :=
  let d0 : Data := .map []
  let b (s : String) : Data := dtData .bytes s
  let bs (xs : List String) : Val := lst (xs.map (dtCall .bytes))
  [(c .encode [dtCall .bytes "aGVsbG8=", str "hex"], .str "68656c6c6f"),
    (c .encode [dtCall2 .bytes "fbff" "hex", str "base64url"], .str "-_8"),
    (c .encode [dtCall2 .bytes "6869" "hex", str "base64"], .str "aGk="),
    (c .encode [dtCall2 .bytes "ff" "hex", str "hex"], .str "ff"), (c .encode [dtCall .bytes "", str "hex"], .str ""),
    (x (c .encode [dtCall .bytes "aGk=", str "base32"]), d0), (x (c .decode [dtCall .bytes "aGk=", str "base64"]), d0),
    (x (c .encode [dtCall .semver "1.2.3", str "hex"]), d0), (x (c .encode [.typedKind .bytes, str "hex"]), d0),
    (c .decode [c .encode [dtCall .bytes "aGk=", str "hex"], str "hex"], .str "hi"),
    (c .plus [str "data:;base64,", dtCall .bytes "aGk="], .str "data:;base64,aGk="),
    (c .plus [dtCall .bytes "aGk=", dtCall .bytes "aGk="], .str "aGk=aGk="),
    (c .join [lst [dtCall2 .bytes "ff" "hex", dtCall .bytes ""], str ","], .str "/w==,"),
    (x (c .upper [dtCall .bytes "aGk="]), d0),
    (c .least [bs ["/w==", "AA=="]], b "AA=="), (c .greatest [lst [dtCall2 .bytes "ff" "hex", dtCall .bytes "AAA="]], b "/w=="),
    (c .sort [bs ["aGk=", "/w==", "AAA=", "", "AA=="]], jl [b "", b "AA==", b "AAA=", b "aGk=", b "/w=="]),
    (c .sort [lst [dtCall2 .bytes "6869" "hex", dtCall .bytes "aGk="]], jl [b "aGk=", b "aGk="]),
    (c .sort [bs ["AA==", "/w=="], str "", str "desc"], jl [b "/w==", b "AA=="]),
    (x (c .sort [lst [dtCall .bytes "AA==", str "AA=="]]), d0), (x (c .least [lst [dtCall .bytes "AA==", int 1]]), d0)]

set_option maxRecDepth 8192 in
theorem bytesTextCases_checkable : ∀ c ∈ bytesTextCases, (vetDoc c).1.CheckableA := by decide

theorem bytes_text_verdict_exact : ∀ c ∈ bytesTextCases, ∀ (m : Mode) (v : Verdict),
    vet m [] (vetDoc c).1 (vetDoc c).2 = v ↔ Vet m [] (vetDoc c).1 (vetDoc c).2 v :=
  fun c hc _ v => vet_iff (fun _ h => absurd h (List.not_mem_nil))
    (readR_checkableA (fun _ h => absurd h (List.not_mem_nil)) (bytesTextCases_checkable c hc)) v

/-- The terms of `bytes`' order, for the `verdict` rows bb0 on of the
bounds: its kind, a value, and bounds at the empty value, at a zero
byte, at two and at a byte of all ones, each strict and closed, so that
a byte above `0x7f` stands above one below it though its text sorts
lower, and a sequence above every one it begins; a range, a range whose
ends cross, `neq`, and `len` alone and met with the kind, which counts
bytes. -/
def bytesBoundVals : List Val :=
  let be (s : String) : Bound := dtEnd .bytes s
  [.typedKind .bytes, dtVal .bytes "aGk=", .min (be "AA=="), .above (be ""), .max (be "AA=="),
    .beneath (be "AAA="), .neq [be "aGk="], .above (be "/w=="), .meet (.min (be "AA==")) (.max (be "aGk=")),
    .meet (.min (be "/w==")) (.max (be "AA==")), .len (int 2), .meet (.typedKind .bytes) (.len (int 1))]

/-- The values that tell them apart, a string and a number. -/
def bytesInstances : List Data :=
  ["", "AA==", "AAA=", "AAAA", "aGk=", "/w==", "//8="].map (dtData .bytes) ++ [.str "aGk=", .integer 1]

theorem bytesBoundVals_checkable : ∀ v ∈ bytesBoundVals, v.Checkable := by decide

theorem bytesInstances_wellFormed : ∀ j ∈ bytesInstances, j.WellFormed := by decide

theorem bytes_bound_verdict_exact {v : Val} (hv : v ∈ bytesBoundVals) {j : Data}
    (hj : j ∈ bytesInstances) : check v j = true ↔ Instance Env.empty v j :=
  ⟨fun h => ⟨bytesInstances_wellFormed j hj, (check_iff (bytesBoundVals_checkable v hv) j).mp h⟩,
    fun h => (check_iff (bytesBoundVals_checkable v hv) j).mpr h.2⟩

/-- `bytes` and its values met with the other kinds and with `len`, and
the formats of its encodings, for the `verdict` rows bk0 on of the first
fragment: three spellings of one value, which stand, and two values,
one a prefix of the other, which conflict; the kind with the empty
value; a value with `len` at its count of bytes and at its text's
length, the empty one with `len(0)`, and the kind with `len` either side
of it, which stands; `bytes("")` with `string & empty()`; each format of
an encoding against a string it reads and one it refuses, and a value,
which is no text. -/
def bytesMeetCases : List (Val × Data) :=
  let d0 : Data := .map []
  let k : Val := .typedKind .bytes
  [(x (.meet (dtCall2 .bytes "6869" "hex") (dtCall .bytes "aGk=")), d0),
    (x (.meet (dtCall2 .bytes "aGk" "base64url") (dtCall2 .bytes "6869" "hex")), d0),
    (x (.meet (dtCall .bytes "aGk=") (dtCall .bytes "aGc=")), d0),
    (x (.meet (dtCall .bytes "AA==") (dtCall .bytes "AAA=")), d0),
    (x (.meet k (dtCall .bytes "")), d0), (x (.meet k (.len (int 3))), d0), (x (.meet (.len (int 3)) k), d0),
    (x (.meet (dtCall .bytes "aGVsbG8=") (.len (int 5))), d0),
    (x (.meet (dtCall .bytes "aGVsbG8=") (.len (int 8))), d0),
    (x (.meet (dtCall .bytes "") (.len (int 0))), d0), (x (.meet (dtCall .bytes "") .anyString), d0),
    (x (.meet (.min (dtEnd .bytes "AA==")) (.min (.str "a"))), d0),
    (.format "base64", .str "aGk="), (.format "base64", .str "aGk"), (.format "base64url", .str "-_8"),
    (.format "base64url", .str "+/8="), (.format "hex", .str "68656C6c6F"), (.format "hex", .str "abc"),
    (.format "hex", dtData .bytes "aGk="), (.len (int 5), dtData .bytes "aGVsbG8="),
    (.len (int 8), dtData .bytes "aGVsbG8="), (.string, dtData .bytes "aGk=")]

set_option maxRecDepth 8192 in
theorem bytesMeetCases_checkable : ∀ c ∈ bytesMeetCases, (vetDoc c).1.CheckableA := by decide

theorem bytes_meet_verdict_exact : ∀ c ∈ bytesMeetCases, ∀ (m : Mode) (v : Verdict),
    vet m [] (vetDoc c).1 (vetDoc c).2 = v ↔ Vet m [] (vetDoc c).1 (vetDoc c).2 v :=
  fun c hc _ v => vet_iff (fun _ h => absurd h (List.not_mem_nil))
    (readR_checkableA (fun _ h => absurd h (List.not_mem_nil)) (bytesMeetCases_checkable c hc)) v

/-! ## A kind where a call takes a name

The rows of decision 156 of the design note's §7: a kind's word read
where a call takes a name is the kind, and refused there; the name is
written in quotes. -/

/-- Each new kind where a call takes a name, for the `verdict` rows nk0
on of the calls: `at`'s key, `pick`'s and `sort`'s key and `inverse`'s
relation with every one of the six, and the convention of `esc`, `usc`
and an `emit` template with `uri`, written bare and as the call that
makes the kind; and beside them the same calls with the word in quotes,
which read it as a name. -/
def nameKindCases : List (Val × Data) :=
  let d0 : Data := .map []
  let ks : List ScalarType := [.uuid, .uri, .ipv4, .ipv6, .email, .bytes]
  let tpl (e : Val) : Val :=
    c .emit [lst [m [("p", str "x y")]],
      m [("match", m []), ("esc", e), ("replace", m [("P", .path [.node, .key "p"])]), ("body", lst [str "P"])]]
  (ks.map fun t => (x (c .at [m [(t.name, int 1)], .typedKind t]), d0)) ++
  (ks.map fun t => (x (c .pick [lst [m [(t.name, int 1)]], .typedKind t]), d0)) ++
  (ks.map fun t => (x (c .sort [lst [m [(t.name, int 2)], m [(t.name, int 1)]], .typedKind t]), d0)) ++
  (ks.map fun t => (x (c .inverse [.typedKind t]), d0)) ++
  [(x (c .esc [str "a b", .typedKind .uri]), d0), (x (c .usc [str "a%20b", .typedKind .uri]), d0),
    (x (c .esc [str "a b", .call (.typed .uri) []]), d0), (x (c .at [m [("uri", int 1)], .call (.typed .uri) []]), d0),
    (c .at [m [("uri", int 1)], str "uri"], .integer 1), (c .pick [lst [m [("ipv4", int 1)]], str "ipv4"], jl [.integer 1]),
    (c .sort [lst [m [("email", int 2)], m [("email", int 1)]], str "email"],
      jl [jm [("email", .integer 1)], jm [("email", .integer 2)]]),
    (x (tpl (.typedKind .uri)), d0), (x (tpl (.call (.typed .uri) [])), d0),
    (c .esc [str "a b", str "uri"], .str "a%20b"), (c .usc [str "a%20b", str "uri"], .str "a b"),
    (tpl (str "uri"), jl [js "x%20y"])]

set_option maxRecDepth 8192 in
theorem nameKindCases_checkable : ∀ c ∈ nameKindCases, (vetDoc c).1.CheckableA := by decide

theorem name_kind_verdict_exact : ∀ c ∈ nameKindCases, ∀ (m : Mode) (v : Verdict),
    vet m [] (vetDoc c).1 (vetDoc c).2 = v ↔ Vet m [] (vetDoc c).1 (vetDoc c).2 v :=
  fun c hc _ v => vet_iff (fun _ h => absurd h (List.not_mem_nil))
    (readR_checkableA (fun _ h => absurd h (List.not_mem_nil)) (nameKindCases_checkable c hc)) v
