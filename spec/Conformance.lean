import Conformance.Search

/-!
# The conformance library

Shared rows of `test/spec`, which every implementation has to pass, stated as theorems about the
specification and proved. The specification does not import this library, and nothing here computes
an answer: a row that the search cannot prove is proved by hand or left unchecked.
-/
