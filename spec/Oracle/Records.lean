import Oracle.Base

/-! The oracle's cases for the records two riders leave on one value. -/

open Aontu
open Case

/-- One record of a union as canon writes it: each key with its value's
text. -/
def layerText (l : List (String × String)) : String :=
  "{" ++ ",".intercalate (l.map fun e => jsonText e.1 ++ ":" ++ e.2) ++ "}"

/-- The canon of a scalar or a kind, the values these cases annotate:
a string as JSON writes it, an integer's digits, `true`, `false`,
`null`, and a kind by its word, `string & empty()` with no space. None
for any other term, whose canon these rows don't state. -/
def coreCanon : Val → Option String
  | .lit s => s.data.canon?
  | .integer => some "integer"
  | .number => some "number"
  | .string => some "string"
  | .anyString => some "string&empty()"
  | .boolean => some "boolean"
  | _ => none

/-- A union as the records canon writes it in, each value as its canon
text. None where a value has no canon text the definition states. -/
def layersText (u : List (String × List Data)) : Option (List (List (String × String))) := do
  let texts ← u.mapM fun p => do pure (p.1, ← p.2.mapM Data.canon?)
  pure (Record.layers texts)

/-- A value in normal form as canon writes it with the records it
carries (`Val.recordOf`): the value, then a `deprecate` call around it
for each layer of the union of its `deprecate` records, the first
innermost, and `meta` outermost with a record to each layer of the
union of its own (`Record.layers`). A value under no `deprecate` writes
none, one whose `deprecate` records hold nothing writes the call alone,
and a `meta` whose union is empty writes none. -/
def recordCanon (t : Val) : Option String := do
  let core ← coreCanon t.unride
  let dl ← layersText (t.recordOf .deprecate)
  let d := if (t.riderRecords .deprecate).isEmpty then core
    else if dl.isEmpty then "deprecate(" ++ core ++ ")"
    else dl.foldl (fun acc l => "deprecate(" ++ acc ++ "," ++ layerText l ++ ")") core
  let ms ← layersText (t.recordOf .metadata)
  pure (if ms.isEmpty then d else "meta(" ++ ",".intercalate (d :: ms.map layerText) ++ ")")

/-- A document's normal form before any data, as a path and a call have
read it. -/
def schemaNormal (S : Val) : Val :=
  let L := Decls.loaded [] S
  let PD := L.1.preparedD L.2 (.map [])
  let WD := PD.1.withPaths PD.2 (.map [])
  (normaliseD WD.1 (WD.1.readJ WD.2 (.map []))).staged WD.1

/-- The canon of a document whose members are scalars and kinds under
their records. -/
def recordDocCanon (S : Val) : Option String :=
  match schemaNormal S with
  | .map fs none _ => do
    let ms ← fs.mapM fun f => do pure (jsonText f.1 ++ ":" ++ (← recordCanon f.2.2))
    pure ("{" ++ ",".intercalate ms ++ "}")
  | _ => none

