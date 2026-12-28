# Findings to file

Differences found while building rulings 139 to 144 that no issue holds
yet, as of 2026-12-28. The two engines agree with each other unless a
line says otherwise. The three verdicts are `vet`'s default mode,
`--no-fill`, and `--partial`: `v` valid, `i` incomplete, `x` invalid,
and `E` error. Where no data is named, it's `{}`.

Ask each again before filing it, since #1328 and the rulings in flight
move the code. Begin with the lines marked *earlier*: those rest at
least in part on a build of the days before, and the others were asked
of ruling 144's build.

## The definition is wrong, or says less

- **A path that names nothing, in an arm.** A neighbour that reads the
  arm's member refuses the document: `x: {k: $.gone, u: $.x.k | 5} |
  {b: 1}` is `E/E/E`, and `v/i/v` in the engines. `u: $.x.k` alone,
  `maybe($.x.k)`, and `copy($.x.k)` are right.
- **The same in a generator's template**, for a member the generator
  doesn't make. `x: pack({a: 1}, {v: $.x.q | 3})` and `x: pack({a: 1,
  b: 1}, {v: $.x.c.v | 3})` are `E/E/E`, and `v/i/v` in the engines,
  which drop the arm. With `each` too. A template written out, or with
  `maybe()`, is right.
- **A choice in a spread's template whose arms read another member
  crosswise.** `x: {p: {}, q: {}} & {&: ({a: $.x.q.b, b: 1} |
  {a: 1, b: $.x.q.a})}` is `E/E/E`, and `v/i/v` in the engines.
- **A choice of two absent values isn't absent.**
  `x: each([maybe($.q) | maybe($.r), 1], {a: 1})` makes two elements,
  and one in the engines.
- **A generator over a path counts a member that a hidden term hides.**
  `x: pack($.s, {a: 1})`, `s: {k: hide(integer)} & $.r`, `r: {k: 1}`
  makes `x.k`. The engines don't, and with the meet written in the call
  the definition doesn't either.
- **A path loses a member that `pack(copy($.s), …)` makes** for a hidden
  one. `x: pack(copy($.s), {a: $.y})`, `y: maybe($.x.k.a)`,
  `s: {k: hide(1)}` is `v/i/v`, and `path_cycle` in the engines.
- **A named source with a default over a path.** `%c = {q: *{k: $.b}}`,
  `a: pack(%c, {v: 1})`, `b: 1` is `E/E/E`, and `v/i/v` in the engines.
- **A meet that leaves a name waiting.** `k: integer`,
  `x: $.w & {r: 1}`, `w: match($.k, 2, {&: {b: $.y}}, {})`, `y: $.x.r`
  over `{"k": 2}` is `v/i/v`, and `x` (`scalar_kind`) in the engines.
- **A spread that `maybe($.w)` leads to isn't counted** in the search
  for cycles. `j: integer`,
  `x: maybe($.w) & match($.j, 2, {q: {}}, {})`, `w: {&: {b: $.y}}`,
  `y: $.x.q.b` is `i/i/v`, and `path_cycle` in the engines.
- **Two results of one choice that never meet.** `k: integer`,
  `x: copy($.w) & match($.k, 2, {}, {q: {}})`,
  `w: match($.k, 2, {&: {b: .c, c: .b}}, {})` is `E/E/E`, and `i/i/v` in
  the engines.

## Both engines are wrong

- **An optional member that generates only in part** counts for a
  generator. `x: pack({k?: {c: 1}, &: {d: integer}}, {a: 1})` makes
  `x.k`, and doesn't in the definition.
- **A `filter` or an `apply` whose source has another arm to give** is
  `path_cycle`: `x: filter($.y, any)`, `y: $.x.a | {q: 1}`, and
  `x: apply($.y, {v: 1})`, `y: $.x.a | 5`. The definition says `v/i/v`
  (*earlier*).
- **`no_path` for a reader of a member only one result gives.**
  `k: integer`, `x: $.w & match($.k, 2, {}, {q: {}})`,
  `w: match($.k, 2, {&: {b: $.y}}, {})`, `y: $.x.q.b` is `E`, and
  `i/i/v` in the definition (*earlier*).
- **`apply` over a member of its own place.** `n: apply(1, $.n.a | 3)`
  is `v/i/v`, and `n: apply(1, $.n.a)` is `x/x/x` (`ref`). Both are `E`
  in the definition (*earlier*). The rest of this family is #1310's.
- **`emit([.], …)` inside a table's body** is `emit_none`, and `v/i/v`
  in the definition (*earlier*).
  `x: emit([[1]], {match: any, body: [emit([.], {match: any, body: [1]})]})`
- **A use of a table's name as data stays waiting** where its body holds
  a path: `%R = {match: any, body: [.1]}`, `x: emit([[1, 5]], %R)`,
  `y: pack(%R, _)` is `mapval_no_gen`.
- **A named spread in a source literal, under `vet`**, reads the name at
  its use: `x: pack({k: {z: any, &: %c}}, _)`, `%c = .y & integer`,
  `y: 1` is `i/i/v`, though evaluation makes it (*earlier*). Near #738.
- **A default over a call that waits counts as done**, so a path into it
  is taken as lost. `x: *filter($.y, any) | 5`,
  `y: match(1, 1, $.x.a | 5, 1)` settles `y` to 5 while `x` waits for it
  (*earlier*).
- **A preference clash in a named table's body** is reported where no
  node reaches it. `%R = {match: any, body: [*1 | *2]}`,
  `x: emit([], %R)` is `pref_rank_clash`, and `v/i/v` with the table
  written in the `emit`, or in the definition (*earlier*).
- **A marked spread over a default or a choice** hides a member of a
  generator's source, as in
  `x: pack({k: *map, &: open(hide(integer))}, {a: 1})` (*earlier*).

## The two engines part

- **How a waiting `sum` over a generator prints.** `j: integer`,
  `a: sum(each([1], $.b))`, `b: match($.j, 1, 1)` prints
  `sum(each([1],$.b))` in TypeScript and `sum([$.b])` in Go (*earlier*).

## For issues that are open

- **#1331:** two more shapes, `x: [type(map), {q: 1}, &: {a: 1}]` and
  `x: [type(any), {}, &: {a: 1}]`, each `{"x": []}`.
- **#1334:** `type(T)` around a whole named table is `["x"]` in the
  engines and `E` in the definition. Names inside or before a table
  part them too: `%R = %S` with `emit(n, %R)`, `emit(n, [%R])`, and
  `{match: any, body: %B}`, which the definition reads and both engines
  refuse.
- **#1203:** a path to a member that a generator over a waiting `match`
  makes is `E` in the definition whatever the data (*earlier*).
