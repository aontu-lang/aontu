import Oracle.Base
import Oracle.Bounds
import Oracle.Choice
import Oracle.PathsSources
import Oracle.Gen
import Oracle.Verdicts
import Oracle.Alias
import Oracle.PathsRefs
import Oracle.PathsLinks
import Oracle.PathsLate
import Oracle.PathsAnnotation
import Oracle.Trials
import Oracle.Subsume
import Oracle.Fragment
import Oracle.SubsumeDocs
import Oracle.Forms
import Oracle.Calls
import Oracle.CallsTemplates
import Oracle.SubsumeRows
import Oracle.FailedDefault
import Oracle.Custom
import Oracle.EmitData
import Oracle.LinkClimb
import Oracle.Gaps
import Oracle.DataArgs
import Oracle.Waits
import Oracle.FilterRanks
import Oracle.At
import Oracle.PackKey
import Oracle.AtMaybe
import Oracle.MarkedMembers
import Oracle.PackKeyPaths
import Oracle.AtRefusedKey
import Oracle.QuotedSegment
import Oracle.Range
import Oracle.PrefOperand
import Oracle.PatternLists
import Oracle.ArmAlone
import Oracle.OneValue
import Oracle.TextValue
import Oracle.ArgValue
import Oracle.SourceBeneath
import Oracle.OwnLength
import Oracle.SealedTemplate
import Oracle.SealedValue
import Oracle.SealedArrives
import Oracle.SealedMade
import Oracle.SealedBeneath
import Oracle.TemplatesMet
import Oracle.Records
import Oracle.PlaceTop
import Oracle.TemplateCopy
import Oracle.RelativeRecursion
import Oracle.CopyOpens
import Oracle.UntakenPaths
import Oracle.EmitBodyFilter
import Oracle.MaybeEmpty
import Oracle.PackKeyWaits
import Oracle.RootQuoted
import Oracle.Index
import Oracle.Outer
import Oracle.ReplaceKey
import Oracle.NamedTableFilter
import Oracle.NamedTableMap
import Oracle.WholeFiles
import Oracle.RootAddrs
import Oracle.RootPaths
import Oracle.ScalarTypes
import Oracle.Identifiers
import Oracle.PlusPaths
import Oracle.BareSpreads
import Oracle.ResultCycles
import Oracle.ChecksWait
import Oracle.ResultsApart
import Oracle.RelativeSteps
import Oracle.DefaultsRead
import Oracle.ArmsBeside
import Oracle.ReadsBack
import Oracle.DefaultReadings
import Oracle.OwnPlace
import Oracle.ArmCycles

/-!
# The oracle

Enumerates every value of the fragment up to one meet against a set of
data, and prints each case with the definition's verdict. The
verdict comes from `check`, which `check_iff` makes the definition's on
every value that reads no reference: `vals_checkable` proves every value
here is one, `instances_wellFormed` proves every instance a value, and
`verdict_exact` puts the three together.
-/

open Aontu
open Case

/-- The middle of the `paths` rows, a function of its own so that `main`'s
compiled form stays shallow. -/
def pathRowsMid : IO Unit := do
  atMaybeRows
  markedMemberRows
  pendingMarkRows
  packKeyPathRows
  atRefusedKeyRows
  quotedSegmentRows
  rangeRows
  emitBodyFilterRows
  maybeEmptyRows
  packKeyWaitRows
  rootQuotedRows
  indexUpRows
  outerRows
  replaceKeyRows
  namedTableFilterRows
  namedTableMapRows
  rootPathRows
  wholeFileRows
  rootAddrRows
  IO.println "# A bare close() and a bare open() beside path references follow in rows"
  IO.println "# dirp0 on: a sealed place's copy sealed, close() beside a reference sealing"
  IO.println "# the terms read there, open() beside one lifting the target's seal, and"
  IO.println "# close() at the document's root."
  pathRows "dirp" directivePathCases
  IO.println "# A bare directive beside a path at more places follows in rows db0 on: the"
  IO.println "# copy sealed with the keys its target holds, beside a map and a second path,"
  IO.println "# in a template, under a default and in an arm, and a path inside the terms"
  IO.println "# a directive seals, at the root, in a template and in copy's argument."
  pathRows "db" directiveBesideCases
  IO.println "# A bare open() beside a close in one written meet follows in rows sxp0 on"
  IO.println "# (ruling 97), at the document's root and beside a path: a conflict where it"
  IO.println "# stands, and a seal a path brings still lifted by the open() beside it."
  pathRows "sxp" sealClashPathCases
  IO.println "# A link's template read where it lands, at the link's target (ruling 50),"
  IO.println "# follows in rows ll0 on."
  pathRows "ll" linkLandCases
  IO.println "# More of a link's template read where it lands follows in rows lr0 on: a"
  IO.println "# target that isn't the link's sibling, a path deeper in the template, a call"
  IO.println "# over such a path, a member the target doesn't declare, and two links into"
  IO.println "# one target."
  pathRows "lr" linkReadCases
  IO.println "# A path in a link's template that climbs past the template reads where the"
  IO.println "# link is written (ruling 92), in rows lc0 on: past the template by one step"
  IO.println "# and by two, from deeper in it, beside a path that stays inside, under a"
  IO.println "# call, past the top and in a declaration's body."
  pathRows "lc" linkClimbCases
  IO.println "# A recursive name whose body links back to it follows in rows rx0 on: a use"
  IO.println "# of it alone stays residual, and one met with a map unfolds."
  pathRows "rx" recursiveLinkCases
  IO.println "# A recursive name met with a kind, a disjunction and another recursive name"
  IO.println "# follows in rows rm0 on: a kind picks among the name's branches as structure"
  IO.println "# does, a disjunction meets it arm by arm, and two names met hold both."
  pathRows "rm" residualMeetCases
  IO.println "# A use of a recursive name whose body reads its own place reads as a copy"
  IO.println "# of the body placed where it stands, at each level the data or the schema"
  IO.println "# reaches (ruling 26), in rows rr0 on."
  pathRows "rr" recursiveCopyCases
  IO.println "# A match whose scrutinee the schema leaves open waits for the data (ruling 49),"
  IO.println "# in rows os0 on."
  pathRows "os" openSelectCases
  IO.println "# A match whose scrutinee generates no value takes the arm no data could change"
  IO.println "# (ruling 87), in rows ca0 on: an arm the scrutinee sits below is taken, one"
  IO.println "# that shares nothing with it is passed over, and any other waits for the data."
  pathRows "ca" certainSelectCases
  IO.println "# A spread's template that holds two defaults of the picked rank that disagree is"
  IO.println "# the schema's error where it is written, whatever the data (ruling 90), in rows"
  IO.println "# tc0 on."
  pathRows "tc" templateClashCases
  IO.println "# A default that reaches a disjunction as an arm, by a call, a name, a path or a"
  IO.println "# meet, stands as the arm it is, of its rank with no parent type (ruling 89), in"
  IO.println "# rows da0 on, and a match's result that is one in rows as0 on."
  pathRows "da" armStandsCases
  pathRows "as" armStandsSelectCases
  IO.println "# A match, a nof, a must or a when that tries a call that waits waits with it,"
  IO.println "# whichever way the value would go (#432), in rows wt0 on; a call in a spread's"
  IO.println "# template, and one in a result the value doesn't take, makes nothing wait."
  pathRows "wt" waitCases
  IO.println "# A call that waits inside contains, rest, len and a starred branch waits with"
  IO.println "# it (ruling 91), in rows wx0 on, beside the same forms over a value that"
  IO.println "# doesn't wait."
  pathRows "wx" waitMoreCases
  IO.println "# A filter keeps a child each of whose values its condition admits, whatever"
  IO.println "# ranks the meet stacks on a preferred arm (ruling 51, #963), in rows fq0 on:"
  IO.println "# under --no-fill, data that leaves a kept member out is incomplete."
  pathRows "fq" filterRankCases
  IO.println "# A path in a lone preference's value that names nothing there is the schema's"
  IO.println "# error whatever the data, as it is outside a preference (ruling 53), in rows"
  IO.println "# sy0 on; a path the term beside the preference answers stands, and one in a"
  IO.println "# preferred arm fails that arm alone. The same preference follows as an optional"
  IO.println "# member, under a rider, in a call, as a declaration's body and as a spread's"
  IO.println "# template, which is no error until a member reads it."
  pathRows "sy" strayPathCases
  IO.println "# The same path under a check inside a lone preference is an error whichever"
  IO.println "# argument holds it, in rows sc0 on. An arm whose path leads into its own place"
  IO.println "# and names nothing there fails alone where nothing supplies the member, and two"
  IO.println "# such arms leave the schema none, in rows sa0 on."
  pathRows "sc" strayCheckCases
  pathRows "sa" strayArmCases
  IO.println "# A match whose scrutinee, and a must whose condition, reads the place the term"
  IO.println "# stands at reads what the rest of the document holds there, in rows sr0 on."
  pathRows "sr" selfReadCases
  IO.println "# One document in three orders follows in rows od0 on: a type and a"
  IO.println "# subtype of it that name each other by path, the subtype written first, the"
  IO.println "# type written first, and the use written above both, each against no data,"
  IO.println "# data that keeps the type and data that breaks it. The definition reads the"
  IO.println "# three orders alike (`order_verdicts_agree`)."
  pathRows "od" orderCases
  IO.println "# Definitions that reach each other by path follow in rows mp0 on: a path"
  IO.println "# that reaches itself through other paths names a recursion, as a name does,"
  IO.println "# whatever the order. A required member and an optional way back, a pair, a"
  IO.println "# ring of three, a list's elements, and a relation to a subtype of the type"
  IO.println "# that declares it, by name and by path."
  pathRows "mp" mutualPathCases

