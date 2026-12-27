# vet-sweep

A measure of `aontu vet` against evaluation on generated documents.

The suite's own differential,
[`ts/test/veteval.test.ts`](../../../ts/test/veteval.test.ts) and
[`go/veteval_test.go`](../../../go/veteval_test.go), asks of each `vet`
row that a document the gate accepts evaluates, and that one it refuses
doesn't. The scripts here ask the same of 323,450 documents that nobody
wrote by hand, and compare two builds on them.

Run it by hand before and after a change to how `vet` reads a check, a
default or a choice. It is a measure and not a gate: no test runs it,
since `vet` and evaluation still part on some of these documents. The
findings of [`admin/handover.md`](../../handover.md) say where, and
which of the two is to move.

## The documents

`docs.cjs` prints a set, one document to a line. A document is a bag, a
map or list with a check that reads the member beside it, with a wrap
around it, at a place in the schema, and the data given for that place.
Its id is `bag/wrap/place/data`, the same in every build.

| Set | Documents | The bag |
|---|---|---|
| `first` | 51,714 | required members, written where it is used |
| `second` | 47,996 | optional members, written where it is used |
| `third` | 89,880 | behind a path or a name |
| `fourth` | 133,860 | an arm of a choice, written or behind a path or a name, and a bag whose check reads a field outside it |

## Running it

```sh
cd admin/scripts/vet-sweep
node docs.cjs first > first.docs
node run.cjs first.docs first.ts
(cd ../../../go && go run ./scripts/vetsweep) < first.docs > first.go
node compare.cjs first.ts first.go
```

`run.cjs` and `vetsweep` write each document's line with the verdict of
`vet`, whether the one document `schema + data` evaluates, and the
findings as `code@path`. The two engines' files for one build are meant
to be the same bytes.

`compare.cjs BASE NEW` counts, for each file, the documents `vet`
accepts and evaluation refuses, and those it refuses and evaluation
takes. It then lists every move between the two files with a count and
a document.

To measure another build, give `run.cjs` its `ts` folder as the fourth
argument, with a share such as `0/4` as the third, and build `vetsweep`
in that build's `go` folder:

```sh
node run.cjs first.docs first.ts.0 0/4 ../other/ts
```

The Go runner takes about 8 minutes for the four sets on four cores, run
side by side. The TypeScript runner takes about 40 with four shares to a
set, and prints a status line every 20 seconds.
