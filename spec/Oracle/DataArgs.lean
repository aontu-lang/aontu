import Oracle.Base

/-! The oracle's cases for a call's data argument that is a path. -/

open Aontu
open Case

/-- Ruling 93: a path that is a call's data argument reads its target
where the target stands, and nothing is placed, so a relative path in
the target reads from there: the source of `each`, `pack` and `apply`,
a `filter`'s source, the bag `sum`, `least`, `greatest` and `sort` read,
the list `join` and `pick` read, a `match`'s scrutinee, a path nested in
a generator's source, and a call one level deeper. A `match`'s result and
a plain path reference stay copies placed where they stand (ruling 26).
Each document comes with the data both engines generate and with the
data the copy would give. -/
def dataArgCases : List (Decls × Val × Data) :=
  let src : Val := m [("w", int 1), ("a", m [("v", rel 2 ["w"])])]
  let at2 (d : Val) : Val := m [("src", src), ("c", m [("w", int 2), ("d", d)])]
  let atL (sw : Val) (a : List Val) (cw : Val) (d : Val) : Val :=
    m [("src", m [("w", sw), ("a", .list a none false)]), ("c", m [("w", cw), ("d", d)])]
  let cd (x : Data) : Data := .map [("c", .map [("d", x)])]
  let v (n : ℤ) (h : IntegerLeaf n := by decide) : Data := .map [("v", .integer n h)]
  let pa : Val := .path [.key "src", .key "a"]
  let each : Val := at2 (.call .each [pa, .hole])
  let pack : Val := at2 (.call .pack [pa, .hole])
  let apply : Val := at2 (.call .apply [pa, .hole])
  let filt : Val := at2 (.filter pa (int 1))
  let sum : Val := at2 (.call .sum [pa])
  let least : Val := atL (int 1) [rel 2 ["w"], int 5] (int 2) (.call .least [pa])
  let great : Val := atL (int 9) [rel 2 ["w"], int 5] (int 2) (.call .greatest [pa])
  let sort : Val := atL (int 9) [rel 2 ["w"], int 5] (int 2) (.call .sort [pa])
  let join : Val := atL (str "p") [rel 2 ["w"], str "q"] (str "z") (.call .join [pa, str "-"])
  let pick : Val :=
    m [("src", m [("w", int 1), ("a", .list [m [("n", rel 3 ["w"])]] none false)]),
      ("c", m [("w", int 2), ("d", .call .pick [pa, str "n"])])]
  let scrut : Val := at2 (.select pa [(m [("v", int 1)], str "one")] (some (str "other")))
  let res : Val := at2 (.select (int 1) [(int 1, pa)] (some (str "no")))
  let nested : Val := at2 (.call .each [m [("x", pa)], .hole])
  let deep : Val := m [("src", src), ("c", m [("w", int 2), ("e", m [("d", .call .each [pa, .hole])])])]
  let ced (x : Data) : Data := .map [("c", .map [("e", .map [("d", x)])])]
  [([], each, cd (.list [j 1])), ([], each, cd (.list [j 2])),
    ([], pack, cd (v 1)), ([], pack, cd (v 2)),
    ([], apply, cd (v 1)), ([], apply, cd (v 2)),
    ([], filt, cd (v 1)), ([], filt, cd (v 2)),
    ([], sum, cd (j 1)), ([], sum, cd (j 2)),
    ([], least, cd (j 1)), ([], least, cd (j 2)),
    ([], great, cd (j 9)), ([], great, cd (j 5)),
    ([], sort, cd (.list [j 5, j 9])), ([], sort, cd (.list [j 2, j 5])),
    ([], join, cd (.str "p-q")), ([], join, cd (.str "z-q")),
    ([], pick, cd (.list [j 1])), ([], pick, cd (.list [j 2])),
    ([], scrut, cd (.str "one")), ([], scrut, cd (.str "other")),
    ([], res, cd (v 2)), ([], res, cd (v 1)),
    ([], nested, cd (.list [v 1])), ([], nested, cd (.list [v 2])),
    ([], deep, ced (.list [j 1])), ([], deep, ced (.list [j 2])),
    ([], at2 pa, cd (v 2)), ([], at2 pa, cd (v 1))]