/-- The seal rows of the `paths` fragment, a function of their own as
`pathRowsMid` is. -/
def pathRowsSealed : IO Unit := do
  IO.println "# `close()` seals a spread's template with every other level it holds (ruling"
  IO.println "# 105, #1103), in rows ct0 on: a sealed list or map whose template is a map, a"
  IO.println "# list, or holds a template of its own, against a member with a key more and"
  IO.println "# one that fits; a member the sealed bag declares, which meets the sealed"
  IO.println "# template too; the seal through a path, a name, an arm, a default, `super`,"
  IO.println "# `copy` and a bare `open()` beside a path; and a template or a member held by"
  IO.println "# `open()`, which stays open."
  pathRows "ct" sealedTemplateCases
  IO.println "# A bare `close()` seals the value its place ends up with (ruling 98, #998), in"
  IO.println "# rows sv0 on: a path's copy of a place sealed beside a path, written first,"
  IO.println "# through a second path, at a member and a level beneath, and under a bare"
  IO.println "# `open()`, which lifts the seal the copy carries; a bare `close()` beside"
  IO.println "# `copy`, `super` and `pref`, with one beneath the place it seals, in a"
  IO.println "# definition's body, in two maps met and beside another map; and a `copy` of a"
  IO.println "# sealed value, of a list, and beside a bare `open()`."
  pathRows "sv" sealedValueCases
  IO.println "# `close()` seals what arrives as it seals what is written (ruling 119, #1124),"
  IO.println "# in rows sw0 on: a sealed list whose template is a name, a path, a meet, a"
  IO.println "# call, or holds a template of its own, against an element with a key more and"
  IO.println "# one that fits; a template held open, where it is written or in the name's"
  IO.println "# body, and one that is a choice, which stay open; a member that arrives, in a"
  IO.println "# map and in a list; `close(v)` over a name, a path and a meet, which seals its"
  IO.println "# own level whatever holds it open; and a path's copy of a sealed place, sealed"
  IO.println "# where it stands, with `open()` over the place lifting a member's seal and"
  IO.println "# leaving the template's."
  pathRows "sw" sealedArrivesCases
  IO.println "# A bare `close()` seals what a generator makes at its place (ruling 121,"
  IO.println "# #1128), in rows sb0 on, as it seals a value written there: `each`, `pack`,"
  IO.println "# `apply` and `maybe` beside the directive, on either side, against a key"
  IO.println "# more, an element more and the value made; a literal or a validator beside"
  IO.println "# the call; a bare `open()` at the place and `open(v)` around the call, which"
  IO.println "# lift the seal from the members and leave the length; the directive and the"
  IO.println "# call as a spread's template; a source the data gives; a path's copy of the"
  IO.println "# place; a bare `close()` in the template a call writes; the directive beside"
  IO.println "# `pref` and `super` over a path; and the directive last, after a literal, a"
  IO.println "# call and a kind. Rows se0 on hold the same beside `filter` and beside a"
  IO.println "# `match`, whose scrutinee the document or the data gives, and one that"
  IO.println "# reads its own place: through a default the data overrides, a level down,"
  IO.println "# a map the data gives in part, and a pattern that is a path; and, from"
  IO.println "# se111 on, two of those selections with no directive."
  pathRows "sb" sealedMadeCases
  pathRows "se" sealedMadeSelectCases
  IO.println "# A bare `close()` seals its place at every depth, whatever made the value"
  IO.println "# there (ruling 128, #1182), in rows sk0 on: `each` and `pack` at a member"
  IO.println "# beneath the directive, against a key more, an element more and the value"
  IO.println "# made, in two statements, at an element and two levels beneath; a literal"
  IO.println "# met with the call in another statement; a source the data gives; a path's"
  IO.println "# copy of the place; the directive in a spread's template; `copy` of the call"
  IO.println "# and a literal met with it; and a call held open, a choice, a hidden call"
  IO.println "# and a member that says itself whether it is sealed. From sk93 on, a path"
  IO.println "# beneath the directive: at a member, through `copy`, two levels beneath, at"
  IO.println "# an element and in two statements, a path to a scalar, and one to a value"
  IO.println "# held open, which stays open. From sk117 on, `filter` beneath the directive,"
  IO.println "# a `match` whose result is a call, and a `match` beneath the directive, its"
  IO.println "# scrutinee read beside the member and through a path."
  pathRows "sk" (sealedBeneathCases ++ sealedBeneathSelectCases)


/-- The rows of a term whose arms all hold one value, read as that value, a
function of its own as `pathRowsMid` is. -/
def pathRowsOneValue : IO Unit := do
  IO.println "# A term whose arms all hold one value is that value for a call (ruling 113,"
  IO.println "# #1108), in rows ov0 on, whatever the arms' ranks and whoever wrote them, the"
  IO.println "# parent type of a lone preference being no arm: several defaults of one value"
  IO.println "# a meet makes, arms a document writes, two ranks met, under `+`, `add`, the"
  IO.println "# folds, `sort` and `join`; arms that differ wait as they did; and two ranks"
  IO.println "# met reach an arm of a disjunction with no parent type, as ruling 89 has it."
  pathRows "ov" oneValueCases
  IO.println "# A call on text reads such a term as that value too (ruling 120, #1118), in"
  IO.println "# rows tv0 on: each argument of `upper`, `lower`, `esc`, `usc`, `encode`,"
  IO.println "# `decode`, `rep`, `split`, `translate`, `nom`, `abnf` and `parse` over a lone"
  IO.println "# default and over a default written beside its own value; `upper` over each"
  IO.println "# way a term holds one value; a choice whose arms differ and a default of the"
  IO.println "# wrong kind, each refused as it was; and data that takes the default,"
  IO.println "# overrides it and refuses what the call makes."
  pathRows "tv" textValueCases
  pathRowsArgValue

/-- The last of the `paths` rows, a function of their own as `pathRowsMid`
is. -/
def pathRowsLast : IO Unit := do
  IO.println "# Two templates that meet at one bag and share no value are the schema's"
  IO.println "# error whatever the data (ruling 129, #1164), in rows tm0 on: element and"
  IO.println "# member templates, three that meet, choices, and templates a level down;"
  IO.println "# two that share a value stand. A template that is a conflict in itself is"
  IO.println "# read only against an element: alone, beside a bare `close()`, met with one"
  IO.println "# written alike but for the order of a map's members and a meet's terms, and"
  IO.println "# a level down."
  pathRows "tm" templatesMetCases
  pathRowsSourceBeneath

