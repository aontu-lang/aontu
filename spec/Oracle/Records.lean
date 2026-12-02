import Oracle.Base

/-! The oracle's cases for the records two riders leave on one value. -/

open Aontu
open Case

/-- One record of a union as canon writes it: each key with its value's
text. -/
def layerText (l : List (String × String)) : String :=
  "{" ++ ",".intercalate (l.map fun e => jsonText e.1 ++ ":" ++ e.2) ++ "}"

/-- A value in normal form as canon writes it with the records it
carries: the value, then a `deprecate` call around it for each layer of
the union of its `deprecate` records, the first innermost, and `meta`
outermost with a record to each layer of the union of its own
(`Record.layers`). A value under no `deprecate` writes none, one whose
`deprecate` records hold no key writes the call alone, and a `meta`
whose union is empty writes none. -/
def recordCanon (t : Val) : Option String := do
  let core ← t.unride.src
  let ds := t.riderRecords .deprecate
  let dl := Record.layers (Record.unionTexts Data.canonText ds)
  let d := if ds.isEmpty then core
    else if dl.isEmpty then "deprecate(" ++ core ++ ")"
    else dl.foldl (fun acc l => "deprecate(" ++ acc ++ "," ++ layerText l ++ ")") core
  let ms := Record.layers (Record.unionTexts Data.canonText (t.riderRecords .metadata))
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
strings that differ in case and one JSON escapes, a list and a map. -/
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
    a (.meet (mta one [("n", .map [("b", .integer 1), ("a", .integer 2)])]) (mta one [("n", .str "x")]))]

/-- The `canon` rows of the records riders leave: each case as a
document, with the canon both engines must write for it. -/
def recordRows (tag : String) (cases : List Val) : IO Unit := do
  let mut i := 0
  for c in cases do
    let some src := c.cell | throw (IO.userError "a document of the records has no text")
    let some canon := recordDocCanon c | throw (IO.userError "a document of the records has no canon")
    IO.println (tag ++ toString i ++ "\tcanon\t" ++ (src.drop 1).dropRight 1 ++ "\t" ++ canon.replace "\\" "\\\\")
    i := i + 1
