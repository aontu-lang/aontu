*The text for ruling 144's pull request, as of 2026-12-28. Ask the
counts again on the day, and add what was checked.*

A name spells its value, so a table that an `emit` takes by name makes what the same table makes written in the `emit` (ruling 144). The definition and both engines did otherwise where the table's body reads its node.

Closes #1233.
Closes #1335.

## A table by its name

| Document | 0.77.1, both engines | Now, in both |
|---|---|---|
| `%R = {match: any, body: [.0]}`, `x: emit([[1, 5], [2, 6]], %R)` | `path_cycle` | `{"x": [1, 2]}` |
| `%R = {match: any, body: [pack(.0, {x: 1})]}`, `x: emit([[{k: 1}]], %R)` | `path_cycle` | `{"x": [{"k": {"x": 1}}]}` |
| `%R = {match: any, body: [7]}`, `x: each(emit([1, 2], %R), _)` | `emit_table` | `{"x": [7, 7]}` |

- **The definition** refused a body in which a call reads the node, since it judged the body where the table is declared too. `Decls.tabled` in `spec/Aontu/Paths.lean` now reads the names a table stands for apart from the other names, and `Decls.bodyIll` leaves them to the nodes.
- **Both engines** searched the declaration's own place for cycles, where `.0` is the body's own element. The search starts at no such place now (`ts/src/cycle.ts`, `go/cycle.go`). And an `emit` in what another call is given looked its table up as data, which has to settle first, and a table's body never does.

## An answer that turned on the order of the members (#1335)

A `filter` that stands alone waits for a call that its condition reads, wherever the document declares that call, and an `emit` for one its table reads. In what another call is given neither did, and the result was often a wrong value with no error:

| Document | `x` in 0.77.1, both engines | Now, in both |
|---|---|---|
| `x: sum(filter([1, 2], $.v))`, `v: sum([0, 1])` | `0` | `1` |
| `x: each(filter([1, 2], $.v), _)`, `v: sum([0, 1])` | `[]` | `[1]` |
| `x: 1 & neq(sum(filter([1, 2], $.v)))`, `v: sum([0, 1])` | accepted | `constraint` |

Each was right with `v` declared first, and the definition had each of them right. `awaitsCall` in `ts/src/val/FuncBaseVal.ts` and `go/generate.go` is the whole of the change. Such a document can need more passes than it did: a chain of four sums, each declared after the one that reads it, now ends at the `passes` budget inside another call too, as it does with the `filter` standing alone.

## Rows

| Rows | From | What they hold |
|---|---|---|
| `tt0` on in `def-path.tsv`, 681 | the definition | 227 documents with a table by its name |
| `gk0` on in `def-path.tsv`, 192 | the definition | 64 documents with a `filter` or an `emit` that another call reads |
| `gv0` on in `def-gen.tsv`, 133 | the definition | what such documents make |
| `budget.tsv`, `gen-emit.tsv`, `gen-filter.tsv`, 33 more | both engines | where a cycle is reported, and tables in what another call is given |

0.77.1 gives 112 of the 227 documents another verdict, in both engines alike, and the definition on `main` 33. One row moves: `path-cycle-an-each-in-a-named-emit-table-reading-the-node` in `budget.tsv` was `path_cycle`, and has the inline table's answer under the name `path-recursion-an-each-in-a-named-emit-table-reading-the-node`.

## Left as it is

- A table written as a meet, a seal, a default, or a `copy()`, or taken from a file that publishes it, is read where it's declared, as before. #1334 needs a ruling.
- The definition gives no answer for a table that names itself (#1074).
- A path written inside what a call reads keeps its target's hidden members hidden in both engines, and the definition shows them (#1336).
