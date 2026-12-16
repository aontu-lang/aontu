---
description: Make date, time, instant, and duration values from text, read how an offset and a month count, bound and sort them, write them back as text, and export them to JSON Schema.
group: schemas
order: 58
---

# Use dates, times, and durations

A date in JSON is a string, and a string orders by its characters, so
`"2026-01-01T00:30:00+01:00"` sorts after `"2025-12-31T23:45:00Z"`
although it names the earlier instant. aontu reads such text into a
value of its own kind, which orders as the calendar and the clock do.
The four kinds are `date`, `time`, `datetime`, and `duration`, each a
[scalar type](../reference-language.md#scalar-types-semver-date-time-datetime-duration-uuid-uri-ipv4-ipv6-email-bytes)
whose call reads RFC 3339 text.

## Make a value from text

Write the call with the text. Put a release in `release.aontu`:

<!-- test: scenario dates -->
<!-- test: file release.aontu -->
```aontu
on: date("2026-02-28")
at: datetime("2026-02-28T09:30:00+01:00")
freeze: time("22:00:00Z")
keep: duration("P30D")
```

<!-- test: run -->
```sh
$ aontu release.aontu
{
  "at": "2026-02-28T08:30:00Z",
  "freeze": "22:00:00Z",
  "keep": "P30D",
  "on": "2026-02-28"
}
```

Each value generates as its canonical text, a JSON string. The call
refuses text its grammar doesn't read, as `scalar_text`, so a date the
calendar doesn't have never reaches the output:

<!-- test: run -->
```sh
$ echo 'on: date("2026-02-30")' | aontu
[aontu/scalar_text]: Cannot unify values at path $.on
...
$ echo $?
1
```

The bare word `date` is the kind, the set of every date. A string never
becomes a date by a [meet](../unification.md), so
`date & "2026-02-28"` refuses as `no_scalar_unify`. The call is the
only way in.

## Read an offset as an instant

A `datetime` is the instant its text names, and a `time` is a time of
day, both in Coordinated Universal Time (UTC). The call applies the
offset and writes `Z`, so two texts that name one instant make one
value. Write `offsets.aontu`:

<!-- test: file offsets.aontu -->
```aontu
a: datetime("2026-01-01T00:30:00+01:00")
b: datetime("2025-12-31T23:30:00Z")
same: $.a & $.b
t: time("00:30:00+01:00")
```

<!-- test: run -->
```sh
$ aontu offsets.aontu
{
  "a": "2025-12-31T23:30:00Z",
  "b": "2025-12-31T23:30:00Z",
  "same": "2025-12-31T23:30:00Z",
  "t": "23:30:00Z"
}
```

The offset carries `a` into the last day of 2025, and wraps `t` at
midnight. The value keeps no offset, so keep the text in a string field
beside it when a consumer needs the local time. An instant whose date
in UTC falls outside the years 0000 to 9999 has no text to write, and
its call refuses as `scalar_text`.

## Count a duration in months and seconds

A `duration` is a number of months and a number of seconds. A year is
12 months, a week is seven days, and a day is 24 hours, so two texts
that count the same length make one value. Write `lengths.aontu`:

<!-- test: file lengths.aontu -->
```aontu
week: duration("P1W")
hour: duration("PT60M")
day: duration("P1D") & duration("PT24H")
long: duration("PT36H")
```

<!-- test: run -->
```sh
$ aontu lengths.aontu
{
  "day": "P1D",
  "hour": "PT1H",
  "long": "P1DT12H",
  "week": "P7D"
}
```

A month is no number of days, since months differ in length, so a
month and 30 days are two values:

<!-- test: run -->
```sh
$ echo 'keep: duration("P1M") & duration("P30D")' | aontu
[aontu/scalar_value]: Cannot unify values at path $.keep
...
$ echo $?
1
```

## Bound a date or a duration

`min`, `max`, `above`, and `below` take a value of the type, and
compare in its order. Write a policy as `policy.aontu`:

<!-- test: file policy.aontu -->
```aontu
Policy: type({
  starts: date & min(date("2026-01-01"))
  keep: duration & above(duration("P28D")) & max(duration("P1Y"))
})

policy: $.Policy & { starts:date("2026-03-01") keep:duration("P1M") }
```

<!-- test: run -->
```sh
$ aontu policy.aontu
{
  "policy": {
    "keep": "P1M",
    "starts": "2026-03-01"
  }
}
```

One duration is below another when it's never longer, from the start
of any month, and shorter from the start of some month. No month is
shorter than 28 days and some are longer, so `above(duration("P28D"))`
admits `P1M`, as it admits `P29D` and `P1Y`. It refuses `P28D`, and
`P4W`, which is the same length. Some months are shorter than 30 days
and some are longer, so the order doesn't place a month against
`P29D` or `P30D`. A bound admits only a value the order places inside
it:

<!-- test: run -->
```sh
$ echo 'keep: duration("P1M") & min(duration("P30D"))' | aontu
[aontu/constraint]: Cannot unify values at path $.keep
...
$ echo $?
1
```

A bound on a `datetime` compares instants, where a string bound
compares characters:

```aontu
v: datetime("2026-01-01T00:30:00+01:00") & below(datetime("2026-01-01T00:00:00Z"))
```

```json
{ "v": "2025-12-31T23:30:00Z" }
```

The same two texts as strings refuse, as `constraint`, since the
string `"2026-01-01T00:30:00+01:00"` sorts after the bound.

## Sort by instant

`sort` puts values in the type's order, and `least` and `greatest`
pick one. Write a list of deploys as `deploys.aontu`:

<!-- test: file deploys.aontu -->
```aontu
deploys: hide([
  { id:"a" at:datetime("2026-03-01T10:00:00+02:00") }
  { id:"b" at:datetime("2026-03-01T08:30:00Z") }
  { id:"c" at:datetime("2026-02-28T23:00:00-05:00") }
])

order: pick(sort($.deploys, at), id)
latest: greatest(pick($.deploys, at))
```

<!-- test: run -->
```sh
$ aontu deploys.aontu
{
  "latest": "2026-03-01T08:30:00Z",
  "order": [
    "c",
    "a",
    "b"
  ]
}
```

By its text, `a` would sort last. By its instant it's 08:00 in UTC,
before `b`. A bag the order can't put in a line has no answer: `sort`
refuses a month and 30 days as `sort_domain`, and `least` and
`greatest` refuse them as `invalid-arg`.

## Write a value as text

A value generates its canonical text, and takes no output option but
`custom`. `+` and `join` read it as its text, and `"" +` makes the
string that a call on text takes. Write `names.aontu`:

<!-- test: file names.aontu -->
```aontu
on: date("2026-02-28")
file: "backup-" + $.on + ".tar"
parts: split("" + $.on, "-")
slashed: $.on & gen({ custom:rep(_, "-", "/") })
```

<!-- test: run -->
```sh
$ aontu names.aontu
{
  "file": "backup-2026-02-28.tar",
  "on": "2026-02-28",
  "parts": [
    "2026",
    "02",
    "28"
  ],
  "slashed": "2026/02/28"
}
```

A call on text refuses the value itself as `func_arg`, so
`split($.on, "-")` refuses where `split("" + $.on, "-")` answers.

## Check a string in JSON data

JSON data holds strings, and no string becomes a value of these types,
so a schema of kinds refuses every one. Write the schema as
`order.aontu`:

<!-- test: file order.aontu -->
```aontu
order: { placed:datetime ship:duration }
```

Write the data as `order.json`:

<!-- test: file order.json -->
```json
{"order": {"placed": "2026-01-01T00:30:00+01:00", "ship": "P2D"}}
```

<!-- test: run -->
```sh
$ aontu vet order.aontu order.json
verdict: invalid

$.order.placed: no_scalar_unify [conflict]
  [aontu/no_scalar_unify]: Cannot unify values at path $.order.placed
  data: order.json:1:22 ("2026-01-01T00:30:00+01:00")
  schema: order.aontu:1:17 (datetime)
$.order.ship: no_scalar_unify [conflict]
  [aontu/no_scalar_unify]: Cannot unify values at path $.order.ship
  data: order.json:1:59 ("P2D")
  schema: order.aontu:1:31 (duration)
$ echo $?
1
```

Check each string with `format`, which reads the same grammar under
the name that JSON Schema gives the format: `format("date")`,
`format("time")`, `format("date-time")`, or `format("duration")`.
Rewrite `order.aontu`:

<!-- test: file order.aontu -->
```aontu
order: { placed:format("date-time") ship:format("duration") }
```

<!-- test: run -->
```sh
$ aontu vet order.aontu order.json
verdict: valid
```

The string stays a string, so a string bound on it compares
characters, and a `datetime` text with an offset doesn't sort by its
instant.

## Export the kinds to JSON Schema

`aontu jsonschema` writes each kind as a string in its format:

<!-- test: run -->
```sh
$ aontu jsonschema --at '$.Policy' policy.aontu
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "properties": {
    "keep": {
      "format": "duration",
      "type": "string"
    },
    "starts": {
      "format": "date",
      "type": "string"
    }
  },
  "required": [
    "keep",
    "starts"
  ],
  "type": "object"
}
```

JSON Schema has no type for a date or a duration, and a validator
checks a format only when it's asked to. Nor has it a bound on one, so
the export drops each bound. Each loss is on stderr, and `--strict`
fails on them:

<!-- test: run -->
```sh
$ aontu jsonschema --strict --at '$.Policy' policy.aontu
...
lossy: $.Policy.starts min: JSON Schema has no keyword for a bound on a date (minimum and maximum take numbers only), so this bound is DROPPED and the schema admits strings outside it
$ echo $?
1
```

## What to watch for

These values part from their text in three ways. A `time` or a
`datetime` keeps no offset, so text that names one instant two ways is
one value, and the output doesn't show the local time. A month is no
number of days, so a bound or a `sort` that has to place a month
against 29 or 30 days refuses. And a value is no string: `re`, `len`,
`format`, and a string bound admit none, and a call on text refuses one
until `"" +` makes it text.

For more information, see
[Scalar types](../reference-language.md#scalar-types-semver-date-time-datetime-duration-uuid-uri-ipv4-ipv6-email-bytes)
in the language reference, [Export JSON Schema](export-json-schema.md),
and [Move from CUE to aontu](aontu-for-cue-users.md), which maps CUE's
`time` package to these types.
