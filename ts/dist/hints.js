"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.codeClasses = exports.hints = void 0;
exports.codeClass = codeClass;
const hints = {
    __proto__: null,
    scalar_value: 'Literal scalar values of the same kind can only unify if they are\n' +
        'exactly equal.' +
        '\n \nExamples:\n' +
        '  1 & 1   -> 1    # Does unify (equal Integers);\n' +
        '  a & a   -> a    # Does unify (equal Strings);\n' +
        '  1 & 2   -> nil  # Does not unify (unequal Integers);\n' +
        '  1 & 1.0 -> nil  # Does not unify (kinds: Integer & Float).',
    scalar_kind: 'Literal scalar values of different kinds cannot unify.' +
        '\n \nExamples:\n' +
        '  1 & 1   -> 1    # Does unify (equal Integers);\n' +
        '  1 & a   -> nil  # Does not unify (Kinds: Integer & String);\n' +
        '  1 & 1.0 -> nil  # Does not unify (kinds: Integer & Float).',
    nil_gen: 'The nil value was present after unification, and nil cannot be\n' +
        'generated because nil is not a literal value.',
    no_gen: 'This value was present after unification, and cannot be generated\n' +
        'because it is not a literal value.',
    disjunct_no_gen: 'More than one alternative of this disjunction is still admitted, so\n' +
        'there is no single value to generate. Supply a value that selects\n' +
        'one alternative, or write a preference (*) to say which one holds\n' +
        'when nothing else does.',
    mapval_required: 'This map value is required.',
    mapval_no_gen: 'This value was present after unification, and cannot be generated\n' +
        'because it is not a literal value.',
    mapval_spread_required: 'The value for key {key} is required (defined in spread).',
    listval_required: 'This list element is required.',
    listval_no_gen: 'This list element was present after unification, and cannot be generated\n' +
        'because it is not a literal value.',
    listval_spread_required: 'The value for key {key} is required (defined in spread).',
    unknown_function: 'This function name is not recognized.',
    literal_nil: 'A written nil holds no value, so a key that holds one takes none.',
    unify_cycle: 'Circular reference detected during unification.',
    pref_implicit_bag: 'A preference marks a VALUE, and a bare key is not one. Without\n' +
        'braces the `*` took the whole implicit map as its operand, so the\n' +
        'document became a preferred map rather than a map with a preferred\n' +
        'entry. Brace the bag, or move the `*` onto the value it marks.' +
        '\n \nExamples:\n' +
        '  *a: 1        -> nil       # No braces: the `*` takes the whole map;\n' +
        '  a: *1        -> *1        # ... the `*` belongs on the value;\n' +
        '  *{a: 1}      -> *{"a":1}  # ... or brace the bag to prefer it whole;\n' +
        '  *{x:1}|*{y:2} -> *{"x":1}|*{"y":2}  # which is what disjunction needs.',
    constraint: 'This value does not satisfy the constraint. A constraint is the\n' +
        'meet of bound atoms (min, max, above, below) and exclusions (neq)\n' +
        'over one domain; the expected form shown is the normalised\n' +
        'residual the value must satisfy.' +
        '\n \nExamples:\n' +
        '  min(0) & 3                    -> 3    # Admitted (3 >= 0);\n' +
        '  min(0) & 0d5                  -> 0d5  # Bounds are leaf-agnostic;\n' +
        '  max(65535) & 99999            -> nil  # Above the bound;\n' +
        '  min(5) & max(3)               -> nil  # Empty at composition time;\n' +
        '  integer & above(1) & below(2) -> nil  # No integer in the gap;\n' +
        '  neq(1) & 1.0                  -> 1.0  # neq excludes leaf AND value.\n' +
        '  re("^a") & "abc"              -> "abc" # Patterns are unanchored.',
    must: 'This value fails an evaluate-only check written with must().\n' +
        'The author\'s message is: {message}' +
        '\n \n' +
        'must(c, msg) is Band B of the constraint algebra: c must admit the\n' +
        'settled value, their meet adding nothing it lacks, but the check\n' +
        'itself is OPAQUE to the algebra -- it never participates in\n' +
        'emptiness or subsumption, and it never contributes to the value.\n' +
        'It is the honest channel for a domain rule the algebra cannot\n' +
        'reason about, which is why it carries a message of its own.' +
        '\n \nExamples:\n' +
        '  must("gold"|"silver","tier") & "gold" -> "gold"  # Admitted;\n' +
        '  must("gold"|"silver","tier") & "lead" -> nil    # ... reported\n' +
        '                                                   #     with "tier";\n' +
        '  min(0) & must(integer,"whole") & 3    -> 3      # Bands compose;\n' +
        '  must({a:1},"has a") & {}             -> nil    # the meet adds a.',
    nof: 'This value is admitted by {admitted} of the trial schemas of a nof(),\n' +
        'and the count must be {count}. Branch by branch: {branches}.' +
        '\n \n' +
        'nof(n, ...c) is Band B of the constraint algebra: a branch is tried\n' +
        'against the settled value while the rest can still change the\n' +
        'verdict, and a branch admits it when their meet adds nothing and\n' +
        'generates the value itself. The count n is an integer or a count\n' +
        'constraint, as len() takes, and a branch that conflicts admits\n' +
        'nothing. It carries anyOf, oneOf and not.' +
        '\n \nExamples:\n' +
        '  nof(1, string, number) & "a" -> "a"  # One branch admits;\n' +
        '  nof(1, number, min(0)) & 5   -> nil  # Two admit;\n' +
        '  nof(min(1), number, nil) & 5 -> 5    # At least one;\n' +
        '  nof(0, string) & 5           -> 5    # None may admit.',
    when: 'This value fails the {branch} branch of a when(): the condition\n' +
        '{condition} the value, so that branch must admit it, and it does not.' +
        '\n \n' +
        'when(c, t, e?) is Band B of the constraint algebra: the condition c\n' +
        'is tried against the settled value as a nof() branch is, and the\n' +
        'value must then be admitted by t where c admits it and by e where\n' +
        'it does not. An absent e passes, and nil in any position admits\n' +
        'nothing. It carries if, then and else, and the dependent keywords.' +
        '\n \nExamples:\n' +
        '  when(string, "a") & "a"         -> "a"  # The condition holds;\n' +
        '  when(string, "a") & "b"         -> nil  # ... and then refuses;\n' +
        '  when(string, "a", min(0)) & 5   -> 5    # Else admits;\n' +
        '  when({k: any}, {n: any}) & {}   -> {}   # No k: nothing to hold.',
    rest: 'A member of this value, {key}, is evaluated by no cover of a rest(),\n' +
        'and the schema rest() holds for such a member does not admit it.' +
        '\n \n' +
        'rest(t, ...cover) is Band B of the constraint algebra: each cover is a\n' +
        'record {if?, keys?, members?}, and one whose if admits the settled\n' +
        'value, tried as a nof() branch is, evaluates each member whose key its\n' +
        'keys schema admits or whose value its members schema admits. Every\n' +
        'member no such cover evaluates must be admitted by t, and nil admits\n' +
        'nothing. It carries unevaluatedProperties and unevaluatedItems.' +
        '\n \nExamples:\n' +
        '  rest(nil, {keys: "a"}) & {a: 1}             -> {a:1}  # Evaluated;\n' +
        '  rest(nil, {keys: "a"}) & {a: 1, b: 2}       -> nil    # b is not;\n' +
        '  rest(number) & {b: 2}                       -> {b:2}  # t admits b;\n' +
        '  rest(nil, {if: {a: 1}, keys: any}) & {a: 2} -> nil    # if refuses.',
    format_unknown: 'format() takes a grammar, or the name of one of the nineteen JSON\n' +
        'Schema formats, of an encoding or of semver, and\n' +
        '"{reason}" is not one of them.\n' +
        ' \n' +
        'The names: date-time, date, time, duration, email, idn-email,\n' +
        'hostname, idn-hostname, ipv4, ipv6, uri, uri-reference, iri,\n' +
        'iri-reference, uuid, uri-template, json-pointer,\n' +
        'relative-json-pointer and regex, the encodings base64, base64url\n' +
        'and hex, and semver. A string with `=` in it is a grammar, read as\n' +
        'abnf() reads one.',
    format_grammar: 'This grammar is ABNF, but format() cannot run it as written:\n' +
        '{reason}\n' +
        ' \n' +
        'A format reads its text one character at a time and never goes\n' +
        'back, so no two alternatives may begin with the same character, an\n' +
        'option or repetition may not begin with a character that can follow\n' +
        'it, a rule may not reach itself before reading one, and a prose value\n' +
        'has nothing to run. Rewrite the rule so the next character decides.',
    abnf_grammar: 'This ABNF grammar could not be compiled:\n' +
        '{reason}\n' +
        ' \n' +
        'abnf() takes RFC 5234 ABNF -- `=` and `/`, not `::=`. The\n' +
        'compiler reports the first thing it could not read; a rule\n' +
        'referenced but never defined is the usual cause, after a\n' +
        'quantifier written the EBNF way.',
    // RETIRED: an argument of the wrong kind is `func_arg`, refused before
    // the function runs. Registered still, errcodes.tsv being append-only.
    parse_arg: 'parse(grammar, text) takes two strings: a grammar, normally the\n' +
        'answer of an abnf() call, and the text to parse.\n' +
        ' \n' +
        'Examples:\n' +
        '  G: abnf("v = 1*DIGIT")\n' +
        '  a: parse($.G, "12")     # the AST\n' +
        '  b: parse($.G, 12)       # parse_arg: the text is not a string',
    parse_failed: 'The text does not parse under this grammar:\n' +
        '{reason}\n' +
        ' \n' +
        'A failure to parse is a failure to unify, so the field is\n' +
        'refused rather than set to a value meaning "no".',
    constraint_pattern: 'This re() pattern is refused:\n' +
        '{reason}.\n' +
        ' \n' +
        're() reads ECMA-262\'s pattern syntax in u mode and matches it with\n' +
        'aontu\'s own engine, the same in both implementations, in time linear\n' +
        'in the text:\n' +
        ' \n' +
        '  literals     a  \\.  \\*  \\xHH  \\uHHHH  \\u{H...}  \\cX  \\0\n' +
        '  classes      [abc]  [^abc]  [a-z]  []  [^]\n' +
        '  properties   \\p{L}  \\P{Lu}  \\p{Script=Greek}  \\p{scx=Arab}\n' +
        '  abbreviations \\d \\D \\w \\W \\s \\S  and  .\n' +
        '  repetition   *  +  ?  {n}  {n,}  {n,m}   (lazy: *? +? ??)\n' +
        '  grouping     (...)  (?:...)  (?<name>...)   alternation  a|b\n' +
        '  anchors      ^  $  \\A  \\z  \\b  \\B\n' +
        ' \n' +
        'aontu DEFINES the abbreviations rather than inheriting a host\n' +
        'engine\'s, so they mean the same in both ports:\n' +
        '  \\d [0-9]   \\w [0-9A-Za-z_]   \\s [ \\t\\n\\r\\f\\v]   . [^\\n]\n' +
        'Note \\s is these six ASCII characters only -- not U+00A0.\n' +
        ' \n' +
        'NOT accepted:\n' +
        '  backreferences (\\1, \\k<n>) and lookaround ((?=) (?!) (?<=) (?<!)),\n' +
        '    which no regular language holds\n' +
        '  modifier groups ((?i:...)), whose flags aontu does not apply\n' +
        '  a pattern that compiles past 100000 instructions\n' +
        ' \n' +
        'Examples:\n' +
        '  re("^[a-z][a-z0-9-]*$")  # Fine;\n' +
        '  re("^\\p{Lu}\\p{Ll}+$")    # Fine (Unicode properties);\n' +
        '  re("^(a+)+$")            # Fine (no backtracking to blow up);\n' +
        '  re("(?=x)y")             # Refused (lookahead).',
    budget_passes: 'The evaluation budget of {limit} fixpoint passes was spent before\n' +
        'the model converged; still refining: {paths}.\n' +
        'This is the evaluator giving up, not a contradiction in the model:\n' +
        'raising the budget helps only a model that is still converging --\n' +
        'a genuine cycle never converges at any budget.',
    conjunct: 'This conjunction (& operator) could not be completed as some terms\n' +
        'could not be resolved.',
    no_path: 'The path reference could not be found.' +
        '\n \nExamples:\n' +
        '  a:1 b:$.a  -> a:1,b:1  # $.a is a valid path reference as a is a key of root ($).\n' +
        '  a:$.b      -> nil      # $.b is not a valid path reference as there is no key b in root ($).\n',
    // Parsing errors
    'parse_bad_src': 'Invalid source provided for parsing. The source must be a non-empty string.',
    merge_conflict: 'A version-control conflict marker was found in the source. The\nfile still holds an unresolved merge: resolve it and remove the\n`<<<<<<<`, `=======` and `>>>>>>>` lines before unifying.\n \nExamples:\n  <<<<<<< HEAD  -> nil  # A conflict marker, not a `<` operation;\n  =======       -> nil  # ... nor a chain of `=` characters;\n  >>>>>>> other -> nil  # ... nor a `>` operation.',
    include_denied: 'An @"..." include was refused by the active trust profile\n(docs/trust.md). The document asked to read a source the evaluation\'s\ninclude capability does not allow: widen the capability if the read is\nintended, or remove the include if it is not.\n \nExamples:\n  a:@"./in-root.aontu" -> {..}  # Inside the confinement root: allowed;\n  a:@"../secret.aontu" -> nil   # ... but escaping the root is denied;\n  a:@"/etc/hostname"   -> nil   # ... and so is an absolute path outside it.',
    include_extension: 'An @\"...\" include named a file the engine does not read. THE\nEXTENSION DECIDES what a file is: `.aontu` is aontu source, with the\nwhole language in it; `.json`, `.jsonld`, `.jsonc`, `.json5`,\n`.jsonic`, `.jsc`, `.toml`, `.yaml`, `.yml` and `.ini` are\nconfiguration DATA, read by that format\'s own parser; and `.txt` is\nTEXT, read as one string. --text-ext and --bytes-ext name more\nextensions to read as text and as bytes, and a package\'s pkg.aontu\nnames its own as pkg.text_ext and pkg.bytes_ext. Anything else -- and\na name with no extension -- is refused rather than guessed at: a guess\nproduces a document that looks right and is not.\n \nExamples:\n  a:@\"model.aontu\" -> {..}  # aontu source;\n  a:@\"server.toml\" -> {..}  # ... config data, read as TOML;\n  a:@\"notes.txt\"   -> \"..\"  # ... text, read as one string;\n  a:@\"logo.png\"    -> nil   # ... bytes only where png is named;\n  a:@\"data\"        -> nil   # ... and an unnamed kind never.',
    include_operand: 'An @ include loads the source its string names, and THE STRING IS ALL\n@ TAKES: what follows it meets or joins the loaded value, so\n`@"b.aontu" | 3` is `(@"b.aontu") | 3`. Anything else straight after\n@ -- a parenthesis, a number, a map, or nothing -- is refused where it\nstands, so a path is written as the string itself.\n \nExamples:\n  a:@"b.aontu"         -> {..}  # the source b.aontu;\n  a:@"b.aontu" & {x:1} -> {..}  # ... met with what follows it;\n  a:@("b.aontu")       -> nil   # but a parenthesis is not a string;\n  a:@3                 -> nil   # ... and nor is a number.',
    version_newer: 'This file states a language version newer than this engine. A file\nnames the version of the language it is written in, as\n%aontu = { version: "x.y" }, and an engine reads a file of its own\nversion or an older one. Run the file with an engine of that version\nor later, or, if the file is written in this engine\'s language, state\nthis engine\'s version.\n \nExamples:\n  %aontu = { version: "0.75" } -> {}   # An older version is read;\n  %aontu = { version: "99.0" } -> nil  # ... a newer one is refused.',
    version_form: 'A file states the version of the language it is written in as\n%aontu = { version: "x.y" }: a map written in the file, whose version\nis a string naming a major and a minor release. Other fields are\nallowed and ignored, and a file that states no version is read as\nversion 0.77.\n \nExamples:\n  %aontu = { version: "0.77" }   -> {}   # A minor release;\n  %aontu = { version: "0.77.1" } -> nil  # ... not a full release;\n  %aontu = { version: 0.77 }     -> nil  # ... and not a number.',
    version_place: '`aontu upgrade` declares a file\'s version with %aontu, which only a\nmap can hold. This file\'s top level is a list, a single value or an\nexpression, so a declaration would change what the file holds, and\nnothing was written. The file still reads as this engine\'s language,\nas every file that states no version does. To state a version, put\nthe content under a key, so that the top level is a map.',
    func_arity: 'This function was called with the wrong number of arguments:\n{func} takes {want}, but was given {got}.\n \nExamples:\n  upper(\"a\")     -> \"A\"  # One argument, which is what upper takes;\n  upper(\"a\",\"b\") -> nil  # ... so two is a mistake in the source;\n  key()          -> \"\"   # key takes none, or one level count;\n  neq(1,2,3)     -> neq  # ... and neq takes one or more exclusions.',
    func_arg: 'This argument does not fit the function\'s signature:\n \n  {sig}\n  argument {argn} (`{arg}`) was `{got}`.\n \nThe signature is the declared call surface (one line per builtin,\ntest/spec/signature.tsv). Each slot declares a value, written as\naontu writes one, and the argument has to be a value that unifies\nwith it: `number` takes every number, `string & empty()` every\ntext, and a path or a scalar type such as semver is its own kind.\n \nExamples:\n  upper("a")     -> "A"    # A text unifies with string & empty();\n  upper(1)       -> 1      # ... and a number with number;\n  upper(true)    -> nil    # ... but a boolean with neither;\n  add([1],2)     -> nil    # ... a list is no operand;\n  len(-1)        -> nil    # ... and -1 is no integer & min(0).',
    elided_value: 'A key or element was written with no value after the colon. An\nelided value is a mistake in the source rather than a null: write\n`null` if that is what was meant, or supply the value.\n \nExamples:\n  a:null  -> null  # An explicit null, which is a value;\n  a:      -> nil   # ... but nothing at all is not;\n  a: b:1  -> {..}  # A colon chain is not an elision;\n  [1,]    -> [1]   # ... nor is a trailing comma.',
    alias_budget: 'Alias expansion is bounded but not small: a name that names names\nexpands to the product of what they hold, so twenty shallow\ndeclarations reach a million nodes. The expanded size is counted\nbefore evaluation and refused over the budget ({budget} nodes), so\nthe document is turned away rather than run until memory is gone.\n \nExpansion terminates whatever the budget: an alias takes no\nparameters, a cycle is refused, and a file declares finitely many\nnames. The budget is about SIZE, not about termination.\n \nRaise it with trust.budget.alias where the document is trusted and\nthe machine can hold the result.',
    reserved_key: 'The \\u0000aontu_ key prefix belongs to the engine. A document\'s key\norder, its spreads and its alias declarations are held under keys in\nthat namespace, so a source key written there would land on one of\nthem. It is refused where it stands rather than silently replacing\nwhat the parser put there. No ordinary key needs the prefix: it\nbegins with a NUL, which only an escape can spell.\n \nExamples:\n  "\\u0000aontu_order": 1  -> nil   # The namespace is the engine\'s;\n  "aontu_order": 1        -> {..}  # ... without the NUL it is a key;\n  "___merge": 1           -> {..}  # ... and so is this.',
    alias_colon: "Reserved error code for the former rejection of alias keys. Write `%name: value` to create a key and declare an alias, or `%name = value` to declare only the alias.",
    bare_punct: 'A bare string holds letters, digits, `-` and `_`, and nothing else.\nThis one holds `{char}`, in `{text}`. Every other punctuation\ncharacter is either syntax or an error, never silently part of a\nstring: a value that needs one is written quoted, and a `>` or `<`\nthat was meant as a bound is written as min(x), max(x), above(x) or\nbelow(x).\n \nExamples:\n  a: team-payments  -> "team-payments"  # `-` and `_` are text;\n  a: 2026-09-05     -> "2026-09-05"     # ... digits included;\n  a: x=y            -> nil              # `=` is not;\n  a: "x=y"          -> "x=y"            # ... so quote it;\n  a: >10            -> nil              # Not an operator: write above(10).',
    recursion_unexpanded: 'A schema refers to itself here, and no data reached this position\nto expand it against. Guard the recursion -- an optional key\n(next?:) drops when nothing arrives, and a preferred alternative\n(*null | $.Node) generates -- or supply the data.\n \nExamples:\n  Node: {v: integer, next?: $.Node}\n  t: $.Node & {v: 1}            -> {..}  # next? drops;\n  Node: {v: integer, next: $.Node}\n  t: $.Node & {v: 1}            -> nil   # ... required refuses.',
    trial_budget: 'The admission trials of this evaluation reached their budget of\n' +
        '{budget}. Each nof(), when() and contains() tries its trial schemas\n' +
        'against a settled value, once for each position, schema and value,\n' +
        'and a document that needs more trials is refused rather than\n' +
        'evaluated without bound. Restructure the trial schemas, or raise\n' +
        'trust.budget.trials (docs/trust.md).',
    range_budget: 'The members range() made in this evaluation reached their budget of\n' +
        '{budget}. Each call counts the members it makes, once for each place\n' +
        'and count, and a document that needs more is refused rather than\n' +
        'cut short. Make the counts smaller, or raise trust.budget.range\n' +
        '(docs/trust.md).',
    recursion_budget: 'A recursive schema expanded past the evaluation depth budget\nwithout meeting concrete data. Expansion is driven by the data --\nfinite data always terminates -- so a chain this deep means two\ndefinitions feeding each other, or data deeper than the budget\n(docs/trust.md raises it deliberately).',
    list_length: 'A literal list alternative in a disjunction admits only a list of\nits own length -- a spread (&:) makes it variadic. Outside a\ndisjunction two statements of one list still merge elementwise.\n \nExamples:\n  x: [] | [&: integer]\n  x: [1, 2]      -> [1,2]  # The variadic arm;\n  x: []          -> []     # ... or exactly empty;\n  y: [a] | [b]\n  y: [a, extra]  -> nil    # ... a literal arm is its length.',
    relation_cycle: 'This relation declared acyclic(), and its edges form a cycle. The\nverdict lands at generation, where every edge is known; the error\npoints at an edge on the cycle and names the nodes it runs\nthrough, closing back on the first.\n \nExamples:\n  a: {dependsOn: relate() & acyclic() & [path($.b)]}\n  b: {dependsOn: relate() & [path($.a)]}  -> nil   # $.a -> $.b -> $.a;\n  b: {dependsOn: relate() & []}           -> {..}  # ... one edge fewer passes.',
    relation_inverse_missing: 'This relation declared inverse(name), and an edge has no mirroring\nedge under that name: A relates to B, and B does not name A back.\nThe declaration asks for the mirror to be WRITTEN, and never writes\nit for the author -- generation is refused until the document says\nboth directions.\n \nExamples:\n  a: {dependsOn: relate() & inverse(dependedOnBy) & [path($.b)]}\n  b: {dependedOnBy: relate() & [path($.a)]}  -> {..}  # Mirrored;\n  b: {dependedOnBy: relate() & []}           -> nil   # ... and this is not.',
    inverse_name: 'The argument to inverse() is not a relation name. The mirroring\npredicate is a D-1 name -- a letter or `_`, then letters, digits,\n`_` or `-` -- spelled bare or quoted.\n \nExamples:\n  inverse(dependedOnBy)  -> inverse  # A name;\n  inverse("dep-on")     -> inverse  # ... quoted when hyphenated;\n  inverse("a b")         -> nil      # ... but not with a space.',
    rel_address: 'A relate() field holds tree addresses: one path value, a list of path\nvalues, or a map whose leaves are path values. A bare string is never\nan address — `path("...")` is the one conversion — and this value can\nnever be one.\n \nExamples:\n  dependsOn: relate() & [path($.ledger)]  -> {..}  # A list of addresses;\n  hostedOn: relate() & path($.bastion)    -> {..}  # ... or one;\n  dependsOn: relate() & ["$.ledger"]      -> nil   # ... a string is not a path;\n  dependsOn: relate() & [7]               -> nil   # ... and neither is 7.',
    // RETIRED with the function refer(), whose links relate() makes.
    // Registered still, errcodes.tsv being append-only, so a code a
    // released engine raised keeps its meaning.
    refer_address: 'The refer() function was renamed relate(), so this code is retired and\nnothing raises it. relate() refuses a value that is not a tree address\nas rel_address, and a document that still calls refer() is refused as\nunknown_function.',
    path_address: 'This is not a tree address, so it cannot be a path value. An address\nis `$.a.b` from the document root, or `.b` from the sibling scope with\none more leading dot per parent step -- the grammar path() captures.\nString text with no anchor converts as RELATIVE, and a string\nconverts ONLY through the call\'s own argument.\nIn an included file a `$` capture spells the file\'s landing too, so a\nlanding key the grammar cannot spell, `"a.b": @"f.aontu"`, refuses the\ncapture: joined, the address would name another node.\n \nExamples:\n  d: path("$.services.auth") -> path($.services.auth) # A converted string;\n  d: path("auth")           -> path(.auth)  # ... anchorless text is relative;\n  d: path("a..b")           -> nil   # ... but this spells nothing;\n  d: path("$")              -> nil   # ... and the root is not addressable.',
    scalar_text: 'This text is not {a} {type}, so the call cannot make one:\n{reason}.\n \nA scalar type is made by its call, which reads the text by the type\'s\ngrammar under grammar/format/, and only through the call: a string never\nbecomes one by a meet. A string in data is checked as a string with\nformat(), which reads the same grammar.\n \nExamples:\n  v: semver("1.2.3")      -> semver("1.2.3")       # A version;\n  v: semver("1.2.3-rc.1") -> semver("1.2.3-rc.1")  # ... a pre-release;\n  v: semver("01.2.3")     -> nil   # ... but a leading zero is refused;\n  v: semver("1.2")        -> nil   # ... and so is a missing part.',
    name_kind: 'A call that takes a name was given a kind. A bare word that is a kind,\nsuch as `uri`, `date` or `string`, is the kind wherever it is written,\nso a name that is also a kind is written in quotes.\n \nExamples:\n  esc(text, "uri")    -> ...   # The convention uri, named in quotes;\n  esc(text, uri)      -> nil   # ... but bare, uri is the kind;\n  pick(rows, "date")  -> [..]  # A key named date;\n  pick(rows, date)    -> nil   # ... and not the kind date.',
    rel_unresolved: 'A relate() address names no node in this evaluation. Within one\nevaluation the document-set is fixed, so a link to nothing is an error\nrather than something to resolve later: check the spelling, or add the\nnode it was meant to reach. A relative address that climbs off the top\nof the tree lands here too.\n \nExamples:\n  p: {}\n  q: relate() & path($.p)       -> {..}  # $.p is a node;\n  q: relate() & path($.nosuch)  -> nil   # ... $.nosuch is not.',
    refer_unresolved: 'A name that has to be a node of this document names none: an endpoint\ngiven to `aontu reaches`, or the root given to a tree view. Check the\nspelling against the nodes the note lists. A link whose address names\nno node answers rel_unresolved.',
    view_relation_unknown: 'The relation named to the view has no edges in this document, so\nthe figure would be empty -- and an empty figure and a misspelled name are\nthe same file on disk. Check the spelling against the relations the\nnote lists, or drop the relation to draw every relation at once.',
    view_kind_unknown: 'The figure kind is not one the verb draws. The note lists\nthe kinds.',
    // RETIRED with the `render` verb (ADR-108). Registered still,
    // errcodes.tsv being append-only, so a code a released engine raised
    // keeps its meaning.
    render_path: 'A unit path is written below the output directory: relative, with no\n`..` segment, and no two units the same. Rename the unit.',
    render_lang: 'A text escape carries verbatim syntax of ONE language, and it must be\nthe unit\'s: a text of another language in this unit would be written\nas if it were this one. Move it to a unit of its own language.',
    render_profile: 'Only fragments and text escapes render without a lowering, under the\ntext profile. A record, enum, alias, const or func needs a profile\nwhose language has one (typescript, go): set the unit\'s lang, or\nwrite the declaration as a fragment.',
    render_strict: 'Under strict, an opaque escape -- a text declaration or a raw piece,\nwhich the renderer cannot check -- is refused. Write it as lines, or\nrender without strict and read the loss report.',
    render_unit: 'The unit asked for is not in the instance. The report names the\npath; the units are listed by `--format json`.',
    view_profile_unknown: 'The figure kind does not render into the profile asked for: there is no\ntext form of a node-link drawing and no Mermaid form of a matrix. The\nnote lists the profiles the kind declares; the first is its default.',
    format_check: 'The formatted text is not the same document, so nothing was written.\nThis is a formatter defect: please report it, with the source.',
    operand_data: 'fmt and --canon write aontu source, and a data operand holds none.\nAn operand whose extension names a data format (.yaml, .yml, .toml,\n.ini, .json5, .jsonc, .jsonic or .jsc) is read as data, so there is\nno aontu text in it to format or print. The bare command prints its\nvalue as JSON, and a generator in such a language, which carries a\nmarker line, is formatted as one.',
    decimal_syntax: 'This 0d literal is not a valid exact number.',
    view_style_profile: 'Each profile has ONE way to carry the meaning of a figure\'s marks:\nSGR escapes for text, CSS classes for svg. Asking for the other one is\na usage error rather than a silent no-op. `none` works everywhere.',
    view_style_unknown: 'The styles are none, ansi and css, plus `auto` at the command line,\nwhich the command resolves before the library runs: whether the\ndestination is a terminal is not something a library can see.',
    view_rows_exceeded: 'The figure has more rows than --max-rows allows. This is a REFUSAL,\nnot a truncation: a view that quietly omits things is the failure the\nverb exists to avoid. Narrow the figure with --at or --relation, or\nraise the limit.',
    view_line_break: 'A label the figure would draw holds a line terminator (U+000A, U+000D,\nU+2028 or U+2029), and a figure line cannot carry one. Label the node\nwith another field, or drop --label / --group-by.',
    view_relation_ambiguous: 'The document has edges under several relations and the matrix (or the\nlayer diagram) draws exactly one. Name it with --relation; the note\nlists the relations with edges.',
    view_sets_shape: 'The set panel reads generated values: --sets must name a map whose\nvalues each hold the --member field as a list of strings, and\n--universe a map or a list of strings. The path in the finding is the\nvalue that has another shape.',
    view_sets_required: 'The set panel needs both --sets (the map whose keys are the sets) and\n--member (the field holding each set\'s members).',
    view_at_required: 'The meet ladder draws the contributions at ONE path, and none was\nnamed. Pass --at with the path, as `aontu why` takes it.',
    view_group_required: 'The layer diagram puts each node in the band its --group-by field\nnames, and the swim lanes each step in the lane it names; no field was\nnamed. Pass --group-by with the field that holds each node\'s layer.',
    view_document_shape: 'A view document declares each figure as a map of view options --\nthe flag names without the dashes -- and every declaration must name\nits `kind` and the `out` file it draws into. This one names an option\nthat is not one, gives a value of the wrong shape, or leaves out what\nevery declaration needs. `aontu view --help` lists the options.',
    view_members_none: '--of names a node whose links are the figure\'s members, and this one\nlinks to nothing (or, with --member, to nothing under that key). The\nnote lists the keys its links are under.',
    view_steps_required: 'The sequence reads a list of steps: --steps names it, and --from and\n--to name the fields of each step that hold its sender and receiver.',
    view_steps_shape: 'The sequence reads generated values: --steps must name a list, and\neach step must hold a string at its --from and --to fields. The path\nin the finding is the value that has another shape.',
    view_split_kind: 'A figure divides only where each part stands as a figure of its own:\nthe link figures, the document and the treemap by --split-by,\n--split-roots and --budget; a sequence by --split-by and --budget; a\nset panel by --budget. The lattice, ladder and poset do not divide.',
    view_part_names: 'A split names each part after its value, key or root, and a run of a\npart divided by --budget after its run too (billing.1, billing.2). Two\nparts of one name would be written to one file, so the split is\nrefused: divide by another field, or without --budget.',
    // RETIRED, as `parse_arg` is.
    pack_data: 'The first argument to pack() is not a bag. `pack` makes one child\nper child of its DATA, so the data has to have children: a list of\nnames, or a map whose keys are the names.\n \nExamples:\n  pack([a,b], {x:1})     -> {..}  # A list of names;\n  pack({a:1,b:2}, {x:1}) -> {..}  # ... or a map, keyed by its keys;\n  pack(1, {x:1})         -> nil   # ... but a scalar has no children.',
    pack_key: 'A list packed by pack() holds something that is not a string. The\nelements of a packed list ARE the generated keys, and only a string\nis a key — an element keyed by its position would churn every\ngenerated child the moment the list was reordered. With a third\nargument the key is what it answers for each member: one that is\nabsent is refused here, and one that is not a string is func_arg.\n \nExamples:\n  pack([a,b], {x:1})         -> {..}  # Names;\n  pack(["a b"], {x:1})       -> {..}  # ... a quoted name is still a name;\n  pack([1,2], {x:1})         -> nil   # ... but a number is not one.',
    // RETIRED, as `parse_arg` is.
    each_data: 'The first argument to each() is not a bag. `each` makes one list\nelement per child of its DATA, so the data has to have children: a\nlist, or a map whose values are taken in sorted-key order.\n \nExamples:\n  each([a,b], upper(_))  -> [..]  # A list, in source order;\n  each({b:2,a:1}, _)     -> [..]  # ... a map, in sorted-key order;\n  each(1, _)             -> nil   # ... but a scalar has no children.',
    // RETIRED, as `parse_arg` is.
    filter_data: 'The first argument to filter() is not a bag. `filter` keeps the\nchildren of its DATA that already satisfy a condition, so the data\nhas to have children: a list, or a map.\n \nExamples:\n  filter([1,x], integer)      -> [..]  # A list;\n  filter({a:1,b:x}, integer)  -> {..}  # ... or a map, keys kept;\n  filter(1, integer)          -> nil   # ... but a scalar has none.',
    match_none: 'No pattern matched, and there is no default. `match` tries each\npattern in the order written and takes the first the value unifies\nwith; the value {value} unified with none of {tried}. Add a trailing\ndefault — the argument after the last pair — if the rest was meant\nto be allowed.\n \nExamples:\n  match(1, integer, ok)             -> "ok"   # The first pattern matches;\n  match(x, integer, ok, other)      -> "other"  # ... or the default does;\n  match(x, integer, ok)             -> nil    # ... but nothing here does.',
    // RETIRED, as `parse_arg` is.
    emit_data: 'The first argument to emit() is not a bag. `emit` visits the\nchildren of its SELECTION, so the selection has to have children: a\nlist of nodes, or a map whose values are the nodes.\n \nExamples:\n  emit([{k:1}], {match:{k:1},body:[a]})   -> [..]  # A list of nodes;\n  emit({x:{k:1}}, {match:{k:1},body:[a]}) -> [..]  # ... or a map of them;\n  emit(1, {match:{k:1},body:[a]})         -> nil   # ... but not a scalar.',
    // RETIRED, as `parse_arg` is.
    emit_table: 'The second argument to emit() is not a rule table. A table is a\nLIST of templates, tried in order; a single template may be written\nas the map itself, which is that list of one.\n \nExamples:\n  emit($.n, [{match:integer,body:[a]}]) -> [..]  # A table of rules;\n  emit($.n, {match:integer,body:[a]})   -> [..]  # ... or one rule alone;\n  emit($.n, integer)                    -> nil   # ... but not a value.',
    emit_template: 'A template in an emit() table is not a rule. Every rule is a map\nnaming both a `match` — the pattern the node is tried against — and a\n`body`, the pieces to emit. A rule with no pattern would claim every\nnode by accident; one with no body would claim a node and emit\nnothing.\n \nExamples:\n  {match: {kind: sqs}, body: [a]}  # A rule;\n  {match: {kind: sqs}}             # ... but a pattern is not one;\n  {body: [a]}                      # ... nor is a body alone.',
    emit_body: 'A template body in an emit() table is not a list. A body is the\nSEQUENCE of pieces the matched node emits, so it is written as a\nlist even when it holds one piece — which is what lets bodies\ncompose, since a body element that is itself a list splices.\n \nExamples:\n  {match: integer, body: [a]}    -> [..]  # One piece;\n  {match: integer, body: [a,b]}  -> [..]  # ... or several;\n  {match: integer, body: a}      -> nil   # ... but not a bare value.',
    emit_ref: 'A template body names {ref}, and the node it matched cannot\nanswer it. Inside a body a relative reference is a field of the\nMATCHED NODE — `.pin` is that node\'s `pin` — so the node has to have\nthe field; the node was {value}. An absolute reference (`$.x`) reads\nthe document root instead, and is untouched.\n \nExamples:\n  {match:{pin:string}, body:[.pin]}  -> [..]  # A field of the node;\n  {match:{pin:string}, body:[$.z]}   -> [..]  # ... or the root;\n  {match:{pin:string}, body:[.port]} -> nil   # ... but not a field it\n                                             #     has not got.',
    emit_none: 'No template matched a node, and there is no catch-all. `emit`\ntries each template in the order written and takes the first the\nnode unifies with; the node {value} unified with none of {tried}.\nAdd a template whose `match` is `any` — last, since the first match\nwins — if the rest of the selection was meant to be allowed.\n \nExamples:\n  emit([1], [{match:integer,body:[a]}])  -> [..]  # A pattern matches;\n  emit([x], [{match:any,body:[a]}])      -> [..]  # ... or a catch-all;\n  emit([x], [{match:integer,body:[a]}])  -> nil   # ... but nothing here.',
    replace_overlap: "Two keys of a template's `replace` map overlap: {key} is inside\n{other}. A replacement is one left-to-right scan of the body's literal\ntext taking the longest key at each position, and a key inside\nanother is ambiguous whatever the order -- so it is refused on the\ntemplate, before any node is visited.\n \nExamples:\n  replace: {PIN: .pin, MSG: .msg}  # Two keys, neither inside the other;\n  replace: {PIN: .pin}            # ... or one alone;\n  replace: {P: .p, PIN: .pin}     # ... but P is inside PIN.",
    replace_unused: 'A key of a template\'s `replace` map matches nothing: {key} appears\nin none of the body\'s literal lines. A replacement key is an exact\nstring the body already holds as ordinary target text, so a key the\nbody does not hold means the template drifted from its map -- refused\nbefore any node is visited, since the drift is the same for every\nnode.\n \nExamples:\n  {replace: {PIN: .pin}, body: ["listen(PIN)"]}  # The body holds PIN;\n  {replace: {PIN: .pin}, body: ["pin: PIN"]}     # ... anywhere in a line;\n  {replace: {PIN: .pin}, body: ["listen(pin)"]}  # ... but not here.',
    replace_value: 'A replacement value is not text: the `replace` key {key} came to\n{value} at the node. A value reaches the body as a string -- a number\nor a boolean spells itself, as it does after `+` -- and it has to\nhave settled by the time the dispatch fires, so a map, a list, a\nnull or a value still unresolved is refused rather than written into\na file as something else.\n \nExamples:\n  replace: {PIN: .pin}    # A string field;\n  replace: {PORT: .port}  # ... or a number, as digits;\n  replace: {ALL: _}       # ... but the node itself is a map.',
    // RETIRED with the name `form`: the function is `each` now.
    // Registered still, errcodes.tsv being append-only, so a code a
    // released engine raised keeps its meaning.
    form_data: 'The first argument to form() is not a bag. `form` makes one list\nelement per child of its DATA, so the data has to have children: a\nlist, or a map whose values are taken in sorted-key order.\n \nExamples:\n  form([a,b], upper(_))  -> [..]  # A list, in source order;\n  form({b:2,a:1}, _)     -> [..]  # ... a map, in sorted-key order;\n  form(1, _)             -> nil   # ... but a scalar has no children.',
    esc_variant: 'esc(), usc() or a template\'s `esc:` key were given a variant that\nnames no convention.\nA variant names a CONVENTION rather than a language, because several\nlanguages share one and one language has several. The names are `sq`,\n`sql`, `shell`, `xml`, `uri` and `regex`; written with no variant at\nall it is the C escape, JSON canonical, which covers the double-quoted\nliteral of every C-family language.\n \nExamples:\n  esc(text)          -> ...   # C / JSON, the default;\n  esc(text, sq)      -> ...   # ... single-quoted C-family;\n  esc(text, pascal)  -> nil   # ... but that is not a convention.',
    usc_malformed: 'usc() was given text the convention could not have produced,\nso there is nothing to read back out: a truncated code-point escape, an\nescape the convention does not define, or an escape character standing\nalone where the convention doubles it. `usc` is the LEFT inverse of\n`esc` and it is partial — every escaped value has an original, but not\nevery string is an escaped value.\n \nExamples:\n  usc(esc(text))     -> ...   # Whatever esc() wrote;\n  usc(text, sql)     -> ...   # ... in the same convention;\n  usc(text, shell)   -> nil   # ... but not in another one.',
    encode_name: 'encode(), decode() or bytes() was given a name that is no encoding.\nAn encoding spells bytes as text: a string\'s UTF-8 bytes, or a\nbytes value. The names are a closed set: `base64`, written with its\npadding, `base64url`, written without it, and `hex`, written in\nlowercase. An unknown name is refused, so that a new encoding arrives\nby name and not as a changed answer.\n \nExamples:\n  encode(text, base64)     -> ...   # RFC 4648, with its padding;\n  encode(text, base64url)  -> ...   # ... URL-safe, with none;\n  encode(text, base32)     -> nil   # ... but that is no encoding.',
    decode_malformed: 'decode() was given text the encoding could not have written, or\ntext whose bytes are not UTF-8, so there is no string to answer with.\n`decode` reads what `encode` writes and nothing else: `base64` with\nits padding, `base64url` with none, neither with a line break or a\nstray low bit, and `hex` in whole bytes, in either case. A string\nholds characters, so binary data is read by bytes(), as a bytes value.\n \nExamples:\n  decode(encode(text, hex), hex)  -> ...   # Whatever encode() wrote;\n  decode("aGVsbG8=", base64)      -> ...   # ... in the same encoding;\n  decode("aGVsbG8", base64)       -> nil   # ... but not without its padding.',
    rep_pattern: 'The pattern given to rep() or split() is outside the portable subset.\nThese two run on each implementation\'s host regex engine, since they\nneed where a match falls and aontu\'s own matcher answers only whether\none does, so the pattern must mean the same to both hosts. That rules\nout a Unicode property, a named group, a backreference, a lookaround,\na repeat count above 1000, and a quantifier over a group holding a\nquantifier or an alternation, which a backtracking host runs in\nexponential time. re() itself reads all but the backreference and the\nlookaround.\n \nExamples:\n  rep(s, "[:,]", " ")     -> ...   # A class;\n  rep(s, "(a)(b)", "$2$1") -> ...   # ... a group;\n  rep(s, "(?=a)", "x")    -> nil   # ... but not a lookahead.',
    rep_sub: 'The substitution given to rep() names something the pattern has\nnot got. `$1` to `$9` are the numbered groups, `$&` is the whole match\nand `$$` is a literal `$`; a `$` naming anything else, or a group\nnumber the pattern does not have, is refused rather than expanded to\nnothing — a generator that writes a file with a hole in it and says\nnothing is the failure this refusal exists to close.\n \nExamples:\n  rep(s, "(a)", "[$1]")  -> ...   # A group the pattern has;\n  rep(s, "a", "$$")      -> ...   # ... a literal dollar;\n  rep(s, "a", "$1")      -> nil   # ... but not a group it has not.',
    split_sep: 'The separator given to split() is a constraint that is no pattern.\nA plain string is a LITERAL and an `re(…)` argument is a pattern — the\nasymmetry with rep() is deliberate, since splitting is usually on a\nliteral, and it removes the trap where `split(v, ".")` silently cuts\nbetween every character. A separator of another kind is func_arg.\n \nExamples:\n  split("a,b", ",")        -> [..]  # A literal separator;\n  split("a1b", re("[0-9]")) -> [..]  # ... or a pattern;\n  split("a,b", min(1))     -> nil   # ... but not another constraint.',
    place_pair: "Reserved error code for two holes that met when a meet filled a hole. A meet fills no hole now: a hole nothing binds is hole_unbound.",
    hole_unbound: 'A hole `_` that nothing binds, or an `outer()` that counts past the\ngenerators around it. `_` stands for the value a generator (each,\npack, emit, filter) or apply hands its template, so it is bound only\ninside one, and `outer(n)` for the value of the one n levels further\nout; anywhere else, and in a name whose body holds one, it is an\nerror, since `&` meets and never fills a hole. Write the value,\n`any`, or apply the template.\n \nExamples:\n  apply("a", upper(_))              -> "A"\n  each([1, 2], _ + 1)               -> [2, 3]\n  each([1], each([2], outer() + _)) -> [[3]]\n  upper(_) & "a"                    -> nil  # Nothing binds the hole.',
    place_container: "Reserved error code for a hole a call's list or map held, which no meet filled. A meet fills no hole now: a hole nothing binds is hole_unbound.",
    module_path: 'A module import is domain-shaped, but its path cannot be a\ndirectory on every platform the toolchain runs on -- so it is refused\nbefore anything is built from it. An element may not be empty, may not\nbegin or end with `.` (which is what forbids `..`), and may not be a\nreserved device name. These are Go\'s module-path rules, for Go\'s\nreason: a package path becomes a real directory.\n \nExamples:\n  @"corp.example/s"        -> {..} # An ordinary path is fine;\n  @"corp.example/../s"     -> nil  # ... `..` would escape the store;\n  @"corp.example/nul"      -> nil  # ... and Windows has no such file.',
    module_missing: 'A module import names a package that is not in this project. A\nmodule is resolved from LOCAL stores only -- `aontu_meta/vendor/` beside the\nproject\'s pkg.aontu, then the user cache -- because evaluation never\ntouches the network. Fetching is a separate step, and the message\nnames it.\n \nExamples:\n  @"corp.example/s"        -> nil  # Not fetched: run aontu sync;\n  @"./local.aontu"         -> {..} # ... a local path is not a module;\n  @"corp.example/s#aon1-…" -> {..} # ... and a pin does not fetch it either.',
    module_local: 'A bare reference names a file: its last segment carries an\nextension the include table knows, and a package path never does. A\nlocal file is written with a `./`, `../` or `/` prefix, so every\nreference says what it is; a package path is\n`<domain>/<path>` and nothing else.\n \nExamples:\n  @"config.json"           -> nil  # Meant as a file: write ./config.json;\n  @"./config.json"         -> {..} # ... a local file says so;\n  @"corp.example/schemas"  -> {..} # ... and a package path carries no extension.',
    module_moved: 'The package this import names has MOVED: a later version of it\ndeclares a new path, and nothing follows a move. A name that quietly\nmeant something else would be the failure the naming convention exists\nto prevent, so the refusal names the destination and stops there;\nimport the destination instead.\n \nExamples:\n  @"corp.example/old"      -> nil  # moved: import the destination;\n  @"corp.example/new"      -> {..} # ... which resolves as any package does;\n  aontu sync                       # ... after pkg.aontu names it.',
    module_integrity: 'A module resolved locally does not have the MEANING it was pinned\nto. The pin is a canon-hash -- the hash of the module unified\nstandalone -- so it survives comments, formatting and refactoring and\nbreaks on any semantic change in the module\'s transitive closure.\nVerification is always local: the repository\'s manifest is a claim.\n \nExamples:\n  @"corp.example/s"        -> {..} # The lock\'s pin holds;\n  @"corp.example/s#aon1-x" -> nil  # ... a pin that disagrees refuses;\n  aontu hash <file>                # ... and this is what it should be.',
    module_unpinned: 'An imported package that neither the lockfile nor a #hash pins is\nrefused: with no pin there is nothing to check its meaning against, so\nan edited or hand-copied vendor tree would be evaluated as the package.\nRun aontu sync to pin it; while developing it, --unpinned (local mode)\nloads it unchecked.\n \nExamples:\n  @"corp.example/s"        -> nil  # Not pinned: run aontu sync;\n  @"corp.example/s#aon1-…" -> {..} # ... a hash pins it inline;\n  aontu --unpinned main.aontu      # ... and local mode loads it unchecked.',
    module_depth: 'Module verification nested too deep. A pinned module is checked by\nEVALUATING it, and that evaluation resolves the module\'s own imports\n-- so a vendor tree that leads back to itself would recurse until the\nhost ran out of stack. The bound makes that a stated refusal rather\nthan a crash whose verdict depends on the machine.\n \nExamples:\n  @"corp.example/s"     -> {..}  # Ordinary nesting is far below it;\n  aontu pkg vendor              # ... rebuild a vendor tree that loops;\n  aontu hash <file>             # ... and check what it hashes to.',
    package_ext: 'A package file names the extensions its own includes read as text,\n`pkg.text_ext`, and as bytes, `pkg.bytes_ext`, and one of them cannot\nbe read: a list holds something that is no extension, or an extension\nis in both, and an include reads a file one way. An include that\nneeds the lists is refused until the package file is fixed.\n \nExamples:\n  pkg: { bytes_ext: ["png"] }                  # logo.png reads as bytes;\n  pkg: { text_ext: ["md"], bytes_ext: ["md"] } # ... md cannot be both;\n  pkg: { bytes_ext: "png" }                    # ... and a list is a list.',
    package_invalid: 'A package\'s `pkg.aontu` was read to find its entry, the package an\nalias names or the extensions its includes read, and it does not\nevaluate, so what it declares is not known. The message names the\nfile, and the failure `aontu pkg.aontu` reports there. An import that\nneeds the file is refused until it evaluates.\n \nExamples:\n  pkg: { path: "corp.example/x", main: "x.aontu" } # Evaluates;\n  pkg: { path: "corp.example/x", main: 1 & 2 }     # ... a conflict;\n  pkg: { path: string }                            # ... no value.',
    // Unification errors
    'unify_no_src': 'No source provided for unification. Cannot unify without source values.',
    'unify_no_res': 'Unification produced no result. The values could not be unified.',
    'unite': 'Failed to unite two values. The values are incompatible and cannot be unified.',
    'internal': 'Internal error during unification. This indicates an unexpected error in the unification process.',
    // Type mismatch errors
    decimal_budget: 'This exact decimal exceeds the exactness budget: at most 4096\n' +
        'coefficient digits and an absolute scale of at most 4096. The\n' +
        'budget applies to computed results as well as to literals.\n' +
        'aontu never rounds, so a value beyond the budget is refused\n' +
        'rather than approximated.' +
        '\n \nExamples:\n' +
        '  0d1e1000000000    -> nil  # Scale far beyond the budget;\n' +
        '  0d1e4000+0d1e-4000 -> nil  # An exact sum too wide to hold;\n' +
        '  0d1e-1            -> 0d0.1  # Well within it.',
    lossy_integer_literal: 'This integer literal, {src}, is not exactly representable in\n' +
        'binary64, so storing it would silently round it to a DIFFERENT\n' +
        'number. aontu refuses rather than corrupts: write it as a `0d`\n' +
        'literal to get the exact integer.\n' +
        'The rule is exactness, not magnitude -- a literal far outside the\n' +
        'int64 window is still a value when it lands exactly on a binary64.' +
        '\n \nExamples:\n' +
        '  9007199254740992   -> 9007199254740992    # 2^53, exact;\n' +
        '  9007199254740993   -> nil                 # 2^53+1 is not;\n' +
        '  0d9007199254740993 -> 0d9007199254740993  # ... the exact escape;\n' +
        '  0x7fffffffffffffff -> nil    # 2^63-1 rounds up to 2^63;\n' +
        '  100000000000000000000 -> 1e20 # 10^20 is huge and exact.',
    exact_float_mix: 'aontu cannot mix an exact number with a binary float.\n' +
        'Here the operands are {left} and {right}, in that order.\n' +
        'A big type never silently becomes a binary float, in either\n' +
        'operand order -- binary64 cannot hold every exact value, so the\n' +
        'promotion would throw away the exactness the `0d` leaves exist to\n' +
        'guarantee. Write both operands in the same family (`0d1.0` for the\n' +
        'float, or a plain integer for the big).' +
        '\n \nExamples:\n' +
        '  0d2 + 0d0.5 -> 0d2.5  # Exact with exact (widest leaf wins);\n' +
        '  1 + 0d0.5   -> 0d1.5  # integer is on the exact ladder;\n' +
        '  1 + 2.0     -> 3.0    # ... and float still mixes with integer;\n' +
        '  1.0 + 0d2   -> nil    # float with biginteger;\n' +
        '  0d0.5 + 1.0 -> nil    # ... and the same the other way round.',
    pick_key: 'A child of this bag has no key `{key}` to pick. Projection\n' +
        'refuses rather than skipping: a shorter list would make the\n' +
        'aggregate over it total a DIFFERENT set of records than the one\n' +
        'the author named, which is the failure an aggregate exists to\n' +
        'prevent. Give every child the key, or filter the bag first.' +
        '\n \nExamples:\n' +
        '  pick([{a:1},{a:2}], a)   -> [1,2]  # Every child has it;\n' +
        '  pick([{a:1},{b:2}], a)   -> nil    # ... the second does not;\n' +
        '  pick([[9],[8]], 0)       -> [9,8]  # A list child takes an index.',
    sort_key: 'A child of this bag has no key `{key}` to order by. Ordering\n' +
        'refuses rather than skipping, for the reason `pick` does: a\n' +
        'shorter list orders a DIFFERENT set of records than the one the\n' +
        'author named. Give every child the key, or filter the bag first.\n' +
        ' \n' +
        'Examples:\n' +
        '  sort([{a:2},{a:1}], a)   -> [{a:1},{a:2}]  # Every child has it;\n' +
        '  sort([{a:1},{b:2}], a)   -> nil            # ... the second does not;\n' +
        '  sort([[9],[8]], 0)       -> [[8],[9]]      # A list child takes an index.',
    sort_domain: 'This bag cannot be ordered: `{member}`. Text sorts by code point,\n' +
        'numbers by the exact comparator and the values of a scalar type by\n' +
        'its own order, so a bag that mixes them, or holds a boolean, a null\n' +
        'or a container, has no order to be put in, and nor has a bag of\n' +
        'durations two of which neither is the longer, as a month and 30\n' +
        'days are. Project a field that is all one kind, or filter the bag\n' +
        'first.\n' +
        ' \n' +
        'Examples:\n' +
        '  sort([3,1,2])            -> [1,2,3]      # All numbers;\n' +
        '  sort([b,a])              -> ["a","b"]    # ... or all text;\n' +
        '  sort([1,a])              -> nil          # ... never both.',
    sort_dir: 'A sort direction names no direction: `{dir}`. The third argument is\n' +
        '`asc` or `desc`, and omitting it is `asc`. The second argument is\n' +
        'the field to order by, so a keyless descending sort writes the\n' +
        'empty projector: the member itself.\n' +
        ' \n' +
        'Examples:\n' +
        '  sort($.rows, n)          # Ascending by field `n`;\n' +
        '  sort($.rows, n, desc)    # ... descending;\n' +
        '  sort($.tags)             # The members themselves, ascending;\n' +
        '  sort($.tags, "", desc)   # ... descending.',
    join_member: 'A member of this bag is not text and never will be: `{member}`.\n' +
        '`join` folds with `+` seeded with the empty string, and `+` with a\n' +
        'string on the left RESIDUATES on a map, a list or a null rather\n' +
        'than refusing — so folding blindly would report the failure at\n' +
        'generation, naming the whole call instead of the member. It is\n' +
        'refused here, where the member can still be named. A member that\n' +
        'is merely UNRESOLVED is a different thing: the call stays\n' +
        'residual and generation reports it as ordinary incompleteness.' +
        '\n \nExamples:\n' +
        '  join([1,2], "-")        -> "1-2"  # Numbers render as digits;\n' +
        '  join([true], ",")       -> "true" # ... so do booleans;\n' +
        '  join([{a:1}], ",")      -> nil    # A map is not text;\n' +
        '  join([null], ",")       -> nil    # ... and neither is null;\n' +
        '  join(pick($.r, n), ",") -> "a,b"  # Project first.',
    // RETIRED, as `parse_arg` is.
    aggregate_data: 'This aggregate needs a BAG to fold: a list or a map. `sum`,\n' +
        '`least` and `greatest` walk the children of the value they are\n' +
        'given, so a scalar, a kind or an unresolved reference is not\n' +
        'something they can total.' +
        '\n \nExamples:\n' +
        '  sum([1,2,3])       -> 6    # A list;\n' +
        '  sum({a:1,b:2})     -> 3    # ... or a map, by sorted key;\n' +
        '  sum(3)             -> nil  # A scalar is not a bag;\n' +
        '  x:[1,2] sum($.x)   -> 3    # A reference to one is fine.',
    aggregate_empty: 'There is no least or greatest element of an EMPTY bag. Addition\n' +
        'has an identity, so `sum([])` is 0; comparison has none, and\n' +
        'answering with a zero or an infinity would be inventing a value\n' +
        'the data does not contain. Guard the bag, or give it a floor with\n' +
        'a written element.' +
        '\n \nExamples:\n' +
        '  sum([])            -> 0    # Zero IS the empty sum;\n' +
        '  least([])          -> nil  # ... but nothing is the least of none;\n' +
        '  least([0])         -> 0    # A written floor answers.',
    divide_by_zero: 'Division by zero. `div`, `mod` and `rem` refuse a zero divisor in\n' +
        'every numeric leaf, including binary floats: aontu is a JSON\n' +
        'superset with no notation for an infinity, so there is no value\n' +
        'the operation could answer with. A definition that divides by zero\n' +
        'is wrong, and this says so where it is written rather than\n' +
        'somewhere downstream.' +
        '\n \nExamples:\n' +
        '  div(7, 0)     -> nil  # No answer exists;\n' +
        '  mod(7, 0)     -> nil  # ... nor for the modulus;\n' +
        '  div(7.0, 0.0) -> nil  # ... and a float would say Infinity.',
    inexact_divide: 'Exact decimal division is not closed: one third has no finite\n' +
        'decimal form, so `div`, `mod` and `rem` refuse a `0d` operand\n' +
        'rather than round one. Two ways out. Scale to integers and divide\n' +
        'those -- which is the convention money should be carried in\n' +
        'anyway, minor units as an integer -- or use binary floats if an\n' +
        'approximation is acceptable here.' +
        '\n \nExamples:\n' +
        '  div(0d10.0, 0d4.0) -> nil    # Refused, though this one terminates;\n' +
        '  div(0d10, 0d4)     -> 0d2    # A biginteger is not a decimal;\n' +
        '  div(1000, 4)       -> 250    # Integer cents, exact;\n' +
        '  div(10.0, 4.0)     -> 2.5    # ... or binary64, approximate;\n' +
        '  mul(0d10.0, 0d4.0) -> 0d40.0 # Multiplication IS exact and stays.',
    gen_option: 'This output option is not one the value\'s type takes. A gen()\n' +
        'annotation rides the value it meets, and its record has to unify\n' +
        'with the standard options of that value\'s type. The bundled model\n' +
        'aontu:gen holds them: every option of every type, each with the\n' +
        'default that leaves the output as it is. A string given to gen() is\n' +
        'the form, so gen("key") is the record {form:"key"}.\n' +
        ' \n' +
        '  type:     {type}\n' +
        '  options:  {set}\n' +
        '  record:   {got}\n' +
        '  refused:  {option}\n' +
        ' \nExamples:\n' +
        '  1.234 & gen({significant:2})  -> 1.234  # Generates 1.2;\n' +
        '  "a" & gen({significant:2})    -> nil    # A string has no such option;\n' +
        '  1.234 & gen({significant:0})  -> nil    # ... a number takes 1 or more;\n' +
        '  1.234 & gen({digits:2})       -> nil    # ... and under that name only;\n' +
        '  "a" & gen("key")              -> nil    # ... nor has it a form.',
    gen_conflict: 'Two gen() annotations ride this value and their records do not\n' +
        'unify. An output option is an instruction, and two that disagree\n' +
        'cannot both be followed, so the meet is refused, where two meta()\n' +
        'records would be kept side by side.\n' +
        ' \n' +
        '  one:    {a}\n' +
        '  other:  {b}\n' +
        ' \nExamples:\n' +
        '  1.5 & gen({significant:2}) & gen({significant:2})  -> 1.5  # One instruction;\n' +
        '  1.5 & gen({significant:2}) & gen({significant:3})  -> nil  # ... two that disagree.',
    gen_key_clash: 'Two keys of this map would be written as one key. The keys option\n' +
        'of gen() writes each key in a naming style, and two keys that\n' +
        'differ only in how their words are joined have one spelling in\n' +
        'that style, so the output would hold one member where the document\n' +
        'holds two. Rename one of the keys, or leave the map\'s keys as they\n' +
        'are written.\n' +
        ' \n' +
        '  written as:  {written}\n' +
        '  one:         {a}\n' +
        '  other:       {b}\n' +
        ' \nExamples:\n' +
        '  {orderId:1} & gen({keys:"snake"})    -> {..}  # Generates {"order_id":1};\n' +
        '  {a_b:1, aB:2} & gen({keys:"snake"})  -> nil   # ... both are a_b.',
    gen_address: 'This address has no absolute form. The form option of gen() writes\n' +
        'an address from the root of the document, and a relative address is\n' +
        'resolved from the place its value is generated at. One that climbs\n' +
        'past the root names nothing to write. Write the address from the\n' +
        'root, or ask for the form "verbatim" or "key", which need no\n' +
        'position.\n' +
        ' \n' +
        '  address:  {addr}\n' +
        ' \nExamples:\n' +
        '  a: {x: path(..b) & gen({form:"absolute"})}  -> {..}  # Generates "$.b";\n' +
        '  x: path(..b) & gen({form:"absolute"})       -> nil   # ... past the root.',
    gen_custom: 'The custom expression of a gen() record gave no output for this\n' +
        'value. The expression is the last step of writing: it is evaluated\n' +
        'on its own, as apply() evaluates one, with the hole _ standing for\n' +
        'what the value writes without it. So it reads nothing else of the\n' +
        'document, and what it is given is data: a string, a number, a map.\n' +
        ' \n' +
        '  custom:      {custom}\n' +
        '  given:       {given}\n' +
        '  stopped by:  {cause}\n' +
        ' \nExamples:\n' +
        '  "a" & gen({custom: upper(_)})        -> "a"  # Generates "A";\n' +
        '  "a" & gen({custom: $.prefix + _})    -> nil  # It reads no reference;\n' +
        '  {a:1} & gen({custom: upper(_)})      -> nil  # ... and upper() takes no map.',
    float_overflow: 'This result is not a finite binary64 number, so it is not a value\n' +
        'aontu can carry. There is no notation for an infinity or a NaN in\n' +
        'a JSON superset, and no JSON a generator could emit for one, so\n' +
        'the operation is refused where it is written rather than escaping\n' +
        'as an internal error or an unserialisable value.\n' +
        'Use the exact leaves (`0d`) if the magnitude is real rather than\n' +
        'an accident.' +
        '\n \nExamples:\n' +
        '  1.0e308 + 1.0e308 -> nil  # Overflows binary64;\n' +
        '  mul(1.0e200, 1.0e200) -> nil  # ... and so does this;\n' +
        '  0d1e308 + 0d1e308 -> 0d2e308  # Exact, and well inside budget.',
    inexact_integer_sum: 'The `integer` leaf holds a value only when it is integral, within\n' +
        'the int64 range, and exactly representable in binary64. This\n' +
        'result is not: {sum}.\n' +
        'aontu computes integers exactly and refuses to store a rounded\n' +
        'answer -- write `0d<digits>` for an exact integer beyond that\n' +
        'window.' +
        '\n \nExamples:\n' +
        '  4503599627370496 + 4503599627370496 -> 9007199254740992  # Exact;\n' +
        '  4503599627370496 + 4503599627370497 -> nil    # 2^53+1 is not;\n' +
        '  0d4503599627370496 + 0d4503599627370497 -> 0d9007199254740993.',
    'scalar-type': 'Scalar kinds only unify when one contains the other. `number` is\n' +
        'the supertype of the numeric leaves (integer, float, biginteger,\n' +
        'bigdecimal), so meeting it with a leaf gives that leaf; two distinct\n' +
        'leaves describe disjoint sets of values and so have no common lower\n' +
        'bound.' +
        '\n \nExamples:\n' +
        '  number & integer -> integer  # Does unify (integer is a number);\n' +
        '  number & number  -> number   # Does unify (same kind);\n' +
        '  float & integer  -> nil      # Does not unify (disjoint leaves).',
    'no_scalar_unify': 'Cannot unify scalar values. The scalar values have incompatible types.' +
        '\n \nExamples:\n' +
        '  number & 1    -> 1    # Does unify (1 is a number);\n' +
        '  integer & 1   -> 1    # Does unify (1 is an integer);\n' +
        '  float & 1     -> nil  # Does not unify (1 is an integer, not a float);\n' +
        '  integer & 1.5 -> nil  # Does not unify (1.5 is a float, not an integer).',
    'not-scalar-type': 'Expected a scalar type but got a non-scalar type.',
    'map': 'Type mismatch: expected a map value but got a different type.',
    'list': 'Type mismatch: expected a list value but got a different type.',
    'string_empty': 'The string type admits only NON-EMPTY strings. Write string & empty()\nto admit "" as well.\n \nExamples:\n  a: string & x              -> "x"\n  b: string & ""             -> nil   # "" is not a string value;\n  c: string & empty() & ""   -> ""    # ... unless empty() stands beside it.',
    'empty_domain': 'empty() admits the empty string, so it only unifies with strings:\na string value, the string type, or a string constraint.',
    'constraint_kind': 'Type mismatch: expected a constraint (min, max, re, len, relate, ...)\nbut got a different type.',
    // Argument errors
    'arg': 'Missing required argument. A function requires an argument but none was provided.',
    'invalid-arg': 'Invalid argument provided. The argument fits the value its slot declares\nand the function still cannot use it, or it is absent, or it is no\nargument at all: a spread among a call\'s arguments is refused before\nthey are counted. An argument that does not fit its slot is func_arg.\n \nExamples:\n  upper("a")         -> "A"    # One argument, which upper takes;\n  upper("a", &: 1)   -> nil    # ... but a spread is no argument;\n  upper(1, 0, 1)     -> nil    # ... and a number has no range.',
    'key_level': 'The argument to key() is a LEVEL: how many steps up the path to look, where 0 is the key of the value itself and the default 1 is its parent. It is written where the call stands, as an integer -- `key(2)`, or `key(0d2)` for the exact leaf -- and a level that a path or an expression brings is refused, as `key($.n)` is. A value of another kind is func_arg. A level beyond the top of the path is not an error; it yields the empty string.',
    'index_not_position': 'index() answers the position of a list element as an integer, and the level it names here is not one: it is a map\'s key, or a level past the top of the path. Its argument is the LEVEL key() takes, where 0 is the value itself and the default 1 is its parent. key() reads a map\'s key, as text.',
    'no_first_arg': 'Missing first argument. The function requires a first argument but none was provided.',
    // Variable errors
    'unknown_var': 'Unknown variable reference. The variable has not been defined.',
    'invalid_var_kind': 'Invalid variable kind. The variable type does not match the expected kind.\nA variable is a value: one that still reads a path or another variable\nhas no place to read it from, and is refused where it is read.',
    // Path and reference errors
    path_cycle: 'Path cycle detected. The path contains a circular reference.',
    'ref': 'Reference resolution failed. Unable to resolve the reference to a value.',
    // Closure and state errors
    'closed': 'Cannot add to closed structure. The map or list is closed and does not accept new keys/elements.',
    'seal_clash': 'A bare open() meets close() in one meet: one lifts the seal the other sets. Keep the one that is meant. A seal that a name or a path brings is still lifted by open(), as in `%T & open()`.',
    'required_listelem': 'Required list element is missing. A non-optional list element has no value.',
    // Junction errors (disjunction/conjection)
    'empty': 'Empty disjunction. The disjunction has no valid alternatives.',
    'empty-dist': 'Empty disjunction distribution. All alternatives in the disjunction are invalid.',
    'pref_rank_clash': 'Two defaults of the same rank disagree.' +
        ' Rank one of them (`**x`) to say which is the weaker layer,' +
        ' or give them the same value.',
    'max_depth': 'Input nesting is too deep to process safely.',
    // Function errors (dynamic patterns)
    'func': 'Function operation failed. See the specific function name for details.',
    'make': 'Failed to create a new value. The make operation could not construct the value.',
    'resolve': 'Failed to resolve a value. The resolution process could not find or compute the value.',
    'operate': 'Operation failed. The operation could not be performed on the given values.',
    // Operator errors (dynamic patterns)
    'op': 'Operator operation failed. See the specific operator name for details.',
    // Close operation
    'close': 'Failed to close structure. The structure could not be closed.',
    // Parse: the source text is malformed or unusable
    'parse': 'The document could not be turned into a value. This wraps the\n' +
        'failure that stopped it -- a syntax error, or a source the include\n' +
        'machinery refused -- and that inner code and its frame say which,\n' +
        'so a report names the inner code rather than this one.\n' +
        ' \nNote that `parse` is also the name of a CLASS, and the class is\n' +
        'what a refusal shows in the second bracket: `syntax [parse]` is\n' +
        'the code `syntax` in the class `parse`.',
    'syntax': 'The text is not valid Aontu syntax. The frame points at the\n' +
        'character the parser stopped on; the fault is usually just before\n' +
        'it, and commenting out the suspect lines with # isolates which.',
    'parse_unknown': 'A parsed value arrived in a kind the language has no value for.\n' +
        'Aontu builds from maps, lists, strings, numbers, booleans and nil,\n' +
        'so a value outside that set is a defect in whatever produced it\n' +
        'rather than something a document can write.',
    'negative': 'Only a number can be negated. A `-` in front of a\n' +
        'non-numeric value is an error rather than a missing value.\n' +
        ' \nA `-` is a PREFIX here and never an operator between two values,\n' +
        'so subtraction is sub(a, b).' +
        '\n \nExamples:\n' +
        '  a: -1       -> -1     # A number negates;\n' +
        '  a: -x       -> nil    # ... a bare word does not;\n' +
        '  a: k-x      -> "k-x"  # ... and this is one word, not a minus;\n' +
        '  a: sub(5,3) -> 2      # Subtraction is a function.',
    'not_number': 'This numeric literal is not a finite number. A literal\n' +
        'past the range a double can hold (1e999) overflows to infinity\n' +
        'while lexing, which is an error value and not a number. Write it\n' +
        'within range, or as a decimal literal with the 0d escape.',
    'incomplete_expression': 'The expression has no terms. An operator or a pair of parentheses\n' +
        'was written with nothing for it to work on -- `a:()` is the bare\n' +
        'case. Supply the operand, or delete the construct.',
    'var_name': 'A `$` is followed by a variable name or a path: `$name` reads a\n' +
        'value the caller bound, and `$.a.b` reads one from the document.\n' +
        'What follows this `$` is neither, so there is nothing for it to\n' +
        'read. A `$` that ends a line takes the next line as its operand,\n' +
        'which is the usual way this arises.',
    'alias_in_path': 'An alias is not a path segment. The alias namespace and the path\n' +
        'namespace are disjoint, so `$.%foo` is refused at any depth: an\n' +
        'alias is reached by writing `%foo` and only that.' +
        '\n \nExamples:\n' +
        '  %port = min(1)   -> declared;\n' +
        '  listen: %port    -> the alias, reached by its own name;\n' +
        '  listen: $.%port  -> nil  # Not a path segment.',
    'jsonschema_schema': 'The text handed to the JSON Schema importer is not a schema: it is\n' +
        'not JSON, its root is neither an object nor a boolean, a keyword\n' +
        'holds a value of the wrong type, or its meta-schema refuses it. The\n' +
        'site names the fault. Fix the schema text; nothing in the aontu\n' +
        'document is at issue. --no-meta-check skips the meta-schema.',
    'jsonschema_duplicate': 'A JSON Schema resource declares one `$anchor` name twice, two\n' +
        'schemas declare one `$id`, or two documents of the set share one\n' +
        'URI, so a reference to it would be answered by whichever came\n' +
        'first. Rename one anchor or identifier, give the second subschema\n' +
        'its own `$id` so that the two anchors live in different resources,\n' +
        'or give each document its own URI.',
    'ident_place': 'ident() records the identity a schema was declared with, so it may\n' +
        'only be the whole value of an alias declaration, as in\n' +
        '`%name = ident(value, { id: "https://example.com/s.json" })`. A\n' +
        'reference copies the value without it; write the identity on the\n' +
        'declaration, not where the value is used.',
    'jsonschema_budget': 'The importer declares a schema once for each scope its dynamic\n' +
        'references are read in, and these schemas are read in more scopes\n' +
        'than the import declares. Override each `$dynamicAnchor` in fewer\n' +
        'resources, or reference the schema with `$ref` where no outer scope\n' +
        'needs to rebind it.',
    'jsonschema_dialect': 'A JSON Schema names a dialect in `$schema` that aontu does not read,\n' +
        'and no document of the set is a meta-schema by that URI. aontu reads\n' +
        'draft-04, draft-06, draft-07, 2019-09 and 2020-12 by the URIs their\n' +
        'meta-schemas publish. Add a custom meta-schema to the set with --doc\n' +
        '<uri> <file>, its own `$schema` naming one of those, or name the\n' +
        'dialect the schema is written in. A resource that names no dialect is\n' +
        'read as 2020-12 unless --dialect says otherwise.',
    'jsonschema_vocabulary': 'A JSON Schema names a meta-schema in `$schema` whose `$vocabulary`\n' +
        'requires a vocabulary aontu does not read, and JSON Schema asks that\n' +
        'such a schema be refused rather than read without the keywords that\n' +
        'vocabulary defines. aontu reads the vocabularies of 2019-09 and\n' +
        '2020-12. Mark the vocabulary `false` in the meta-schema where a schema\n' +
        'may be read without it, or name a meta-schema that does not require it.',
    'jsonschema_ref': 'A JSON Schema reference names no schema the import can reach: its\n' +
        'document is not in the document set, or the pointer or anchor\n' +
        'after its `#` names nothing in the document it reaches. Add the\n' +
        'document to the set with --doc <uri> <file>, or correct the\n' +
        'reference.',
    'vet_filled': 'Under --no-fill a member the schema supplies and the data does not\n' +
        'carry is a finding: the data is not an instance of the schema as\n' +
        'written, even though evaluation would fill the member from a\n' +
        'default or a literal. Supply the member in the data, or run without\n' +
        '--no-fill to accept the fill.',
    'alias_not_toplevel': 'An alias declaration written as a KEY sits at the root of the\n' +
        'document. A nested `x: { %a = 1 }` is refused because `%a` resolves\n' +
        'from the root: the declaration would be erased from the output,\n' +
        'being a declaration, and still unreachable by any reference, not\n' +
        'being at the root. An included file is whole where it lands: its\n' +
        'own declarations are read in it wherever it is placed.\n' +
        'To name a shape where it is used, write the declaration as a VALUE\n' +
        'prefix instead: `x: %a = 1` is accepted at any depth, leaves the\n' +
        'value alone, and declares `%a` for the document. Aliases need a map-root document; wrap a root list in a field.',
    'export_arg': '`export` takes a SET OF ALIAS NAMES and nothing else: write\n' +
        '`export({ %a, %b })`. A key already crosses a file boundary as a\n' +
        'value, so a bare word names nothing `export` could publish, and a\n' +
        'single name still stands in a set. The `{%}` wildcard is the\n' +
        'importing side\'s: the publishing file chooses what it publishes.\n' +
        ' \nExamples:\n' +
        '  %u8 = integer\n' +
        '  export({ %u8 })  -> published;\n' +
        '  export({ u8 })   -> nil  # A key, not an alias;\n' +
        '  export(%u8)      -> nil  # A set, even of one;\n' +
        '  export({%})      -> nil  # The wildcard is the importer\'s.',
    'import_not_exported': 'The file this name was asked of does not publish `{name}`. A name\n' +
        'belongs to the file that declares it and crosses only where that\n' +
        'file says so, which is what `export` is for: add the name to the\n' +
        'other file\'s `export({ ... })`, or write the value in this one.\n' +
        'The include still placed the file\'s values -- it is the NAME that\n' +
        'did not cross.\n' +
        ' \nExamples:\n' +
        '  { %u8 } = @"types.aontu"      -> bound, if types.aontu exports %u8;\n' +
        '  { %secret } = @"types.aontu"  -> nil  # ... and refused if not.',
    'patch_assignment': 'This is not a <path>=<value> assignment. The path is what stands\n' +
        'before the first `=` and the value is what follows it, so an\n' +
        'argument carrying only one of them cannot be applied.',
    // Reference: a name or path resolves to nothing editable
    'multisource_not_found': 'The source named here was not found. For a file include, check the\n' +
        'path as written, which is resolved against the document that writes\n' +
        'it; for an `aontu:` name the message lists the models the language\n' +
        'supplies, and a name outside that set is never looked for on disk.',
    'patch_ambiguous': 'More than one statement pins this path, so there is no single\n' +
        'literal to rewrite in place. The sites on the finding are all of\n' +
        'them: edit the one that should change, or narrow the overlay so\n' +
        'that only one pins the path.',
    'patch_not_editable': 'There is no literal at this path to rewrite in place. The value is\n' +
        'reached through a reference, arrives only once the overlay loads\n' +
        'another document, or is produced rather than written -- the finding\n' +
        'names which, and the sites say where it does come from. Edit there,\n' +
        'or let set append instead of asking for --in-place.',
    'var': 'This variable has no value, and an unresolved variable cannot\n' +
        'be generated. A `$name` variable is supplied by the CALLER, never\n' +
        'by the document: bind it through `ctx.vars` in TypeScript or pass\n' +
        'it to `UnifyVars` in Go. If the value was meant to come from the\n' +
        'document, a path reference ($.a.b) or an alias (%name) is what\n' +
        'reads one.',
    // Internal: the engine surprised itself
    'patch_span_mismatch': 'The overlay does not hold the text the site says is there, so the\n' +
        'span cannot be verified and the edit is refused rather than\n' +
        'written: splicing without verifying the span corrupts the file.\n' +
        'The span is checked against the very text it was derived from, so\n' +
        'a document changing underneath cannot produce this. It is an\n' +
        'engine provenance defect -- the one refusal classed internal for\n' +
        'that reason -- and worth reporting.',
    'unify_failed': 'The document does not evaluate, and the failure carried no more\n' +
        'specific code. This stands in where a nil reaches the report\n' +
        'without one, so the other findings in the same run are what say\n' +
        'what actually went wrong.',
    'unknown_op': 'The parser produced an operator form the value builder does not\n' +
        'recognise. Reaching this is an engine defect rather than a fault\n' +
        'in the document.',
    // Compat: the subsumption and outcome vocabulary
    'compat_narrowed': 'The general value does not admit the specific one: the specific\n' +
        'side allows something the general side refuses -- a wider kind, a\n' +
        'wider residual, or a value the general residual excludes. A\n' +
        'document the specific side accepts can therefore fail against the\n' +
        'general one. Which document is on which side is the comparison\'s:\n' +
        'subsume takes them in the order given, and breaking decides by its\n' +
        'mode.',
    'compat_required_added': 'The general value requires this key and the specific value does\n' +
        'not, either because the key is absent there or because it is\n' +
        'optional there. Instances without the key are admitted where the\n' +
        'general side refuses them.',
    'compat_default_changed': 'The general and specific values have different effective defaults,\n' +
        'so a document resolving to one of them against one side resolves\n' +
        'to the other -- or stops resolving -- against the other, with\n' +
        'nothing in the document itself changing. Which document is on\n' +
        'which side is the comparison\'s own.',
    'compat_marks_changed': 'The marks on this value differ between the general and specific\n' +
        'sides: one carries type() or hide() where the other does not. A\n' +
        'mark changes what the value contributes to a generated document,\n' +
        'so the two are not the same declaration even where what they admit\n' +
        'agrees. Reported under the gen profile, which is the one that\n' +
        'compares them.',
    'compat_outcome_changed': 'This path resolved to one value before and resolves to a different\n' +
        'one now. Nothing refuses, so the change is silent: a consumer\n' +
        'reading this path gets a new answer with no error to say so.',
    'compat_undetermined': 'This path resolved to a value before and nothing resolves it now.\n' +
        'The declaration became incomplete rather than wrong, so a consumer\n' +
        'that read a value here reads nothing.',
    'deprecated': 'This value is marked deprecated. The record carries the author\'s\n' +
        'message, and where they supplied them, what to use instead and the\n' +
        'version it was deprecated in. Nothing refuses: a deprecation is a\n' +
        'warning and never changes a verdict.',
    'file_root_path': 'A `$` path in a file that the run includes below the top. `$` is the\n' +
        'root of the file it is written in, so the path reads from the place the\n' +
        'file landed, where before it read the entry document\'s root. Nothing is\n' +
        'refused: this names each such path once, so a file written for the old\n' +
        'reading can be checked. Write `$$` where the entry document\'s root is\n' +
        'meant.',
    'pref_not_instance': 'The preferred value is not repeated among the remaining\n' +
        'alternatives of its disjunction. Nothing is refused and the\n' +
        'preference still holds -- the default stays admitted, and\n' +
        'generation selects it -- so this is ADVISORY. It catches the typo\n' +
        'where a default was meant to name one of the alternatives beside\n' +
        'it and names something else instead.',
    'sub_unresolved': 'An unresolved value has no admitted set to compare. Either a\n' +
        'residue is still standing here, or the two sides are value formers\n' +
        'no comparison rule covers, so the answer is undecided rather than\n' +
        'yes or no.',
    'sub_evaluate_only': 'An evaluate-only check makes the admitted set opaque. must() is\n' +
        'checked by running it and never by reasoning about what it admits,\n' +
        'so a value carrying one cannot be compared and the answer is\n' +
        'undecided rather than yes or no.',
    'sub_disjunct_distribution': 'An alternative is not admitted member by member, and no concrete\n' +
        'value settles it either way. Comparing a disjunction member-wise\n' +
        'is sound when it answers yes; a no needs a counterexample, and\n' +
        'there is none here, so the answer is undecided.',
    'sub_default_indeterminate': 'The effective default is not a single value, because preferences\n' +
        'of equal rank disagree. Nothing can be decided about the default\n' +
        'until one of them is ranked (`**x`) or they are made to agree, so\n' +
        'the answer is undecided rather than yes or no.',
    'sub_path_dependent_spread': 'A spread template that depends on where it lands cannot be\n' +
        'compared structurally. What it produces is known only once it is\n' +
        'applied to a path, so the general and specific sides cannot be\n' +
        'held against each other and the answer is undecided.',
    'sub_no_witness': 'No rule decides the pair, and no failing case is found: no value\n' +
        'tried is admitted by the specific side and refused by the general.\n' +
        'A no names a value that fails, and there is none to name, so the\n' +
        'answer is undecided rather than no.',
    // Dynamic patterns (these serve as prefixes)
    'func:': 'Function error: ',
    'op:': 'Operator error: ',
    'var[': 'Variable type error: ',
    'ref[': 'Reference error: ',
    'op[': 'Operator value error: ',
};
exports.hints = hints;
const codeClasses = {
    __proto__: null,
    // parse -- the source text is malformed or unusable
    parse: 'parse',
    syntax: 'parse',
    parse_unknown: 'parse',
    parse_bad_src: 'parse',
    merge_conflict: 'parse',
    include_denied: 'parse',
    include_extension: 'parse',
    include_operand: 'parse',
    version_newer: 'parse',
    version_form: 'parse',
    version_place: 'parse',
    // G3 -- the subsumption query's report vocabulary (class compat):
    // the compat_* codes are its findings, the sub_* codes its undecided
    // reasons. Report-layer codes: no NilVal ever carries one, so they
    // have no hint text.
    compat_narrowed: 'compat',
    compat_required_added: 'compat',
    compat_default_changed: 'compat',
    compat_marks_changed: 'compat',
    compat_undetermined: 'compat',
    compat_outcome_changed: 'compat',
    sub_unresolved: 'compat',
    sub_disjunct_distribution: 'compat',
    sub_path_dependent_spread: 'compat',
    sub_evaluate_only: 'compat',
    sub_default_indeterminate: 'compat',
    sub_no_witness: 'compat',
    deprecated: 'compat',
    pref_not_instance: 'compat',
    file_root_path: 'compat',
    // G7 phase 5 -- the overlay patch verb: an assignment that is not
    // <path>=<value>. Class `parse`, because what is malformed IS
    // source text; report-layer, so no NilVal carries it.
    patch_assignment: 'parse',
    patch_not_editable: 'reference',
    patch_ambiguous: 'reference',
    patch_span_mismatch: 'internal',
    refer_address: 'parse',
    rel_address: 'parse',
    refer_unresolved: 'reference',
    rel_unresolved: 'reference',
    // The tree view (sketch/VIEWS.0.md): a relation that draws
    // nothing is refused rather than drawn empty. Class `reference`: a
    // name that does not resolve.
    view_relation_unknown: 'reference',
    view_kind_unknown: 'reference',
    view_profile_unknown: 'reference',
    view_style_profile: 'reference',
    view_style_unknown: 'reference',
    // The renderer (sketch/RENDER.0.md D7, D8): a unit path that is
    // not a relative descent of its own, a text escape in the wrong
    // language, a declaration with no lowering, an opaque escape under
    // strict, a unit filter that names nothing.
    render_path: 'parse',
    render_lang: 'conflict',
    render_profile: 'parse',
    render_strict: 'conflict',
    render_unit: 'reference',
    // The formatter's self-check (sketch/FMT.0.md): a report-layer
    // code, class internal -- the formatter, not the document, is wrong.
    format_check: 'internal',
    operand_data: 'parse',
    view_rows_exceeded: 'budget',
    view_line_break: 'parse',
    view_relation_ambiguous: 'reference',
    view_sets_shape: 'reference',
    view_sets_required: 'reference',
    view_at_required: 'reference',
    view_group_required: 'reference',
    view_document_shape: 'reference',
    view_members_none: 'reference',
    view_steps_required: 'reference',
    view_steps_shape: 'reference',
    view_split_kind: 'reference',
    view_part_names: 'reference',
    // First-class paths (sketch/PATHS.0.md): text that is not a
    // tree address, met by path()'s capture or promotion. The same
    // class as rel_address, because it is the same mistake.
    path_address: 'parse',
    // A scalar type's call (ts/src/scalartype.ts): text its grammar does
    // not read, literal or computed, as path_address is.
    scalar_text: 'parse',
    // A kind where a call takes a name (ts/src/siggate.ts): the call as
    // the author wrote it is wrong, as esc_variant's is.
    name_kind: 'parse',
    pack_data: 'parse',
    pack_key: 'parse',
    each_data: 'parse',
    // G8 phase 2 -- selection. `filter_data` is class `parse` for the
    // same reason `pack_data` is: the CALL names something with no
    // children. `match_none` is class `conflict` -- the value and every
    // pattern written for it disagreed, which is an ordinary failed
    // meet, reported once for the whole form.
    filter_data: 'parse',
    match_none: 'conflict',
    esc_variant: 'parse',
    usc_malformed: 'parse',
    encode_name: 'parse',
    decode_malformed: 'parse',
    rep_pattern: 'parse',
    rep_sub: 'parse',
    split_sep: 'parse',
    emit_data: 'parse',
    emit_table: 'parse',
    emit_template: 'parse',
    emit_body: 'parse',
    emit_none: 'conflict',
    emit_ref: 'conflict',
    replace_overlap: 'parse',
    replace_unused: 'parse',
    replace_value: 'conflict',
    form_data: 'parse',
    place_pair: 'conflict',
    place_container: 'conflict',
    hole_unbound: 'parse',
    // G6 phase 2 -- modules. Both are class `parse`: a module import is
    // resolved while the source is READ, and neither a module that is
    // absent nor one whose meaning disagrees with its pin can be
    // repaired by any later pass.
    module_path: 'parse',
    module_missing: 'parse',
    module_integrity: 'parse',
    module_depth: 'budget',
    module_local: 'parse',
    module_moved: 'parse',
    package_ext: 'parse',
    package_invalid: 'parse',
    module_unpinned: 'parse',
    // G4 phase 5 -- the relation graph checks. Class `conflict`: the
    // model contradicts a property it declared for itself. Report-layer,
    // so no NilVal carries either -- both are global and non-monotone,
    // and a lattice citizen may not be falsified by more information.
    relation_cycle: 'conflict',
    relation_inverse_missing: 'conflict',
    inverse_name: 'parse',
    list_length: 'conflict',
    recursion_unexpanded: 'incomplete',
    recursion_budget: 'budget',
    trial_budget: 'budget',
    range_budget: 'budget',
    func_arity: 'parse',
    elided_value: 'parse',
    unify_no_src: 'parse',
    incomplete_expression: 'parse',
    var_name: 'parse',
    jsonschema_schema: 'parse',
    jsonschema_duplicate: 'reference',
    jsonschema_ref: 'reference',
    jsonschema_vocabulary: 'reference',
    jsonschema_dialect: 'reference',
    jsonschema_budget: 'budget',
    ident_place: 'parse',
    vet_filled: 'incomplete',
    pref_implicit_bag: 'parse',
    alias_not_toplevel: 'parse',
    alias_in_path: 'parse',
    alias_budget: 'budget',
    reserved_key: 'parse',
    alias_colon: 'parse',
    export_arg: 'parse',
    import_not_exported: 'reference',
    bare_punct: 'parse',
    not_number: 'parse',
    negative: 'parse',
    decimal_syntax: 'parse',
    // conflict -- no common lower bound, or a value refused by a rule
    // (constraint covers the whole algebra family: membership failure,
    // empty meets at composition time, and domain/kind mixing.)
    constraint: 'conflict',
    must: 'conflict',
    nof: 'conflict',
    when: 'conflict',
    rest: 'conflict',
    format_unknown: 'conflict',
    format_grammar: 'parse',
    constraint_pattern: 'conflict',
    abnf_grammar: 'parse',
    parse_arg: 'parse',
    parse_failed: 'conflict',
    scalar_value: 'conflict',
    scalar_kind: 'conflict',
    no_scalar_unify: 'conflict',
    'scalar-type': 'conflict',
    'not-scalar-type': 'conflict',
    map: 'conflict',
    list: 'conflict',
    constraint_kind: 'conflict',
    string_empty: 'conflict',
    empty_domain: 'conflict',
    closed: 'conflict',
    seal_clash: 'conflict',
    literal_nil: 'conflict',
    nil_gen: 'conflict',
    unite: 'conflict',
    'empty': 'conflict',
    'empty-dist': 'conflict',
    pref_rank_clash: 'conflict',
    exact_float_mix: 'conflict',
    inexact_integer_sum: 'conflict',
    pick_key: 'conflict',
    sort_key: 'conflict',
    sort_domain: 'conflict',
    sort_dir: 'parse',
    aggregate_data: 'conflict',
    aggregate_empty: 'conflict',
    join_member: 'conflict',
    divide_by_zero: 'conflict',
    inexact_divide: 'conflict',
    float_overflow: 'conflict',
    gen_option: 'conflict',
    gen_conflict: 'conflict',
    gen_key_clash: 'conflict',
    gen_address: 'reference',
    gen_custom: 'conflict',
    decimal_budget: 'conflict',
    lossy_integer_literal: 'conflict',
    arg: 'conflict',
    'invalid-arg': 'conflict',
    func_arg: 'conflict',
    no_first_arg: 'conflict',
    key_level: 'conflict',
    index_not_position: 'conflict',
    func: 'conflict',
    'func:': 'conflict',
    op: 'conflict',
    'op:': 'conflict',
    'op[': 'conflict',
    make: 'conflict',
    resolve: 'conflict',
    operate: 'conflict',
    close: 'conflict',
    // incomplete -- residue: the truth requires more than was supplied
    no_gen: 'incomplete',
    disjunct_no_gen: 'incomplete',
    conjunct: 'incomplete',
    mapval_no_gen: 'incomplete',
    mapval_required: 'incomplete',
    mapval_spread_required: 'incomplete',
    listval_no_gen: 'incomplete',
    listval_required: 'incomplete',
    listval_spread_required: 'incomplete',
    required_listelem: 'incomplete',
    // reference -- a name or path that does not resolve
    no_path: 'reference',
    // A PROVEN structural cycle is a defect of the model, not a spent
    // evaluation bound: raising a budget never fixes it (G5's ruling --
    // class budget means "retry with more may help", path_cycle means
    // "fix the model").
    path_cycle: 'reference',
    ref: 'reference',
    'ref[': 'reference',
    var: 'reference',
    'var[': 'reference',
    unknown_var: 'reference',
    invalid_var_kind: 'reference',
    unknown_function: 'reference',
    multisource_not_found: 'reference',
    // budget -- an evaluation bound was exceeded
    unify_cycle: 'budget',
    max_depth: 'budget',
    budget_passes: 'budget',
    // internal -- the engine reached a state it should not reach
    internal: 'internal',
    unify_failed: 'internal',
    unify_no_res: 'internal',
    unknown_op: 'internal',
};
exports.codeClasses = codeClasses;
// Dynamic-prefix families: the engine appends a name or value to these
// (e.g. `func:upper`, `op:+`, `var[string]`, `ref[$.x]`, `op[+]`), so
// class lookup falls back to the registered prefix.
const CODE_PREFIXES = ['func:', 'op:', 'op[', 'var[', 'ref['];
// The class of an error code: an exact registry entry, else the
// registered dynamic prefix it extends, else `internal` -- an
// unregistered code is an engine defect, not a user error.
function codeClass(code) {
    const cls = codeClasses[code];
    if (null != cls) {
        return cls;
    }
    for (const prefix of CODE_PREFIXES) {
        if (code.startsWith(prefix)) {
            return codeClasses[prefix];
        }
    }
    return 'internal';
} /* node:coverage ignore next 8 */
//# sourceMappingURL=hints.js.map