/-- Rule 052, ruling 100: two records that reach one value meet as their
union. Two keys and one key with two values, in either order; the same
record twice; a call inside a call; three records, one with two keys; a
record of no key, which is no record; a `deprecate` inside a `meta` and
outside one, and one of no key, which still shows; two `deprecate`
records, a call to each layer, with one key and with two; a record met
with a plain value and with a kind; a record a path copies, which rides
the copy; and values of other kinds under one key, in the order of
their text: integers, where `10` comes before `2`, a boolean, `null`,
strings that differ in case and one JSON escapes, a list and a map.
Then the two texts: the strings `"q` and `Z`, and a line break and `A`,
which a `deprecate` record orders as the strings they are and a `meta`
record by their canon text, the other way round; a `deprecate` record
written with a key it doesn't hold and a value that is no string, both
dropped, alone and beside its three keys; and values that are no
integer under their records: a string, one with a line break, `true`,
`null`, `string` and `string & empty()`. -/
def recordCases : List Val :=
  let mta (v : Val) (r : Record) : Val := .ride .metadata v r
  let dpr (v : Val) (r : Record) : Val := .ride .deprecate v r
  let ttl (s : String) : Record := [("title", .str s)]
  let one : Val := int 1
  let a (v : Val) : Val := m [("a", v)]
  [a (.meet (mta .number (ttl "a")) (mta one [("description", .str "d")])),
    a (.meet (mta .number (ttl "b")) (mta one (ttl "a"))),
    a (.meet (mta one (ttl "a")) (mta .number (ttl "b"))),
    a (.meet (mta one (ttl "a")) (mta one (ttl "a"))),
    a (mta (mta one (ttl "a")) [("description", .str "d")]),
    a (.meet (.meet (mta one (ttl "c")) (mta one [("title", .str "a"), ("description", .str "x")]))
      (mta one (ttl "b"))),
    a (mta one []),
    a (mta (dpr one [("msg", .str "m")]) (ttl "t")),
    a (dpr (mta one (ttl "t")) [("msg", .str "m")]),
    a (.meet (dpr .number []) one),
    a (.meet (dpr one [("msg", .str "b")]) (dpr .number [("msg", .str "a")])),
    a (.meet (dpr one [("msg", .str "b"), ("since", .str "1")]) (dpr .number [("msg", .str "a")])),
    a (.meet (mta .number (ttl "n")) one),
    a (.meet one (mta .number (ttl "n"))),
    a (.meet (mta .integer (ttl "i")) (mta .number (ttl "n"))),
    m [("p", mta .number (ttl "n")), ("q", .meet (p ["p"]) (int 9))],
    m [("p", mta .number (ttl "n")), ("q", .meet (mta (p ["p"]) (ttl "m")) (int 9))],
    a (.meet (mta .number [("n", .integer 2)]) (mta one [("n", .integer 10), ("ok", .bool true)])),
    a (.meet (mta one [("n", .null)]) (.meet (mta one [("n", .bool false)]) (mta one [("n", .integer 0)]))),
    a (.meet (mta one (ttl "b")) (.meet (mta one (ttl "B")) (mta one (ttl "a b")))),
    a (.meet (mta one [("t", .str "\"q")]) (mta one [("t", .str "p")])),
    a (.meet (mta one [("n", .list [.integer 2, .integer 1])]) (mta one [("n", .integer 3)])),
    a (.meet (mta one [("n", .map [("b", .integer 1), ("a", .integer 2)])]) (mta one [("n", .str "x")])),
    a (.meet (dpr one [("msg", .str "\"q")]) (dpr .number [("msg", .str "Z")])),
    a (.meet (mta one [("t", .str "\"q")]) (mta .number [("t", .str "Z")])),
    a (.meet (dpr one [("msg", .str "\n")]) (dpr one [("msg", .str "A")])),
    a (.meet (mta one [("t", .str "\n")]) (mta one [("t", .str "A")])),
    a (dpr one [("since", .integer 2), ("extra", .str "e")]),
    a (dpr one [("use", .str "b"), ("msg", .str "m"), ("extra", .str "e"), ("since", .str "1")]),
    a (.meet (mta (str "s") (ttl "x")) (mta .string (ttl "y"))),
    a (mta (str "\n") (ttl "x")),
    a (mta (.lit (.bool true)) (ttl "x")),
    a (mta (.lit .null) (ttl "x")),
    a (mta .string (ttl "x")),
    a (mta .anyString (ttl "x"))]

/-- The `canon` rows of the records riders leave: each case as a
document, with the canon both engines must write for it. -/
def recordRows (tag : String) (cases : List Val) : IO Unit := do
  let mut i := 0
  for c in cases do
    let some src := c.cell | throw (IO.userError "a document of the records has no text")
    let some canon := recordDocCanon c | throw (IO.userError "a document of the records has no canon")
    IO.println (tag ++ toString i ++ "\tcanon\t" ++ (src.drop 1).dropRight 1 ++ "\t" ++ canon.replace "\\" "\\\\")
    i := i + 1
