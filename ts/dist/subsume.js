"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.newPairs = newPairs;
exports.pathText = pathText;
exports.siteOf = siteOf;
exports.effectiveDefault = effectiveDefault;
exports.subsumeNode = subsumeNode;
exports.subsume = subsume;
/* Copyright (c) 2025 Richard Rodger, MIT License */
const utility_1 = require("./utility");
const engine_1 = require("./engine");
const vet_1 = require("./vet");
const hcanon_1 = require("./hcanon");
const ConstraintVal_1 = require("./val/ConstraintVal");
const ScalarKindVal_1 = require("./val/ScalarKindVal");
const scalartype_1 = require("./scalartype");
const PathVal_1 = require("./val/PathVal");
const StringVal_1 = require("./val/StringVal");
const IntegerVal_1 = require("./val/IntegerVal");
const NumberVal_1 = require("./val/NumberVal");
const BigIntegerVal_1 = require("./val/BigIntegerVal");
const BigDecimalVal_1 = require("./val/BigDecimalVal");
const BooleanVal_1 = require("./val/BooleanVal");
const NullVal_1 = require("./val/NullVal");
const PrefVal_1 = require("./val/PrefVal");
const RecurseVal_1 = require("./val/RecurseVal");
const SuperFuncVal_1 = require("./val/SuperFuncVal");
const CloseFuncVal_1 = require("./val/CloseFuncVal");
const DEFAULT_GENERAL_URL = 'general';
const DEFAULT_SPECIFIC_URL = 'specific';
function newPairs() {
    return {
        frames: [], running: new Map(), settled: new Map(), pending: new Map(),
        unfolding: new Set(), lifts: new Map(),
    };
}
function opaqueNote(g) {
    return 0 < g.musts.length ?
        'an evaluate-only check (must) makes the admitted set opaque' :
        0 < g.nofs.length ?
            'a count of trial schemas (nof) makes the admitted set opaque' :
            0 < g.whens.length ?
                'a conditional over trial schemas (when) makes the admitted set opaque' :
                0 < g.contains.length ?
                    'a count of the members a trial schema admits (contains) makes the ' +
                        'admitted set opaque' :
                    'a check of the members no cover evaluates (rest) makes the admitted set opaque';
}
function pathText(path) {
    return '$' + (0 < path.length ? '.' + path.join('.') : '');
}
function siteOf(v, role, url) {
    return {
        file: url,
        row: v.site.row,
        col: v.site.col,
        len: v.site.len,
        role: role,
        src: v.site.src,
        value: shownText(v),
    };
}
function shownText(v) {
    return true === v.isPendingLink ||
        (true === v.isConjunct && v.peg.some((t) => true === t.isPendingLink))
        ? (0, hcanon_1.hcanon)(v, true) : v.canon;
}
// One finding: general and specific sites (general first — it is the
// contract being weakened or broken), canons as expected/actual.
function record(state, code, path, g, s, message) {
    state.findings.push({
        code,
        class: 'compat',
        severity: 'error',
        path: pathText(path),
        message,
        sites: [
            siteOf(g, 'general', state.generalUrl),
            siteOf(s, 'specific', state.specificUrl),
        ],
        expected: shownText(g),
        actual: shownText(s),
    });
}
function admission(v) {
    return true === v?.isPref ? sealed(v.superpeg) : v;
}
// A list literal standing as an arm, or as a default's value, admits only its own length, as vet reads it.
function memberAdmission(v) {
    return true === v?.isPref ? sealed((0, PrefVal_1.prefInnerPeg)(v)) : sealed(v);
}
function sealed(m) {
    if (true === m?.isList && true !== m.closed && null == m.spread?.cj) {
        return Object.assign(Object.create(Object.getPrototypeOf(m)), m, { closed: true });
    }
    return m;
}
function effectiveDefault(v) {
    if (true === v?.isPref) {
        return (0, PrefVal_1.prefInnerPeg)(v);
    }
    if (true === v?.isDisjunct && Array.isArray(v.peg)) {
        const prefs = v.peg.filter((m) => true === m?.isPref);
        if (0 === prefs.length) {
            return undefined;
        }
        // Generation picks the LOWEST rank (`a:**1|*2` generates 2 —
        // test/spec/edge.tsv), so the effective default does too.
        const minRank = Math.min(...prefs.map((p) => p.rank));
        const top = prefs.filter((p) => p.rank === minRank);
        const first = (0, PrefVal_1.prefInnerPeg)(top[0]);
        for (const p of top.slice(1)) {
            if (!first.same?.((0, PrefVal_1.prefInnerPeg)(p))) {
                return 'indeterminate';
            }
        }
        return first;
    }
    return undefined;
}
// Is this evaluated value concrete enough to serve as a witness — a
// value that certainly IS an instance of the specific side?
function isConcrete(v) {
    if (true === v?.isScalar) {
        return true;
    }
    if ((true === v?.isMap || true === v?.isList) && null != v.peg) {
        const children = Array.isArray(v.peg) ? v.peg : Object.values(v.peg);
        return children.every((c) => isConcrete(c));
    }
    return false;
}
// Unresolved residue makes the relation undecidable at this node:
// references, variables, unreduced conjuncts and functions have no
// admitted set to compare.
function unresolved(v) {
    return true === v?.isRef || true === v?.isVar ||
        true === v?.isConjunct || true === v?.isExpect ||
        (true === v?.isFunc && true !== v?.isConstraint);
}
const NO_WITNESS = 'no failing case is found, and no rule decides the pair';
const PROBE_TEXT = ['', 'a', '0', ' ', '~', '\u0000', 'A', 'z', 'abc',
    'a@b.co', '2020-01-01', '00:00:00Z', '2020-01-01T00:00:00Z', 'P1D', 'a.b',
    '1.2.3.4', '::1', 'http://a.b', '00000000-0000-0000-0000-000000000000', '/a'];
