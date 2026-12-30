# Changing what the language means

What a file's language version promises, which changes break that
promise, and what such a change lands with. Summary in
[AGENTS.md](../../AGENTS.md).

## What a version promises

A file states the language it's written in as
`%aontu = { version: "x.y" }`, a major and a minor release, and the
engine refuses a file that states a version newer than its own
([The language version](../reference-language.md#the-language-version-aontu)).
0.77, the first release that reads the declaration, is the baseline: a
file that states no version, or an older one, reads as 0.77, for good.

The promise is that a file answers under every later engine as it
answered under the version it states. The language changes only at a
minor release, so a patch release never changes what a version means.

## What a change of meaning is

A change of meaning changes what a form means, in the specification
under `spec/`, or where the specification is silent in what both engines
answer by design, so that a document a release accepted answers otherwise: a
value, a canon, a hash or a verdict moves, or a document that stood is
refused.

A design decision that several rules follow is recorded by the
maintainer in [`LDR.md`](../../LDR.md). The rules themselves change in the
specification, and that change is what this page governs.

These are not changes of meaning, and need no entry:

- **A new built-in.** An unknown call is refused wherever it stands, so
  a name that becomes a built-in changes no answer a document had.
- **A new form.** A spelling no release accepted changes no answer
  either, for the same reason.
- **What the specification leaves outside it**: an error code, a message,
  a budget, the commands and the tools. A code has rules of its own:
  codes are appended, never renamed, and a class change is breaking.
- **An engine brought to what the specification already says.** The
  form meant that all along, so the fix is a defect fixed: the changelog
  says which answers moved, and the table takes no entry.

## What a change of meaning lands with

One change carries all of it, and none of it lands alone:

- **The specification's diff.** The new meaning is stated in `spec/`,
  which says nothing of how an older file is translated.
- **Its entry in the table of translations.** A rule from the old form
  to the new, under the minor release the new meaning starts at. Both
  engines apply the table in memory as they read a file that states an
  older version, or none, so the file answers as it did.
- **The version.** The change that first gives a minor release a
  meaning moves `VERSION` on `main` to that release
  ([When `main` already names the version](../release-and-tag.md#when-main-already-names-the-version)),
  so a file that states it reads the new meaning and every older file
  is translated. The pages whose examples show the version
  `aontu upgrade` writes name the new one in the same change.
- **The rewrite.** `aontu upgrade` rewrites the old form into the new
  as it moves a file to the new version, so an upgraded file answers as
  the file it replaced did.
- **Shared rows for both readings.** A row of a file that states an
  older version, or none, holds the old answer; a row of a file that
  states the new version holds the new one; and an `upgrade` row holds
  the rewrite. Each answer is obtained by running both engines and
  requiring them to agree
  ([The parity probe](testing.md#the-parity-probe)).
- **A changelog line**, naming the form, its old and its new answer,
  and the release the new one starts at.

## The first change after 0.77

The table is empty until then, and neither engine reads it: a reading
with no entry would be code no test reaches (ADR-103), and
`aontu upgrade` only restates the version. So the first change of
meaning after 0.77 also brings:

- the table's reading, in both engines;
- `aontu upgrade`'s rewriting of forms, beside its restating of the
  version;
- a ruling on where canon and the hash are taken. The design takes
  them after the translation, so canon writes the new form, one the
  file never wrote, which the retired record ADR-080 forbids of a
  built-in, since canon writes a built-in under the name the document
  wrote. Either canon is taken before the translation, or a translation
  between versions is ruled no rewriting in that record's sense.