/-- Ruling 93 for a key (#1064): a path that is a call's data argument
reads a `key()` its target holds where the target stands: the source of
`each`, `pack` and `apply`, a `match`'s scrutinee, a map or the key
itself, a path nested in the list `pick` reads, a key two steps up, a
call in a call's source, a call deeper down, and a target a spread's
template writes. A plain path reference stays a copy, and reads the key
where the copy stands (ruling 26). Each document comes with the data
both engines generate and with the data the copy would give. -/
def dataKeyCases : List (Decls × Val × Data) :=
  let src : Val := m [("a", m [("n", .keyUp 1)])]
  let at2 (d : Val) : Val := m [("src", src), ("c", m [("d", d)])]
  let cd (x : Data) : Data := .map [("c", .map [("d", x)])]
  let n (s : String) : Data := .map [("n", .str s)]
  let pa : Val := .path [.key "src", .key "a"]
  let pn : Val := .path [.key "src", .key "a", .key "n"]
  let each : Val := at2 (.call .each [pa, .hole])
  let pack : Val := at2 (.call .pack [pa, .hole])
  let apply : Val := at2 (.call .apply [pa, .hole])
  let scrut : Val := at2 (.select pa [(m [("n", str "a")], str "one")] (some (str "other")))
  let leaf : Val := at2 (.select pn [(str "a", str "one")] (some (str "other")))
  let pick : Val := at2 (.call .pick [lst [pa], str "n"])
  let two : Val :=
    m [("src", m [("a", m [("m", m [("n", .keyUp 2)])])]),
      ("c", m [("d", .call .each [.path [.key "src", .key "a", .key "m"], .hole])])]
  let inner : Val := at2 (.call .each [.call .each [pa, .hole], .hole])
  let deep : Val := m [("src", src), ("c", m [("e", m [("d", .call .each [pa, .hole])])])]
  let ced (x : Data) : Data := .map [("c", .map [("e", .map [("d", x)])])]
  let spread : Val :=
    m [("src", .meet (tmpl (m [("n", .keyUp 1)])) (m [("a", m [])])), ("c", m [("d", .call .each [pa, .hole])])]
  [([], each, cd (.list [.str "a"])), ([], each, cd (.list [.str "d"])),
    ([], pack, cd (n "a")), ([], pack, cd (n "d")),
    ([], apply, cd (n "a")), ([], apply, cd (n "d")),
    ([], scrut, cd (.str "one")), ([], scrut, cd (.str "other")),
    ([], leaf, cd (.str "one")), ([], leaf, cd (.str "other")),
    ([], pick, cd (.list [.str "a"])), ([], pick, cd (.list [.str "0"])),
    ([], two, cd (.list [.str "a"])), ([], two, cd (.list [.str ""])),
    ([], inner, cd (.list [.str "a"])), ([], inner, cd (.list [.str "d"])),
    ([], deep, ced (.list [.str "a"])), ([], deep, ced (.list [.str "d"])),
    ([], spread, cd (.list [.str "a"])), ([], spread, cd (.list [.str "d"])),
    ([], at2 pa, cd (n "d")), ([], at2 pa, cd (n "a"))]

/-- Ruling 101: a `match` pattern that is a path reads its target where
the target stands, as the scrutinee does, so a pattern and a scrutinee
written as one path read one value. A relative path in the target and a
`key()` there, the map and the key itself; the path as scrutinee and
pattern both; a second pattern taken where the first misses; a path
nested in a pattern; and a pattern whose target reads nothing from its
place, which answers alike either way. A `match`'s result stays a copy
placed where it stands (ruling 26). Each document comes with the data
both engines generate and with the data the copy would give. -/
def patternPathCases : List (Decls × Val × Data) :=
  let src : Val := m [("w", int 1), ("a", m [("v", rel 2 ["w"])]), ("b", m [("v", int 5)])]
  let at2 (d : Val) : Val := m [("src", src), ("c", m [("w", int 2), ("d", d)])]
  let cd (x : Data) : Data := .map [("c", .map [("d", x)])]
  let pa : Val := .path [.key "src", .key "a"]
  let pb : Val := .path [.key "src", .key "b"]
  let one : Val := m [("v", int 1)]
  let other : Option Val := some (str "other")
  let pat : Val := at2 (.select one [(pa, str "one")] other)
  let miss : Val := at2 (.select (m [("v", int 2)]) [(pa, str "two")] other)
  let both : Val := at2 (.select pa [(pa, str "same")] other)
  let second : Val := at2 (.select one [(pb, str "b"), (pa, str "a")] other)
  let nested : Val := at2 (.select (m [("m", one)]) [(m [("m", pa)], str "one")] other)
  let plain : Val := at2 (.select (m [("v", int 5)]) [(pb, str "b")] other)
  let ksrc : Val := m [("a", m [("n", .keyUp 1)])]
  let kat (d : Val) : Val := m [("src", ksrc), ("c", m [("d", d)])]
  let kmap : Val := kat (.select (m [("n", str "a")]) [(pa, str "yes")] (some (str "no")))
  let kleaf : Val :=
    kat (.select (str "a") [(.path [.key "src", .key "a", .key "n"], str "yes")] (some (str "no")))
  [([], pat, cd (.str "one")), ([], pat, cd (.str "other")),
    ([], miss, cd (.str "other")), ([], miss, cd (.str "two")),
    ([], both, cd (.str "same")), ([], both, cd (.str "other")),
    ([], second, cd (.str "a")), ([], second, cd (.str "other")),
    ([], nested, cd (.str "one")), ([], nested, cd (.str "other")),
    ([], plain, cd (.str "b")), ([], plain, cd (.str "other")),
    ([], kmap, cd (.str "yes")), ([], kmap, cd (.str "no")),
    ([], kleaf, cd (.str "yes")), ([], kleaf, cd (.str "no"))]
