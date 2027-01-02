"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.RestConstraintVal = exports.ContainsConstraintVal = exports.WhenConstraintVal = exports.NofConstraintVal = exports.MustConstraintVal = exports.UniqueConstraintVal = exports.LenConstraintVal = exports.FormatConstraintVal = exports.ReConstraintVal = exports.MulofConstraintVal = exports.NeqConstraintVal = exports.BelowConstraintVal = exports.AboveConstraintVal = exports.MaxConstraintVal = exports.MinConstraintVal = exports.ConstraintVal = void 0;
exports.ownRead = ownRead;
exports.normaliseRe = normaliseRe;
exports.nofCounts = nofCounts;
exports.pendingNof = pendingNof;
exports.readsPlace = readsPlace;
exports.sideBounds = sideBounds;
exports.constraintSubsumesConstraint = constraintSubsumesConstraint;
exports.constraintSubsumesKind = constraintSubsumesKind;
exports.constraintAdmitsScalar = constraintAdmitsScalar;
exports.constraintAdmitsSize = constraintAdmitsSize;
const type_1 = require("../type");
const ctx_1 = require("../ctx");
const utility_1 = require("../utility");
const Val_1 = require("./Val");
const keyorder_1 = require("../keyorder");
const ConjunctVal_1 = require("./ConjunctVal");
const DisjunctVal_1 = require("./DisjunctVal");
const PrefVal_1 = require("./PrefVal");
const BagVal_1 = require("./BagVal");
const NilVal_1 = require("./NilVal");
const admission_1 = require("./admission");
const operand_1 = require("./operand");
const unify_1 = require("../unify");
const top_1 = require("./top");
const IntegerVal_1 = require("./IntegerVal");
const StringVal_1 = require("./StringVal");
const err_1 = require("../err");
const siggate_1 = require("../siggate");
const formatgrammar_1 = require("../formatgrammar");
const encode_1 = require("../encode");
const scalartype_1 = require("../scalartype");
const regex_1 = require("../regex");
const hints_1 = require("../hints");
const walk_1 = require("../walk");
const FeatureVal_1 = require("./FeatureVal");
const FuncBaseVal_1 = require("./FuncBaseVal");
const MatchFuncVal_1 = require("./MatchFuncVal");
const genwrite_1 = require("./genwrite");
const site_1 = require("../site");
const ScalarKindVal_1 = require("./ScalarKindVal");
const numcmp_1 = require("./numcmp");
const RE_REPEAT_MAX = 1000;
// The normative expansions. These are Aontu's definitions, not either
// host's; both hosts are rewritten to them.
const RE_CLASS_DIGIT = '0-9';
const RE_CLASS_WORD = '0-9A-Za-z_';
const RE_CLASS_SPACE = ' \\t\\n\\r\\f\\v';
const RE_ESCAPE_PUNCT = '\\.+*?()[]{}|^$/';
// Escapes passed through unchanged: the control characters, the ASCII
// word boundary, and `\xHH`. Each was probed in both engines.
const RE_ESCAPE_PASS = 'tnrfv';
function repeatWhy(src, at) {
    const bad = (what) => [
        'a ' + what + ', which the two engines do not read the same way', -1
    ];
    let i = at + 1;
    let digits = '';
    const bounds = [];
    let commas = 0;
    for (; i < src.length; i++) {
        const c = src[i];
        if ('0' <= c && c <= '9') {
            digits += c;
            continue;
        }
        if (',' === c) {
            if ('' === digits || 0 < commas) {
                return bad('{ that does not open a counted quantifier');
            }
            bounds.push(parseInt(digits, 10));
            digits = '';
            commas++;
            continue;
        }
        if ('}' === c) {
            if ('' !== digits) {
                bounds.push(parseInt(digits, 10));
            }
            else if (0 === commas) {
                return bad('{ that does not open a counted quantifier');
            }
            break;
        }
        return bad('{ that does not open a counted quantifier');
    }
    if (i >= src.length) {
        return bad('{ that does not open a counted quantifier');
    }
    for (const b of bounds) {
        if (RE_REPEAT_MAX < b) {
            return ['a repeat count above ' + RE_REPEAT_MAX +
                    ', which RE2 refuses to compile', -1];
        }
    }
    // A descending range (`{5,2}`) is refused by both engines' own
    // compilers, so it needs no rule here.
    return ['', i];
}
function isHexDigit(c) {
    return null != c && (('0' <= c && c <= '9') || ('a' <= c && c <= 'f') || ('A' <= c && c <= 'F'));
}
// normaliseEscape rewrites one `\<n>` into its engine-neutral form.
// Returns [emitted, why, extra]: `why` non-empty means refused, and
// `extra` counts source characters consumed beyond the backslash and n.
function normaliseEscape(n, src, i, inClass) {
    if (null == n) {
        return ['', 'a trailing backslash', 0];
    }
    if ('1' <= n && n <= '9') {
        return ['', 'a backreference (\\' + n + '): RE2 has no equivalent, and a' +
                ' pattern with one is not a regular expression', 0];
    }
    if ('k' === n) {
        return ['', 'a named backreference (\\k): RE2 has no equivalent', 0];
    }
    if ('u' === n) {
        return ['', 'a \\u escape, which RE2 spells \\x{...}: write the character' +
                ' itself, or \\xHH for a byte', 0];
    }
    if ('p' === n || 'P' === n) {
        return ['', 'a Unicode class (\\' + n + '), which JavaScript reads as a' +
                ' literal "' + n + '" without a flag aontu does not set', 0];
    }
    if ('Z' === n) {
        return ['', '\\Z, which RE2 does not accept and JavaScript reads as a' +
                ' literal "Z": write $ for end of text', 0];
    }
    if ('x' === n) {
        if ('{' === src[i + 2]) {
            return ['', 'a \\x{...} escape, which JavaScript spells \\u: write the' +
                    ' character itself', 0];
        }
        if (!isHexDigit(src[i + 2]) || !isHexDigit(src[i + 3])) {
            return ['', 'an \\x escape without two hex digits', 0];
        }
        return ['\\x' + src[i + 2] + src[i + 3], '', 2];
    }
    // The abbreviations, rewritten to Aontu's definitions. Inside a class
    // the expansion splices without its brackets (`[\dx]` -> `[0-9x]`).
    if ('d' === n || 'w' === n || 's' === n) {
        const set = 'd' === n ? RE_CLASS_DIGIT :
            'w' === n ? RE_CLASS_WORD : RE_CLASS_SPACE;
        return [inClass ? set : '[' + set + ']', '', 0];
    }
    if ('D' === n || 'W' === n || 'S' === n) {
        if (inClass) {
            // `[^...]` cannot be spliced into an enclosing class: the negation
            // would apply to the whole class rather than this member.
            return ['', 'a negated abbreviation (\\' + n + ') inside a character' +
                    ' class, which cannot be expanded in place: write the characters out', 0];
        }
        const set = 'D' === n ? RE_CLASS_DIGIT :
            'W' === n ? RE_CLASS_WORD : RE_CLASS_SPACE;
        return ['[^' + set + ']', '', 0];
    }
    // Anchors. `\A`/`\z` are RE2 spellings that JavaScript reads as
    // literals, so they are rewritten rather than refused. Inside a class
    // an anchor is meaningless, and `[\b]` is a BACKSPACE in JavaScript.
    if ('A' === n || 'z' === n || 'b' === n || 'B' === n) {
        if (inClass) {
            return ['', '\\' + n + ' inside a character class, where the two' +
                    ' engines do not agree what it means', 0];
        }
        return ['A' === n ? '^' : 'z' === n ? '$' : '\\' + n, '', 0];
    }
    if ('-' === n) {
        return inClass ? ['\\-', '', 0] :
            ['', '\\- outside a character class: it is a range separator inside' +
                    ' one and a syntax error outside one (write a bare -)', 0];
    }
    if (RE_ESCAPE_PASS.includes(n) || RE_ESCAPE_PUNCT.includes(n)) {
        return ['\\' + n, '', 0];
    }
    return ['', '\\' + n + ', an escape whose meaning the two engines do not' +
            ' share', 0];
}
// Why the format refuses s, or undefined where it admits it (ADR-105).
function formatWhy(f, s) {
    const head = 'format ' + f.name + ': ';
    if (undefined === f.gs) {
        const why = (0, regex_1.ecmaWhy)(s);
        return '' === why ? undefined : head + why;
    }
    const why = (0, encode_1.isEncodeName)(f.src) ? (0, encode_1.encodedWhy)(s, f.src) : (0, formatgrammar_1.grammarWhy)(f.gs, s);
    return undefined === why ? undefined : head + why;
}
// normaliseRe rewrites a pattern into the engine-neutral subset.
// Returns [normalised, why]: a non-empty `why` means the pattern is
// outside the subset and names the construct.
function normaliseRe(src) {
    let inClass = false;
    const out = [];
    const groups = [];
    const mark = (k) => {
        if (0 < groups.length) {
            groups[groups.length - 1][k] = true;
        }
    };
    // Where the counted quantifier validated below closes, so its own
    // `}` is told apart from a stray one; and whether the atom just
    // emitted was `^` or `$`, which cannot be quantified.
    let repeatEnd = -1;
    let anchorPrev = false;
    for (let i = 0; i < src.length; i++) {
        const c = src[i];
        const afterAnchor = anchorPrev;
        anchorPrev = false;
        if ('\\' === c) {
            const [emit, why, extra] = normaliseEscape(src[i + 1], src, i, inClass);
            if ('' !== why) {
                return ['', why];
            }
            out.push(emit);
            if (!inClass && ('b' === src[i + 1] || 'B' === src[i + 1])) {
                anchorPrev = true;
            }
            i += 1 + extra;
            continue;
        }
        if ('[' === c && ':' === src[i + 1]) {
            return ['', 'a POSIX class ([:...:]), which JavaScript does not have'];
        }
        if (inClass) {
            if (']' === c) {
                inClass = false;
            }
            out.push(c);
            continue;
        }
        if ('[' === c) {
            // `[]` is a never-matching class in JavaScript and a parse error in
            // RE2; `[^]` is the same disagreement one character along.
            const first = '^' === src[i + 1] ? src[i + 2] : src[i + 1];
            if (']' === first) {
                return ['', 'an empty character class, which RE2 refuses'];
            }
            inClass = true;
            out.push(c);
            continue;
        }
        if ('.' === c) {
            out.push('[^\\n]');
            continue;
        }
        if ('(' === c) {
            if ('?' === src[i + 1]) {
                if (':' !== src[i + 2]) {
                    return ['', 'a (?...) group other than the non-capturing (?:'];
                }
                out.push('(?:');
                i += 2;
            }
            else {
                out.push(c);
            }
            groups.push({ q: false, alt: false });
            continue;
        }
        if (')' === c) {
            const g = groups.pop();
            if (null == g) {
                return ['', 'an unbalanced group'];
            }
            const nx = src[i + 1];
            const quantified = '*' === nx || '+' === nx || '?' === nx || '{' === nx;
            if (quantified && (g.q || g.alt)) {
                return ['', 'a quantifier applied to a group containing ' +
                        (g.q ? 'another quantifier' : 'an alternation') +
                        ', which backtracks exponentially in JavaScript'];
            }
            if (g.q)
                mark('q');
            if (g.alt)
                mark('alt');
            out.push(c);
            continue;
        }
        if ('|' === c) {
            mark('alt');
            out.push(c);
            continue;
        }
        if ('*' === c || '+' === c || '?' === c || '{' === c) {
            if (afterAnchor) {
                return ['', 'a quantifier applied to `^`, `$`, `\\b` or ' +
                        '`\\B`, which has nothing to repeat'];
            }
            if ('{' === c) {
                const [why, end] = repeatWhy(src, i);
                if ('' !== why) {
                    return ['', why];
                }
                repeatEnd = end;
            }
            mark('q');
            out.push(c);
            continue;
        }
        if ('}' === c) {
            if (i !== repeatEnd) {
                return ['', 'a `}` that closes no counted quantifier, which ' +
                        'the two engines do not read the same way'];
            }
            out.push(c);
            continue;
        }
        out.push(c);
        anchorPrev = ('^' === c || '$' === c);
    }
    if (inClass) {
        return ['', 'an unterminated character class'];
    }
    if (0 < groups.length) {
        return ['', 'an unclosed group'];
    }
    return [out.join(''), ''];
}
// True for a scalar Val the algebra can order: a numeric leaf or a
// string. (Booleans and null have no order and no bounds.)
function numericLeaf(v) {
    return true === v?.isScalar &&
        (v.isInteger || v.isNumber || v.isBigInteger || v.isBigDecimal) &&
        !(v.isNumber && Number.isNaN(v.peg));
}
function stringLeaf(v) {
    return true === v?.isScalar && 'string' === typeof v.peg && v.isString;
}
function stringishLeaf(v) {
    return stringLeaf(v) || (true === v?.isScalar && true === v.isPath);
}
// The length `len` reads: a spelling's code points, or a scalar type's own.
function sizeOf(v) {
    return stringishLeaf(v) ? [...v.peg].length :
        true === v?.isTyped ? v.kind.size?.(v.peg) : undefined;
}
function leafDomain(v) {
    return numericLeaf(v) ? 'number' : stringishLeaf(v) ? 'string' :
        true === v?.isTyped ? v.kind.name : undefined;
}
function typedDomain(d) {
    return undefined !== d && 'number' !== d && 'string' !== d;
}
function sameScalar(a, b) {
    if (numericLeaf(a) && numericLeaf(b)) {
        return (0, numcmp_1.towerRank)(a) === (0, numcmp_1.towerRank)(b) && 0 === (0, numcmp_1.cmpNumeric)(a, b);
    }
    if (true === a?.isPath || true === b?.isPath) {
        // Path identity is kind AND spelling: `neq(path($.x))`
        // excludes exactly that address, and never a plain string that
        // happens to spell it.
        return true === a?.isPath && true === b?.isPath && a.peg === b.peg;
    }
    if (true === a?.isTyped || true === b?.isTyped) {
        return a?.kind === b?.kind && a.peg === b.peg;
    }
    if (stringLeaf(a) && stringLeaf(b)) {
        return a.peg === b.peg;
    }
    return false;
}
// Domain-aware value comparison for bounds and neq ordering.
function cmpVal(domain, a, b) {
    return 'number' === domain ? (0, numcmp_1.cmpNumeric)(a, b) : 'string' === domain ?
        (0, numcmp_1.cmpCodePoints)(a.peg, b.peg) : (0, scalartype_1.scalarType)(domain).order(a.peg, b.peg);
}
function orderPlaces(domain, a, b) {
    const ordered = (0, scalartype_1.scalarType)(domain)?.ordered;
    return undefined === ordered || ordered(a.peg, b.peg);
}
function sideBounds(s, lower) {
    const one = lower ? s.lo : s.hi;
    return null == one ? [] : [one, ...((lower ? s.los : s.his) ?? [])];
}
// Bounds the order cannot place against each other are all kept.
function meetBounds(domain, bs, lower) {
    let out = [];
    for (const b of bs) {
        if (!out.some((k) => orderPlaces(domain, k.v, b.v) && tighter(domain, k, b, lower) === k)) {
            out = [...out.filter((k) => !orderPlaces(domain, k.v, b.v)), b];
        }
    }
    return out.sort((a, b) => cmpVal(domain, a.v, b.v) || (0, numcmp_1.cmpCodePoints)(a.v.peg, b.v.peg));
}
// The numeric leaf marker a concrete scalar carries, for the kind
// narrowing check.
function leafMarker(v) {
    return v.isBigDecimal ? ScalarKindVal_1.BigDecimal : v.isBigInteger ? ScalarKindVal_1.BigInteger :
        v.isInteger ? ScalarKindVal_1.Integer : ScalarKindVal_1.Float;
}
const LATE_CJO = 150000;
function lateAtom(atom) {
    return 'len' === atom || 'unique' === atom || 'contains' === atom || 'rest' === atom ||
        BAND_B.includes(atom);
}
const BAND_B = ['must', 'nof', 'when'];
const BOUND_ATOMS = ['min', 'max', 'above', 'below', 'neq', 'mulof', 'len'];
// The atoms whose arguments are trial schemas, which may not move.
const TRIAL_ATOMS = [...BAND_B, 'contains', 'rest'];
// Where an atom reads a value among its schemas; any other atom reads only values.
const VALUE_ARGS = { unique: [0], must: [1], nof: [0], contains: [1], when: [], rest: [] };
// Each value an atom reads, by value (ruling 133).
function byValue(atom, args) {
    const at = VALUE_ARGS[atom];
    return args.map((a, i) => undefined === at || at.includes(i) ? (0, operand_1.operandOf)(a) : a);
}
// The kinds an atom reads and admits; one that names none here reads any that orders, and admits what it read.
const TEXT = ['string', 'path'];
const ARG_KINDS = {
    re: ['string'], format: ['string'], unique: ['string'], must: ['string'],
    mulof: ['number'], len: ['number'], nof: ['number'], contains: ['number'],
};
const PEER_KINDS = {
    re: TEXT, format: TEXT, unique: ['bag'], contains: ['bag'], must: undefined, nof: undefined,
    len: [...TEXT, 'bag', ...scalartype_1.SCALAR_TYPES.filter((t) => t.size).map((t) => t.name)],
};
// What a cover record of rest() may hold: the condition on the whole
// value, and the trial schemas of the keys and members it evaluates.
const COVER_KEYS = ['if', 'keys', 'members'];
class ConstraintVal extends FeatureVal_1.FeatureVal {
    constructor(spec, ctx) {
        super({ ...spec, peg: spec.peg ?? [] }, ctx);
        this.isConstraint = true;
        this.cjo = 50000;
        this.neqs = [];
        this.mults = [];
        this.res = [];
        this.fmts = [];
        this.uniq = false;
        this.uniqBy = [];
        this.musts = [];
        this.nofs = [];
        this.whens = [];
        this.contains = [];
        this.rests = [];
        // The call each part of a merged residual was written as.
        this.sites = new Map();
        if (spec.state) {
            this.domain = spec.state.domain;
            this.kind = spec.state.kind;
            this.lo = spec.state.lo;
            this.hi = spec.state.hi;
            this.los = spec.state.los;
            this.his = spec.state.his;
            this.neqs = spec.state.neqs;
            this.mults = spec.state.mults ?? [];
            // A state built by an embedder (or by a per-port test) may predate
            // the pattern field; an absent one means "no patterns", not undefined.
            this.res = spec.state.res ?? [];
            this.fmts = spec.state.fmts ?? [];
            this.count = spec.state.count;
            this.uniq = spec.state.uniq ?? false;
            this.uniqBy = spec.state.uniqBy ?? [];
            this.musts = spec.state.musts ?? [];
            this.nofs = spec.state.nofs ?? [];
            this.whens = spec.state.whens ?? [];
            this.contains = spec.state.contains ?? [];
            this.rests = spec.state.rests ?? [];
            this.invalid = spec.state.invalid;
            this.nonEmpty = spec.state.nonEmpty;
            this.emptyOk = spec.state.emptyOk;
            this.pathKind = spec.state.pathKind;
            this.sites = spec.state.sites ?? this.sites;
        }
        else if (spec.atom) {
            const args = atomArgs(spec.atom, spec.peg ?? []);
            // The arguments, whose paths a copy moves with it, and not their list, whose spread is only checked as written.
            this.peg = args;
            this.spread = spec.peg?.[0]?.spread;
            if (TRIAL_ATOMS.includes(spec.atom) && args.some((a) => holdsMove(a))) {
                this.invalid = 'invalid-arg';
            }
            else if (args.some((a) => true !== a?.done) ||
                (TRIAL_ATOMS.includes(spec.atom) && args.some(starWaits))) {
                this.pending = { atom: spec.atom, args };
            }
            else {
                this.fromAtom(spec.atom, byValue(spec.atom, args));
            }
        }
        if (null != this.count || this.uniq || 0 < this.uniqBy.length ||
            0 < this.musts.length + this.nofs.length + this.whens.length +
                this.contains.length + this.rests.length ||
            (null != this.pending && lateAtom(this.pending.atom))) {
            this.cjo = LATE_CJO;
        }
        // A residual constraint is stable, like a ScalarKindVal — but a
        // pending atom is not a residual yet, and must be re-entered on
        // later passes until its arguments settle.
        if (null == this.pending) {
            this.dc = type_1.DONE;
        }
        else {
            this.notdone();
        }
    }
    // A refused value among the arguments refuses the check where it stands, built or waiting.
    refuseArg() {
        if (undefined !== this.pending) {
            this.asked = this.canon;
        }
        this.refusedArg = true;
        this.invalid = 'invalid-arg';
        this.pending = undefined;
        this.dc = 0;
    }
    fromAtom(atom, args) {
        const bad = (why) => {
            this.invalid = why;
        };
        if ('unique' === atom) {
            if (0 === args.length) {
                this.uniq = true;
                return;
            }
            if (1 !== args.length || !stringLeaf(args[0])) {
                return bad((0, siggate_1.namesKind)('unique', 0, args[0]) ? 'name_kind' : 'invalid-arg');
            }
            this.uniqBy = [args[0].peg];
            return;
        }
        if ('must' === atom) {
            if (2 !== args.length) {
                return bad('arg');
            }
            if (!stringLeaf(args[1])) {
                return bad('invalid-arg');
            }
            // Below the top only a conflict's nil refuses: a written one stands (ruling 54).
            if (true === args[0].isNil || holdsNil(args[0], conflictNil)) {
                return bad('invalid-arg');
            }
            // (An effectful argument is refused at construction, in the
            // constructor: by the time this arm sees a settled `move($.b)`
            // the move has already run.)
            this.musts = [{ v: args[0], msg: args[1] }];
            return;
        }
        if ('nof' === atom) {
            const arg = countArgState(args[0]);
            if (null == arg) {
                return bad('invalid-arg');
            }
            const count = meetCount(countBase(), arg);
            if (stateEmpty(count)) {
                return bad('constraint');
            }
            this.nofs = [{ count, cs: canonSorted(args.slice(1)) }];
            return;
        }
        if ('when' === atom) {
            this.whens = [{ c: args[0], t: args[1], e: args[2] }];
            return;
        }
        if ('contains' === atom) {
            const arg = 1 === args.length ? atLeastOne() : countArgState(args[1]);
            if (null == arg) {
                return bad('invalid-arg');
            }
            const count = meetCount(countBase(), arg);
            if (stateEmpty(count)) {
                return bad('constraint');
            }
            this.contains = [{ c: args[0], count }];
            return;
        }
        // A cover that conflicts evaluates nothing, as its condition admits
        // nothing; any other record holds only the cover keys, each a schema.
        if ('rest' === atom) {
            const covers = args.slice(1).filter((r) => true !== r?.isNil);
            if (covers.some((r) => true !== r?.isMap || null != r.spread?.cj ||
                0 < r.optionalKeys.length || Object.keys(r.peg).some((k) => !COVER_KEYS.includes(k)))) {
                return bad('invalid-arg');
            }
            this.rests = [{ t: args[0], covers: byCanon(covers, utility_1.canonRiders) }];
            return;
        }
        if ('neq' === atom) {
            if (0 === args.length) {
                return bad('arg');
            }
            let domain = undefined;
            for (const a of args) {
                const d = leafDomain(a);
                if (null == d || (null != domain && d !== domain)) {
                    return bad('invalid-arg');
                }
                domain = d;
            }
            this.domain = domain;
            this.neqs = dedupSorted(domain, args);
            return;
        }
        if (1 !== args.length) {
            return bad('arg');
        }
        const a = args[0];
        if ('mulof' === atom) {
            if (!numericLeaf(a) || (0, numcmp_1.scaledOfShown)(a).unscaled <= 0n) {
                return bad('invalid-arg');
            }
            this.domain = 'number';
            this.mults = [a];
            return;
        }
        // `re` is the one atom whose argument is not an ORDER point: a
        // pattern is a membership test, so it takes the string domain
        // outright rather than inferring a domain from the argument's leaf.
        if ('re' === atom) {
            if (!stringLeaf(a)) {
                return bad('invalid-arg');
            }
            const src = a.peg;
            const [prog, why] = (0, regex_1.compilePattern)(src, 'aontu');
            if (undefined === prog) {
                this.invalidWhy = why;
                return bad('constraint_pattern');
            }
            this.domain = 'string';
            this.res = [{ v: a, src, norm: (0, regex_1.exportForm)(src)[0], prog }];
            return;
        }
        // A committed name or a grammar, read and checked once (ADR-105).
        if ('format' === atom) {
            if (!stringLeaf(a)) {
                return bad((0, siggate_1.namesKind)('format', 0, a) ? 'name_kind' : 'invalid-arg');
            }
            const src = a.peg;
            const [f, code, why] = (0, formatgrammar_1.formatOf)(src);
            if (undefined === f) {
                this.invalidWhy = why;
                return bad(code);
            }
            this.domain = 'string';
            this.fmts = [{ v: a, src, ...f }];
            return;
        }
        if ('len' === atom) {
            const arg = countArgState(a);
            if (null == arg) {
                return bad('invalid-arg');
            }
            const inner = meetCount(countBase(), arg);
            this.count = inner;
            this.sites = true === a.isConstraint ? a.sites : this.sites;
            // `len(min(5)&max(3))` is unsatisfiable with no peer in sight, so
            // it is refused at composition time like any other empty meet.
            if (stateEmpty(inner)) {
                return bad('constraint');
            }
            return;
        }
        const domain = leafDomain(a);
        if (null == domain) {
            return bad('invalid-arg');
        }
        this.domain = domain;
        const open = 'above' === atom || 'below' === atom;
        const bound = { v: a, open };
        if ('min' === atom || 'above' === atom) {
            this.lo = bound;
        }
        else {
            this.hi = bound;
        }
    }
    unify(peer, ctx) {
        const te = ctx.explain && (0, utility_1.explainOpen)(ctx, ctx.explain, 'Constraint', this, peer);
        // Every branch of the ladder assigns, so no initialiser: a
        // residual is stable and the ladder is total.
        let out;
        if (true === peer?.isRelate) {
            out = peer.unify(this, ctx);
        }
        else if (null != this.pending) {
            out = this.settle(peer, ctx);
        }
        else if (null != this.invalid) {
            out = this.refuse(ctx);
        }
        else if (null == peer || peer.isTop) {
            out = this;
        }
        else if (peer.isNil) {
            out = peer;
        }
        // A waiting peer has no state yet to merge: it settles against this.
        else if (peer.isConstraint) {
            out = null != peer.pending ? peer.unify(this, ctx) :
                this.meetConstraint(peer, ctx);
        }
        else if (peer.isScalarKind) {
            out = this.meetKind(peer, ctx);
        }
        else if (peer.isScalar) {
            out = this.admit(peer, ctx);
        }
        else if (peer.isMap || peer.isList) {
            out = this.admitContainer(peer, ctx);
        }
        else if (peer.isContainerKind) {
            out = null != this.domain ? this.fail(ctx, peer) : this.beside(peer, ctx);
        }
        /* node:coverage ignore next 12 */
        else {
            out = this.fail(ctx, peer);
        }
        ctx.explain && (0, utility_1.explainClose)(te, out);
        return out;
    }
    refuse(ctx) {
        const nil = (0, err_1.makeNilErr)(ctx, this.invalid, this, undefined, 'constrain', null == this.invalidWhy ? undefined : { reason: this.invalidWhy });
        return this.overKind ? (0, err_1.overKind)(ctx, nil) : nil;
    }
    // A must's condition, as written while a bound in it reads a kind. One that reads the must's own place waits for
    // what the place holds, and a bound in it takes a default there.
    condition(ctx, arg, peer) {
        const drive = (at) => {
            const mctx = at.clone({});
            mctx.member = true;
            return (0, unify_1.driveArg)(mctx, arg.clone(ctx, { dup: true }));
        };
        const was = this.kept;
        this.kept = undefined;
        if (!readsPlace(arg, this.path)) {
            let next = drive(ctx);
            // A must over a path that waits for its own condition lends it: what one requires, the other does.
            while (ctx.awaits && null != next.pending && 'must' === next.pending.atom && (0, FuncBaseVal_1.readsPath)(arg)) {
                next = next.pending.args[0];
            }
            this.kept = (true === ctx.settle || ctx.awaits) && (0, unify_1.overOpen)(next) ? 'data' : undefined;
            return (0, unify_1.overOpen)(next) ? arg : next;
        }
        // Another check says nothing of the place.
        this.kept = true === peer?.isConstraint ? was ?? 'place' : 'place';
        const at = true === ctx.settle ? this.placed(ctx, peer) : undefined;
        if (undefined === at) {
            return arg;
        }
        const tctx = ctx.clone({ err: [], collect: true });
        tctx._trialMode = false;
        tctx.judged = true;
        const tried = drive(tctx.holdCall(this.path, at));
        const over = (0, unify_1.overOpen)(tried, true);
        if (over && !(0, MatchFuncVal_1.generates)(at)) {
            this.kept = 'data';
            return arg;
        }
        // What it reads is refused where it stands, and once is enough.
        if (!over && holdsNil(at, conflictNil) && (!tried.done || holdsNil(tried))) {
            this.kept = undefined;
            return (0, top_1.top)();
        }
        if (!over && !tried.done && (null == peer || peer.isTop)) {
            return arg;
        }
        this.kept = undefined;
        return drive(ctx.holdCall(this.path, over ? taken(ctx, at) : at));
    }
    // The map, list or scalar a must stands beside: the one it meets, or what its meet holds, with what stands beside that.
    placed(ctx, peer) {
        ctx.readsAt(['\u0001' + this.path.join('\u0000')]);
        const [data, lit] = ctx._besideAt?.get(this.path.join('\u0000')) ?? [];
        const at = null == peer || peer.isTop ? lit ?? data : peer;
        return true !== at?.isMap && true !== at?.isList && true !== at?.isScalar ? undefined :
            undefined === data || data === at ? at : (0, FuncBaseVal_1.trialUnify)(ctx, at.clone(ctx), data.clone(ctx)) ?? at;
    }
    // Whether the data may still give the values a check was refused for want of, and one the peer takes.
    awaitsData(atom, written, read, peer) {
        this.admits = undefined;
        // No data gives a path back to where it stands a value.
        if (!written.some(readsField) || read.some((a) => true === a.isRecurse || (0, MatchFuncVal_1.generates)(a) && (0, MatchFuncVal_1.defaulted)(a))) {
            return false;
        }
        const over = mayTake(atom, read);
        const [admits, met] = atom in PEER_KINDS ? [PEER_KINDS[atom], mayBe(peer)] : [over, orders(mayBe(peer))];
        if (0 === over?.length || 0 === narrow(admits, met)?.length) {
            return false;
        }
        this.admits = admits;
        return true;
    }
    settle(peer, ctx) {
        const pend = this.pending;
        let settled = true;
        let moved = false;
        let args = [];
        this.kept = 'must' === pend.atom ? this.kept : undefined;
        if (undefined !== ctx._loops && !ctx.member && !this.path.includes('&')) {
            ctx._loops.push(...undefined === ownRead(this, this.path) ? [] : [this]);
        }
        // A check that waits is met again beside each term of its meet, and reads once for them all.
        const at = this.path.join('\u0000');
        const view = ctx.awaits ? ctx.view([at]) : [];
        const drove = ctx.awaits && this.drove?.pass === ctx.taken && this.drove?.root === ctx.root &&
            this.drove?.at === at && this.drove.view.length === view.length &&
            view.every((v, i) => v === this.drove?.view[i]) ? this.drove?.args : undefined;
        const ahead = ctx.awaits && this.ahead?.at === at ? this.ahead.args : [];
        const copied = [];
        // A check that waits is read where it's written, so a path to one is left as it stands.
        const behind = pend.args.map((arg, i) => ctx.awaits && readsWaiting(ctx, arg, 'must' === pend.atom && 0 === i));
        const member = ctx.member;
        // What an argument reads is copied to the place, and doesn't stand there.
        ctx.member = true;
        for (const [i, arg] of pend.args.entries()) {
            let next = drove?.[i] ?? arg;
            if (undefined !== drove || behind[i]) {
                // Read already, or it waits.
            }
            else if ('rest' === pend.atom && 0 < i) {
                next = coverArg(ctx, arg, this.path);
            }
            else if (('nof' === pend.atom && 0 < i) || 'when' === pend.atom || 'rest' === pend.atom ||
                ('contains' === pend.atom && 0 === i)) {
                next = trialArg(ctx, arg, this.path);
            }
            else if (true !== arg?.done) {
                const cond = 'must' === pend.atom && 0 === i;
                copied[i] = !cond && true === arg.isRef;
                next = cond ? this.condition(ctx, arg, peer) : (0, unify_1.driveArg)(ctx, ahead[i] ??
                    (ctx.awaits && arg.path.length >= ctx.path.length ? arg.clone(ctx, { dup: true }) : arg));
            }
            if (ctx.keeps && TRIAL_ATOMS.includes(pend.atom) && readsOpen(ctx, arg)) {
                next = arg;
            }
            settled = settled && true === next?.done && !starWaits(next) && !(0, FuncBaseVal_1.awaitsCall)(ctx, next, this.path);
            moved = moved || next?.canon !== arg?.canon;
            args.push(next);
        }
        ctx.member = member;
        const driven = args;
        const waiting = () => {
            const again = this.clone(ctx, { path: this.path });
            again.peg = args;
            again.pending = { atom: pend.atom, args };
            return again;
        };
        const values = (from) => atomArgs(pend.atom, from)
            .filter((_a, i) => VALUE_ARGS[pend.atom]?.includes(i) ?? true);
        const [wrote, read] = [values(pend.args), values(args)];
        const held = behind.includes(true) ||
            (ctx.awaits && read.some((a) => 'data' === a.kept || (true === a.isConjunct && (0, unify_1.overOpen)(a))));
        // An argument waits for a field it reads itself, and for one a check in it reads.
        const open = () => read.filter((a, i) => wrote.length !== read.length ||
            true !== a.done || (0, unify_1.overOpen)(a) || (!(0, MatchFuncVal_1.given)(a) && (true === wrote[i].isRef || readsOpen(ctx, wrote[i]))));
        if (held || (ctx.awaits && settled && !read.some((a) => a.isNil) && !read.every(MatchFuncVal_1.given) &&
            null != new ConstraintVal({ peg: args, atom: pend.atom }, ctx).invalid && (0, unify_1.readsKind)(open()))) {
            // A path to a check that waits is no argument yet, whatever kinds that check admits.
            if (this.awaitsData(pend.atom, wrote, read, peer) ||
                behind.includes(true) || (held && pend.args.some((a) => true === a?.isRef))) {
                this.kept = 'data';
                this.cjo = LATE_CJO;
                args = pend.args;
                settled = moved = false;
            }
            else if (held) {
                return this.settle(peer, ctx.asWritten());
            }
        }
        this.kept = ctx.awaits && args.some((a) => (0, unify_1.overOpen)(a)) ? 'data' : this.kept;
        // Kept as read, checks that read each other would double at every pass. A must reads its condition on.
        const reread = ctx.awaits && 'must' !== pend.atom && (!settled ||
            args.some((a, i) => a.isDisjunct && pend.args[i].isRef && (0, DisjunctVal_1.unsettled)(a)));
        if (ctx.awaits && undefined === drove) {
            // But for a path's copy with a call only settling makes: read again, it'd be the field's own value.
            const keep = args.map((a, i) => !settled && true === copied[i] && true !== a.done && a.holdsStaged);
            this.ahead = keep.includes(true) ? { at, args: args.map((a, i) => keep[i] ? a : undefined) } : undefined;
        }
        if (reread) {
            args = pend.args;
            settled = moved = false;
        }
        if (settled) {
            // The residual the atom always meant, at this atom's site: a bound's
            // stands against the top unless it reads a choice, and another atom's
            // over written nils alone, refusing as one written does.
            const built = new ConstraintVal({ peg: args, atom: pend.atom }, ctx);
            built.path = this.path;
            built.site.row = this.site.row;
            built.site.col = this.site.col;
            built.site.url = this.site.url;
            keepCall(pend.atom, this, built);
            (0, utility_1.propagateMarks)(this, built);
            const at = VALUE_ARGS[pend.atom];
            if (null != built.invalid && (0, unify_1.readsKind)(args.filter((_a, i) => undefined === at || at.includes(i)))) {
                built.overKind = true;
                built.never = ctx.awaits && (0 === mayTake(pend.atom, read)?.length || !(0, unify_1.readsKind)(open()));
                built.asked = pend.atom + '(' + pend.args.map(asWritten).join(',') + ')';
            }
            const choice = byValue(pend.atom, atomArgs(pend.atom, args))
                .some((a) => true === a?.isDisjunct || true === a?.isPref);
            const stands = (null == peer || peer.isTop) &&
                (BOUND_ATOMS.includes(pend.atom) ? !choice : writtenNilsOnly(args));
            return (0, unify_1.rereadCall)(ctx, stands ? built : built.unify(peer, ctx), args, peer, waiting, 'checks');
        }
        // Settled, a path that leads below the check's own place is the schema's error: no argument supplies a member.
        if (true === ctx.settle && ('when' === pend.atom || 'nof' === pend.atom) && (null == peer || peer.isTop)) {
            for (const a of driven) {
                const stray = (0, PrefVal_1.strictStray)(a, this.path);
                if (undefined !== stray) {
                    const nil = (0, err_1.makeNilErr)(ctx, 'no_path', stray[0]);
                    nil.path = stray[1];
                    return nil;
                }
            }
        }
        this.notdone();
        // A fresh pending atom carrying the partially-resolved arguments, so
        // the next pass starts from the progress this one made rather than
        // re-resolving from source. Where nothing moved it is this atom, so
        // a meet beside another waiting atom sees no progress, not a new term.
        const built = moved ? new ConstraintVal({ peg: args, atom: pend.atom }, ctx) : this;
        const again = null == built.pending ? waiting() : built;
        again.awaited = true === ctx.awaits;
        again.behind = behind.includes(true);
        if (ctx.awaits) {
            again.drove = 'must' === pend.atom ? undefined :
                { pass: ctx.taken, root: ctx.root, at: this.path.join('\u0000'), view, args: driven };
        }
        again.path = this.path;
        again.site.row = this.site.row;
        again.site.col = this.site.col;
        again.site.url = this.site.url;
        keepCall(pend.atom, this, again);
        (0, utility_1.propagateMarks)(this, again);
        if (null == peer || peer.isTop) {
            return again;
        }
        // No scalar has members, whatever the check waits for.
        if (ctx.awaits && ctx.settle && 'contains' === pend.atom && peer.isScalar) {
            return again.fail(ctx, peer);
        }
        // No nil-peer arm: `unite` returns a nil operand before dispatching
        // to any Val's unify (ts/src/unify.ts), so a nil never reaches here
        // — and were one to, the conjunct below folds to it unchanged.
        return new ConjunctVal_1.ConjunctVal({ peg: [again, peer] }, ctx);
    }
    // Membership: the peer scalar passes every part of the residual, or
    // the whole meet is a located conflict.
    admit(peer, ctx) {
        // No scalar has members, so a `unique()` residual admits none --
        // and neither does a `unique(k)` or a `contains` one.
        if (this.uniq || 0 < this.uniqBy.length + this.contains.length) {
            return this.fail(ctx, peer);
        }
        // A path value holds what reads its spelling until it settles (decision 23).
        if (true === peer.isPath && null !== stateRefuser(this, peer) && true !== this.nonEmpty) {
            return this.holdOn(peer, ctx);
        }
        return this.check(peer, ctx);
    }
    check(peer, ctx) {
        const by = stateRefuser(this, peer);
        if (undefined !== by ||
            (true === this.nonEmpty && true === peer.isPath) ||
            (true === this.pathKind && true !== peer.isPath)) {
            return this.fail(ctx, peer, by);
        }
        if (plainString(this) && true === peer.isString) {
            peer = peer.withNonEmpty(ctx);
        }
        if (this.emptyOk && true === peer.isString) {
            peer = peer.withEmpty(ctx);
        }
        if (null != this.count) {
            const n = sizeOf(peer);
            if (undefined === n) {
                return this.fail(ctx, peer);
            }
            const short = stateRefuser(this.count, countVal(n));
            if (undefined !== short) {
                return this.fail(ctx, peer, short);
            }
        }
        for (const f of this.fmts) {
            const why = formatWhy(f, peer.peg);
            if (undefined !== why) {
                return (0, err_1.makeNilErr)(ctx, 'parse_failed', this.at(ctx, 'fmt:' + f.src), peer, 'parse', { reason: why });
            }
        }
        // A SCALAR HAS NO MEMBERS to accumulate, so its musts are decided
        // here and never residuate: the final reading is the only reading
        // a scalar has.
        const bad = this.checkMusts(peer, ctx, true);
        if (null != bad) {
            return bad;
        }
        return this.checkNofs(peer, ctx) ?? this.checkWhens(peer, ctx) ?? peer;
    }
    holdOn(peer, ctx) {
        let own = this;
        if (true === this.pathKind) {
            const state = this.cloneState();
            state.pathKind = undefined;
            if (null == this.lo && null == this.hi &&
                0 === this.neqs.length + this.res.length + this.fmts.length) {
                state.domain = undefined;
            }
            own = this.finish(state, ctx, this);
        }
        const held = null == peer.heldBy ? own : peer.heldBy.meetHeld(own, ctx);
        if (true === held.isNil) {
            return held;
        }
        const out = peer.clone(ctx);
        out.heldBy = held;
        return out;
    }
    // Each residual a path value holds, met once.
    meetHeld(peer, ctx) {
        return this.canon === peer.canon ? this : this.meetConstraint(peer, ctx);
    }
    // What refuses the address a held path value spells, if anything does.
    refusalOf(peer, ctx) {
        const bare = Object.assign(Object.create(Object.getPrototypeOf(peer)), peer);
        bare.heldBy = undefined;
        const cctx = (ctx ?? new ctx_1.AontuContext({})).clone({ err: [], collect: true });
        cctx._trialMode = false;
        const out = this.check(bare, cctx);
        return true === out.isNil ? out : undefined;
    }
    // A member no applying cover evaluates must be admitted by the
    // atom's own schema.
    checkRests(peer, ctx) {
        const own = 0 === this.rests.length ? undefined : (0, admission_1.ownJson)(peer, ctx);
        const members = undefined === own ? undefined : emittedEntries(peer, ctx);
        if (undefined === members) {
            return undefined;
        }
        const admits = (trial, v, json) => undefined === trial ? false : (0, admission_1.admitsSettled)(ctx, trial, v, json, this.path);
        for (const r of this.rests) {
            const applying = [];
            for (const c of r.covers) {
                const holds = undefined === c.peg.if ? true : admits(c.peg.if, peer, own);
                if (undefined === holds) {
                    return this.overBudget(ctx, peer);
                }
                if (holds) {
                    applying.push(c);
                }
            }
            for (const [key, m] of members) {
                const mown = (0, admission_1.ownJson)(m, ctx);
                let covered = false;
                for (const c of applying) {
                    covered = admits(c.peg.keys, new StringVal_1.StringVal({ peg: key }), key);
                    covered = false === covered ? admits(c.peg.members, m, mown) : covered;
                    if (false !== covered) {
                        break;
                    }
                }
                const held = false === covered ? admits(r.t, m, mown) : covered;
                if (undefined === held) {
                    return this.overBudget(ctx, peer);
                }
                if (!held) {
                    return (0, err_1.makeNilErr)(ctx, 'rest', this.at(ctx, 'rest:' + restCanon(r)), peer, undefined, {
                        expected: restCanon(r),
                        actual: peer.canon,
                        key,
                    });
                }
            }
        }
        return undefined;
    }
    // A conflict refuses at the meet, since no later member retracts it;
    // the settled value is held to the admission trial.
    checkMusts(peer, ctx, final) {
        for (const m of this.musts) {
            const trial = ctx.clone({ err: [], collect: true });
            const got = (0, unify_1.unite)(trial, m.v.clone(trial), peer.clone(trial), 'must');
            if (undefined !== (0, BagVal_1.sizingResidue)(got) && true !== final) {
                continue;
            }
            if (true === got?.isNil || 0 < trial.err.length) {
                return this.mustFails(ctx, peer, m);
            }
        }
        const own = 0 === this.musts.length || true !== final ? undefined : (0, admission_1.ownJson)(peer, ctx);
        if (undefined === own) {
            return undefined;
        }
        for (const m of this.musts) {
            const admitted = (0, admission_1.admitsSettled)(ctx, m.v, peer, own, this.path);
            if (undefined === admitted) {
                return this.overBudget(ctx, peer);
            }
            if (!admitted) {
                return this.mustFails(ctx, peer, m);
            }
        }
        return undefined;
    }
    mustFails(ctx, peer, m) {
        return (0, err_1.makeNilErr)(ctx, 'must', this.at(ctx, mustKey(m)), peer, undefined, {
            message: m.msg.peg,
            expected: m.v.canon,
            actual: peer.canon,
        });
    }
    // The branch the condition picks must admit the peer; no else passes.
    checkWhens(peer, ctx) {
        const own = 0 === this.whens.length ? undefined : (0, admission_1.ownJson)(peer, ctx);
        if (undefined === own) {
            return undefined;
        }
        for (const w of this.whens) {
            const holds = (0, admission_1.admitsSettled)(ctx, w.c, peer, own, this.path);
            const branch = holds ? w.t : w.e;
            const taken = undefined === holds ? undefined : undefined === branch ? true :
                (0, admission_1.admitsSettled)(ctx, branch, peer, own, this.path);
            if (undefined === taken) {
                return this.overBudget(ctx, peer);
            }
            if (!taken) {
                return (0, err_1.makeNilErr)(ctx, 'when', this.at(ctx, 'when:' + whenCanon(w)), peer, undefined, {
                    expected: whenCanon(w),
                    actual: peer.canon,
                    branch: holds ? 'then' : 'else',
                    condition: holds ? 'admits' : 'does not admit',
                });
            }
        }
        return undefined;
    }
    // A branch is tried while the rest can still change the verdict; the
    // number that admit must be one the count admits.
    checkNofs(peer, ctx) {
        const own = 0 === this.nofs.length ? undefined : (0, admission_1.ownJson)(peer, ctx);
        if (undefined === own) {
            return undefined;
        }
        for (const n of this.nofs) {
            const verdicts = [];
            let k = 0;
            while ('some' === countSpan(n.count, k, k + n.cs.length - verdicts.length)) {
                const v = (0, admission_1.admitsSettled)(ctx, n.cs[verdicts.length], peer, own, this.path);
                if (undefined === v) {
                    return this.overBudget(ctx, peer);
                }
                verdicts.push(v);
                k += v ? 1 : 0;
            }
            const open = n.cs.length - verdicts.length;
            if ('none' === countSpan(n.count, k, k + open)) {
                return (0, err_1.makeNilErr)(ctx, 'nof', this.at(ctx, 'nof:' + nofCanon(n)), peer, undefined, {
                    expected: nofCanon(n),
                    actual: peer.canon,
                    count: countCanon(n.count),
                    admitted: 0 === open ? String(k) : k + ' to ' + (k + open),
                    branches: n.cs.map((c, i) => c.canon + (verdicts.length <= i ?
                        ' untried' : verdicts[i] ? ' admits' : ' refuses')).join('; '),
                });
            }
        }
        return undefined;
    }
    settleContainer(peer, ctx) {
        return this.admitContainer(peer, ctx, true);
    }
    admitContainer(peer, ctx, final) {
        // A scalar-domain residual has no reading over a container.
        if (null != this.domain) {
            return this.fail(ctx, peer);
        }
        // Not yet settled: the container, or an optional child, may still
        // resolve, so the member set is not final. Defer rather than decide
        // — the same discipline OpBaseVal follows for a non-concrete operand.
        // At generation nothing more arrives, and what never settled is
        // read as it stands.
        if (!containerSettled(peer) && true !== final) {
            this.dc = 0;
            return new ConjunctVal_1.ConjunctVal({ peg: [this, peer] }, ctx);
        }
        const bad = this.checkMusts(peer, ctx, final) ?? (true === final ?
            this.checkNofs(peer, ctx) ?? this.checkWhens(peer, ctx) ?? this.checkRests(peer, ctx) :
            undefined);
        if (null != bad) {
            return bad;
        }
        if (!this.uniq && 0 === this.uniqBy.length + this.contains.length &&
            null == this.count) {
            if (true === final ||
                0 === this.musts.length + this.nofs.length + this.whens.length + this.rests.length) {
                return peer;
            }
            return this.hold(peer, ctx);
        }
        const members = emittedMembers(peer, ctx);
        if (null == members) {
            if (true === final) {
                return peer;
            }
            return this.hold(peer, ctx);
        }
        const count = null == this.count ? undefined : this.count;
        const n = members.length;
        if (null != count) {
            // The provisional half, a lower bound still short, waits until nothing
            // more can arrive: a refusal at generation, a residue before it.
            const by = stateRefuser(true === final ? count : { ...count, lo: undefined }, countVal(n));
            if (undefined !== by) {
                return this.fail(ctx, peer, by);
            }
        }
        if (this.uniq) {
            const seen = new Set();
            for (const m of members) {
                const key = m.canon;
                if (seen.has(key)) {
                    return this.fail(ctx, peer, 'uniq');
                }
                seen.add(key);
            }
        }
        for (const k of this.contains) {
            const matches = containsMatches(ctx, k, members, this.path);
            if (undefined === matches) {
                return this.overBudget(ctx, peer);
            }
            const matched = countVal(matches.length);
            if (!stateAdmits(true === final ? k.count : { ...k.count, lo: undefined }, matched)) {
                return this.fail(ctx, peer, 'contains:' + containsCanon(k));
            }
        }
        for (const field of this.uniqBy) {
            const seen = new Set();
            for (const m of members) {
                const at = true === m.isMap ?
                    m.peg[field] : undefined;
                if (null == at) {
                    return this.fail(ctx, peer, 'by:' + field);
                }
                const key = at.canon;
                if (seen.has(key)) {
                    return this.fail(ctx, peer, 'by:' + field);
                }
                seen.add(key);
            }
        }
        // WHAT IS LEFT IS PROVISIONAL, so the atom stays on the value. A
        // lower bound already met is the one reading that cannot be undone,
        // and an atom holding nothing else is spent: that is when it goes.
        const spent = true === final ||
            (0 === this.musts.length + this.nofs.length + this.whens.length +
                this.contains.length + this.rests.length && !this.uniq && 0 === this.uniqBy.length &&
                (null == count ||
                    (null == count.hi && 0 === count.neqs.length + multsOf(count).length &&
                        stateAdmits(count, countVal(n)))));
        if (spent) {
            return peer;
        }
        return this.hold(peer, ctx);
    }
    hold(peer, ctx) {
        this.dc = type_1.DONE;
        const held = new ConjunctVal_1.ConjunctVal({ peg: [this, peer] }, ctx);
        held.dc = type_1.DONE;
        return held;
    }
    // Beside a kind it does not narrow, the residual waits for an instance
    // and moves no further, so it is settled, as a trial argument must be.
    beside(peer, ctx) {
        const out = new ConjunctVal_1.ConjunctVal({ peg: [this, peer] }, ctx);
        if (type_1.DONE === this.dc && type_1.DONE === peer.dc) {
            out.dc = type_1.DONE;
        }
        return out;
    }
    meetKind(peer, ctx) {
        const marker = peer.peg;
        const merged = this.cloneState();
        // `path` and `string` share the string domain, whose atoms read a
        // spelling, but they are different kinds.
        if (ScalarKindVal_1.Path === marker) {
            if (true === this.emptyOk) {
                return (0, err_1.makeNilErr)(ctx, 'empty_domain', peer, this);
            }
            if ((null != this.domain && 'string' !== this.domain) || true === this.nonEmpty) {
                return this.fail(ctx, peer);
            }
            if (true === this.pathKind) {
                return this;
            }
            const merged = this.cloneState();
            merged.domain = 'string';
            merged.pathKind = true;
            return this.finish(merged, ctx, peer);
        }
        if (String === marker && true === this.pathKind) {
            return this.fail(ctx, peer);
        }
        // A scalar type has no members or text for other atoms to read, and a
        // length only where its entry gives one.
        const typed = (0, scalartype_1.scalarType)(marker);
        if (undefined !== typed) {
            if (typed.name === this.domain) {
                return this;
            }
            if (null != this.domain || (null != this.count && undefined === typed.size) ||
                this.uniq || 0 < this.uniqBy.length + this.contains.length) {
                return this.fail(ctx, peer);
            }
            merged.domain = typed.name;
            return this.finish(merged, ctx, peer);
        }
        if (Number === marker || String === marker) {
            const d = Number === marker ? 'number' : 'string';
            const nonEmpty = true === this.nonEmpty || String === marker;
            const plain = plainString(this) || (String === marker && true !== peer.emptyOk);
            const emptyOk = !plain && (true === this.emptyOk || true === peer.emptyOk);
            if (d === this.domain && nonEmpty === (true === this.nonEmpty) &&
                emptyOk === (true === this.emptyOk)) {
                return this;
            }
            if (null != this.domain && d !== this.domain) {
                return this.fail(ctx, peer);
            }
            merged.domain = d;
            merged.nonEmpty = nonEmpty || undefined;
            merged.emptyOk = emptyOk || undefined;
            return this.finish(merged, ctx, peer);
        }
        // A Band B atom asserts nothing about a kind it does not test, so
        // the boolean kind stays beside a residual that holds only those.
        if (Boolean === marker && null == this.domain && null == this.count &&
            !this.uniq && 0 === this.uniqBy.length + this.contains.length) {
            return this.beside(peer, ctx);
        }
        const isLeaf = ScalarKindVal_1.Integer === marker || ScalarKindVal_1.Float === marker ||
            ScalarKindVal_1.BigInteger === marker || ScalarKindVal_1.BigDecimal === marker;
        if (!isLeaf || (null != this.domain && 'number' !== this.domain)) {
            return this.fail(ctx, peer);
        }
        if (null != this.kind && this.kind !== marker) {
            return this.fail(ctx, peer);
        }
        merged.domain = 'number';
        merged.kind = marker;
        return this.finish(merged, ctx, peer);
    }
    // Meet with another residual: interval intersection, exclusion
    // union, kind union — then the eager emptiness rules.
    meetConstraint(peer, ctx) {
        if (null != peer.invalid) {
            return peer.refuse(ctx);
        }
        if (null != this.domain && null != peer.domain && this.domain !== peer.domain) {
            return this.fail(ctx, peer);
        }
        if (null != this.kind && null != peer.kind && this.kind !== peer.kind) {
            return this.fail(ctx, peer);
        }
        if ((true === this.pathKind && true === peer.nonEmpty) ||
            (true === this.nonEmpty && true === peer.pathKind)) {
            return this.fail(ctx, peer);
        }
        if ((true === this.pathKind && true === peer.emptyOk) ||
            (true === this.emptyOk && true === peer.pathKind)) {
            return (0, err_1.makeNilErr)(ctx, 'empty_domain', peer, this);
        }
        const d = (this.domain ?? peer.domain);
        const merged = this.cloneState();
        merged.domain = d;
        merged.kind = this.kind ?? peer.kind;
        const los = meetBounds(d, [...sideBounds(this, true), ...sideBounds(peer, true)], true);
        const his = meetBounds(d, [...sideBounds(this, false), ...sideBounds(peer, false)], false);
        merged.lo = los[0];
        merged.los = 1 < los.length ? los.slice(1) : undefined;
        merged.hi = his[0];
        merged.his = 1 < his.length ? his.slice(1) : undefined;
        merged.neqs = dedupSorted(d, [...this.neqs, ...peer.neqs]);
        merged.mults = dedupMults([...this.mults, ...peer.mults]);
        merged.res = dedupSortedRes([...this.res, ...peer.res]);
        merged.fmts = dedupSortedFormats([...this.fmts, ...peer.fmts]);
        // `len(c1) & len(c2)` is `len(c1 & c2)`: the count atom reuses
        // numeric algebra recursively, over the counts rather than the
        // values.
        merged.count = null == this.count ? peer.count :
            null == peer.count ? this.count : meetCount(this.count, peer.count);
        // `unique()` is idempotent: two of them are one.
        merged.uniq = this.uniq || peer.uniq;
        merged.uniqBy = [...new Set([...this.uniqBy, ...peer.uniqBy])].sort();
        merged.musts = [...this.musts, ...peer.musts];
        merged.nofs = mergeNofs([...this.nofs, ...peer.nofs]);
        merged.whens = byCanon([...this.whens, ...peer.whens], whenCanon);
        merged.contains = byCanon([...this.contains, ...peer.contains], containsCanon);
        merged.rests = byCanon([...this.rests, ...peer.rests], restCanon);
        merged.nonEmpty = this.nonEmpty || peer.nonEmpty || undefined;
        merged.emptyOk = (!plainString(this) && !plainString(peer) &&
            (this.emptyOk || peer.emptyOk)) || undefined;
        merged.pathKind = this.pathKind || peer.pathKind || undefined;
        merged.sites = new Map([...partSites(peer), ...partSites(this)]);
        return this.finish(merged, ctx, peer);
    }
    // Build the merged residual, applying the eager emptiness rules.
    finish(state, ctx, peer) {
        if (stateEmpty(state)) {
            return this.fail(ctx, peer);
        }
        const out = new ConstraintVal({ peg: [], state }, ctx);
        out.path = this.path;
        // The whole site, span and text included: a report frames the
        // merged residual at the atom that was written.
        out.site.row = this.site.row;
        out.site.col = this.site.col;
        out.site.url = this.site.url;
        out.site.len = this.site.len;
        out.site.src = this.site.src;
        (0, utility_1.propagateMarks)(this, out);
        (0, utility_1.propagateMarks)(peer, out);
        return out;
    }
    fail(ctx, peer, part) {
        return (0, err_1.makeNilErr)(ctx, 'constraint', this.at(ctx, part), peer, undefined, {
            expected: this.canon,
            actual: peer?.canon,
        });
    }
    // The residual, sited where the part that refused was written.
    at(ctx, part) {
        const site = this.sites.get(part);
        if (undefined === site) {
            return this;
        }
        const out = this.clone(ctx);
        out.site = new site_1.Site(site);
        return out;
    }
    overBudget(ctx, peer) {
        return (0, err_1.makeNilErr)(ctx, 'trial_budget', this, peer, undefined, {
            budget: String(ctx.budget.trials),
        });
    }
    cloneState() {
        return {
            domain: this.domain,
            kind: this.kind,
            lo: this.lo,
            hi: this.hi,
            los: this.los,
            his: this.his,
            neqs: [...this.neqs],
            mults: [...this.mults],
            res: [...this.res],
            fmts: [...this.fmts],
            count: this.count,
            uniq: this.uniq,
            uniqBy: [...this.uniqBy],
            musts: [...this.musts],
            nofs: [...this.nofs],
            whens: [...this.whens],
            contains: [...this.contains],
            rests: [...this.rests],
            invalid: this.invalid,
            nonEmpty: this.nonEmpty,
            emptyOk: this.emptyOk,
            pathKind: this.pathKind,
            sites: this.sites,
        };
    }
    // Meet with `empty()`: the residual becomes a string one, which admits
    // "" unless it has met a plain `string`.
    allowEmpty(ctx, peer) {
        if ((null != this.domain && 'string' !== this.domain) || null != this.kind || this.pathKind) {
            return (0, err_1.makeNilErr)(ctx, 'empty_domain', peer, this);
        }
        if ((this.emptyOk || this.nonEmpty) && 'string' === this.domain) {
            return this;
        }
        const merged = this.cloneState();
        merged.domain = 'string';
        merged.emptyOk = true;
        return this.finish(merged, ctx, peer);
    }
    atomArgs(peg) {
        return atomArgs(this.pending.atom, peg);
    }
    clone(ctx, spec) {
        let out = super.clone(ctx, {
            ...(spec || {}),
            peg: this.peg,
        });
        out.domain = this.domain;
        out.kind = this.kind;
        out.lo = this.lo;
        out.hi = this.hi;
        out.los = this.los;
        out.his = this.his;
        out.neqs = [...this.neqs];
        out.mults = [...this.mults];
        out.res = [...this.res];
        out.fmts = [...this.fmts];
        out.count = this.count;
        out.uniq = this.uniq;
        out.uniqBy = [...this.uniqBy];
        out.musts = [...this.musts];
        out.nofs = [...this.nofs];
        out.whens = [...this.whens];
        out.contains = [...this.contains];
        out.rests = [...this.rests];
        // A copy of a waiting atom waits too; the constructor called it done.
        out.pending = this.pending;
        out.drove = this.drove;
        out.ahead = this.ahead;
        out.awaited = this.awaited;
        out.behind = this.behind;
        if (null != this.pending) {
            out.dc = this.dc;
            // An instance (`dup`) holds its own arguments: re-pathing one
            // instance's `.lim` must not move the one its siblings read.
            if (true === spec?.dup) {
                out.peg = this.peg.map((a) => a.clone(ctx, { dup: true }));
                out.pending = { atom: this.pending.atom, args: out.peg };
            }
        }
        out.cjo = this.cjo;
        out.invalid = this.invalid;
        if (true === this.refusedArg) {
            out.refusedArg = true;
            out.dc = this.dc;
        }
        out.invalidWhy = this.invalidWhy;
        out.overKind = this.overKind;
        out.never = this.never;
        out.asked = this.asked;
        out.nonEmpty = this.nonEmpty;
        out.emptyOk = this.emptyOk;
        out.pathKind = this.pathKind;
        out.sites = this.sites;
        return out;
    }
    // The fixed canonical atom order: kind, lower, upper, neq (arguments
    // sorted), re, length, unique. No spaces; reparses to a conjunct that
    // normalises back to this exact residual.
    get canon() {
        if (null != this.pending) {
            // A pending atom renders its call, a count's branches sorted.
            const args = this.pending.args.map((a) => (0, utility_1.canonRiders)(a));
            return this.pending.atom + '(' + ('nof' === this.pending.atom ?
                [...args.slice(0, 1), ...args.slice(1).sort(keyorder_1.cmpCodePoint)] : args).join(',') + ')';
        }
        return this.asked ?? canonState(this);
    }
    same(peer) {
        return true === peer?.isConstraint && this.canon === peer.canon;
    }
}
exports.ConstraintVal = ConstraintVal;
function tighter(domain, a, b, lower) {
    if (null == a)
        return b;
    if (null == b)
        return a;
    const c = cmpVal(domain, a.v, b.v);
    if (0 !== c) {
        return (lower ? 0 < c : c < 0) ? a : b;
    }
    if (a.open !== b.open) {
        return a.open ? a : b;
    }
    if ('number' === domain && (0, numcmp_1.towerRank)(b.v) < (0, numcmp_1.towerRank)(a.v)) {
        return b;
    }
    // Of spellings level in a type's order, canon writes the first by code point.
    if (typedDomain(domain) && (0, numcmp_1.cmpCodePoints)(b.v.peg, a.v.peg) < 0) {
        return b;
    }
    return a;
}
// Sort excluded scalars for canon (numeric: by point then tower rank;
// string: code-point order) and drop identity duplicates.
function dedupSorted(domain, neqs) {
    const sorted = [...neqs].sort((a, b) => {
        const c = cmpVal(domain, a, b);
        if (0 !== c)
            return c;
        return 'number' === domain ? (0, numcmp_1.towerRank)(a) - (0, numcmp_1.towerRank)(b) : (0, numcmp_1.cmpCodePoints)(a.peg, b.peg);
    });
    const out = [];
    for (const n of sorted) {
        if (0 === out.length || !sameScalar(out[out.length - 1], n)) {
            out.push(n);
        }
    }
    return out;
}
// Divisors sort by the value they show, and one value is kept once: the
// atoms accumulate, and no least common multiple is synthesised.
function dedupMults(ms) {
    const sorted = [...ms].sort((a, b) => (0, numcmp_1.cmpScaled)((0, numcmp_1.scaledOfShown)(a), (0, numcmp_1.scaledOfShown)(b)) || (0, numcmp_1.towerRank)(a) - (0, numcmp_1.towerRank)(b));
    return sorted.filter((m, i) => 0 === i || 0 !== (0, numcmp_1.cmpScaled)((0, numcmp_1.scaledOfShown)(sorted[i - 1]), (0, numcmp_1.scaledOfShown)(m)));
}
function multsOf(s) {
    return s.mults ?? [];
}
function isMultiple(peer, d) {
    return (0, numcmp_1.scaledIsMultiple)((0, numcmp_1.scaledOfShown)(peer), (0, numcmp_1.scaledOfShown)(d));
}
// Integral: an integer leaf, or a whole divisor, whose multiples are whole.
function integralState(s) {
    return ScalarKindVal_1.Integer === s.kind || ScalarKindVal_1.BigInteger === s.kind ||
        multsOf(s).some((m) => (0, numcmp_1.scaledIsIntegral)((0, numcmp_1.scaledOfShown)(m)));
}
function canonSorted(vals) {
    return [...vals].sort((a, b) => (0, keyorder_1.cmpCodePoint)((0, utility_1.canonRiders)(a), (0, utility_1.canonRiders)(b)));
}
// Each canon once: equal checks over one value are one check.
function byCanon(atoms, canon) {
    const out = new Map();
    for (const a of atoms) {
        out.set(canon(a), a);
    }
    return [...out.keys()].sort(keyorder_1.cmpCodePoint).map((k) => out.get(k));
}
function mergeNofs(nofs) {
    return byCanon(nofs, nofCanon);
}
// A count of at least one is the default, and is not written.
function containsCanon(k) {
    const c = k.count;
    const one = null != c.lo && !c.lo.open && 0 === cmpVal('number', c.lo.v, countVal(1)) &&
        null == c.hi && 0 === c.neqs.length + multsOf(c).length;
    return 'contains(' + (0, utility_1.canonRiders)(k.c) + (one ? '' : ',' + countCanon(c)) + ')';
}
function atLeastOne() {
    return {
        domain: 'number', lo: { v: countVal(1), open: false },
        neqs: [], res: [], musts: [], uniq: false, uniqBy: [],
    };
}
// The members the trial schema admits, each settled member tried alone,
// or undefined once the trial budget is spent.
function containsMatches(ctx, k, members, path) {
    const out = [];
    for (const m of members) {
        const own = (0, admission_1.ownJson)(m, ctx);
        const v = undefined !== own && (0, admission_1.admitsSettled)(ctx, k.c, m, own, path);
        if (undefined === v) {
            return undefined;
        }
        if (v) {
            out.push(m);
        }
    }
    return out;
}
// Whether the count admits every number from lo to hi, none, or some.
function countSpan(count, lo, hi) {
    let yes = 0;
    for (let c = lo; c <= hi; c++) {
        yes += stateAdmits(count, countVal(c)) ? 1 : 0;
    }
    return hi - lo + 1 === yes ? 'all' : 0 === yes ? 'none' : 'some';
}
function restCanon(r) {
    return 'rest(' + [r.t, ...r.covers].map((v) => (0, utility_1.canonRiders)(v)).join(',') + ')';
}
function whenCanon(w) {
    return 'when(' + [w.c, w.t, ...(undefined === w.e ? [] : [w.e])]
        .map((v) => (0, utility_1.canonRiders)(v)).join(',') + ')';
}
// A count is written bare where it is one integer, as `nof(1, …)` reads.
function countCanon(c) {
    const point = null != c.lo && null != c.hi && !c.lo.open && !c.hi.open &&
        0 === cmpVal('number', c.lo.v, c.hi.v);
    return point ? c.lo.v.canon : canonState({ ...c, kind: undefined });
}
// Sorted as rendered: a branch can settle after the atom sorted it.
function nofCanon(n) {
    return 'nof(' + [countCanon(n.count),
        ...n.cs.map((c) => (0, utility_1.canonRiders)(c)).sort(keyorder_1.cmpCodePoint)].join(',') + ')';
}
// A trial schema settles apart from the document: one that conflicts
// admits nothing, while any other failure is the document's own.
function trialArg(ctx, arg, path) {
    if (true === arg?.done && !starWaits(arg)) {
        return arg;
    }
    const at = arg.clone(ctx);
    (0, Val_1.repathInstance)(at, path);
    const tctx = ctx.clone({ err: [], collect: true });
    tctx._trialMode = false;
    tctx.aside = ctx.aside;
    tctx.checkArg = true;
    tctx.member = true;
    const next = (0, unify_1.driveArg)(tctx, at);
    if (0 === tctx.err.length || !tctx.err.every((e) => 'conflict' === (0, hints_1.codeClass)(e.why))) {
        for (const e of tctx.err) {
            ctx.adderr(e);
        }
        return true === next.isNil ? next : (0, unify_1.rideOn)(ctx, next, arg, undefined);
    }
    return new NilVal_1.NilVal({ why: 'nof' });
}
// A cover record's trials settle at the atom's path; it is never a value.
function coverArg(ctx, rec, path) {
    if (true !== rec?.isMap || true === rec.done) {
        return true === rec?.isMap ? rec : trialArg(ctx, rec, path);
    }
    const out = rec.clone(ctx);
    for (const k of Object.keys(out.peg)) {
        out.peg[k] = trialArg(ctx, out.peg[k], path);
    }
    out.dc = Object.values(out.peg).every((v) => type_1.DONE === v.dc) ? type_1.DONE : 0;
    return out;
}
// The members of a list, map or disjunction; not a wrapper's one Val, as in Go.
function heldVals(v) {
    const peg = v.peg;
    return Array.isArray(peg) ? peg :
        null != peg && 'object' === typeof peg && true !== peg.isVal ?
            Object.values(peg) : [];
}
function holdsNil(v, only) {
    return (true === v.isNil && (undefined === only || only(v))) ||
        ((true === v.isMap || true === v.isList || true === v.isDisjunct ||
            true === v.isConstraint) && heldVals(v).some((c) => holdsNil(c, only)));
}
function readsPlace(v, place) {
    if (true === v?.isRef) {
        const at = true === v.absolute ? v.peg : v.plainRefPath();
        return null != at && (0, utility_1.under)(place, at);
    }
    return heldVals(v).some((c) => true === c?.isVal && readsPlace(c, place));
}
// A path to a field, whose value the data may give, unlike a name's.
function readsField(v) {
    let found = false;
    (0, walk_1.walkVals)(v, (t) => {
        found ||= true === t.isRef && undefined === t.aliasKey;
        return !found;
    }, new Set());
    return found;
}
// The path a waiting check reads a place by itself: a member's schema and a map step into what they hold. With a
// context, a match that the schema settles there stands for the result it takes.
function ownRead(v, place, ctx) {
    const { atom, args } = v.pending ?? { args: [] };
    let own;
    const visit = (t) => {
        const at = true !== t.isRef ? undefined : true === t.absolute ? t.peg : t.plainRefPath();
        own ??= at?.join('\u0000') === place.join('\u0000') ? t : undefined;
        own ??= true === t.isConstraint ? ownRead(t, place, ctx) : undefined;
        const taken = undefined !== ctx && true === t.isMatchFunc && !t.done ? t.settledOn(ctx) : undefined;
        (0, walk_1.walkVals)(taken?.isNil ? undefined : taken, visit, new Set());
        return undefined === own && undefined === taken && true !== t.isMap && true !== t.isList && true !== t.isConstraint;
    };
    const from = 'rest' === atom ? args.length : 'contains' === atom ? 1 : 0;
    args.slice(from).forEach((arg) => (0, walk_1.walkVals)(arg, visit, new Set()));
    return own;
}
// Whether a path as written, but for a name's, leads to a waiting check beside no map. `tries` lets a must() by.
function readsWaiting(ctx, v, tries) {
    let waits = false;
    const tctx = ctx.clone({ err: [], collect: true });
    // What a template requires settles only when read, so its check waits for its fields alone.
    let expects = false;
    const lead = (t) => {
        expects ||= true === t.isExpect;
        waits ||= true === t.isConstraint && null != t.pending && !(tries && 'must' === t.pending.atom) &&
            (!expects || t.pending.args.some((arg) => readsOpen(ctx, arg)));
        const bag = true === t.isConjunct && t.peg.some((term) => true === term.isMap || true === term.isList);
        return !waits && !bag && true !== t.isDisjunct && true !== t.isMap && true !== t.isList && true !== t.isConstraint;
    };
    const visit = (t) => {
        if (true === t.isRef && undefined === t.aliasKey) {
            expects = false;
            (0, walk_1.walkVals)(t.find(tctx, true), lead, new Set());
        }
        const match = true === t.isMatchFunc && !t.done;
        for (const read of match ? [...t.choice(), t.settledOn(tctx)] : []) {
            (0, walk_1.walkVals)(read, visit, new Set());
        }
        return !waits && !match && true !== t.isNil && true !== t.isMap && true !== t.isConstraint;
    };
    (0, walk_1.walkVals)(v, visit, new Set());
    return waits;
}
// Whether a field read outside every check in what is written has no value yet, looked up as driving it doubles by level.
function readsOpen(ctx, v) {
    let open = false;
    const tctx = ctx.clone({ err: [], collect: true });
    (0, walk_1.walkVals)(v, (t) => {
        const field = true === t.isRef && undefined === t.aliasKey;
        open ||= field && !(0, MatchFuncVal_1.given)(t.find(tctx, true));
        return !open && !field && true !== t.isConstraint;
    }, new Set());
    return open;
}
// A check a call left in its own place is shown as that call.
function keepCall(atom, from, to) {
    if (atom !== from.site.src) {
        to.site.len = from.site.len;
        to.site.src = from.site.src;
    }
}
// The kinds a value may still turn out to be; undefined where it may be any.
function mayBe(v) {
    if (true === v.isPref || true === v.isExpect) {
        return mayBe(v.peg);
    }
    if (true === v.isDisjunct) {
        const arms = v.peg.map(mayBe);
        return arms.includes(undefined) ? undefined : arms.flat();
    }
    if (true === v.isConjunct) {
        return v.peg.map(mayBe).reduce(narrow, undefined);
    }
    if (true === v.isMap || true === v.isList || true === v.isContainerKind) {
        return ['bag'];
    }
    if (true === v.isConstraint) {
        return v.admits ?? (true === v.pathKind ? ['path'] : null == v.domain ? undefined : [v.domain]);
    }
    if (true === v.isScalarKind) {
        const typed = (0, scalartype_1.scalarType)(v.peg)?.name;
        return [typed ?? (String === v.peg ? 'string' : ScalarKindVal_1.Path === v.peg ? 'path' :
                Boolean === v.peg || ScalarKindVal_1.Null === v.peg ? 'none' : 'number')];
    }
    return true === v.isScalar ? [true === v.isPath ? 'path' : leafDomain(v) ?? 'none'] : undefined;
}
// The kinds a check's arguments may still turn out to be, of those it takes.
function mayTake(atom, read) {
    const need = ARG_KINDS[atom];
    return read.map((a) => undefined === need ? orders(mayBe(a)) : narrow(mayBe(a), need)).reduce(narrow, undefined);
}
function narrow(a, b) {
    return undefined === a ? b : undefined === b ? a : a.filter((k) => b.includes(k));
}
// Text and a path order against each other, and a truth, a null, a map and a list against nothing.
function orders(kinds) {
    return kinds?.flatMap((k) => TEXT.includes(k) ? TEXT : 'none' === k || 'bag' === k ? [] : [k]);
}
function conflictNil(n) {
    return 'literal_nil' !== n.why;
}
function writtenNilsOnly(args) {
    return args.some((a) => holdsNil(a)) &&
        !args.some((a) => holdsNil(a, conflictNil));
}
// A place as generation writes it, each default in it taken.
function taken(ctx, v) {
    const value = (0, MatchFuncVal_1.effectiveScrutinee)(v);
    if (true !== value.isMap && true !== value.isList) {
        return value;
    }
    const out = value.clone(ctx, { path: value.path });
    Object.keys(out.peg).forEach((k) => out.peg[k] = taken(ctx, out.peg[k]));
    return out;
}
// A default is done while the value it marks still waits, as on a call (ruling 91).
function starWaits(v) {
    let inner = v;
    while (true === inner?.isPref) {
        inner = inner.peg;
    }
    return inner !== v && true !== inner?.done;
}
const asWritten = (arg) => (arg.reread ?? [arg]).map((t) => (0, utility_1.canonRiders)(t)).join('&');
function holdsMove(v) {
    return (true === v.isFunc && 'move' === v.funcname?.()) ||
        heldVals(v).some((c) => holdsMove(c));
}
function atomArgs(atom, args) {
    if (('neq' === atom || BAND_B.includes(atom)) && 1 === args.length &&
        true === args[0]?.isList) {
        return args[0].peg;
    }
    return args;
}
function canonState(s) {
    const parts = [];
    if (null != s.kind) {
        parts.push(s.kind.name.toLowerCase());
    }
    else if (true === s.pathKind) {
        parts.push('path');
    }
    else if ('string' === s.domain && (true === s.nonEmpty ||
        (null == s.lo && null == s.hi && 0 === s.neqs.length &&
            0 === s.res.length + (s.fmts ?? []).length && true !== s.emptyOk))) {
        parts.push('string');
    }
    else if ('number' === s.domain && null == s.lo && null == s.hi &&
        0 === s.neqs.length + multsOf(s).length) {
        parts.push('number');
    }
    else if (typedDomain(s.domain) && null == s.lo && null == s.hi && 0 === s.neqs.length) {
        parts.push(s.domain);
    }
    for (const b of sideBounds(s, true)) {
        parts.push((b.open ? 'above(' : 'min(') + b.v.canon + ')');
    }
    for (const b of sideBounds(s, false)) {
        parts.push((b.open ? 'below(' : 'max(') + b.v.canon + ')');
    }
    if (0 < s.neqs.length) {
        parts.push('neq(' + s.neqs.map((n) => n.canon).join(',') + ')');
    }
    for (const m of multsOf(s)) {
        parts.push('mulof(' + m.canon + ')');
    }
    for (const r of s.res) {
        parts.push('re(' + r.v.canon + ')');
    }
    for (const f of s.fmts ?? []) {
        parts.push('format(' + f.v.canon + ')');
    }
    if (null != s.count) {
        parts.push('len(' + canonState(s.count) + ')');
    }
    if (s.uniq) {
        parts.push('unique()');
    }
    for (const key of s.uniqBy) {
        parts.push('unique(' + JSON.stringify(key) + ')');
    }
    for (const k of s.contains ?? []) {
        parts.push(containsCanon(k));
    }
    for (const m of s.musts) {
        parts.push('must(' + (0, utility_1.canonRiders)(m.v) + ',' + m.msg.canon + ')');
    }
    for (const n of s.nofs ?? []) {
        parts.push(nofCanon(n));
    }
    for (const w of s.whens ?? []) {
        parts.push(whenCanon(w));
    }
    for (const r of s.rests ?? []) {
        parts.push(restCanon(r));
    }
    if (true === s.emptyOk) {
        parts.push('empty()');
    }
    if (0 === parts.length) {
        // Raw invalid atom: render the call so the error frame shows it.
        return 'constraint()';
    }
    return parts.join('&');
}
function constraintStateSubsumes(g, s) {
    // A Band B predicate or a member count on the general side makes its
    // admitted set unknowable; an extra `must` on the SPECIFIC side only
    // narrows it and is ignored.
    if (0 < g.musts.length + (g.nofs ?? []).length + (g.whens ?? []).length +
        (g.contains ?? []).length + (g.rests ?? []).length) {
        return 'undecided';
    }
    // Domains must agree where both constrain one; a sizing-only residual
    // has no domain and passes this gate.
    if (null != g.domain && g.domain !== s.domain) {
        return false;
    }
    // A general leaf restriction requires the same leaf on the specific
    // side (leaves are disjoint; an unrestricted specific admits other
    // leaves the general refuses).
    if (null != g.kind && g.kind !== s.kind) {
        return false;
    }
    // `path` and `string` are disjoint kinds, and a non-empty general
    // does not cover a specific that admits "".
    const ga = g, sa = s;
    if (true === ga.pathKind && true !== sa.pathKind) {
        return false;
    }
    if (true === ga.nonEmpty && true !== ga.emptyOk &&
        !(true === sa.nonEmpty && true !== sa.emptyOk)) {
        return false;
    }
    // Interval containment: each general bound is implied by a specific one
    // on its side, and where the two coincide the general's may not be open.
    const d = g.domain;
    for (const lower of [true, false]) {
        const ss = sideBounds(s, lower);
        for (const gb of sideBounds(g, lower)) {
            if (!ss.some((sb) => {
                const c = cmpVal(d, gb.v, sb.v) * (lower ? 1 : -1);
                return orderPlaces(d, gb.v, sb.v) && (c < 0 || (0 === c && !(gb.open && !sb.open)));
            })) {
                return false;
            }
        }
    }
    // Excluding FEWER values is more general: every general exclusion
    // must be excluded by the specific too.
    for (const n of g.neqs) {
        if (!s.neqs.some((m) => sameScalar(n, m))) {
            return false;
        }
    }
    // A general divisor holds where some specific divisor is its multiple,
    // or where the specific side is integral and 1 is.
    const one = new IntegerVal_1.IntegerVal({ peg: 1 });
    for (const a of multsOf(g)) {
        if (!multsOf(s).some((b) => isMultiple(b, a)) &&
            !(integralState(s) && isMultiple(one, a))) {
            return false;
        }
    }
    // Patterns compare as TEXT sets (the sanctioned approximation:
    // deciding regex containment is what this algebra refuses to do).
    for (const r of g.res) {
        if (!s.res.some((q) => q.src === r.src)) {
            return false;
        }
    }
    for (const f of g.fmts ?? []) {
        if (!(s.fmts ?? []).some((q) => q.src === f.src)) {
            return false;
        }
    }
    if (g.uniqBy.some((k) => !s.uniqBy.includes(k))) {
        return false;
    }
    if (g.uniq && !s.uniq) {
        return false;
    }
    // The count atom reuses this same table over the integer domain.
    if (null != g.count) {
        if (null == s.count) {
            return false;
        }
        return constraintStateSubsumes(g.count, s.count);
    }
    return true;
}
// The query surface for ts/src/subsume.ts: residual-vs-residual, and
// residual-vs-scalar membership (with `must` and `unique` making the
// scalar case undecided/false exactly as the meet would).
function constraintSubsumesConstraint(g, s) {
    return constraintStateSubsumes(g, s);
}
// A numeric kind meets the query as the residual it names.
function constraintSubsumesKind(g, marker) {
    const leaf = ScalarKindVal_1.Integer === marker || ScalarKindVal_1.Float === marker ||
        ScalarKindVal_1.BigInteger === marker || ScalarKindVal_1.BigDecimal === marker;
    return (leaf || Number === marker) && true === constraintStateSubsumes(g, {
        domain: 'number', kind: leaf ? marker : undefined,
        neqs: [], res: [], musts: [], uniq: false, uniqBy: [],
    });
}
function constraintAdmitsScalar(g, scalar) {
    if (0 < g.musts.length + g.nofs.length + g.whens.length + g.rests.length) {
        return 'undecided';
    }
    if (g.uniq || 0 < g.uniqBy.length + g.contains.length) {
        return false;
    }
    const count = g.count;
    const n = sizeOf(scalar);
    if (null != count && (undefined === n || !stateAdmits(count, countVal(n)))) {
        return false;
    }
    const ga = g;
    if ((true === ga.pathKind && true !== scalar.isPath) ||
        (true === ga.nonEmpty && true === scalar.isPath) ||
        (true === ga.nonEmpty && true !== ga.emptyOk &&
            true === scalar.isString && '' === scalar.peg)) {
        return false;
    }
    return stateAdmits(g, scalar) &&
        g.fmts.every((f) => undefined === formatWhy(f, scalar.peg));
}
function constraintAdmitsSize(g, n) {
    const count = g.count;
    return null == count || stateAdmits(count, countVal(n));
}
function stateAdmits(s, peer) {
    return undefined === stateRefuser(s, peer);
}
// The part of a state refusing a scalar (a bound, excluded value, divisor or
// pattern); null where its domain or kind does; undefined where none does.
// It met a `string` that no `empty()` stood beside, which refuses "".
function plainString(s) {
    return true === s.nonEmpty && true !== s.emptyOk;
}
function stateRefuser(s, peer) {
    const domainOf = leafDomain(peer);
    if (null == s.domain) {
        // A residual with no domain admits any scalar its atoms can rule on.
        // A sizing atom reads no boolean or null, which have no order, length
        // or members; a Band B check reads anything.
        return null != domainOf || (null == s.count && !s.uniq && 0 === s.uniqBy.length) ?
            undefined : null;
    }
    if (domainOf !== s.domain || (null != s.kind && leafMarker(peer) !== s.kind)) {
        return null;
    }
    const d = s.domain;
    const outside = (b, lower) => {
        const c = cmpVal(d, peer, b.v) * (lower ? 1 : -1);
        return !orderPlaces(d, peer, b.v) || c < 0 || (0 === c && b.open);
    };
    const bound = sideBounds(s, true).find((b) => outside(b, true)) ??
        sideBounds(s, false).find((b) => outside(b, false));
    if (undefined !== bound) {
        return bound;
    }
    const pattern = s.res.find((r) => !(0, regex_1.patternMatches)(r.prog, peer.peg));
    return s.neqs.find((n) => sameScalar(peer, n)) ??
        multsOf(s).find((m) => !isMultiple(peer, m)) ??
        (undefined === pattern ? undefined : 're:' + pattern.src);
}
// Each part of a residual with the call it came from, else the residual's
// site; bounds, excluded values and divisors are keyed by themselves.
function partSites(c) {
    const count = c.count;
    const parts = [...sideBounds(c, true), ...sideBounds(c, false), ...c.neqs, ...c.mults,
        ...c.res.map((r) => 're:' + r.src), ...c.fmts.map((f) => 'fmt:' + f.src),
        ...(null == count ? [] : [count.lo, count.hi, ...count.neqs, ...multsOf(count)]),
        ...(c.uniq ? ['uniq'] : []), ...c.uniqBy.map((f) => 'by:' + f),
        ...c.musts.map(mustKey), ...c.nofs.map((n) => 'nof:' + nofCanon(n)),
        ...c.whens.map((w) => 'when:' + whenCanon(w)),
        ...c.contains.map((k) => 'contains:' + containsCanon(k)),
        ...c.rests.map((r) => 'rest:' + restCanon(r))];
    return parts.filter((p) => undefined !== p).map((p) => [p, c.sites.get(p) ?? new site_1.Site(c)]);
}
function mustKey(m) {
    return 'must:' + m.v.canon + '\u0000' + m.msg.canon;
}
function stateEmpty(s) {
    if (s.clash) {
        return true;
    }
    const d = s.domain;
    // Empty interval, as is a lower bound the order cannot place below an upper.
    for (const lo of sideBounds(s, true)) {
        for (const hi of sideBounds(s, false)) {
            const c = cmpVal(d, hi.v, lo.v);
            if (!orderPlaces(d, lo.v, hi.v) || c < 0 || (0 === c && (lo.open || hi.open))) {
                return true;
            }
        }
    }
    const integral = integralState(s);
    // Integral gap: an integer-narrowed interval containing no whole
    // number is empty (integer & above(1) & below(2)).
    if (integral && null != s.lo && null != s.hi) {
        const lo = (0, numcmp_1.scaledOfNumeric)(s.lo.v);
        const hi = (0, numcmp_1.scaledOfNumeric)(s.hi.v);
        if (!lo.inf && !hi.inf) {
            // Smallest admissible integer above/at the lower bound.
            let n = (0, numcmp_1.scaledFloor)(lo);
            if (!(0, numcmp_1.scaledIsIntegral)(lo) || s.lo.open) {
                n += 1n;
            }
            // Largest admissible integer below/at the upper bound.
            let m = (0, numcmp_1.scaledFloor)(hi);
            if (s.hi.open && (0, numcmp_1.scaledIsIntegral)(hi)) {
                m -= 1n;
            }
            if (m < n) {
                return true;
            }
        }
    }
    if (null != s.kind && null != s.lo && null != s.hi &&
        !s.lo.open && !s.hi.open &&
        0 === cmpVal(d, s.lo.v, s.hi.v)) {
        for (const n of s.neqs) {
            if (leafMarker(n) === s.kind && 0 === (0, numcmp_1.cmpNumeric)(n, s.lo.v)) {
                return true;
            }
        }
    }
    if ('number' === d && (null != s.count || s.uniq ||
        0 < s.uniqBy.length)) {
        return true;
    }
    if ('string' === d && (s.uniq || 0 < s.uniqBy.length)) {
        return true;
    }
    if (typedDomain(d) && (s.uniq || 0 < s.uniqBy.length ||
        (null != s.count && undefined === (0, scalartype_1.scalarType)(d).size))) {
        return true;
    }
    // An empty count residual makes the whole thing empty: no container
    // and no string has a length no integer can take.
    if (null != s.count && stateEmpty(s.count)) {
        return true;
    }
    return false;
}
function countBase() {
    return {
        domain: 'number',
        kind: ScalarKindVal_1.Integer,
        lo: { v: countVal(0), open: false },
        neqs: [],
        res: [],
        musts: [],
        // A COUNT is a number, and a number has no members to be distinct.
        uniq: false,
        uniqBy: [],
    };
}
// A count as a Val, so the count residual can be applied by exactly the
// same membership function as any other numeric residual.
function countVal(n) {
    return new IntegerVal_1.IntegerVal({ peg: n });
}
function meetCount(a, b) {
    return {
        domain: 'number',
        // `a` is always a countBase()-seeded residual, so its kind is
        // always Integer — there is no kindless side to fall back from.
        kind: a.kind,
        lo: tighter('number', a.lo, b.lo, true),
        hi: tighter('number', a.hi, b.hi, false),
        neqs: dedupSorted('number', [...a.neqs, ...b.neqs]),
        mults: dedupMults([...multsOf(a), ...multsOf(b)]),
        res: [],
        musts: [],
        uniq: false,
        uniqBy: [],
        clash: true === a.clash || true === b.clash ||
            (null != a.kind && null != b.kind && a.kind !== b.kind),
    };
}
function countArgState(arg) {
    if (numericLeaf(arg)) {
        return {
            domain: 'number',
            lo: { v: arg, open: false },
            hi: { v: arg, open: false },
            neqs: [], res: [], musts: [], uniq: false, uniqBy: [],
        };
    }
    if (true === arg?.isConstraint) {
        const c = arg;
        // A pattern, a sizing atom or a string bound inside a count is not
        // a count constraint at all, and neither is a broken one.
        if (null != c.invalid || 0 < c.res.length || c.uniq ||
            0 < c.uniqBy.length || null != c.count ||
            'number' !== c.domain) {
            return undefined;
        }
        return {
            domain: 'number',
            kind: c.kind,
            lo: c.lo,
            hi: c.hi,
            neqs: [...c.neqs],
            mults: [...c.mults],
            res: [], musts: [], uniq: false, uniqBy: [],
        };
    }
    if (true === arg?.isScalarKind) {
        const marker = arg.peg;
        if (Number === marker) {
            return {
                domain: 'number', neqs: [], res: [], musts: [],
                uniq: false, uniqBy: [],
            };
        }
        if (ScalarKindVal_1.Integer === marker || ScalarKindVal_1.Float === marker ||
            ScalarKindVal_1.BigInteger === marker || ScalarKindVal_1.BigDecimal === marker) {
            return {
                domain: 'number', kind: marker, neqs: [], res: [], musts: [],
                uniq: false, uniqBy: [],
            };
        }
        return undefined;
    }
    return undefined;
}
function containerSettled(bag) {
    return true === bag.done;
}
// The child kinds `BagVal.gen` will attempt to generate. Anything else
// is residue: dropped when the key is optional, and a bag-level error
// otherwise.
function genable(child) {
    return true === child.isScalar || true === child.isMap ||
        true === child.isList || true === child.isPref ||
        true === child.isRef || true === child.isDisjunct ||
        true === child.isNil ||
        undefined !== (0, BagVal_1.sizingResidue)(child);
}
function emittedMembers(bag, ctx) {
    return emittedEntries(bag, ctx)?.map((e) => e[1]);
}
// The members generation emits, each with its key, a list's as its index.
// A bag marked itself, as a definition read at its own path is, counts all.
function emittedEntries(bag, ctx) {
    const out = [];
    const lifted = bag.mark.type || bag.mark.hide;
    let entries = (0, utility_1.items)(bag.peg);
    if (bag.isMap) {
        entries = entries
            .slice()
            .sort((a, b) => (0, keyorder_1.cmpCodePoint)(String(a[0]), String(b[0])));
    }
    for (const item of entries) {
        const key = item[0];
        const child = item[1];
        if ((!lifted && (child.mark.type || child.mark.hide)) || bag.aliasKeys?.includes('' + key)) {
            continue;
        }
        const optional = bag.optionalKeys.includes('' + key);
        if (!genable(child)) {
            if (optional) {
                continue;
            }
            return undefined;
        }
        const gctx = ctx.clone({ err: [], collect: true });
        const cval = (0, genwrite_1.genPlain)(child, gctx);
        // A required member that fails is a member: its own failure is the
        // finding, so the count does not decide on the members that remain.
        if (undefined === cval && !optional && 0 < gctx.err.length) {
            return undefined;
        }
        if (undefined === cval || (optional && (0, Val_1.empty)(cval))) {
            continue;
        }
        out.push(['' + key, child]);
    }
    return out;
}
function dedupSortedFormats(fmts) {
    const sorted = [...fmts].sort((a, b) => (0, numcmp_1.cmpCodePoints)(a.src, b.src));
    return sorted.filter((f, i) => 0 === i || sorted[i - 1].src !== f.src);
}
function dedupSortedRes(res) {
    const sorted = [...res].sort((a, b) => (0, numcmp_1.cmpCodePoints)(a.src, b.src));
    const out = [];
    for (const r of sorted) {
        if (0 === out.length || out[out.length - 1].src !== r.src) {
            out.push(r);
        }
    }
    return out;
}
class MinConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 'min' }, ctx);
    }
}
exports.MinConstraintVal = MinConstraintVal;
class MaxConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 'max' }, ctx);
    }
}
exports.MaxConstraintVal = MaxConstraintVal;
class AboveConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 'above' }, ctx);
    }
}
exports.AboveConstraintVal = AboveConstraintVal;
class BelowConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 'below' }, ctx);
    }
}
exports.BelowConstraintVal = BelowConstraintVal;
class NeqConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 'neq' }, ctx);
    }
}
exports.NeqConstraintVal = NeqConstraintVal;
class MulofConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 'mulof' }, ctx);
    }
}
exports.MulofConstraintVal = MulofConstraintVal;
class ReConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 're' }, ctx);
    }
}
exports.ReConstraintVal = ReConstraintVal;
class FormatConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 'format' }, ctx);
    }
}
exports.FormatConstraintVal = FormatConstraintVal;
class MustConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 'must' }, ctx);
    }
}
exports.MustConstraintVal = MustConstraintVal;
class NofConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 'nof' }, ctx);
    }
}
exports.NofConstraintVal = NofConstraintVal;
class ContainsConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 'contains' }, ctx);
    }
}
exports.ContainsConstraintVal = ContainsConstraintVal;
class WhenConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 'when' }, ctx);
    }
}
exports.WhenConstraintVal = WhenConstraintVal;
class RestConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 'rest' }, ctx);
    }
}
exports.RestConstraintVal = RestConstraintVal;
class LenConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 'len' }, ctx);
    }
}
exports.LenConstraintVal = LenConstraintVal;
// Which counts from none to every branch a nof atom admits.
function nofCounts(n) {
    return [...n.cs, undefined].map((_c, i) => stateAdmits(n.count, countVal(i)));
}
function pendingNof(pending) {
    const arg = 'nof' === pending?.atom && true === pending.args[0]?.done ?
        countArgState(pending.args[0]) : undefined;
    return undefined === arg ? undefined :
        { count: meetCount(countBase(), arg), cs: canonSorted(pending.args.slice(1)) };
}
class UniqueConstraintVal extends ConstraintVal {
    constructor(spec, ctx) {
        super({ ...spec, atom: 'unique' }, ctx);
    }
} /* node:coverage ignore next 34 */
exports.UniqueConstraintVal = UniqueConstraintVal;
//# sourceMappingURL=ConstraintVal.js.map