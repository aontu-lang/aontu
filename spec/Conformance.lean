import Conformance.Rows.Scalars
import Conformance.Rows.Containers
import Conformance.Rows.Defaults
import Conformance.Rows.Generation
import Conformance.Rows.References
import Conformance.Rows.Seals
import Conformance.Rows.Marks
import Conformance.Rows.Trials
import Conformance.Rows.Calls
import Conformance.Rows.Generators
import Conformance.Rows.Verdicts
import Conformance.Rows.Links

/-!
# The conformance library

Shared rows of `test/spec`, which every implementation has to pass, stated as theorems about the
specification and proved. The specification does not import this library, and nothing here computes
an answer: a row that the search cannot prove is proved by hand or left unchecked.
-/