set_option maxRecDepth 2048 in
def main (args : List String) : IO UInt32 := do
  match args with
  | [] =>
    IO.println "# Generated by `lake exe oracle` (spec/Oracle.lean) from the definition in"
    IO.println "# spec/Aontu: every value of the fragment up to one meet (600) against 24"
    IO.println "# instances, the first 16 in rows c0 to c9599 and the other 8 after them,"
    IO.println "# as `verdict` rows whose expectation is the verdict `check` gives, which"
    IO.println "# `check_iff` makes the definition's own: a value it admits is `valid`, or an"
    IO.println "# `error` where `vet` reads the value as ill-formed (`rowDoc_error_exact`) and"
    IO.println "# it writes no `nil`, and a refusal is written as the three classes it may be."
    IO.println "# Each row runs plain `vet`, its data written in aontu, exact numbers marked `0d`."
    IO.println "# Regenerate with `make spec`; never edit by hand. The cases the ports do"
    IO.println "# not yet answer this way are listed in spec/ledger.tsv."
    IO.println "# The words `map` and `list` follow in rows k0 on: each alone, under a key,"
    IO.println "# and in a few meets (13 values), against all 24 instances."
    rows "c" vals [first, more]
    rows "k" kindVals [instances]
    IO.println "# A scalar type by the convention of `path()`, `semver`, met with every"
    IO.println "# other kind follows in rows st0 on (decision 137 of the design note's §7):"
    IO.println "# a conflict but with itself, its kind and `any`, a value of the type met"
    IO.println "# with a string that spells it among them, each case in the three modes of"
    IO.println "# `oracle verdict`."
    verdictRows "st" typedMeetCases
    IO.println "# The kinds `date`, `time`, `datetime` and `duration` and their values met"
    IO.println "# with the other kinds follow in rows tk0 on (decision 152), each a conflict"
    IO.println "# but with itself, its kind and `any`, then the formats of their grammars"
    IO.println "# against strings and values, and a value against `len`, a string bound"
    IO.println "# and `string & empty()`, which read no text of it, each case in the three"
    IO.println "# modes of `oracle verdict`."
    verdictRows "tk" dtMeetCases
    IO.println "# The kinds `uuid`, `uri`, `ipv4`, `ipv6`, `email` and `bytes` and their"
    IO.println "# values met with the other kinds follow in rows ik0 on (decision 154), each a"
    IO.println "# conflict but with itself, its kind and `any`, two values of one type standing"
    IO.println "# where their canonical texts are one, a range with no address inside it"
    IO.println "# standing and one whose ends cross refused; then the formats of the five"
    IO.println "# grammars against strings and values, and a value against `len`, a string"
    IO.println "# bound, `string` and `string & empty()`, which read no text of it, each case"
    IO.println "# in the three modes of `oracle verdict`."
    verdictRows "ik" identMeetCases
    IO.println "# Values of `bytes` met with each other, with the kind and with `len`, which"
    IO.println "# counts their bytes, follow in rows bk0 on (decision 155), then the formats"
    IO.println "# `base64`, `base64url` and `hex` against strings and a value."
    verdictRows "bk" bytesMeetCases
    return 0
  | ["bounds"] =>
    IO.println "# Generated by `lake exe oracle bounds` (spec/Oracle.lean) from the definition"
    IO.println "# in spec/Aontu: the bounds beyond min, max, and mulof (above, below, the"
    IO.println "# string bounds, neq, len, unique), each alone and under a key, and the meets"
    IO.println "# of eight of them pairwise (115 values), against 30 instances, as `verdict`"
    IO.println "# rows whose expectation is the verdict `check` gives, which `check_iff`"
    IO.println "# makes the definition's own; a refusal is written as the three classes it"
    IO.println "# may be. Each row runs plain `vet`, its data written in aontu."
    IO.println "# Regenerate with `make spec`; never edit by hand. The cases the ports do"
    IO.println "# not yet answer this way are listed in spec/ledger.tsv."
    rows "b" boundVals [boundInstances]
    IO.println "# The order of `semver` follows in rows sb0 on (decision 137): its kind, a"
    IO.println "# value, bounds at each end set where precedence decides, and bounds met,"
    IO.println "# against values of the type about each end, a string and a number."
    rows "sb" typedBoundVals [typedInstances]
    IO.println "# The order of `duration` follows in rows tb0 on (decision 153): its kind, a"
    IO.println "# value and bounds at P1M, P28D, P31D, P1Y, P146097D and P400Y1M, a bound"
    IO.println "# admitting only what the order places inside it, and bounds met, against"
    IO.println "# durations about each end, those the order leaves unplaced among them."
    rows "tb" durBoundVals [durInstances]
    IO.println "# The orders of `date`, `time` and `datetime` follow in rows tm0 on: each"
    IO.println "# kind, bounds at a leap day, a leap second and a fraction, and a range whose"
    IO.println "# ends cross, against values about each end and a string."
    rows "tm" clockBoundVals [clockInstances]
    IO.println "# The orders of `uuid`, `uri`, `ipv4`, `ipv6` and `email` follow in rows ib0"
    IO.println "# on (decision 154): an address by its numbers and not its text, a UUID by its"
    IO.println "# bits, a URI and a mailbox by code point, a range with no address inside it"
    IO.println "# and one whose ends cross, against values about each end, a string and a"
    IO.println "# number."
    rows "ib" identBoundVals [identInstances]
    IO.println "# The order of `bytes` follows in rows bb0 on (decision 155): byte by byte,"
    IO.println "# unsigned, a sequence below a longer one it begins and the empty one least,"
    IO.println "# and `len`, which counts bytes, against values about each end, a string and"
    IO.println "# a number."
    rows "bb" bytesBoundVals [bytesInstances]
    return 0
  | ["choice"] =>
    IO.println "# Generated by `lake exe oracle choice` (spec/Oracle.lean) from the definition"
    IO.println "# in spec/Aontu: disjunction and preference over scalars, kinds, bounds, and"
    IO.println "# sealed lists, with a few meets, each alone and under an optional key (50"
    IO.println "# values), against 22 instances, as `verdict` rows whose expectation is the"
    IO.println "# verdict `check` gives, which `check_iff` makes the definition's own; a"
    IO.println "# refusal is written as the three classes it may be. No map stands in an arm"
    IO.println "# and no preference under a required key, where the verdict is the"
    IO.println "# evaluator's question. Each row runs plain `vet`, its data written in aontu."
    IO.println "# Regenerate with `make spec`; never edit by hand. The cases the ports do"
    IO.println "# not yet answer this way are listed in spec/ledger.tsv."
    rows "d" choiceVals [choiceInstances]
    return 0
  | ["gen"] =>
    IO.println "# Generated by `lake exe oracle gen` (spec/Oracle.lean) from the definition in"
    IO.println "# spec/Aontu: what evaluation singles out, `Output`, on literals, preferences"
    IO.println "# and disjunctions with their ranks, maps and lists with defaults and spreads,"
    IO.println "# and meets of these, as `gens` rows whose expectation is the JSON of the"
    IO.println "# value `output` gives, which `output_iff` makes the definition's own. A value"
    IO.println "# that singles out nothing has no row until P5 names its class. Each row runs"
    IO.println "# evaluation on a document with the one key `v`."
    IO.println "# Regenerate with `make spec`; never edit by hand. The cases the ports do"
    IO.println "# not yet answer this way are listed in spec/ledger.tsv."
    IO.println "# Variables, each the value both runners bind for every row, follow in rows"
    IO.println "# i0 on, read as names the calling program declares."
    IO.println "# Path values follow in rows k0 on: path(p) generates its own address, two"
    IO.println "# meet by the prefix rule, the longer winning, and path admits each. A string"
    IO.println "# constraint or a trial holds of each address by its spelling, whatever the"
    IO.println "# order of the meets, in rows ks0 on."
    IO.println "# Lists that hold a marked element follow in rows gl0 on, read as a document"
    IO.println "# reads them: the list holds no position for the element."
    IO.println "# Numbers at so many significant digits follow in rows gs0 on:"
    IO.println "# `Number.significant` (spec/Aontu/Written.lean), written as the gen() call"
    IO.println "# both engines read."
    IO.println "# Numbers at so many places, at both counts, and as strings follow in rows gw0"
    IO.println "# on: `Number.rounded` and `Number.written`, in the same module."
    IO.println "# What a document writes under its output annotations follows in rows wa0 on:"
    IO.println "# `outputW` (spec/Aontu/Writing.lean), each value written by the record it"
    IO.println "# carries, a number rounded or as text, a boolean as a number or its name, a"
    IO.println "# string in a case, an address in a form, a map's keys in a style, and a value"
    IO.println "# written empty left out under empty: \"omit\"."
    genRows "g" genVals
    varRows "i"
    genRows "k" addrVals
    genRows "ks" spellVals
    readGenRows "gl" listGenVals
    significantRows "gs" significantCases
    writtenRows "gw" writtenCases
    writeRows "wa" writeCases
    nearGenRows
    defaultGenRows
    armsBesideGenRows
    IO.println "# What a document writes whose trial reads a member hide() leaves out, in rows"
    IO.println "# hm0 on."
    writeRows "hm" hiddenTrialGenCases
    readsBackGenRows
    defaultReadingsGenRows
    ownPlaceGenRows
    armCycleGenRows
    IO.println "# A filter keeps a child each of whose values its condition admits, whatever"
    IO.println "# ranks the meet stacks on a preferred arm (ruling 51, #963), in rows fr0 on."
    writeRows "fr" (filterRankDocs.map fun v => ([], v))
    IO.println "# Two records that reach one value meet as their union (rule 052, ruling 100),"
    IO.println "# in rows rd0 on: `Record.union` (spec/Aontu/Annotation.lean), each key with"
    IO.println "# every value either record holds, each once, the keys and the values in the"
    IO.println "# code-point order of their text, a `deprecate` record's the string itself and"
    IO.println "# any other's its canon text. Each row is a `canon` row, the canon"
    IO.println "# both engines write for the document: `meta` outermost with a record to each"
    IO.println "# layer of the union, around a `deprecate` call to each layer of its own."
    recordRows "rd" recordCases
    IO.println "# A value of `semver` generates its canonical text as a JSON string"
    IO.println "# (decision 137), alone, met with its kind or a bound, as a default and in"
    IO.println "# a map and a list, in rows sg0 on."
    genRows "sg" typedGenVals
    IO.println "# A value of `date`, `time`, `datetime` or `duration` generates its"
    IO.println "# canonical text as a JSON string (decision 152), alone, met with its kind"
    IO.println "# or a bound, as a default and in a map and a list, in rows tg0 on."
    genRows "tg" dtGenVals
    IO.println "# A value of `uuid`, `uri`, `ipv4`, `ipv6`, `email` or `bytes` generates its"
    IO.println "# canonical text as a JSON string (decisions 154 and 155), alone, met with its"
    IO.println "# kind, a bound or `len`, as a default and in a map and a list, in rows ig0 on,"
    IO.println "# then each canonical text the calls of `def-call.tsv` make, alone."
    genRows "ig" identGenVals
    return 0
  | ["verdict"] =>
    IO.println "# Generated by `lake exe oracle verdict` (spec/Oracle.lean) from the definition"
    IO.println "# in spec/Aontu: the verdicts of vet, each case a schema and a document under"
    IO.println "# the key v, run in the default mode, without the fill (noFill) and under"
    IO.println "# --partial (partial), as `verdict` rows whose expectation is the one class"
    IO.println "# `vet` gives, which `vet_iff` makes the definition's own: error where the"
    IO.println "# schema does not stand, invalid where the meet is dead, valid where it"
    IO.println "# singles out a value (and the data is an instance, without the fill), and"
    IO.println "# incomplete otherwise."
    IO.println "# Regenerate with `make spec`; never edit by hand. The cases the ports do"
    IO.println "# not yet answer this way are listed in spec/ledger.tsv."
    IO.println "# A size met with a container literal follows in rows l0 on: an error where"
    IO.println "# the size's upper half refuses the literal's count, the lower end waiting"
    IO.println "# for generation, and an optional member whose value generates an empty map"
    IO.println "# or list not counted."
    IO.println "# The marks follow in rows h0 on: hide() and type() leave a member of a map"
    IO.println "# out of the output, the member still meeting the data, and --no-fill reads"
    IO.println "# the schema's visible part. A list holds no position for an element a mark"
    IO.println "# of its own leaves out, in rows hl0 on."
    IO.println "# Path values follow in rows k0 on: the fill supplies a path value the data"
    IO.println "# leaves out, and none admits the string the data writes for it, since no"
    IO.println "# JSON text reads as an address. A string constraint or a trial holds of each"
    IO.println "# address by its spelling, in rows ks0 on: one the address passes leaves the"
    IO.println "# fill as it is, and one that refuses the address the value spells reads as"
    IO.println "# incomplete."
    IO.println "# Without the fill, a disjunction admits what any arm admits, whatever its"
    IO.println "# rank, so an arm beside the default that admits the data as written is"
    IO.println "# enough, in rows na0 on. A preference as an arm is its value alone, with no"
    IO.println "# parent type, which a lone preference keeps, in rows pa0 on. Defaults of one"
    IO.println "# rank fold into their meet, and of two ranks the lower one's wins while the"
    IO.println "# higher one's still constrains (ruling 41) and its default fills in under"
    IO.println "# the lower one's (ruling 42). An arm that was not a default stays one,"
    IO.println "# whichever side of the meet holds it (decision 43), in rows rk0 on."
    IO.println "# Each read mode's reading of a number the data writes follows in rows n0 on"
    IO.println "# (decisions 70 and 71), against each number kind: under --exact-numbers"
    IO.println "# (exactNumbers) its exact value, within the exactness budget, and otherwise"
    IO.println "# the double nearest it, a whole number no double holds and one beyond the"
    IO.println "# double's range refused, so the data is invalid."
    verdictRows "e"
    verdictRows "l" lenCases
    verdictRows "h" markCases
    verdictRows "hl" markListCases
    verdictRows "k" addrVetCases
    verdictRows "ks" spellVetCases
    verdictRows "na" armCases
    verdictRows "pa" prefArmCases
    verdictRows "rk" rankFoldCases
    IO.println "# A lone default whose own value fails is a conflict where it stands, as both"
    IO.println "# ports report it: an error alone, under a key, met and preferred twice; an arm"
    IO.println "# that holds one drops; a spread's template that holds one refuses each member;"
    IO.println "# and a default only a meet refuses is no conflict (failed_verdict_exact)."
    verdictRows "fd" failedCases
    readRows "n"
    IO.println "# Schemas of `semver` against data follow in rows sv0 on (decision 137): a"
    IO.println "# string against the kind and a bound, refused, a string against"
    IO.println "# `format(\"semver\")`, which reads the type's grammar, and values against"
    IO.println "# values, the kind and bounds, `neq` reading the whole text."
    verdictRows "sv" typedVetCases
    return 0
  | ["alias"] =>
    IO.println "# Generated by `lake exe oracle alias` (spec/Oracle.lean) from the definition"
    IO.println "# in spec/Aontu: documents with alias declarations, each case its declarations"
    IO.println "# and a schema under the key v against a document under the key v, run in the"
    IO.println "# default mode, without the fill (noFill) and under --partial (partial), as"
    IO.println "# `verdict` rows whose expectation is the one class `vet` gives, which `vet_iff`"
    IO.println "# makes the definition's own. A document reads as its expansion; a name declared"
    IO.println "# nowhere, or names that break the alias-cycle rule, are an error. A recursive"
    IO.println "# name is a residual that expands against the data, as far as it goes."
    IO.println "# Regenerate with `make spec`; never edit by hand. The cases the ports do"
    IO.println "# not yet answer this way are listed in spec/ledger.tsv."
    IO.println "# The riders follow in rows r0 on: meta() and deprecate() judging as their"
    IO.println "# values, ident() on an alias's value, and ident() anywhere else, an error,"
    IO.println "# in a body no reference reads as in one a reference does."
    IO.println "# The marks under the names follow in rows n0 on: a reference copies a body"
    IO.println "# with its marks cleared at every depth, and a mark written at the reference"
    IO.println "# stays."
    IO.println "# The seal a reference puts on a type() value follows in rows o0 on: the copy"
    IO.println "# admits nothing the definition does not declare, at any depth, and a"
    IO.println "# recursive name takes none."
    IO.println "# open() follows in rows op0 on: every seal in its value lifted, at every"
    IO.println "# depth, a spread's template kept as written, a member written open() under"
    IO.println "# a sealed map held open, open() beside a sealed term lifting nothing there,"
    IO.println "# and the seal on a type() value's copy lifted by open() around the"
    IO.println "# reference and stopped by open() inside it."
    IO.println "# A bare open() and a bare close() follow in rows dir0 on, directives on"
    IO.println "# their place: close() seals the place once its terms have met, and every"
    IO.println "# level beneath it but those held open; open() lifts every seal at its"
    IO.println "# place, at every depth; close() wins at its own level; the places beneath"
    IO.println "# are read first; a disjunction's arm and a spread's template are places of"
    IO.println "# their own, and a directive beside one disjunction or lone preference"
    IO.println "# reaches each of its arms, read with the terms beside it."
    IO.println "# A bare open() beside a close in one written meet follows in rows sx0 on"
    IO.println "# (ruling 97): a conflict where it stands, as 1 & 2 is, so an error at a"
    IO.println "# place of its own and an arm that drops out, with what stays valid, as only"
    IO.println "# the operands of one written meet clash, a parenthesis read through."
    IO.println "# The shorthand { %a %b } follows in rows sh0 on (P10): a set of names stands"
    IO.println "# for the map that binds each one under its own key, its names apart by"
    IO.println "# spaces or by commas, alone or under a key."
    IO.println "# A destructure over a term that isn't a load follows in rows ds0 on (P10):"
    IO.println "# a map, a number, a name, a name taken under another and two names, each an"
    IO.println "# error, since no source stands under it."
    aliasRows "a"
    aliasRows "r" riderCases
    aliasRows "n" markAliasCases
    aliasRows "o" sealCases
    aliasRows "op" openCases
    aliasRows "dir" directiveCases
    aliasRows "sx" sealClashCases
    shortRows "sh"
    aliasRows "ds" destrCases
    return 0
  | ["paths"] =>
    IO.println "# Generated by `lake exe oracle paths` (spec/Oracle.lean) from the definition"
    IO.println "# in spec/Aontu: documents with paths, each case its declarations and a map"
    IO.println "# as the schema against a map as the document, run in the default mode,"
    IO.println "# without the fill (noFill) and under --partial (partial), as `verdict` rows"
    IO.println "# whose expectation is the one class `vet` gives the document with its paths"
    IO.println "# read as names, which `vetP_iff` makes the definition's own. A path resolves"
    IO.println "# in the schema's own tree, through maps and lists and through nothing else,"
    IO.println "# and reads as the term at its position in the schema met with the data; a"
    IO.println "# path to nothing is an error, as is a document that reads only by its own"
    IO.println "# paths. Regenerate with `make spec`; never edit by hand. The cases the ports"
    IO.println "# do not yet answer this way are listed in spec/ledger.tsv."
    IO.println "# Paths through the riders follow in rows q0 on, which a path reads through,"
    IO.println "# and key(n) reached through a path or a name, read where it lands, in rows r0 on."
    IO.println "# Relative paths, made absolute where each stands, follow in rows j0 on, with"
    IO.println "# the bodies read at an alias's own place written again after the schema in"
    IO.println "# rows jl0 on, and"
    IO.println "# maybe, absence where all that is wrong with a path is that it names nothing,"
    IO.println "# in rows mb0 on, a list holding no position for absence in rows la0 on,"
    IO.println "# and pref, each literal a preference and each preference a"
    IO.println "# rank weaker, in rows pf0 on. Paths into a call's output, which resolve in the"
    IO.println "# root with its calls made, follow in rows pc0 on, and move, a preference of"
    IO.println "# the value a path reads with its source hidden, in rows mv0 on. Paths into"
    IO.println "# what a call over a path makes, which resolve a round later, follow in rows"
    IO.println "# rn0 on, and relate, a link that keeps its address, its template met into"
    IO.println "# its target, in rows rf0 on. A relation whose value holds a link at"
    IO.println "# each leaf follows in rows rl0 on, a constraint met with relate() before its"
    IO.println "# value, which meets the value as any meet does, in rows rh0 on, and links"
    IO.println "# read where they land, in a spread's template or copied by a path"
    IO.println "# reference, a relative address read where the copy stands, in rows ld0"
    IO.println "# on, and in a generator's template, at each member"
    IO.println "# of its output, in rows lg0 on. Spreads whose templates read their member's"
    IO.println "# place, each read at each member there is, follow in rows sp0 on, and"
    IO.println "# sources loaded in place, each a file of test/spec/files the definition"
    IO.println "# declares as a term, in rows lf0 on."
    IO.println "# Generators whose templates read their member's place through a relative"
    IO.println "# path, each read at each member of the output, follow in rows gt0 on, a spread"
    IO.println "# such a template holds, read at each member, a member the data adds among them,"
    IO.println "# in rows sg0 on, a written nil, which forbids an optional member and leaves a"
    IO.println "# required one unmet and an arm that holds one refusing (ruling 54), in rows"
    IO.println "# nl0 on, and"
    IO.println "# templates that meet their own hole, each member kept and met with the rest,"
    IO.println "# the `_ & …` idiom, in rows ib0 on, generators an emit's body holds, their"
    IO.println "# templates read where each instance lands in the output, in rows eg0 on,"
    IO.println "# with a filter there in rows eh0 on, the same through a named table in rows"
    IO.println "# ng0 on, and beside a key(n) in rows kr0 on, a"
    IO.println "# filter's condition, read where the member it tries lands, in rows fc0 on,"
    IO.println "# bounds written over terms, each the bound its terms name, in rows bd0 on, and"
    IO.println "# bounds over a relative path in a generator's template or a filter's"
    IO.println "# condition, each read where its instance lands, in rows bg0 on. Sources that"
    IO.println "# declare names of their own, each read in its own scope, follow in rows ls0 on,"
    IO.println "# and the names a source publishes, with the destructures that take them, in"
    IO.println "# rows lx0 on, and in a declaration's body in rows lb0 on. Module imports, each"
    IO.println "# the source the calling program supplies for the import as written, follow in"
    IO.println "# rows lm0 on, over the projects of test/spec/files. The transformer emit"
    IO.println "# over a selection a path names follows in"
    IO.println "# rows em0 on, and copy, its argument with the marks and the seal cleared at"
    IO.println "# every depth, in rows cp0 on. Links whose templates read the member or the"
    IO.println "# place where they land, each read there and only at the instances its own"
    IO.println "# generator makes, follow in rows lt0 on. A call over a hole that a path names,"
    IO.println "# which nothing binds, so the schema is an error whatever the data, in rows dp0 on."
    IO.println "# A meet carries the marks of both its sides, any's included, in rows hm0 on."
    IO.println "# A spread's template meets each member without the marks written around it"
    IO.println "# (ruling 39), in rows sm0 on. A relative path in apply's template reads where"
    IO.println "# the call stands, in rows ar0 on. A copy reads the relative paths it copies"
    IO.println "# where it stands (ruling 26): a use of a name in rows cd0 on, written again"
    IO.println "# after the schema in rows cdl0 on, a path reference in rows rc0 on, and a name"
    IO.println "# whose body holds one, or a use inside a body read at the body's own place,"
    IO.println "# in rows bc0 on, written again after the schema in rows bcl0 on. A name whose"
    IO.println "# body holds a spread whose template reads its member's place reads it at each"
    IO.println "# member where it's used and at its own place, in rows nt0 on and ntl0 on."
    IO.println "# A template in a selection's result reads its member's place where the"
    IO.println "# selection stands, in rows st0 on and stl0 on."
    IO.println "# A path written in a disjunction's arm reads where the arm holds, in rows dj0"
    IO.println "# on and djl0 on. A path inside a lone preference reads where the preference"
    IO.println "# holds its value, and its parent arm lifts what the value reads as on its own"
    IO.println "# (ruling 40), in rows lp0 on and lpl0 on. Lone preferences met at one place"
    IO.println "# read as one disjunction, each arm met with each arm (ruling 53), in rows lq0 on."
    pathRows "p"
    pathRows "q" riderPathCases
    pathRows "r" keyPathCases
    pathRows "j" relPathCases
    pathRows "jl" aliasPlaceCases (declsLast := true)
    pathRows "cd" copyDestCases
    pathRows "cdl" copyDestCases (declsLast := true)
    pathRows "rc" refCopyCases
    pathRows "bc" bodyCopyCases
    pathRows "bcl" bodyCopyCases (declsLast := true)
    pathRows "nt" nameTemplateCases
    pathRows "ntl" nameTemplateCases (declsLast := true)
    pathRows "st" selectTemplateCases
    pathRows "stl" selectTemplateCases (declsLast := true)
    pathRows "dj" disjunctionPathCases
    pathRows "djl" disjunctionPathCases (declsLast := true)
    pathRows "lp" lonePrefPathCases
    pathRows "lpl" lonePrefPathCases (declsLast := true)
    pathRows "lq" lonePrefCases
    pathRows "mb" maybeCases
    pathRows "la" absentListCases
    IO.println "# A sum of an absence is absent, and the key that holds it is left out, in"
    IO.println "# rows su0 on: absence on either side of `+`, beside a list, a string and a"
    IO.println "# number, in a list, inside another sum, met with a kind and under an"
    IO.println "# optional key."
    pathRows "su" sumAbsentCases
    IO.println "# A spread's template doesn't apply to a member that is absence, in rows ab0"
    IO.println "# on: the map leaves the member out as it would with no template, the"
    IO.println "# template still holds what the data gives at the key, and the absence may"
    IO.println "# be computed, by a sum, a call, a meet of two or under a mark."
    pathRows "ab" absentSpreadCases
    pathRows "pf" prefCases
    pathRows "pc" callPathCases
    plusPathRows
    bareSpreadRows
    resultCycleRows
    checksWaitRows
    resultsApartRows
    nearPathRows
    defaultReadRows
    armsBesideRows
    readsBackRows
    defaultReadingsRows
    recursiveDefaultRows
    ownPlaceRows
    armCycleRows
    pathRows "dp" dataPathCases
    pathRows "mv" (moveCases ++ moveReadCases ++ moveListCases)
    pathRows "rn" roundCases
    pathRows "rf" referCases
    pathRows "rl" relCases
    IO.println "# A string is never a path: the path kind met with a string, and a relation"
    IO.println "# over a list of strings, are each the schema's error, in rows sn0 on."
    pathRows "sn" addressStringCases
    pathRows "rh" relHeldCases
    pathRows "ld" landCases
    pathRows "lg" genLinkCases
    pathRows "sp" spreadCases
    pathRows "lf" loadCases
    pathRows "gt" genTemplateCases
    pathRows "sg" spreadGenCases
    pathRows "nl" writtenNilCases
    pathRows "ib" holeMeetCases
    pathRows "eg" emitGenCases
    pathRows "eh" emitGenFilterCases
    pathRows "ng" namedGenCases
    pathRows "kr" keyRelCases
    pathRows "fc" filterCondCases
    pathRows "fk" filterKeepCases
    pathRows "rs" recursiveSelectCases
    pathRows "ft" filterTermCases
    pathRows "hm" markMeetCases
    pathRows "sm" spreadMarkCases
    pathRows "bd" boundArgCases
    pathRows "bg" (boundFilterCases ++ boundEachCases)
    pathRows "ls" scopeCases
    pathRows "lx" takeCases
    pathRows "lb" bodyTakeCases
    pathRows "lm" moduleCases
    pathRows "em" (emitPathCases ++ emitFilterCases)
    pathRows "cp" copyCases
    pathRows "lt" linkTemplateCases
    pathRows "ar" applyPathCases
    IO.println "# A path that is a call's data argument reads its target where the target"
    IO.println "# stands (ruling 93), in rows dx0 on: the source of each, pack, apply and"
    IO.println "# filter, the bag sum, least, greatest and sort read, the list join and pick"
    IO.println "# read, a match's scrutinee, a path nested in a source, and a call deeper"
    IO.println "# down; a match's result and a plain path reference stay copies."
    pathRows "dx" dataArgCases
    atRows
    packKeyRows
    pathRowsMid
    pathRowsLate
    pathRowsAnnotation
    emitDataRows
    IO.println "# A key() in the target of a path that is a call's data argument reads where"
    IO.println "# the target stands (ruling 93, #1064), in rows dk0 on: the source of each,"
    IO.println "# pack and apply, a match's scrutinee, a path nested in the list pick reads,"
    IO.println "# a key two steps up, a call in a source and deeper down, and a target a"
    IO.println "# spread's template writes; a plain path reference stays a copy."
    pathRows "dk" dataKeyCases
    IO.println "# A preference a call reads (ruling 99, #1026), in rows po0 on: a preference"
    IO.println "# alone is its value, a lone `*1` with its parent type as a meet narrows it, and"
    IO.println "# the one preferred arm a meet leaves of a choice; a preferred arm beside a"
    IO.println "# written alternative is a choice still, so `+` and `join` wait and a call on"
    IO.println "# numbers refuses it. Under `+`, `add`, a fold, `sort`, `join` and `upper`,"
    IO.println "# through a path and in place, and against data."
    pathRows "po" prefOperandCases
    IO.println "# A list literal in a pattern of `match` and in the condition of `filter` is"
    IO.println "# sealed to its own length (ruling 103, #1070), in rows pl0 on, written"
    IO.println "# `close([..])` here as the printer writes a sealed list: against a longer"
    IO.println "# and a shorter list, in a list and in a map's member, with a spread, which"
    IO.println "# makes it any length, met with its kind, and as one of two patterns; then"
    IO.println "# `filter` over the same patterns. Each document comes with the data both"
    IO.println "# engines generate and with the data an open list would give."
    pathRows "pl" patternListCases
    IO.println "# A `match` pattern that is a path reads its target where the target stands"
    IO.println "# (ruling 101, #1058), in rows pp0 on, as the scrutinee does: a relative path"
    IO.println "# and a `key()` in the target, the path as scrutinee and pattern both, a"
    IO.println "# second pattern, and a path nested in a pattern; a result stays a copy. Each"
    IO.println "# document comes with the data both engines generate and with the data the"
    IO.println "# copy would give."
    pathRows "pp" patternPathCases
    IO.println "# The one preferred arm a meet or a dead arm leaves of a disjunction stands"
    IO.println "# with no parent type (ruling 115, #1107), in rows aa0 on, so the meet admits"
    IO.println "# nothing one of its sides refuses: met with a kind, a wider kind and a bound,"
    IO.println "# with a conflict or a written `nil` as the dead arm, over two ranks of one"
    IO.println "# value, a map and two bounds, each against the default and a value the parent"
    IO.println "# type would admit; beside the arm with its alternative alive and a lone"
    IO.println "# default, which keeps its parent type."
    pathRows "aa" armAloneCases
    IO.println "# An arm the ranked meet leaves alone stands at its own place (#983), in rows"
    IO.println "# tr0 on, so a path in a default reads what a default of another rank"
    IO.println "# supplies: two ranks in either order, three ranks, a path in each, the meet"
    IO.println "# one level down, in a list and as an arm of a disjunction."
    pathRows "tr" rankedPathCases
    pathRowsOneValue
    IO.println "# A list that reaches an arm of a disjunction, a pattern of `match` or the"
    IO.println "# condition of `filter` by a name, a path, `open()` or `copy()` is its own"
    IO.println "# length there (ruling 114, #1112), as one written there is. Rows ol0 on: an"
    IO.println "# arm against a longer list and one of its length, a name in a member and in"
    IO.println "# an element, a name of two elements and one with a spread, and the name"
    IO.println "# outside an arm, open as it was. Rows om0 on: the same lists in a pattern"
    IO.println "# and in a condition, each with the data both engines generate and with the"
    IO.println "# data an open list would give."
    pathRows "ol" ownLengthArmCases
    pathRows "om" ownLengthPatternCases
    pathRowsSealed
    IO.println "# A path reads a call or an operation at the top of the place it names where"
    IO.println "# the place stands (ruling 104, #1073), in rows tp0 on: an operation, a call,"
    IO.println "# a meet, a hidden value, a name and a fold over a relative path, each against"
    IO.println "# the value the place holds and the one a copy would make, with the path"
    IO.println "# written before its target too; and what a copy still reads again where it"
    IO.println "# stands, a default at the top and what a map or a list holds. Rows tq0 on"
    IO.println "# are the same for a generator and a selection over a relative path."
    pathRows "tp" placeTopCases
    pathRows "tq" placeTopCallCases
    pathRowsTemplateCopy
    pathRowsRelativeRecursion
    pathRowsCopyOpens
    pathRowsUntaken
    pathRowsLast
    return 0
  | ["forms"] =>
    IO.println "# Generated by `lake exe oracle forms` (spec/Oracle.lean): every form of the"
    IO.println "# definition's syntax (spec/Aontu/Syntax.lean) with its spelling as the oracle's"
    IO.println "# printer writes it, a word, the name of a call, or a mark of the grammar,"
    IO.println "# each beside the constructor it spells. ts/test/jsonschema-forms.test.ts and"
    IO.println "# go/jsonschema_forms_test.go hold the JSON Schema importer's output to these"
    IO.println "# forms and to those spec/forms-outside.tsv lists with the decision each waits on."
    IO.println "# Regenerate with `make spec`; never edit by hand."
    IO.println "# form\tkind\ttext"
    formRows
    return 0
  | ["subsumedocs"] =>
    IO.println "# Generated by `lake exe oracle subsumedocs` (spec/Oracle.lean) from the definition"
    IO.println "# in spec/Aontu: documents with alias declarations compared pairwise under the"
    IO.println "# values profile, each read under its own declarations (LeD), the general first."
    IO.println "# A row's expectation is the answers the contract SubsumeCorrectD allows: subsumes"
    IO.println "# where leDecD decides the order on two readings that read no name, with its"
    IO.println "# proof, and does_not_subsume where an instance under v admits the specific"
    IO.println "# document and refuses the general, which subsume_doc_rows_exact makes the"
    IO.println "# definition's own."
    subsumeDocRows "u"
    IO.println "# The pairs of those documents the rows above leave out, answered through the"
    IO.println "# names either side reads: subsumes where leCoD decides the order, which assumes"
    IO.println "# a pair of names while it compares their bodies (leCo_sound), and"
    IO.println "# does_not_subsume by an instance, as above (subsume_doc_co_rows_exact)."
    subsumeRecRows "uw" docCases (docInstances ++ docWitnesses) fun g s => (docAnswer g s).isSome
    IO.println "# Recursions compared through their names (subsume_rec_rows_exact): a list of"
    IO.println "# nodes under two names, over two names in turn, unrolled, wider and narrower; a"
    IO.println "# tree through a list's spread; cells that end in a sealed empty map; and a map"
    IO.println "# of maps through a map's spread. Two recursions of one shape are ordered"
    IO.println "# whatever their names are."
    subsumeRecRows "ur" recCases recInstances fun _ _ => false
    return 0
  | ["subsumerows"] =>
    IO.println "# Generated by `lake exe oracle subsumerows` (spec/Oracle.lean) from the definition"
    IO.println "# in spec/Aontu: the rows of test/spec/subsume.tsv whose documents the definition"
    IO.println "# reads (ts/scripts/subsume-rows.cjs), each under its own name with def- in front,"
    IO.println "# its documents as the definition read them and its expectation the answers its"
    IO.println "# profile's contract allows. ts/test/subsume-contract.test.ts and"
    IO.println "# go/subsume_contract_test.go fail where a golden of subsume.tsv is not one of them."
    IO.println "# Regenerate with `make spec`; never edit by hand."
    subsumeRowRows
    return 0
  | ["subsume"] =>
    IO.println "# Generated by `lake exe oracle subsume` (spec/Oracle.lean) from the definition"
    IO.println "# in spec/Aontu: the order between the values of the first fragment's level"
    IO.println "# (the bases and each under a key) and of the third (`|` and `*` over scalars,"
    IO.println "# kinds, bounds and sealed lists), each pair under the key v, the general"
    IO.println "# first, as `subsumption` rows under the `values` profile whose expectation"
    IO.println "# is what the contract allows: subsumes or undecided where `leDecF` puts the"
    IO.println "# specific below the general, which `leDecF_sound` makes the definition's own,"
    IO.println "# and does_not_subsume or undecided where an instance of the fragments admits"
    IO.println "# the specific and refuses the general, which `not_le_of_witness` makes the"
    IO.println "# definition's own; a pair the definition leaves undecided has no row."
    IO.println "# Regenerate with `make spec`; never edit by hand. The cases the ports do"
    IO.println "# not yet answer this way are listed in spec/ledger.tsv."
    IO.println "# The words `map` and `list` follow in rows m0 on, each against the empty map"
    IO.println "# and list, a map and a list open and sealed, a spread on each, the ends,"
    IO.println "# `string` and `integer`."
    IO.println "# The `defaults` profile follows in rows f0 on, over values that declare a"
    IO.println "# default alone, under a key and at a position: subsumes or undecided where"
    IO.println "# `leDecF` puts the specific below the general and `defaultsAt` holds at every"
    IO.println "# position both have, which `defaultsLe_of_walk` makes the definition's own,"
    IO.println "# and does_not_subsume or undecided where an instance tells the two apart or"
    IO.println "# one position refutes it (`not_defaultsLe_of_refutes`). The `gen` profile"
    IO.println "# follows in rows w0 on, over values that carry marks, the marks compared at"
    IO.println "# every position both have, a spread's among them (`genLe_of_walk`,"
    IO.println "# `not_genLe_of_refutes`). Path values follow in rows k0 on: a prefix subsumes"
    IO.println "# its extensions, path every path value, and string none. String bounds under"
    IO.println "# string and string & empty() follow in rows ks0 on: each is above a bound that"
    IO.println "# no path's spelling reaches, string where the bound refuses \"\" too."
    subsumeRows "s"
    subsumePairRows "m" kindPairs
    subsumePairRows "k" (addrSubVals.flatMap fun g => addrSubVals.map fun s => (g, s)) addrInstances
    subsumePairRows "ks" spellSubPairs spellSubInstances
    profilePairRows "f" .defaults (defaultVals.flatMap fun g => defaultVals.map fun s => (g, s))
    profilePairRows "w" .gen (markVals.flatMap fun g => markVals.map fun s => (g, s))
    IO.println "# The order between the terms of `semver` follows in rows st0 on (decision"
    IO.println "# 137): the kind above each value and bound, a bound above the values and"
    IO.println "# the bounds inside it, and a value below only itself."
    subsumePairRows "st" (typedSubVals.flatMap fun g => typedSubVals.map fun s => (g, s))
      typedSubInstances
    IO.println "# The order between the terms of `duration` follows in rows ts0 on (decision"
    IO.println "# 140): a bound above the values and the bounds the order places inside it,"
    IO.println "# and not above those it leaves unplaced."
    subsumePairRows "ts" (durSubVals.flatMap fun g => durSubVals.map fun s => (g, s)) durSubInstances
    IO.println "# The order between the terms of `ipv4` and `bytes` follows in rows is0 on"
    IO.println "# (decisions 154 and 155): the kind above each value and bound, and `len`"
    IO.println "# above a value of `bytes` whose bytes it counts, and not above a value of a"
    IO.println "# type that has no size."
    subsumePairRows "is" (identSubVals.flatMap fun g => identSubVals.map fun s => (g, s)) identSubInstances
    return 0
  | ["trials"] =>
    IO.println "# Generated by `lake exe oracle trials` (spec/Oracle.lean) from the definition"
    IO.println "# in spec/Aontu: documents with trial schemas inside values, each case its"
    IO.println "# declarations and a map as the schema against a map as the document, run in"
    IO.println "# the default mode, without the fill (noFill) and under --partial (partial),"
    IO.println "# as `verdict` rows whose expectation is the one class `vet` gives, which"
    IO.println "# `vet_iff` makes the definition's own. nof(n, ...) counts the branches that"
    IO.println "# admit the value and judges as n judges the count; must(c, m) asks what"
    IO.println "# nof(1, c) asks; when(c, t, e) holds the value to the branch c picks, an e"
    IO.println "# not written passing; contains(c, n) counts the members c admits and judges"
    IO.println "# as n judges the count, at least one where n is not written, a scalar having"
    IO.println "# none; rest(t, c, ...) holds each member no cover c evaluates to t, a cover"
    IO.println "# applying where its if admits the whole and evaluating the members its keys"
    IO.println "# or members admits; match(s, p, r, ...) is the first r whose p admits the value"
    IO.println "# of s, else its default, and an error with none, and filter(s, c) is the members"
    IO.println "# of the value of s that c admits, each made once the document is read; a"
    IO.println "# branch that admits nothing counts as none; a container"
    IO.println "# a trial refuses once its members have all arrived is invalid; and a name that"
    IO.println "# refers to itself through a trial alone breaks the alias-cycle rule, an"
    IO.println "# error. Regenerate with `make spec`; never edit by hand. The cases the ports"
    IO.println "# do not yet answer this way are listed in spec/ledger.tsv."
    IO.println "# A spread that selects on key(0), the key of the member it is tried on, or"
    IO.println "# the position of the item, follows in rows y0 on, contains over a recursive"
    IO.println "# name, which the meet reads as its body, in rows tc0 on, and a trial with a"
    IO.println "# dead argument both ports read as they build it in rows te0 on. A trial over a"
    IO.println "# disjunction admits what any arm admits, whatever its rank, in rows ta0 on, and"
    IO.println "# an argument both ports read as they build it, with a conflict below its top, in"
    IO.println "# rows td0 on. A written nil below the top of must's condition follows in rows"
    IO.println "# tn0 on."
    IO.println "# An argument a trial tries against a value, with a clash below its top, admits"
    IO.println "# nothing, in rows tl0 on."
    IO.println "# keyed(p, t, e), the short form the reader carries into a selection on key(0),"
    IO.println "# its default any where e is not written, follows in rows yk0 on."
    trialRows "t"
    trialRows "y" keyCases
    trialRows "tc" meetNameCases
    trialRows "te" eagerCases
    trialRows "ta" armTrialCases
    trialRows "td" deepEagerCases
    trialRows "tn" voidBelowCases
    trialRows "tl" lazyClashCases
    IO.println "# A match over the hole: in a generator's template, which binds the hole, the"
    IO.println "# match is made once for each member, in rows th0 on; outside one nothing"
    IO.println "# binds it, and the match is the schema's error whatever the data, in rows"
    IO.println "# tf0 on."
    trialRows "th" holeMatchCases
    trialRows "tf" freeHoleMatchCases
    IO.println "# A filter takes a member where its condition narrows nothing in it, read by"
    IO.println "# the order: a bound inside the condition's looser bound stays, in rows tb0 on."
    trialRows "tb" filterOrderCases
    IO.println "# A trial reads a member hide() or type() leaves out as a match does (ruling"
    IO.println "# 162), and so does a template, in rows hm0 on; contains, rest, len and unique"
    IO.println "# read the members the output holds."
    trialRows "hm" hiddenTrialCases
    keyedRows "yk"
    return 0
  | ["calls"] =>
    IO.println "# Generated by `lake exe oracle calls` (spec/Oracle.lean) from the definition"
    IO.println "# in spec/Aontu: calls on numbers, add, sub, mul, div, mod, rem and -( ), each"
    IO.println "# under the key v against a document, run in the default mode, without the fill"
    IO.println "# (noFill) and under --partial (partial), as `verdict` rows whose expectation is"
    IO.println "# the one class `vet` gives, which `vet_iff` makes the definition's own. A call"
    IO.println "# whose arguments' normal forms are numbers is the number its function computes"
    IO.println "# by the tower's rules (spec/Aontu/Arith.lean); any other call, an argument"
    IO.println "# outside the function's domain, a zero divisor, an answer no leaf holds or the"
    IO.println "# wrong number of arguments, is an error. The folds sum, least and greatest,"
    IO.println "# over a list or a map whose members are numbers, follow from row x129, and +"
    IO.println "# from row x300, which waits where it does not take its operands, so that the"
    IO.println "# document is incomplete, and join from row x507, which waits on a member or a"
    IO.println "# separator not yet settled. pick and sort, which never wait, follow from row"
    IO.println "# x597, upper and lower from row x816, translate from row x966, and esc and usc"
    IO.println "# from row x1068, super from row x1221, split from row x1332, rep from row"
    IO.println "# x1404, nom from row x1521, the components of the component tree from row"
    IO.println "# x1677, the generator each, its template read for each member of its data,"
    IO.println "# from row x1803, and a filter whose condition holds the hole, read for each"
    IO.println "# member it tries, from row x1902. A call skips an optional member whose value"
    IO.println "# generates an empty map or list, from row x1935, rep reads its replacement"
    IO.println "# against its pattern's groups before the text, from row x1959, pick and sort"
    IO.println "# read a projector and a direction through a rider or a mark, from row x1995,"
    IO.println "# a string names an index by its digits alone, from row x2025, and translate"
    IO.println "# writes U+FFFD for a surrogate its to range names, from row x2055. The generator"
    IO.println "# pack, its template read for each member of its data under the member's key,"
    IO.println "# follows from row x2064, key(n), read where it stands, from row x2121, and a"
    IO.println "# call the schema can't build, an error wherever it stands, from row x2238. An"
    IO.println "# each whose instances carry a mark of their own, which a list holds no position"
    IO.println "# for, follows from row x2253, and filter and match over a disjunction, which"
    IO.println "# admits what any arm admits, whatever its rank, from row x2271, and over a"
    IO.println "# condition with an optional member, which admits a value that leaves the"
    IO.println "# member out, from row x2298. A"
    IO.println "# call on a name follows in rows z0 on, and a call handed a pattern, re(p), in"
    IO.println "# rows v0 on. path handed a string follows in rows k0 on: its text converted to"
    IO.println "# an address, text with no start read from one dot, and refused where it spells"
    IO.println "# none, as is any other scalar and a container. abnf and parse follow in rows"
    IO.println "# g0 on, over grammars of one rule of one literal, which the oracle's host"
    IO.println "# reads as every engine does: abnf answers a grammar's source where it compiles,"
    IO.println "# parse(g, v) the tree as data, and parse(g) admits the strings g parses whole."
    IO.println "# The transformer emit follows in rows et0 on, over selections written in place:"
    IO.println "# for each node, the body of the first template whose match the node meets,"
    IO.println "# read for the node, each list in it spliced, and an error where no template"
    IO.println "# matches or the body names what the node doesn't hold, and a key(n) in a body,"
    IO.println "# read where its piece lands in the output, in rows ek0 on. A table written as an"
    IO.println "# emit call reads as the table it holds, in place in rows ew0 on and named, a rule"
    IO.println "# set %w = emit(_, t), in rows en0 on, and one that names itself, unfolded a level"
    IO.println "# for each turn the expansion has left, in rows er0 on. A template's replace"
    IO.println "# map and its esc convention, each key in the body's literal lines replaced by"
    IO.println "# its value's text, escaped, follow in rows ep0 on, and in a named table in rows"
    IO.println "# eq0 on. apply(v, f) follows in"
    IO.println "# rows ap0 on: each hole of f that no generator or apply inside f binds, bound"
    IO.println "# to v, the one instance each([v], f) makes. A hole that nothing binds is"
    IO.println "# an error of the schema wherever it stands (ruling 34): in the shapes the meet"
    IO.println "# once read as a hole's application in rows hv0 on, against data that once filled"
    IO.println "# it in rows dv0 on, in two sides met in rows dg0 on, in a spread's template in"
    IO.println "# rows dt0 on, in a container a call takes in rows dh0 on, and in one a call takes"
    IO.println "# as the value it is in rows dr0 on. A disjunction's arm that does not stand,"
    IO.println "# which drops as a conflict's arm does, follows in rows da0 on."
    IO.println "# Regenerate with `make spec`; never edit by hand."
    for (v, j) in callCases ++ filterCases ++ filterEachCases ++ optionalCases ++ repSubCases ++
        projectorCases ++ indexCases ++ surrogateCases ++ packCases ++ keyUpCases ++ keyUpFilterCases ++
        heldFailCases ++ markedEachCases ++ armCallCases ++ optCallCases ++ pathCallCases ++ heldHoleCases ++
        readThroughCases ++ unreachedCountCases do
      unless asciiCase ((v.src.getD "") ++ (j.src.getD "")) do
        throw (IO.userError s!"a case conversion reads a letter beyond ASCII: {v.src}")
      unless hostReads v do
        throw (IO.userError s!"a pattern the oracle's host does not read as every engine does: {v.src}")
    for (_, v, _) in callAliasCases do
      unless hostReads v do
        throw (IO.userError s!"a pattern the oracle's host does not read as every engine does: {v.src}")
    for (v, _) in patternCases do
      unless hostReads v do
        throw (IO.userError s!"a pattern the oracle's host does not read as every engine does: {v.src}")
    verdictRows "x" (callCases ++ filterCases ++ filterEachCases ++ optionalCases ++ repSubCases ++
      projectorCases ++ indexCases ++ surrogateCases ++ packCases ++ keyUpCases ++ keyUpFilterCases ++
      heldFailCases ++ markedEachCases ++ armCallCases ++ optCallCases ++ unreachedCountCases)
    verdictRows "et" emitCases
    IO.println "# An emit template's match takes a node whose bound sits inside the match's"
    IO.println "# looser bound, as a filter's condition does, in rows eo0 on."
    verdictRows "eo" emitOrderCases
    verdictRows "ek" emitKeyCases
    verdictRows "ew" emitTableCases
    aliasRows "en" emitNameCases
    aliasRows "er" emitRecCases
    verdictRows "ep" emitReplaceCases
    aliasRows "eq" emitReplaceNameCases
    verdictRows "ap" applyCases
    aliasRows "z" callAliasCases
    verdictRows "v" patternCases
    verdictRows "k" pathCallCases
    unless (oracleGrammars.take 2).all (fun g => (oneLiteral g).isSome) &&
        (oracleGrammars.drop 2).all (fun g => (oneLiteral g).isNone) do
      throw (IO.userError "a grammar of the rows the oracle's host does not read as every engine does")
    verdictRows "g" grammarCases
    verdictRows "hv" holeFillVetCases
    verdictRows "dv" dataFillCases
    verdictRows "da" illArmCases
    verdictRows "dg" groupCases
    verdictRows "dt" spreadTmplCases
    verdictRows "dh" heldHoleCases
    verdictRows "dr" readThroughCases
    IO.println "# encode(s, name) writes a string's UTF-8 bytes in the encoding its name is, and"
    IO.println "# decode(t, name) reads them back, in rows ec0 on: base64 with its padding,"
    IO.println "# base64url with none, hex in lowercase and read in either case, and an error"
    IO.println "# of the schema for a name that is no encoding and for text the encoding does"
    IO.println "# not write or whose bytes are no string."
    verdictRows "ec" encodeCases
    IO.println "# A scalar type's call, `semver(s)`, follows in rows sc0 on (decision 137):"
    IO.println "# a text its grammar reads made the value of that text, texts it refuses,"
    IO.println "# an argument of every other kind, none, a value of the type, and two."
    verdictRows "sc" typedCallCases
    IO.println "# The calls that read a value of `semver` follow in rows st0 on: `join`,"
    IO.println "# `+` and `emit`'s replacement by its text, and `least`, `greatest` and"
    IO.println "# `sort` by its precedence, a tie in the order written."
    verdictRows "st" typedTextCases
    IO.println "# The calls `date(s)`, `time(s)`, `datetime(s)` and `duration(s)` follow in"
    IO.println "# rows tc0 on (decision 152): each canonical text, a time and a datetime in"
    IO.println "# UTC and a duration as its months and seconds, and each refusal."
    verdictRows "tc" dtCallCases
    IO.println "# The calls that read their values follow in rows tx0 on: `+` and `join` by"
    IO.println "# the canonical text, and `least`, `greatest` and `sort` by the order,"
    IO.println "# refused where it leaves two durations unplaced."
    verdictRows "tx" dtTextCases
    IO.println "# The calls `uuid(s)`, `uri(s)`, `ipv4(s)`, `ipv6(s)` and `email(s)` follow in"
    IO.println "# rows ic0 on (decision 154): each canonical text and each refusal."
    verdictRows "ic" identCallCases
    IO.println "# The calls that read their values follow in rows ix0 on: `+` and `join` by"
    IO.println "# the canonical text, and `least`, `greatest` and `sort` by each type's order."
    verdictRows "ix" identTextCases
    IO.println "# The call `bytes(s)` and `bytes(s, name)` follows in rows bc0 on (decision"
    IO.println "# 155): the text read in the encoding the name gives, base64 with its padding"
    IO.println "# by default, written in base64; each refusal; and the name checked first."
    verdictRows "bc" bytesCallCases
    IO.println "# The calls that read a value of `bytes` follow in rows bx0 on: `encode` by its"
    IO.println "# bytes, `+` and `join` by its text, and `least`, `greatest` and `sort` byte by"
    IO.println "# byte."
    verdictRows "bx" bytesTextCases
    IO.println "# A kind's word where a call takes a name follows in rows nk0 on (decision"
    IO.println "# 156): the kind, refused, beside the name in quotes."
    verdictRows "nk" nameKindCases
    return 0
  | ["custom"] =>
    IO.println "# Generated by `lake exe oracle custom` (spec/Oracle.lean) from the definition"
    IO.println "# in spec/Aontu: what the output option `custom` writes, an expression the"
    IO.println "# record holds quoted (spec/Aontu/Quote.lean) and writing evaluates on its own,"
    IO.println "# as apply() evaluates one, with its hole bound to what the value writes, read"
    IO.println "# as data: `outputW` (spec/Aontu/Writing.lean). Each row is a `gens` row, the"
    IO.println "# document printed as it is written, whose expectation is the JSON the"
    IO.println "# definition writes. Regenerate with `make spec`; never edit by hand."
    customRows "cw"
    return 0
  | ["gaps"] =>
    IO.println "# Generated by `lake exe oracle gaps` (spec/Oracle.lean) from the definition"
    IO.println "# in spec/Aontu: documents the hand-written rows showed the definition"
    IO.println "# reading otherwise than both engines (ts/scripts/defcheck.cjs), as `gens`"
    IO.println "# rows whose expectation is the JSON `outputW` (spec/Aontu/Writing.lean)"
    IO.println "# writes: a root left out, under `hide()` or `type()`, written as `null`"
    IO.println "# (#1075), in rows gr0 on; and data a call reads through a path, read as the"
    IO.println "# output has it, a marked member left out (#1069), in rows gh0 on; and an"
    IO.println "# optional member left out where what it writes is empty (#1075), in rows"
    IO.println "# go0 on; and a move of a member whose value a spread's template makes with"
    IO.println "# key(), made, so that the member is written once (#1065), in rows gm0 on."
    IO.println "# Regenerate with `make spec`; never edit by hand."
    gapRows
    return 0
  | _ =>
    IO.eprintln "usage: oracle [bounds | choice | gen | verdict | alias | paths | trials | calls]"
    return 2
