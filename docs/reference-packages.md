# Packages reference

A **module** is a document another document imports. A **package** is a
module that was published: a tree of aontu source with a path, a
version, a signed manifest, and an archive whose bytes one digest
names. The language reference states how an import routes to one; this
page states what the package system keeps on disk while it does so.

This page is normative for the artefacts: the files the package system
reads and writes, every field `pkg.aontu` declares, the name and version
rules, the caps every consumer applies, what an archive may hold, and
every code a package operation refuses with. It states no verb's
options and no verb's exit codes.

The verbs are the API reference: [`aontu
sync`](reference-api.md#aontu-sync) for the one that makes a project
correct, [`aontu add`, `aontu get`, `aontu
remove`](reference-api.md#aontu-add-aontu-get-aontu-remove) for
changing what a project depends on, [`aontu
publish`](reference-api.md#aontu-publish) for sending one out, and
[`aontu pkg`](reference-api.md#aontu-pkg) for the remaining steps.
[Modules](reference-language.md#modules) in the language reference
states how a reference routes, and
[`tutorial-package.md`](tutorial-package.md) walks the whole path once
with a real package.

## Contents

- [The files](#the-files)
- [What pkg.aontu declares](#what-pkgaontu-declares)
- [Names and versions](#names-and-versions)
- [Where a module resolves from](#where-a-module-resolves-from)
- [What a lock pins](#what-a-lock-pins)
- [What a publish proves](#what-a-publish-proves)
- [The caps](#the-caps)
- [What an archive may hold](#what-an-archive-may-hold)
- [Refusals](#refusals)
- [Related](#related)

---

## The files

Everything the package system keeps in a project is a file in it, and
every one of those is ordinary text: nothing is hidden in a database,
and nothing outside this table is consulted. The two stores outside a
project are not text alone. The user cache and a repository directory
hold the archives themselves, which are zips, beside the manifest and
proof that travel with them.

| path | written by | read by | commit it |
|---|---|---|---|
| `pkg.aontu` | the author, and `add`, `get`, `remove` by the smallest text change | every package verb, and module resolution | yes |
| `aontu_meta/pkg-lock.aontu` | `sync`, `pkg tidy`, `pkg refreeze` | `sync --frozen`, `pkg verify`, `pkg tree`, `why`, and resolution for a pinned import | yes |
| `aontu_meta/vendor/<package-path>/` | `sync`, `pkg vendor` | resolution, first of the stores | yes |
| `aontu_meta/vendor/<package-path>/aontu_meta/` | `sync`, holding the manifest and proof as served | `pkg verify` | yes |
| the user cache | `sync`, `add`, `get` | resolution, when the expected canon-hash is known | it is outside the project |
| a repository directory | `publish --to <dir>` | `pkg serve`, and any consumer whose `repo.base` names it | it is not part of a project |
| the signing key | `pkg keygen`, once | `publish --key` | never |

A project that has been synced evaluates from its own directory with no
cache and no network, because the vendor tree is a real copy rather
than a link. The lockfile and the vendor tree are written together and
belong in one commit: a lockfile without the tree it pins names bytes
the project does not have.

## What pkg.aontu declares

`pkg.aontu` is an ordinary aontu document, evaluated as any other. The
tools read the fields below and nothing else, so a field of the
author's own is carried rather than refused.

| field | value | default | read by |
|---|---|---|---|
| `pkg.path` | this package's path | none | resolution, `publish`, `why` |
| `pkg.version` | this package's own version | none | `publish`, `pkg manifest` |
| `pkg.main` | the entry document, a path inside the tree | `main.aontu` | resolution, `publish` |
| `pkg.text_ext` | extensions this package's own includes read as text, as a list of strings | empty | resolution, `publish`, `pkg manifest`, `pkg verify`, acquisition |
| `pkg.bytes_ext` | extensions this package's own includes read as bytes, as a list of strings | empty | resolution, `publish`, `pkg manifest`, `pkg verify`, acquisition |
| `dep."<path>".v` | the minimum version of a dependency | none | `sync`, and every verb that resolves |
| `dep."alias:<name>".pkg` | the package an alias names | none | resolution of an `alias:` import |
| `dep."alias:<name>".v` | the minimum version taken under that alias | none | `sync` |
| `publish` | `public`, to allow publication at all | `private` | `publish` |
| `moved` | the package path that replaces this one | absent | resolution, `publish` |
| `retract` | versions withdrawn, as a list of strings | empty | `publish --to`, which derives the advisory |
| `repo.base` | repositories to read from, in order | none | every verb that fetches |
| `repo.write` | the write path a publish sends to | none | `publish` |
| `repo.private` | patterns never sent to a public base | none | every verb that fetches |
| `repo.private_base` | repositories for a name on the private list | none | every verb that fetches |
| `repo.trust."<pattern>".signer` | `forge`, or `ed25519:` and a public key | the entry for `*`, which names the forge signer | acquisition |
| `repo.trust."<pattern>".inclusion` | `none`, to accept a key proof that carries no log inclusion | inclusion is required | acquisition |

A consuming project declares what it depends on, and where those
packages are read from:

```aontu
pkg: { path:"corp.example/checkout" main:"main.aontu" }

dep: "corp.example/schemas/service": v: "1.4.2"
dep: "alias:legacy": { pkg:"corp.example/schemas/service" v:"1.2.0" }

repo: base: ["https://pkg.aontu.dev"]
repo: private: ["corp.example/*"]
repo: private_base: ["https://pkg.corp.example"]
repo: trust: "corp.example/*": { signer:"ed25519:q520" inclusion:none }
```

A package that is published declares its own version and says so out
loud, and the last version of a path that has been superseded points at
its replacement:

```aontu
pkg: path: "corp.example/schemas/service"
pkg: version: "1.4.2"
pkg: main: "service.aontu"

publish: public
retract: ["1.4.1"]
moved: "corp.example/schemas/service2"
```

Both fields are shown together above for the field's sake. A package
declares `moved` when its path is finished, and a path that is finished
gains no further versions.

**What a package's includes read.** `pkg.text_ext` and `pkg.bytes_ext`
name the extensions the package's own includes read as text and as
bytes, as `--text-ext` and `--bytes-ext` name them for a command, and
with their limits: an extension is ASCII letters and digits, a leading
dot is optional, an extension the include table names keeps its
meaning, and `.js` is never read. A package that carries its
documentation and a logo declares both:

```aontu
pkg: path: "corp.example/brand"
pkg: version: "1.0.0"
pkg: main: "brand.aontu"
pkg: text_ext: ["md"]
pkg: bytes_ext: ["png"]
```

An include written in one of the package's files, of a file inside the
package, reads by these lists, so a consumer passes no flag. They reach
no file outside the package, and nothing else reaches the package's
files: a consumer's `--text-ext` and `--bytes-ext` stop at every
package it imports, so a package reads its files the same way in every
project. Only in the package that holds the entry document do the
flags add the extensions its lists don't name. An evaluation confined
to a root ([the trust contract](trust.md)) looks for a package file no
further than the root, so one above the root is as if absent and the
flags apply as they do in no package. A package file inside the root
whose real path is outside it is refused as `include_denied`, as an
include through such a link is. A list that isn't a list of
extensions, or an extension in both lists, refuses as
`package_ext` at an include that needs them, and `pkg manifest` and
`publish` report the field. The archive admits files of the listed
extensions ([What an archive may hold](#what-an-archive-may-hold)),
and the manifest restates both lists.

**A package file that does not evaluate** declares nothing to rely on.
An import that reads one to find the package's entry, or the package an
alias names, is refused as `package_invalid`, and so is an include that
needs the lists of the package it is written in. A file does not
evaluate when `aontu pkg.aontu` refuses it: a conflict, a syntax error,
a kind no value has replaced, or an include that isn't there or that
the trust profile denies. The message names the file, then the code and
the message of what is wrong in it:

<!-- test: skip the message alone, of a file at a path a reader does not have -->
```text
package file does not evaluate: /app/aontu_meta/vendor/corp.example/x/pkg.aontu (scalar_value: Cannot unify values at path $.pkg.main)
```

A package verb refuses with the same code and message at the first such
file it reads, the project's own or a dependency's, and writes neither
the lockfile nor the vendor tree. That includes `sync`: a `pkg.aontu`
that includes a package is refused until that package is in the vendor
tree, since the file is read to find what to fetch.

## Names and versions

A **package path** is a domain-shaped path: the first element contains a
dot, and no element is a major version, because compatibility is
computed when a package is published rather than declared in its name.
A path that routes to a package becomes a directory on every platform
the toolchain runs on, so the shape is bounded before anything is built
from it.

- At most **512** characters, and at most **32** elements.
- No element is empty, and none begins or ends with `.`.
- The part of an element before its first `.` is not a reserved device
  name. The set, matched without regard to case: `con`, `prn`, `aux`,
  `nul`, `com1` to `com9`, and `lpt1` to `lpt9`.
- An uppercase letter is written as `!` and its lowercase form in every
  store, so two paths differing only in case stay two identities on a
  filesystem that would fold them into one.

A **version** is three parts separated by `.`, each either `0` or a
digit string with no leading zero. That is what a publish mints and
what a manifest carries. The comparator reads a part a version omits as
`0`, so `1.2` and `1.2.0` are one version to it, and a lockfile
rewritten from either says the same thing.

An **alias key** is `alias:` followed by the name the imports use. A
**local** import carries `./`, `../` or `/`; a bare relative path whose
last segment has an extension the include table knows is refused with
`module_local` rather than read as a package.

## Where a module resolves from

Resolution reads local stores only, in this order, and stops at the
first that holds the module:

1. `aontu_meta/vendor/` of the project whose directory holds `pkg.aontu`.
2. `aontu_meta/vendor/` of each project enclosing that one, outward, so
   a vendored module resolves its own dependencies from the tree that
   vendored it.
3. The user cache, which is keyed by canon-hash and so is consulted
   only where the expected hash is already known.

A project is a directory that holds `pkg.aontu`. The walk for one
starts at the directory of the importing document. A document that no
project encloses is a project of its own, so its imports resolve from
the `aontu_meta/vendor/` beside it.

An evaluation confined to a root ([the trust contract](trust.md))
walks no further than the root and reads no user cache. A lockfile, an
alias's declaration, or a vendored package above the root is as if
absent there. One inside the root whose real path is outside the root
is refused as `include_denied` before anything reads it, as an include
through such a link is.

The cache directory is the first of these that applies:

| condition | directory |
|---|---|
| `XDG_CACHE_HOME` is set | `$XDG_CACHE_HOME/aontu/pkg` |
| `HOME` is set | `$HOME/.cache/aontu/pkg` |
| Windows, and `LOCALAPPDATA` is set | `%LOCALAPPDATA%\aontu\pkg` |
| none of those | there is no cache, and the vendor tree is the only store |

Loading a module checks it against its pin: the lockfile's entry, or a
`#hash` written in the import. Resolution refuses a module that neither
pins as `module_unpinned`, and `aontu sync` pins it. Local mode, the
global flag `--unpinned`, loads such a module unchecked while you
develop its package. The package verbs always read unpinned trees, since
they're what writes the pins.

**The importing project's lockfile answers for the whole closure.** An
import written in a package's file, however deep in the closure, is
pinned by the lockfile of the project whose document is evaluated, and
read from that project's vendor tree. It is never pinned by a lockfile
of the package's own, so each package is read at one version wherever
it's imported, the version `sync` selected. Where that lockfile has no
entry, the import is refused as any unlocked import is, which makes the
importing package `module_integrity` where the package itself is
pinned. A file that belongs to no project may include files of several,
and each answers for the imports its own files reach. A store keeps a
lockfile beside a package it acquired. It answers only for a document
that is itself in that store.

A package reads its dependency at the version this project selected,
which can be higher than the one it was published against. Its meaning,
and so its `canon` pin, may then differ from the one in its manifest.
The user cache finds a package by its manifest's, so such a project
needs its vendor tree, and `aontu pkg vendor` makes it again from the
cache.

## What a lock pins

An entry in `aontu_meta/pkg-lock.aontu` pins one package three ways,
and each pin catches what the other two miss:

| pin | what it holds | what it catches |
|---|---|---|
| `canon` | the canon-hash of the module, evaluated standalone, its dependencies at the versions this lockfile pins | a change of meaning, whatever the bytes |
| `archive` | the digest of the canonical archive of the package's tree | a changed, added or removed file, whatever it means |
| `manifest` | the digest of the signed manifest, for a package acquired from a repository | a manifest other than the one first accepted |

A byte pin alone misses a change of meaning, and a meaning pin alone
misses a tampered file. Together they check a vendored or mirrored
tree with no network. `aontu sync` and `aontu pkg verify` check all
three, the bytes before the meaning. An import checks the canon pin
alone, the one pin evaluation can check by itself.

A lock records nothing of `pkg.text_ext` and `pkg.bytes_ext`. Both
lists are in the package file the archive digest pins and in the
manifest the manifest digest pins, and the canon-hash is of the meaning
the package's includes read by them.

The canonical archive is a zip with one form: entries sorted by path,
stored uncompressed, dated to the zip epoch, with no attributes, extra
fields or comments. One tree has one archive digest in both
implementations. A consumer refuses an archive in any other form with
`archive_not_canonical`, before extracting it.

A change to the engine's canonical form changes canon-hashes without
changing a byte. `aontu pkg refreeze` recomputes every canon pin for
it, and changes nothing else.

## What a publish proves

The write path admits a publish on the forge's OpenID Connect token,
which it verifies against the forge's published keys. It reads the
namespace, the forge's stable identifier pair, and the trigger from the
token, and the manifest carries the token's claims as `publisher`.

On first acquiring a version, a consumer checks three things, stated
in the package system's own terms rather than a provider's:

1. A signed manifest that names the archive digest, the file list, the
   canon-hash of each module, and the extensions the package's
   includes read, where it lists any.
2. A signer that the `repo.trust` entry matching the name accepts.
3. Where that entry requires it, a proof that a transparency log in the
   `tlog-tiles` format includes the manifest.

A signature by a named Ed25519 key is one provider of that proof, and
a signing identity the forge proves through Sigstore is another.
Leaving a provider changes who signs, not what a consumer checks, so
neither a build nor the verification of a stored proof stops with it.

## The caps

Every cap is a fixed number, the same in both implementations, and each
is refused by name so a report says which one was reached.

| cap | value | refused as |
|---|---|---|
| a module path, in characters | 512 | `module_path` |
| elements in a module path | 32 | `module_path` |
| dependency nesting, in levels | 16 | `module_depth` |
| packages in one closure | 1024 | `closure_too_large` |
| an archive, compressed | 16777216 bytes | `archive_too_large` |
| an archive, extracted | 67108864 bytes | `archive_bomb` |
| files in an archive | 4096 | `archive_too_many_files` |
| one file in an archive | 8388608 bytes | `archive_bomb` |

The four archive caps are applied twice. A consumer applies them while
acquiring, before a byte of the archive is parsed. A publish applies
the same four before anything is minted, so a package that every
consumer would refuse never leaves the machine; there the reasons are
reported as what stopped the mint rather than as a refusal code.

## What an archive may hold

The archive of a package holds source, the text that travels with it,
and the files its own includes read. The list is enumerated and refused
by default. A package admits a further extension only by naming it in
`pkg.text_ext` or `pkg.bytes_ext`, and then in its own archive alone:

| group | admitted |
|---|---|
| aontu source | `aontu` |
| data the include table reads | `json`, `jsonld`, `jsonc`, `json5`, `jsonic`, `jsc`, `toml`, `yaml`, `yml`, `ini` |
| text | `md`, `txt` |
| by name, with no extension | `LICENSE`, `NOTICE` |

A declared extension widens no other rule. No path element may begin
with `.`, a link or an executable file is refused whatever its name,
and nothing under `aontu_meta/` is sent: a lockfile and a vendor tree
are the consuming project's, and a package that carried them would
ship one project's resolution to another. Anything else in the tree is
refused with `archive_entry_forbidden`, which names the file. A
consumer admits the extensions the manifest lists, and refuses as
`manifest_invalid` an archive whose package file lists others, or
holds lists that `pkg manifest` refuses.

## Refusals

A package operation refuses with a **code**, a message, and the package
it was about. There are thirty-four codes.

Nine of them are also engine codes, raised while a document is
evaluated, and those nine are in the registry with a class and a
registered-at version: see [the
codes](reference-errors.md#the-codes) for `module_path`,
`module_local`, `module_missing`, `module_moved`, `module_integrity`,
`module_unpinned`, `module_depth`, `package_ext` and
`package_invalid`. The other
twenty-five name a refusal by a verb.
They are not findings, carry no class, and arrive under `refusal` in a
verb's `--format json` report.

The step each code is raised at: **resolution** reads the local stores
while a document is evaluated; **configuration** reads `repo` and the
signing key; **acquisition** reads a repository, in the order version
list, manifest, proof, archive; **publication** mints and sends.

| code | raised at | what it means |
|---|---|---|
| `archive_bomb` | acquisition | a file, or the running total, is over the size cap once extracted |
| `archive_digest_mismatch` | acquisition | the archive's digest is not the one the manifest declares |
| `archive_entry_forbidden` | acquisition | the archive carries a file the allowlist does not admit |
| `archive_not_canonical` | acquisition | the zip is not in the canonical form one tree has one digest under |
| `archive_path_invalid` | acquisition | a path in the archive breaks the element rules |
| `archive_too_large` | acquisition | the archive is over the compressed cap |
| `archive_too_many_files` | acquisition | the archive is over the file-count cap |
| `base_not_https` | configuration | a repository base is neither `https` nor `http` on a loopback host |
| `closure_too_large` | acquisition | the closure is over the package cap |
| `config_invalid` | configuration | a `repo.trust` entry is not a pattern, or names no signer |
| `evaluation_budget` | acquisition | the module spends an evaluation budget before it means anything, which the code of that budget names |
| `fetch_failed` | acquisition | no repository answered, or answered with a status, for a list, manifest or archive |
| `file_manifest_mismatch` | acquisition | the archive holds a file the manifest does not list, or lacks one it does |
| `inclusion_missing` | acquisition | the trust entry requires log inclusion, which a key proof does not carry |
| `key_invalid` | configuration | the key file is not a PEM private key, or is not Ed25519 |
| `list_rollback` | acquisition | a version this client verified before is absent from the list now served, whether or not a tombstone stands in its place |
| `manifest_invalid` | acquisition | the manifest is malformed, names another package or version, or declares a dependency without the package it names; or the package file inside lists other extensions than the manifest does, or holds lists that `pkg manifest` refuses |
| `module_depth` | resolution, acquisition | dependency nesting is past the level cap |
| `module_integrity` | resolution, acquisition | the module's meaning is not the canon-hash that was pinned |
| `module_local` | resolution | a local file was written without a `./` prefix |
| `module_missing` | resolution | no store holds the module, or an alias is not declared |
| `module_moved` | resolution, acquisition | the package declares `moved`, and nothing follows a move |
| `module_path` | resolution | the path breaks a name rule or a length cap |
| `module_unpinned` | resolution | neither the lockfile nor a `#hash` pins the module, and local mode, `--unpinned`, is off |
| `not_public` | publication | the package does not declare `publish: public` |
| `package_ext` | resolution | the package file's `text_ext` or `bytes_ext` is no list of extensions, or names one extension in both |
| `package_invalid` | resolution, configuration, acquisition, publication | a package file that was read does not evaluate |
| `path_moved` | publication | the path is frozen by a `moved` declaration |
| `private_name_public_path` | configuration | the name is on the private list and `repo.private_base` names no repository |
| `proof_missing` | acquisition | no proof is served for the version |
| `proof_signer_untrusted` | acquisition | the proof's signer is not the one the trust entry accepts for that name |
| `response_mismatch` | acquisition | a served document is malformed, or names something other than what was asked for |
| `tombstoned` | acquisition | the version was withdrawn by the repository |
| `version_exists` | publication | the version was published before, and a version is never reusable |

## Related

- [`aontu sync`](reference-api.md#aontu-sync) for the verb that makes a
  project correct, its report, and the order the checks run in.
- [`aontu publish`](reference-api.md#aontu-publish) for what a publish
  sends, the compatibility gate, and the proof.
- [`aontu pkg`](reference-api.md#aontu-pkg) for the individual
  operations, including `verify`, `vendor`, `tree` and `serve`.
- [Modules](reference-language.md#modules) in the language reference for
  how a reference routes to a package, a file or an alias.
- [The codes](reference-errors.md#the-codes) in the errors reference for
  the nine codes that are also engine codes, with their classes.
- [Vendor a dependency
  closure](how-to/vendor-a-dependency-closure.md) and [publish a
  package](how-to/publish-a-package.md) for the two jobs in recipe form.
