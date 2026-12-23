# Tutorial: share a model as a package

A schema two projects need gets copied into both, and from that moment
there are two schemas. This tutorial takes one model out of its
repository and gives it a version, a signature and a hash, so the
second project imports it instead of copying it, and a later change to
what it means is refused rather than absorbed.

Everything here runs on one machine, with no network: the package
repository is a directory. The one step that needs a listening process
is described in [§9](#9-where-the-network-comes-in) and left to its
guide.

Commands are written as `aontu`; from a clone, `node ts/bin/aontu.js`
stands in. Every result on this page is the engine's own.

## 1. The model two projects need

Money has two fields and one rule that should exist in exactly one
place. Save this as `rates/rates.aontu`:

<!-- test: scenario share-a-package -->
<!-- test: file rates/rates.aontu -->
```aontu
close({ currency:string & re("^[A-Z]{3}$") amount:bigdecimal })
```

`re` bounds a string by a pattern, and `bigdecimal` is the exact
decimal leaf from
[§5 of the first tutorial](tutorial-config.md#5-exact-numbers-with-0d):
a price is not a `float`.
[`close`](reference-language.md#closed-values-close--open) seals the
map, so a document holds these two keys and no other, which is what
lets the package grow a field in
[§8](#8-the-next-version-is-gated-on-this-one). A document of your own
can be checked against it. Save one as `price.aontu`:

<!-- test: file price.aontu -->
```aontu
currency: "eur"
amount: 0d19.99
```

and [vet](reference-api.md#aontu-vet) it:

<!-- test: run -->
```sh
$ aontu vet rates/rates.aontu price.aontu
verdict: invalid

$.currency: constraint [conflict]
  [aontu/constraint]: Cannot unify values at path $.currency
  expected: string&re("^[A-Z]{3}$")
  actual:   "eur"
  data: price.aontu:1:11 ("eur")
  schema: rates/rates.aontu:1:27 (string&re("^[A-Z]{3}$"))
$ echo $?
1
```

That is the value of the rule and the reason to share it: a lowercase
currency code is caught in one line, in whichever project asks. Fix the
data, in `price.aontu`:

<!-- test: file price.aontu -->
```aontu
currency: "EUR"
amount: 0d19.99
```

<!-- test: run -->
```sh
$ aontu vet rates/rates.aontu price.aontu
verdict: valid
```

## 2. Make it a package

A **module** is what an import names. A **package** is what you
publish: a versioned archive of one or more modules. Both words are
about to appear, and they are not synonyms.

A package declares itself in a `pkg.aontu` beside its sources. Write
`rates/pkg.aontu`:

<!-- test: file rates/pkg.aontu -->
```aontu
pkg: { path:"corp.example/schemas/rates" version:"1.0.0" main:"rates.aontu" }
publish: public
```

Four facts, and no more: the `path` importers will write, the `version`
this release carries, the `main` file an import of the bare path
resolves to, and `publish: public`, which is the package saying it may
leave the machine. The path's first segment carries a dot, which is
what separates a module import from a file path.

## 3. Publish it into a directory

A publish is signed, so there is a key first. `aontu pkg keygen` mints
one and prints the public half, which is the id a consumer names:

<!-- test: run -->
```sh
$ aontu pkg keygen key.pem
...
```

Keep `key.pem` where a build job can read it and nobody else can. Now
publish, into a directory called `repo`. Without `--yes` every check
runs and nothing is sent:

<!-- test: run -->
```sh
$ aontu publish --key key.pem --to repo rates
verdict: dry-run
corp.example/schemas/rates 1.0.0 public
archive: sha256:0adb69d6ca2788a2528f595aac1bc0cbdfd4f0a9ebca468c98287b3cae597552 (2 files, 372 bytes)
module: corp.example/schemas/rates rates.aontu aon1-tnoiVx2GGnt4E6igXr8ARrqCNKNPeuiuha63MPkO308
file: pkg.aontu sha256:c1f80fd400d103ffdef9dd336bd49ed11d81f6aa03c2b7de78b31edbb570ed5e 94
file: rates.aontu sha256:7d536f82f21536a4df04c426f9ad253b60fb98401f0d0e133a8447d1f49b3f3e 64
...
dry run: nothing sent (add --yes)
```

Two of those lines are the ones to keep your eye on. `archive` is the
digest of the bytes; `module` is the **canon-hash**, `aon1-…`, which is
what the module MEANS after evaluation. They answer different
questions, and both are about to be pinned. Send it:

<!-- test: run -->
```sh
$ aontu publish --yes --key key.pem --to repo rates
verdict: sent
...
sent
```

`repo` now holds the layout a consumer reads:

```
repo/
  pkg/corp.example/schemas/rates/
    @latest
    @v/
      list
      1.0.0.zip        the archive
      1.0.0.manifest   what it holds, file by file, and what it means
      1.0.0.sig        the proof, over the manifest
  advisory/corp.example/schemas/rates.aontu
```

Nothing in that directory was evaluated by the repository, and a
consumer trusts none of it for more than availability: every pin is
recomputed on the way in.

## 4. Take it on, in another project

The consumer is a second project, beside the first. Its `checkout/pkg.aontu`
names itself and what it depends on:

<!-- test: file checkout/pkg.aontu -->
```aontu
pkg: { path:"corp.example/checkout" main:"main.aontu" }
dep: "corp.example/schemas/rates": v: "1.0.0"
```

The `v` is a **minimum**, not a pin: the lockfile pins, and §5 writes
it. The entry document imports the module and adds its own facts.
Write `checkout/main.aontu`:

<!-- test: file checkout/main.aontu -->
```aontu
price: @"corp.example/schemas/rates"
price: { currency:"EUR" amount:0d19.99 }
```

Those two lines are what the exercise is for: the schema arrives by
import and the data meets it in the [ordinary way](unification.md).
Nothing has been received yet, though, and `aontu pkg tidy`, the
resolve step that fetches nothing, says so:

<!-- test: run -->
```sh
$ aontu pkg tidy checkout
verdict: missing
corp.example/schemas/rates: not fetched (run: aontu sync)
$ echo $?
1
```

No lockfile was written: a partial lock would claim a closure that was
never resolved. The hint names the arrangement in
[§9](#9-where-the-network-comes-in), where a repository answers; here
§5 puts the copy in place by hand instead.

## 5. Vendor the tree, and lock what it means

The consumer's copy of a package lives in its own project, under
`aontu_meta/vendor/<package path>/`, one directory per path segment.
Put the package's source tree there. Its
`checkout/aontu_meta/vendor/corp.example/schemas/rates/pkg.aontu`:

<!-- test: file checkout/aontu_meta/vendor/corp.example/schemas/rates/pkg.aontu -->
```aontu
pkg: { path:"corp.example/schemas/rates" version:"1.0.0" main:"rates.aontu" }
publish: public
```

and its
`checkout/aontu_meta/vendor/corp.example/schemas/rates/rates.aontu`:

<!-- test: file checkout/aontu_meta/vendor/corp.example/schemas/rates/rates.aontu -->
```aontu
close({ currency:string & re("^[A-Z]{3}$") amount:bigdecimal })
```

That is a copy and nothing more: `cp -r` of the published tree. §9 is
where a repository does the copying for you. Either way, `sync` is what
turns a copy into a dependency:

<!-- test: run -->
```sh
$ aontu sync checkout
verdict: ok
corp.example/schemas/rates 1.0.0 aon1-tnoiVx2GGnt4E6igXr8ARrqCNKNPeuiuha63MPkO308
```

That hash is the one the publish printed. `sync` resolved the closure,
evaluated the module on its own, and wrote a canonical line for it to
`checkout/aontu_meta/pkg-lock.aontu`:

```
# pkg-lock.aontu (generated by `aontu sync`; do not edit)
{"lock":{
"corp.example/schemas/rates":{"archive":"sha256:0adb69d6ca2788a2528f595aac1bc0cbdfd4f0a9ebca468c98287b3cae597552","canon":"aon1-tnoiVx2GGnt4E6igXr8ARrqCNKNPeuiuha63MPkO308","v":"1.0.0"}
}}
```

A line for each package, JSON-parseable, and diffable like code. Commit it together
with `aontu_meta/vendor/`: that pair is the build, on a machine with no
network.

## 6. Evaluate with nothing but the project

<!-- test: run -->
```sh
$ aontu checkout/main.aontu
{
  "price": {
    "amount": 19.99,
    "currency": "EUR"
  }
}
```

The import resolved from the vendor tree, the pattern held, and
`0d19.99` reached the output exactly. Ask why the package is in the
closure and the answer is a path of requirements:

<!-- test: run -->
```sh
$ aontu why corp.example/schemas/rates checkout
verdict: ok
corp.example/checkout -> corp.example/schemas/rates
```

One hop, because the project asked for it directly. A package pulled in
by a dependency of a dependency prints the chain that reaches it.

## 7. The pin earns its keep

Here is the part a copied file cannot do. Someone relaxes the vendored
schema, perhaps to get a build through. Rewrite
`checkout/aontu_meta/vendor/corp.example/schemas/rates/rates.aontu`:

<!-- test: file checkout/aontu_meta/vendor/corp.example/schemas/rates/rates.aontu -->
```aontu
close({ currency:string amount:bigdecimal })
```

The data still satisfies it, so nothing about the document is wrong.
Evaluate anyway:

<!-- test: run -->
```sh
$ aontu checkout/main.aontu
[aontu/module_integrity]: module integrity: corp.example/schemas/rates expected aon1-tnoiVx2GGnt4E6igXr8ARrqCNKNPeuiuha63MPkO308 got aon1-BoZLJcWaXOasdj1aDG5Zj7wZ8CFybk1KPCqtiH67ivw
...
$ echo $?
1
```

Both hashes are named: the meaning that was reviewed, and the meaning
the store holds now. `aontu pkg verify` asks the same question of the
bytes first, and never reaches the meaning here because the archive
digest already disagrees:

<!-- test: run -->
```sh
$ aontu pkg verify checkout
verdict: mismatch
corp.example/schemas/rates: pinned archive sha256:0adb69d6ca2788a2528f595aac1bc0cbdfd4f0a9ebca468c98287b3cae597552 but the store holds sha256:c87c70b052bc81d50c721407d7c724f50869fd134908f548b2fe9b01bcc2e68c
$ echo $?
1
```

That is the command for a build job: it recomputes every pin, writes
nothing, and exits `1` on any disagreement. Put
`checkout/aontu_meta/vendor/corp.example/schemas/rates/rates.aontu`
back:

<!-- test: file checkout/aontu_meta/vendor/corp.example/schemas/rates/rates.aontu -->
```aontu
close({ currency:string & re("^[A-Z]{3}$") amount:bigdecimal })
```

<!-- test: run -->
```sh
$ aontu pkg verify checkout
verdict: ok
corp.example/schemas/rates: verified
```

Be precise about what the canon-hash protects. It is taken over what
the module MEANS, so comments, whitespace, and a rewrite that canons
to the same value all keep it, deliberately. The bytes are the
`archive` pin's job, and it is the stricter of the two: a comment
added to a vendored file keeps the meaning and still fails
`aontu pkg verify`, which is why a vendored tree is re-vendored rather
than edited.

## 8. The next version is gated on this one

Back in the package. Currencies differ in how many decimal places they
carry, so `rates.aontu` gains a field. Rewrite `rates/rates.aontu`:

<!-- test: file rates/rates.aontu -->
```aontu
close({
  currency: string & re("^[A-Z]{3}$")
  amount: bigdecimal
  precision?: integer
})
```

The `?` makes the key optional, so a document that never mentions it
still holds. And because 1.0.0 sealed its map, no document it admitted
holds a `precision` at all, so the new key refuses none of them. Bump
the version in `rates/pkg.aontu`:

<!-- test: file rates/pkg.aontu -->
```aontu
pkg: { path:"corp.example/schemas/rates" version:"1.0.1" main:"rates.aontu" }
publish: public
```

and publish. `publish` fetches the highest version the repository
already holds and compares the two:

<!-- test: run -->
```sh
$ aontu publish --yes --key key.pem --to repo rates
verdict: sent
corp.example/schemas/rates 1.0.1 public
...
against: corp.example/schemas/rates 1.0.0
...
sent
```

`against` names what it was gated on. Had 1.0.0 left its map open, it
would admit a `precision` of any kind, `"two"` among them, and the gate
would refuse this release at `$.precision`: only a closed map takes a
new optional key compatibly. Now make the same field required, which is
the edit that feels like a tidy-up and is not.
Rewrite `rates/rates.aontu`:

<!-- test: file rates/rates.aontu -->
```aontu
close({ currency:string & re("^[A-Z]{3}$") amount:bigdecimal precision:integer })
```

with `rates/pkg.aontu` at a new minor version:

<!-- test: file rates/pkg.aontu -->
```aontu
pkg: { path:"corp.example/schemas/rates" version:"1.1.0" main:"rates.aontu" }
publish: public
```

<!-- test: run -->
```sh
$ aontu publish --yes --key key.pem --to repo rates
verdict: breaking
corp.example/schemas/rates 1.1.0 public
...
$.precision: the general value requires this key; the specific value makes it optional, so instances without it are admitted
...
$ echo $?
1
```

Refused, at the key it refuses on, and nothing was written. The two
names in that message are the sides of the question: the candidate is
the general value, the version already published is the specific one,
and a release ships only when the candidate admits every instance its
predecessor did. Every 1.0.1 consumer with no `precision` would stop
evaluating, and no version number lifts the gate: a break ships as a
new package path, and [modules](reference-language.md#modules) has the
`moved` declaration that retires the old one.

Meanwhile `checkout` is untouched at 1.0.0, because its lockfile says
so. `aontu get corp.example/schemas/rates@1.0.1` is how it moves, when
it chooses to, and it needs a repository to reach: the arrangement in
[§9](#9-where-the-network-comes-in), or a fresh vendored copy and
`aontu sync`.

## 9. Where the network comes in

Every command above ran against a directory, which is why this page
needs none. A colleague cannot read your directory, though, so the
arrangement between two machines serves it instead: `aontu pkg serve
repo` serves the same bytes over HTTP on a loopback address and runs
until interrupted, which is the one thing a transcript cannot show. A
consumer then names the base and the signer it accepts, in its own
`pkg.aontu`:

<!-- test: skip the consumer of a served repository; §5 runs the vendored form -->
```aontu
pkg: { path:"corp.example/checkout" main:"main.aontu" }
dep: "corp.example/schemas/rates": v: "1.0.0"

repo: base: ["http://127.0.0.1:8017"]
repo: trust: "corp.example/*": { signer:"ed25519:…" inclusion:none }
```

and `aontu sync` fetches the archive, the manifest and the proof,
checks the proof, then the bytes, then the meaning, and refuses at the
first that does not hold. What it writes is the lockfile and the
vendor tree from §5, with one pin more: `manifest`, the digest of what
the publisher signed. The rest of the page is unchanged, which is the
reason it was worth learning in this order.

Evaluation never reaches the network in either arrangement. An `@"…"`
import resolves from the vendor tree and a local cache, and from
nowhere else.

## Where to go next

Your model is now a thing with a version, and the two questions that
follow are what to pin it against and who may move it:

- The recipes, each one task: [publish a
  package](how-to/publish-a-package.md) with a served repository and a
  trust stanza, [vendor a dependency
  closure](how-to/vendor-a-dependency-closure.md) for the frozen CI
  form, [vendor a module by hand](how-to/vendor-by-hand.md) for a
  package that was never published, and [gate schema
  changes](how-to/gate-schema-changes.md) for the compatibility query
  §8 ran, asked of two documents rather than two versions.
- The rules in full: [`aontu sync`](reference-api.md#aontu-sync),
  [`aontu publish`](reference-api.md#aontu-publish),
  [`aontu pkg`](reference-api.md#aontu-pkg), and
  [modules](reference-language.md#modules) for how an import resolves.
- The live version, cold start through tamper, trust confinement and
  the publish gate, with a `check.sh` that drives all of it:
  [use-cases/11-shared-modules](../use-cases/11-shared-modules/).
- The other tutorials: [from a model to a file
  tree](tutorial-generate.md) computes source files from the model you
  just shared, and the [tutorials index](tutorial.md) lists all four.
