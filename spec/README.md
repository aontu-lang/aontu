# The specification

A formal statement, in Lean 4, of what an aontu document means. It says
what holds and never how to find it, so nothing in it runs on a
document. The [language reference](../docs/reference-language.md) says
the same in prose. The specification is being rewritten and is
incomplete: [`Aontu.lean`](Aontu.lean) lists the modules it has so far.

## Build and run

`make spec`, or `cd spec && lake build --wfail`, checks it with the Lean
release named in [`lean-toolchain`](lean-toolchain). There is nothing to run.
