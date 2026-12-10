---
description: State the engine's language version in each file with `aontu upgrade`, gate a repository on it in CI, and read what a refusal of a newer or malformed declaration means.
group: validate-evolve
order: 70
---

# Upgrade a file's language version

A file says which version of the language it's written in with
`%aontu = { version: "x.y" }`, and an engine refuses a file that states
a version newer than its own. A file that states none reads as 0.77,
the first version that reads the declaration. `aontu upgrade` writes
the engine's version into a file, so the file says which language it's
written in and an older engine refuses it rather than misread it. What
a version means is in the language reference,
[The language version](../reference-language.md#the-language-version-aontu).

Write this as `service.aontu`, a file that states no version:

<!-- test: scenario upgrade -->
<!-- test: file service.aontu -->
```aontu
# The web service, as deployed.

port: 8080
host: "0.0.0.0"
```

## See what it writes

With a file and no option, the verb prints the upgraded text and
touches nothing:

<!-- test: run -->
```sh
$ aontu upgrade service.aontu
# The web service, as deployed.
%aontu = version: "0.77"

port: 8080
host: "0.0.0.0"
```

The declaration is one line, after the comment that opens the file,
and nothing else moves. A comment that runs straight into an entry is
that entry's, so the declaration goes before it instead. The inserted
line keeps a file in the agreed form, so `aontu fmt --check` passes on
the upgraded file wherever it passed before.

## Rewrite the files, and gate CI on them

`--write` rewrites each file in place, and only when it would change.
`--check` says whether it would, and is the gate:

<!-- test: run -->
```sh
$ aontu upgrade --check service.aontu
service.aontu
$ echo $?
1
$ aontu upgrade --write service.aontu
$ aontu upgrade --check service.aontu
$ echo $?
0
```

`--check` prints the name of every file that doesn't state the engine's
version and exits 1 when there is one, so a pipeline step of
`aontu upgrade --check *.aontu` fails the build on a file that doesn't,
and names it. The verb reads the files it's given and no other: an
include isn't followed, since each file states its own version, so
name every file you want upgraded.

## Move a file that states an older version

A file that states an older version gets the engine's version in its
place, and the declaration keeps its other fields. Write `worker.aontu`:

<!-- test: file worker.aontu -->
```aontu
%aontu = { version:"0.76" owner:"infra" }
queue: "jobs"
```

<!-- test: run -->
```sh
$ aontu upgrade --diff worker.aontu
--- a/worker.aontu
+++ b/worker.aontu
@@ -1,2 +1,2 @@
-%aontu = { version:"0.76" owner:"infra" }
+%aontu = { version:"0.77" owner:"infra" }
 queue: "jobs"
```

Only the version string changes, inside its own quotes. A longer
version, `"0.77"` in place of `"0.5"`, can carry a map written on one
line past 80 columns, which `aontu fmt` then lays out over several
lines, so where CI checks both, run `aontu fmt --write` after
`aontu upgrade --write`. `--diff` is the change to read before you
rewrite a file you didn't write.

## Read a refusal

The verb refuses a file that states a version newer than the engine's,
and writes nothing. Write `next.aontu`:

<!-- test: file next.aontu -->
```aontu
%aontu = version: "99.0"
port: 8080
```

<!-- test: run -->
```sh
$ aontu upgrade next.aontu
aontu: next.aontu was not upgraded
$: version_newer [parse]
...
$ echo $?
4
```

The file is for a later engine: run it with that one. If it's in this
engine's language after all, state this engine's version in it by
hand. The verb refuses a declaration that isn't of the form
`{ version: "x.y" }` as `version_form`, and a file whose top level is
a list or a single value as `version_place`, since a declaration would
change what it holds. `aontu explain` gives the repair for each code.

The verb's options and exit codes are in the
[API reference](../reference-api.md#aontu-upgrade).
