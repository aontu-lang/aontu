import Conformance.Search

/-! Rows of verdicts. -/

namespace Aontu

variable {H : Host}

theorem «def-verdict.tsv:e72» : Vet H {} (doc [] (.map [("v", false, .pref 1 (.lit (int 1)))]
    none)) (.map [("v", float (3 / 2))]) .invalid := by
  row_invalid standing (.map [("v", int 1)])

theorem «def-verdict.tsv:e46» : Vet H .unfilled (doc [] (.map [("v", false, .or [(0, .lit (int 1)),
    (0, .lit (int 2))])] none)) (.map [("v", int 1)]) .valid := by
  row_valid (.map [("v", int 1)]) standing (.map [("v", int 1)]) (.map [("v", int 1)])

theorem «def-verdict.tsv:n124» : Vet H {} (doc [] (.map [("v", false, .kind (.leaf .biginteger))]
    none)) (.map [("v", float 1)]) .invalid := by
  row_invalid standing (.map [("v", big 1)])

end Aontu