const PROBE_PATHS = ['.x', '$.x', '..x', '.a', '.z'];
const PROBE_NUMBERS = [0, 1, -1, 2, 0.5, -0.5, 1.5];
// A no names a value the specific side admits and the general side
// refuses (sketch/DEFINITION.0.md, §7), and without one is undecided.
function refute(state, path, g, s, message) {
    if (listWitness(g, s) ||
        probes(g, s).some((c) => 'yes' === trialSubsume(state, path, s, c) &&
            'no' === trialSubsume(state, path, g, c))) {
        record(state, 'compat_narrowed', path, g, s, message);
        return 'no';
    }
    record(state, 'sub_no_witness', path, g, s, NO_WITNESS);
    return 'undecided';
}
// The empty list, or a pair only the general side's uniqueness refuses.
function listWitness(g, s) {
    if (!sizesOnly(s)) {
        return false;
    }
    if ((0, ConstraintVal_1.constraintAdmitsSize)(s, 0) && refusesEmptyList(g)) {
        return true;
    }
    return true === g?.isConstraint && (0, ConstraintVal_1.constraintAdmitsSize)(s, 2) &&
        ((true === g.uniq && true !== s.uniq && 0 === s.uniqBy.length) ||
            g.uniqBy.some((k) => !s.uniqBy.includes(k)));
}
function sizesOnly(v) {
    return true === v?.isConstraint && null == v.domain && true !== v.pathKind &&
        0 === v.musts.length + v.nofs.length + v.whens.length + v.contains.length +
            v.rests.length;
}
// Kinds, formats, and either residual's ends, divisors and patterns.
function probes(g, s) {
    const text = [...PROBE_TEXT];
    const nums = [...PROBE_NUMBERS];
    const typed = [];
    const ends = [];
    const rs = [g, s].filter((v) => true === v?.isConstraint);
    for (const r of rs) {
        for (const v of [...(0, ConstraintVal_1.sideBounds)(r, true), ...(0, ConstraintVal_1.sideBounds)(r, false)].map((b) => b.v)
            .concat(r.neqs)) {
            if (true === v.isTyped) {
                typed.push(v);
            }
            else if ('string' === typeof v.peg) {
                text.push(v.peg, v.peg + 'a');
            }
            else {
                ends.push(Number(String(v.peg)));
            }
        }
        for (const re of r.res) {
            text.push(sampleOf(re.src));
        }
    }
    for (const n of ends) {
        nums.push(n, n - 1, n + 1, n - 0.5, n + 0.5);
    }
    for (const m of rs.flatMap((r) => r.mults.map((d) => Number(String(d.peg))))) {
        nums.push(m, -m, 3 * m, ...ends.flatMap((e) => [Math.ceil(e / m) * m, Math.ceil(e / m) * m + m]));
    }
    const out = [...new Set(text)].map((t) => new StringVal_1.StringVal({ peg: t }));
    out.push(...typed);
    out.push(...PROBE_PATHS.map((p) => new PathVal_1.PathVal({ peg: p })));
    for (const n of new Set(nums.filter((n) => Number.isFinite(n)))) {
        if (Number.isSafeInteger(n)) {
            out.push(new IntegerVal_1.IntegerVal({ peg: n }), new BigIntegerVal_1.BigIntegerVal({ peg: BigInt(n) }));
        }
        out.push(new NumberVal_1.NumberVal({ peg: n }));
        if (!/e/.test(String(n))) {
            out.push(new BigDecimalVal_1.BigDecimalVal({ peg: String(n) }));
        }
    }
    out.push(new BooleanVal_1.BooleanVal({ peg: true }), new BooleanVal_1.BooleanVal({ peg: false }), new NullVal_1.NullVal({ peg: null }));
    return out;
}
// A string a simple pattern matches: its first alternative, a class as
// its first member, no quantifier, group or anchor.
function sampleOf(src) {
    return src.replace(/^\^|\$$/g, '').split('|')[0].replace(/\[\^[^\]]*\]|\[\\?(.)[^\]]*\]|\\([dws])|\\(.)|\{[^}]*\}|\(\?:|[()*+?]|(\.)/g, (_m, first, named, lit, dot) => first ?? (null != named ? { d: '0', w: 'a', s: ' ' }[named] :
        lit ?? (null != dot ? 'a' : '')));
}
function refusesEmptyList(g) {
    return true !== g?.isConstraint || null != g.domain || true === g.pathKind ||
        (sizesOnly(g) && !(0, ConstraintVal_1.constraintAdmitsSize)(g, 0));
}
// Below `string` where it refuses "" and every path, each spelled from
// `$` or `.`: a lower end starting after `.` refuses them all.
function insideString(s) {
    const lo = s.lo?.v?.peg;
    return (true === s.nonEmpty && true !== s.emptyOk) ||
        (false === (0, ConstraintVal_1.constraintAdmitsScalar)(s, new StringVal_1.StringVal({ peg: '' })) &&
            'string' === typeof lo && 0x2e < (lo.codePointAt(0) ?? 0));
}
// No path passes: it met `string`, or its ends exclude spellings from `$` or `.`.
function refusesPaths(s) {
    const lo = s.lo?.v?.peg;
    const hi = s.hi?.v?.peg;
    return true === s.nonEmpty ||
        ('string' === typeof lo && 0x2e < (lo.codePointAt(0) ?? 0)) ||
        ('string' === typeof hi && (true === s.hi.open ? hi <= '$' : hi < '$'));
}
// Above `string` where nothing refuses a string it admits: no end but a
// lower one at "", and no pattern, format, size, leaf or check.
function aboveString(g, strict) {
    const lo = g.lo;
    return (null == g.domain || 'string' === g.domain) && null == g.kind &&
        true !== g.pathKind && null == g.hi && null == g.count && true !== g.uniq &&
        0 === g.uniqBy.length + g.res.length + g.fmts.length + g.musts.length +
            g.nofs.length + g.whens.length + g.contains.length + g.rests.length &&
        (null == lo || ('' === lo.v.peg && (strict || true !== lo.open))) &&
        (strict || !(true === g.nonEmpty && true !== g.emptyOk)) &&
        g.neqs.every((n) => true !== n.isString || (strict && '' === n.peg));
}
function subsumeNode(state, path, g0, s0) {
    const g = admission(g0);
    const s = admission(s0);
    // Marks change the OUTPUT shape, not the admitted set: only the `gen`
    // profile reports them, and only when they differ on corresponding
    // nodes.
    const gMark = (state.gRec ?? g)?.mark;
    const sMark = (state.sRec ?? s)?.mark;
    if ('gen' === state.profile && true !== state.distributing &&
        (!!gMark?.type !== !!sMark?.type || !!gMark?.hide !== !!sMark?.hide)) {
        const shown = (m) => `{"type":${!!m?.type},"hide":${!!m?.hide}}`;
        record(state, 'compat_marks_changed', path, g, s, 'marks differ: general ' + shown(gMark) + ', specific ' + shown(sMark));
        return 'no';
    }
    if (true === g?.isTop) {
        return 'yes';
    }
    // A nil admits nothing (a forbidden key, a closed spread), so
    // every value subsumes one, and one subsumes no other value.
    if (true === s?.isNil) {
        return 'yes';
    }
    if (true === g?.isNil) {
        record(state, 'compat_narrowed', path, g, s, 'the general value admits nothing');
        return 'no';
    }
    if (true === g?.isRecurse || true === s?.isRecurse) {
        const out = subsumeRecursion(state, path, g0, s0, g, s);
        if (undefined !== out) {
            return out;
        }
    }
    if (unresolved(g) || unresolved(s)) {
        if ((0, hcanon_1.hcanon)(g, true) === (0, hcanon_1.hcanon)(s, true)) {
            return 'yes';
        }
        record(state, 'sub_unresolved', path, g, s, 'unresolved residue: the admitted set is not comparable');
        return 'undecided';
    }
    if (true === s?.isDisjunct) {
        if (identical(g, s)) {
            return 'yes';
        }
        let out = 'yes';
        for (const raw of s.peg) {
            const member = memberAdmission(raw);
            const trial = trialSubsume(state, path, g, member);
            if ('yes' !== trial) {
                if (isConcrete(admission(member))) {
                    record(state, 'compat_narrowed', path, g, member, 'a specific alternative is not admitted by the general value');
                    return 'no';
                }
                record(state, 'sub_disjunct_distribution', path, g, member, 'a specific alternative is not admitted member-wise, and no' +
                    ' concrete counterexample settles the distribution case');
                out = 'undecided';
            }
        }
        return out;
    }
    if (true === g?.isDisjunct) {
        for (const raw of g.peg) {
            if ('yes' === trialSubsume(state, path, memberAdmission(raw), s)) {
                return 'yes';
            }
        }
        if (isConcrete(s)) {
            record(state, 'compat_narrowed', path, g, s, 'no general alternative admits the specific value');
            return 'no';
        }
        record(state, 'sub_disjunct_distribution', path, g, s, 'no general alternative admits the specific value member-wise,' +
            ' and no concrete counterexample settles the distribution case');
        return 'undecided';
    }
    // Scalar kinds: a kind subsumes its scalars, narrower kinds, and the
    // constraint residuals of its domain.
    if (true === g?.isScalarKind) {
        // A plain `string` refuses the "" that `string & empty()` admits.
        const strict = String === g.peg && true !== g.emptyOk;
        if (true === s?.isScalarKind) {
            if ((g.peg === s.peg || (0, ScalarKindVal_1.kindSubsumes)(g.peg, s.peg)) &&
                !(strict && true === s.emptyOk)) {
                return 'yes';
            }
            record(state, 'compat_narrowed', path, g, s, 'the general kind does not admit the specific kind');
            return 'no';
        }
        if (true === s?.isScalar) {
            const leaf = s.superior?.();
            if (true === leaf?.isScalarKind &&
                (g.peg === leaf.peg || (0, ScalarKindVal_1.kindSubsumes)(g.peg, leaf.peg)) &&
                !(strict && true === leaf.emptyOk)) {
                return 'yes';
            }
            record(state, 'compat_narrowed', path, g, s, 'the general kind does not admit the specific scalar');
            return 'no';
        }
        if (true === s?.isConstraint) {
            const dom = s.domain;
            const skind = s.kind;
            if ('number' === dom &&
                (Number === g.peg ||
                    (null != skind && (0, ScalarKindVal_1.kindSubsumes)(g.peg, skind)))) {
                return 'yes';
            }
            if ('string' === dom && String === g.peg && true !== s.pathKind &&
                (strict ? insideString(s) : refusesPaths(s))) {
                return 'yes';
            }
            if (ScalarKindVal_1.Path === g.peg && true === s.pathKind) {
                return 'yes';
            }
            if (null != dom && g.peg === (0, scalartype_1.scalarType)(dom)) {
                return 'yes';
            }
            return refute(state, path, g, s, 'the general kind does not cover the specific residual');
        }
        record(state, 'compat_narrowed', path, g, s, 'the general kind admits no such value');
        return 'no';
    }
    // Container kinds (sketch/PATHS.0.md): `map` subsumes every
    // map and itself, `list` every list. The unit literals (`{}`,
    // `[]`) already subsume through the container rules; only the kind
    // former needs an arm.
    if (true === g?.isContainerKind) {
        const ga = g;
        const sa = s;
        if ((true === ga.isMapKind && (true === sa?.isMap || true === sa?.isMapKind))
            || (true === ga.isListKind && (true === sa?.isList || true === sa?.isListKind))) {
            return 'yes';
        }
        record(state, 'compat_narrowed', path, g, s, 'the general container kind admits no such value');
        return 'no';
    }
    if (true === g?.isConstraint) {
        if (true === s?.isConstraint) {
            const r = (0, ConstraintVal_1.constraintSubsumesConstraint)(g, s);
            if (true === r) {
                return 'yes';
            }
            if ('undecided' === r) {
                if (identical(g, s)) {
                    return 'yes';
                }
                record(state, 'sub_evaluate_only', path, g, s, opaqueNote(g));
                return 'undecided';
            }
            return refute(state, path, g, s, 'the general residual does not contain the specific residual');
        }
        if (true === s?.isScalar) {
            // A held path value's addresses are those its residual admits under it.
            if (undefined !== s.heldBy) {
                record(state, 'sub_no_witness', path, g, s, NO_WITNESS);
                return 'undecided';
            }
            const r = (0, ConstraintVal_1.constraintAdmitsScalar)(g, s);
            if (true === r) {
                return 'yes';
            }
            if ('undecided' === r) {
                record(state, 'sub_evaluate_only', path, g, s, opaqueNote(g));
                return 'undecided';
            }
            record(state, 'compat_narrowed', path, g, s, 'the general residual does not admit the specific scalar');
            return 'no';
        }
        const why = 'the general residual constrains a domain the specific value is not in';
        if (true === s?.isScalarKind) {
            if ((0, ConstraintVal_1.constraintSubsumesKind)(g, s.peg) ||
                (String === s.peg && aboveString(g, true !== s.emptyOk))) {
                return 'yes';
            }
            return refute(state, path, g, s, why);
        }
        // A domain holds no container, so any instance fails the residual.
        if (null != g.domain || true === g.pathKind) {
            record(state, 'compat_narrowed', path, g, s, why);
            return 'no';
        }
        record(state, 'sub_no_witness', path, g, s, NO_WITNESS);
        return 'undecided';
    }
    // Concrete scalars subsume only themselves (identity compares kind
    // as well as value) -- except paths, whose meet is the prefix rule:
    // a prefix admits every extension of itself, so it
    // subsumes one, exactly as the meet answers the longer.
    if (true === g?.isScalar) {
        const ps = true === g.isPath && true === s?.isPath ? s : undefined;
        if (undefined !== ps && undefined === g.heldBy && (0, PathVal_1.prefixMeet)(g.peg, ps.peg) === ps.peg) {
            return 'yes';
        }
        if (true === s?.isScalar && true === g.same?.(s)) {
            return 'yes';
        }
        if (undefined !== ps && (undefined !== g.heldBy || undefined !== ps.heldBy)) {
            record(state, 'sub_no_witness', path, g, s, NO_WITNESS);
            return 'undecided';
        }
        record(state, 'compat_narrowed', path, g, s, 'a concrete value subsumes only itself');
        return 'no';
    }
    // Maps.
    if (true === g?.isMap) {
        if (true === s?.isMapKind) {
            const keys = fieldKeys(g);
            return overKind(state, path, g, s, true === g.closed || keys.some((k) => !g.optionalKeys.includes(k)), keys.map((k) => [k, g.peg[k]]), 'the general map refuses a map the specific kind admits');
        }
        if (true !== s?.isMap) {
            record(state, 'compat_narrowed', path, g, s, 'the general value is a map and the specific value is not');
            return 'no';
        }
        // A DECLARATION IS NOT A FIELD: an alias key is erased before the
        // document exists, so neither side compares one.
        return assume(state, g0, s0, () => subsumeBag(state, path, g, s, fieldKeys(g), fieldKeys(s), (v, k) => v.peg[k]));
    }
    // Lists: element-wise by position; the same required/optional shape
    // as maps, with positions as keys.
    if (true === g?.isList) {
        if (true === s?.isListKind) {
            return overKind(state, path, g, s, 0 < g.peg.length || (true === g.closed && null == g.spread?.cj), [], 'the general list refuses a list the specific kind admits');
        }
        if (true !== s?.isList) {
            record(state, 'compat_narrowed', path, g, s, 'the general value is a list and the specific value is not');
            return 'no';
        }
        const gk = g.peg.map((_, i) => '' + i);
        const sk = s.peg.map((_, i) => '' + i);
        return assume(state, g0, s0, () => subsumeBag(state, path, g, s, gk, sk, (v, k) => v.peg[Number(k)]));
    }
    if (true !== g?.isNil && true !== s?.isNil && (0, hcanon_1.hcanon)(g, true) === (0, hcanon_1.hcanon)(s, true)) {
        return 'yes';
    }
    record(state, 'sub_unresolved', path, g, s, 'no subsumption rule covers this pair of value formers');
    return 'undecided';
}
// Each outright refusal has a failing case the kind admits: `{}`, `[]`,
// a fresh key past a map's seal, even under a spread, and `[1]` past a
// list's seal with no spread. Members and the spread are held to `any`.
function overKind(state, path, g, s, refused, members, message) {
    if (refused) {
        record(state, 'compat_narrowed', path, g, s, message);
        return 'no';
    }
    let out = 'yes';
    for (const [k, v] of [...members, ['&', g.spread?.cj]]) {
        const r = null == v ? 'yes' : subsumeNode(state, [...path, k], v, topLike());
        if ('no' === r || ('undecided' === r && 'no' !== out)) {
            out = r;
        }
    }
    return out;
}
// A recursion is the definition it names, unfolded against its own
// document (sketch/RECURSION.0.md, P3). The alias-cycle rule refuses one
// met again before a bag, so the guard below ends only a stray walk.
function subsumeRecursion(state, path, g0, s0, g, s) {
    const key = g0?.id + ' ' + s0?.id;
    const unfolding = state.pairs.unfolding;
    if (unfolding.has(key)) {
        return undefined;
    }
    const gr = true === g?.isRecurse ? g : undefined;
    const sr = true === s?.isRecurse ? s : undefined;
    const gb = undefined === gr ? g0 : unfold(state, true, gr);
    const sb = undefined === sr ? s0 : unfold(state, false, sr);
    if (undefined === gb || undefined === sb) {
        record(state, 'sub_unresolved', path, g, s, 'a recursion whose definition its document does not hold');
        return 'undecided';
    }
    unfolding.add(key);
    const out = subsumeNode({ ...state, gRec: state.gRec ?? gr, sRec: state.sRec ?? sr }, path, gb, sb);
    unfolding.delete(key);
    return out;
}
// Values of one hash form are one value (use-cases/BUGS.md 64), unless a
// recursion inside names a definition its own document holds.
function identical(g, s) {
    const h = (0, hcanon_1.hcanon)(g, true);
    return h === (0, hcanon_1.hcanon)(s, true) && !/\$\.|%|[:*|&(,[]\./.test(h);
}
const sideOf = (state, general) => general ?
    { root: state.groot, ctx: state.gctx, sealed: state.sealed } :
    { root: state.sroot, ctx: state.sctx, sealed: state.sealed };
// A template sealed as it arrives is what it names, sealed as a member is (ruling 119), and a
// recursive name is left open as the engine leaves it. One that names no definition stays the seal
// over its term, which is compared as written.
function named(side, v) {
    if (true === v?.arrives) {
        const inner = v.peg[0];
        const def = named(side, inner);
        if (def === inner) {
            return (0, CloseFuncVal_1.mayBag)(inner) ? v : inner;
        }
        if ((0, RecurseVal_1.containsRecurseOf)(def, inner.peg, side.root, inner.template)) {
            return def;
        }
        if (!side.sealed.has(def)) {
            side.sealed.set(def, (0, CloseFuncVal_1.arrived)(side.ctx, def));
        }
        return side.sealed.get(def);
    }
    return true === v?.isRef && undefined !== v.aliasKey ?
        ((0, RecurseVal_1.walkTarget)(side.root, [v.aliasKey]) ?? v) : v;
}
// A name in a template is followed to its definition as written.
function placeBound(root, v, seen = new Set()) {
    if (true !== v?.isVal || true !== v.isPathDependent) {
        return false;
    }
    if (true === v.isRef && undefined !== v.aliasKey) {
        if (seen.has(v.aliasKey)) {
            return false;
        }
        seen.add(v.aliasKey);
        const d = v.expansion ?? (0, RecurseVal_1.walkTarget)(root, [v.aliasKey]);
        return undefined === d || placeBound(root, d, seen);
    }
    if (true === v.isRef || true === v.isKeyFunc || true === v.isPathFunc ||
        true === v.isMoveFunc || true === v.isSuperFunc) {
        return true;
    }
    const peg = v.peg;
    const kids = Array.isArray(peg) ? peg :
        null != peg && 'object' === typeof peg ? Object.values(peg) : [];
    return kids.some((c) => placeBound(root, c, seen)) ||
        placeBound(root, v.spread?.cj, seen);
}
// A recursion's definition in its own document, or the value itself.
function unfold(state, general, v) {
    if (true !== v?.isRecurse) {
        return v;
    }
    const { root, ctx } = sideOf(state, general);
    const lifts = state.pairs.lifts;
    let body = v.definition(root);
    if (undefined !== body && 0 < v.calls.length) {
        const key = general + v.key;
        lifts.has(key) || lifts.set(key, (0, RecurseVal_1.underCalls)(v, body.clone(ctx, { dup: true, path: body.path })));
        body = lifts.get(key);
    }
    for (let n = 0; undefined !== body && n < v.lifted; n++) {
        if (!lifts.has(body)) {
            lifts.set(body, (0, SuperFuncVal_1.superOf)(ctx, body, (ref) => (0, RecurseVal_1.recursionAt)(root, ref)?.lift(ctx)));
        }
        body = lifts.get(body);
    }
    return body;
}
// A pair of bags already under comparison is assumed to subsume, so a
// recursion ends on the first pair it meets again (Amadio and Cardelli),
// and each pair is compared once (Tarjan's lowlink keeps a yes that
// assumed a pair still running from settling before that pair does).
function assume(state, g0, s0, compare) {
    const p = state.pairs;
    const key = g0.id + ' ' + s0.id + ' ' +
        ('gen' === state.profile ? JSON.stringify([state.gRec?.mark, state.sRec?.mark]) : '');
    const settled = p.settled.get(key);
    if (undefined !== settled) {
        return settled;
    }
    const low = p.running.get(key) ?? p.pending.get(key);
    if (undefined !== low) {
        const top = p.frames[p.frames.length - 1];
        top.low = Math.min(top.low, low);
        return 'yes';
    }
    const frame = { depth: p.frames.length, low: p.frames.length, held: [] };
    const unfolding = p.unfolding;
    p.frames.push(frame);
    p.running.set(key, frame.depth);
    p.unfolding = new Set();
    const out = compare();
    p.unfolding = unfolding;
    p.frames.pop();
    p.running.delete(key);
    settle(state, key, frame, out);
    return out;
}
function settle(state, key, frame, out) {
    const p = state.pairs;
    const parent = p.frames[p.frames.length - 1];
    const main = true !== state.distributing;
    if (main && 'yes' === out && frame.low < frame.depth) {
        p.pending.set(key, frame.low);
        parent.held.push(key, ...frame.held);
    }
    else {
        for (const k of frame.held) {
            p.pending.delete(k);
            if (main && 'yes' === out) {
                p.settled.set(k, out);
            }
        }
        if (main) {
            p.settled.set(key, out);
        }
    }
    if (undefined !== parent) {
        parent.low = Math.min(parent.low, frame.low);
    }
}
// Maps and lists share one shape: required keys of the general side
// must be required in the specific side and subsume; optional keys
// compare when present; closedness bounds the specific key set; spread
// templates govern the specific side's surplus.
function fieldKeys(v) {
    return Object.keys(v.peg).filter((k) => !v.aliasKeys.includes(k));
}
function subsumeBag(state, path, g, s, gKeys, sKeys, child) {
    let out = 'yes';
    const worse = (r) => {
        if ('no' === r || ('undecided' === r && 'no' !== out)) {
            out = 'no' === r ? 'no' : 'undecided';
        }
    };
    // Always arrays on an evaluated bag (BagVal initialises them).
    const gOptional = g.optionalKeys;
    const sOptional = s.optionalKeys;
    for (const k of gKeys) {
        const gChild = child(g, k);
        const has = sKeys.includes(k);
        const optional = gOptional.includes(k);
        if (!has) {
            // An open specific side admits a value at the key, its template's
            // or any, which the general side's optional key must admit.
            if (optional && true !== s.closed) {
                const st = named(sideOf(state, false), s.spread?.cj);
                worse(placeBound(state.sroot, s.spread?.cj) ?
                    unsettledSpread(state, [...path, k], gChild, s.spread.cj) :
                    subsumeNode(state, [...path, k], gChild, st ?? topLike()));
            }
            if (optional) {
                continue;
            }
            record(state, 'compat_required_added', [...path, k], gChild, s, 'the general value requires this key; the specific value admits' +
                ' instances without it');
            worse('no');
            continue;
        }
        if (!optional && sOptional.includes(k)) {
            record(state, 'compat_required_added', [...path, k], gChild, child(s, k), 'the general value requires this key; the specific value makes' +
                ' it optional, so instances without it are admitted');
            worse('no');
            continue;
        }
        worse(subsumeNode(state, [...path, k], gChild, child(s, k)));
    }
    // Closedness: a closed general bag admits only key sets it declares,
    // so the specific side must be closed and inside it.
    if (bound(g)) {
        if (!bound(s)) {
            record(state, 'compat_narrowed', path, g, s, 'the general value is closed; the open specific value admits' +
                ' surplus keys');
            worse('no');
        }
        else {
            for (const k of sKeys) {
                if (!gKeys.includes(k)) {
                    record(state, 'compat_narrowed', [...path, k], g, child(s, k), 'the closed general value does not declare this key');
                    worse('no');
                }
            }
        }
    }
    const gw = g.spread?.cj;
    const sw = s.spread?.cj;
    const gcj = named(sideOf(state, true), gw);
    const scj = named(sideOf(state, false), sw);
    if (null != gcj || null != scj) {
        const sameTemplate = null != gw && null != sw && (0, hcanon_1.hcanon)(gw, true) === (0, hcanon_1.hcanon)(sw, true);
        if (!sameTemplate &&
            (placeBound(state.groot, gw) || placeBound(state.sroot, sw))) {
            record(state, 'sub_path_dependent_spread', path, gw ?? g, sw ?? s, 'a path-dependent spread template cannot be compared structurally');
            worse('undecided');
        }
        else if (null != gcj) {
            // The general template governs the specific side's surplus keys
            // and its template.
            for (const k of sKeys) {
                if (!gKeys.includes(k)) {
                    worse(subsumeNode(state, [...path, k], gcj, child(s, k)));
                }
            }
            // A sealed specific side with no template has no member beyond the
            // ones the loop above holds to the general template.
            if (true !== s.closed || null != scj) {
                worse(subsumeNode(state, [...path, '&'], gcj, scj ?? topLike()));
            }
        }
        // A specific-only template narrows the specific side; nothing for
        // the (unconstrained) general side to refuse.
    }
    return out;
}
// A seal bounds a map's keys, and a list's length only where it has no spread.
function bound(v) {
    return true === v.closed && (true !== v.isList || null == v.spread?.cj);
}
function unsettledSpread(state, path, g, scj) {
    record(state, 'sub_path_dependent_spread', path, g, scj, 'a path-dependent spread template cannot be compared structurally');
    return 'undecided';
}
// A stand-in TOP for "the specific side leaves this unconstrained".
let topVal;
function topLike() {
    if (null == topVal) {
        topVal = {
            isTop: true, canon: 'any',
            site: { row: -1, col: -1, len: -1, src: '' },
        };
    }
    return topVal;
}
function trialSubsume(state, path, g, s) {
    const trial = { ...state, findings: [], distributing: true };
    return subsumeNode(trial, path, g, s);
}
function subsumeDefaults(state, path, g, s) {
    const sd = effectiveDefault(s);
    if (undefined === sd) {
        return 'yes';
    }
    const gd = effectiveDefault(g);
    if ('indeterminate' === sd || 'indeterminate' === gd) {
        record(state, 'sub_default_indeterminate', path, g, s, 'equal-rank preferences disagree, so the effective default is' +
            ' not a single value');
        return 'undecided';
    }
    if (undefined === gd || true !== gd.same?.(sd)) {
        record(state, 'compat_default_changed', path, g, s, 'the effective default changed: previously generable documents' +
            ' materialise differently or become incomplete');
        return 'no';
    }
    return 'yes';
}
// Walk both trees for default agreement wherever the specific side has one: at the node
// itself and inside every corresponding bag child, each pair of bags walked once.
function subsumeDefaultsWalk(state, path, g0, s0, seen) {
    const g = unfold(state, true, g0);
    const s = unfold(state, false, s0);
    let out = subsumeDefaults(state, path, g, s);
    const bags = (true === g?.isMap && true === s?.isMap) || (true === g?.isList && true === s?.isList);
    const pair = g?.id + ' ' + s?.id;
    if (bags && !seen.has(pair)) {
        seen.add(pair);
        for (const k of Object.keys(s.peg)) {
            if (null != g.peg[k]) {
                const r = subsumeDefaultsWalk(state, [...path, k], g.peg[k], s.peg[k], seen);
                if ('no' === r || ('undecided' === r && 'no' !== out)) {
                    out = 'no' === r ? 'no' : 'undecided';
                }
            }
        }
    }
    return out;
}
function subsume(generalSrc, specificSrc, opts) {
    const options = opts ?? {};
    const profile = options.profile ?? 'defaults';
    const state = {
        profile,
        findings: [],
        generalUrl: options.generalUrl ?? DEFAULT_GENERAL_URL,
        specificUrl: options.specificUrl ?? DEFAULT_SPECIFIC_URL,
        pairs: newPairs(),
        sealed: new Map(),
    };
    const load = (src, general, path) => {
        const aontu = (0, engine_1.sharedEngine)((0, utility_1.includeOpts)(options));
        const ctx = aontu.ctx({ collect: true });
        const v = aontu.unify(src, null == path ? undefined : { path }, ctx);
        if (0 < ctx.err.length || true === v?.isNil) {
            return undefined;
        }
        state[general ? 'gctx' : 'sctx'] = ctx;
        return v;
    };
    let g = load(generalSrc, true, options.generalPath);
    let s = load(specificSrc, false, options.specificPath);
    if (null == g || null == s) {
        return { verdict: 'error', findings: [] };
    }
    state.groot = g;
    state.sroot = s;
    if (null != options.at) {
        g = (0, vet_1.anchorAt)(g, options.at);
        s = (0, vet_1.anchorAt)(s, options.at);
        if (null == g || null == s) {
            return { verdict: 'error', findings: [] };
        }
    }
    let out = subsumeNode(state, [], g, s);
    if ('values' !== profile) {
        const d = subsumeDefaultsWalk(state, [], g, s, new Set());
        if ('no' === d || ('undecided' === d && 'no' !== out)) {
            out = 'no' === d ? 'no' : 'undecided';
        }
    }
    const verdict = 'no' === out ? 'does_not_subsume' :
        'undecided' === out ? 'undecided' : 'subsumes';
    return { verdict, findings: state.findings };
}
//# sourceMappingURL=subsume.js.map