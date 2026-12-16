# aontu grammar card

Everything the language spells, on one page. The published machine
grammars are [`grammar/aontu.abnf`](../../grammar/aontu.abnf) — the
notation a person reads, with railroad diagrams — and
[`aontu.gbnf`](../../grammar/aontu.gbnf), `aontu.lark` and
`aontu.tmLanguage.json` for constrained decoding, parsing and
highlighting; this is their human twin.

## Values

| Write | Means |
|-------|-------|
| `{"a":1}`, `a: 1` | a map; keys may be bare or quoted |
| `[1,2]` | a list |
| `"s"`, `1`, `1.5`, `true`, `null` | scalars, as JSON |
| `0d9007199254740993` | an EXACT number, at any magnitude |
| `string number integer float biginteger bigdecimal boolean path semver date time datetime duration uuid uri ipv4 ipv6 email bytes map list` | types: any value of that type; `string` is non-empty |
| `string & empty()` | any string, `""` included |
| `constraint` | a constraint (`min(1)`, `re(...)`) rather than a value |
| `any` | anything at all; `nil` is the failure |

## Combining

| Write | Means |
|-------|-------|
| `a & b` | both must hold — the meet |
| `a \| b` | either may hold — the join |
| `*1 \| integer` | either, with `1` the DEFAULT a generation picks |
| | the branch keeps its kind: a later `1.5` is refused, not admitted |
| `x: 1` twice | the two meet; `1 & 2` is an error, `1 & integer` is `1` |
| `$.a.b` | the value at that path of this document |
| `1 + 2` | arithmetic on concrete numbers |

## Maps that say more

| Write | Means |
|-------|-------|
| `{&: {k: integer}}` | a TEMPLATE every key must satisfy |
| `close({a:1})` | no key beyond those named, at any depth |
| `{a?: 1}` | optional: dropped if unresolved |
| `hide(x)` | evaluated, then dropped from the output |
| `type(x)` | a definition, not a value: it generates nothing, and an instance adds nothing |
| `deprecate(x, {msg:"…"})` | still works, and says so |
| `meta(x, {title:"…"})` | the same value, annotated |
| `x & gen({significant:2})` | the same value, WRITTEN at two significant digits; each type has its own options (`places`, `as`, `case`, `empty`, `form`, `keys`), and `custom:f` writes what `f` makes of it, `_` being what it writes |
| `relate(t) & path($.a.b)` | a checked LINK: the tree address must resolve, and `t` flows into it |

## Constraints

`min(n) max(n) above(n) below(n)` bound a number, and `mulof(n)`
asks for a whole multiple of n;
`len(n)` and `unique()` bound a list or string;
`re("^…$")` matches a string; `neq(v)` refuses one value;
`format("date")` holds a string to a format or an ABNF grammar, the
name in quotes, since a bare `date` is the kind;
`nof(n, a, b)` asks that n of the branches admit the value;
`when(c, t, e)` holds the value to t where c admits it, else to e;
`contains(c, n)` asks that n of a list's members meet c;
`rest(t, {keys: k})` holds each member no cover evaluates to t;
`must(cond, "why")` is the escape hatch.

Bounds compose: `integer & min(1) & max(10)` is a range, and two
ranges meet to their overlap.

## Files

`@"./other.aontu"` includes another document — it unifies in, it does not
concatenate. (A constrained decoder is not given this: generated
documents describe values, they do not load files.)
