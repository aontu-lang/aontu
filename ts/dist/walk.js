"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.walkVals = walkVals;
exports.settledTrials = settledTrials;
exports.trialSchemas = trialSchemas;
exports.holdsRecurse = holdsRecurse;
exports.collectNils = collectNils;
exports.parseNilIn = parseNilIn;
exports.elisionsIn = elisionsIn;
exports.nilWithin = nilWithin;
exports.refusedIn = refusedIn;
exports.unreached = unreached;
exports.landElisions = landElisions;
exports.eachPart = eachPart;
exports.holdsReference = holdsReference;
const keyorder_1 = require("./keyorder");
const aliasname_1 = require("./aliasname");
function walkVals(v, visit, seen) {
    if (null == v || 'object' !== typeof v || true !== v.isVal) {
        return;
    }
    if (seen.has(v)) {
        return;
    }
    seen.add(v);
    if (!visit(v)) {
        return;
    }
    // A settled check asks no more of the arguments it was built of.
    const peg = true === v.isConstraint && null == v.pending ? undefined : v.peg;
    if (Array.isArray(peg)) {
        for (const c of peg) {
            walkVals(c, visit, seen);
        }
    }
    else if (true === peg?.isVal) {
        walkVals(peg, visit, seen);
    }
    else if (null != peg && 'object' === typeof peg) {
        for (const k in peg) {
            walkVals(peg[k], visit, seen);
        }
    }
    const spread = v.spread?.cj;
    if (spread) {
        walkVals(spread, visit, seen);
    }
    walkVals(v.superpeg, visit, seen);
    for (const must of (v.musts ?? [])) {
        walkVals(must?.v, visit, seen);
    }
    for (const c of settledTrials(v)) {
        walkVals(c, visit, seen);
    }
    walkVals(v.primary, visit, seen);
    walkVals(v.secondary, visit, seen);
}
function settledTrials(v) {
    return [
        ...(v.nofs ?? []).flatMap((n) => n.cs),
        ...(v.whens ?? []).flatMap((w) => undefined === w.e ? [w.c, w.t] : [w.c, w.t, w.e]),
        ...(v.contains ?? []).map((k) => k.c),
        ...(v.rests ?? []).flatMap((r) => [r.t, ...r.covers]),
    ];
}
function trialSchemas(v) {
    const atom = v.pending?.atom;
    return 'nof' === atom ? v.pending.args.slice(1) :
        'when' === atom || 'rest' === atom ? v.pending.args :
            'contains' === atom ? v.pending.args.slice(0, 1) : settledTrials(v);
}
// A template's path is read at its members, so what it holds may still be a recursion.
function holdsRecurse(v) {
    let found = false;
    walkVals(v, (e) => !(found ||= true === e.isRecurse || holdsReference(e.spread?.cj)), new Set());
    return found;
}
function collectNils(root, seen) {
    const out = [];
    const walked = new Set();
    walkVals(root, (v) => {
        if (true === v.isNil) {
            out.push(v);
            seen.add(v);
            return false;
        }
        // A spread template is not an instance value: generation never emits
        // it, and each child it applies to carries its own copy.
        if (null != v.spread?.cj) {
            walked.add(v.spread.cj);
        }
        // A trial schema is no instance value, and a nil one admits nothing.
        for (const c of trialSchemas(v)) {
            walked.add(c);
        }
        // A built constraint reads its own arguments: walk what its musts check, as Go does.
        if (true === v.isConstraint && null == v.pending && Array.isArray(v.peg)) {
            const checked = new Set((v.musts ?? []).map((m) => m.v));
            v.peg.filter((a) => !checked.has(a)).forEach((a) => walked.add(a));
        }
        // A standing preference's override space only says what may still
        // replace it, so an empty one is no finding.
        if (true === v.isPref && null != v.superpeg) {
            walked.add(v.superpeg);
        }
        // A pending match's arms are what it returns where one is chosen, and
        // a nil arm is a choice, not yet a value.
        if (true === v.isMatchFunc) {
            v.peg.slice(1).forEach((arm) => walked.add(arm));
        }
        // A written `nil` under an optional key nobody supplied is no finding.
        if (true === v.isMap) {
            for (const k of v.optionalKeys) {
                if (true === v.peg[k]?.isNil && 'literal_nil' === v.peg[k].why) {
                    walked.add(v.peg[k]);
                }
            }
        }
        return true;
    }, walked);
    return out;
}
// The parse refusal vet would report inside v, the least by path where
// there are several, so both ports raise the same one.
function parseNilIn(v) {
    let first = undefined;
    for (const n of collectNils(v, new Set())) {
        if ('parse' === n.class && (undefined === first ||
            (0, keyorder_1.cmpCodePoint)(n.path.join('\u0000'), first.path.join('\u0000')) < 0)) {
            first = n;
        }
    }
    return first;
}
// The elided values a declaration wrote, read as vet reads a schema:
// through its maps and lists, in key order.
function elisionsIn(v, key) {
    if (true === v?.isNil) {
        return 'elided_value' === v.why && key === v.declaredAt ? [v] : [];
    }
    const members = true === v?.isMap ?
        Object.keys(v.peg).sort(keyorder_1.cmpCodePoint).map((k) => v.peg[k]) :
        true === v?.isList ? v.peg : [];
    return members.flatMap((m) => elisionsIn(m, key));
}
// Under a declaration, an elision counts only where that declaration wrote it.
function nilWithin(v, decl) {
    if (true === v?.isNil) {
        return 'literal_nil' === v.why ||
            ('elided_value' === v.why && undefined !== decl && decl !== v.declaredAt) ?
            undefined : v;
    }
    const members = true === v?.isMap ?
        Object.keys(v.peg).sort(keyorder_1.cmpCodePoint).map((k) => [v.peg[k], true === v.aliasKeys?.includes(k) ? k : decl]) :
        true === v?.isList ? v.peg.map((m) => [m, decl]) : [];
    for (const [m, d] of members) {
        const held = nilWithin(m, d);
        if (undefined !== held) {
            return held;
        }
    }
    return undefined;
}
// Every value the parser refused, at the path it is written at, and of several
// the least: a template's members stand under `&`, a call's arguments where
// the call does. The walk keeps its own stack, as a document may nest deeper
// than the host's.
function refusedIn(root) {
    let least = undefined;
    const seen = new Set();
    const stack = [[root, []]];
    while (0 < stack.length) {
        const [v, path] = stack.pop();
        if (true !== v?.isVal || seen.has(v)) {
            continue;
        }
        seen.add(v);
        const peg = v.peg;
        const take = (nil, at) => {
            if ('literal_nil' !== nil.why && (undefined === least ||
                (0, keyorder_1.cmpCodePoint)(at.join('\x00'), least[1].join('\x00')) < 0)) {
                least = [nil, at];
            }
        };
        if (true === v.isNil) {
            take(v, path);
        }
        else if (undefined !== v.refusal) {
            take(v.refusal[0], [...path, ...v.refusal[1]]);
        }
        else if (true === v.refusedArg) {
            take(v.refuse(), path);
        }
        else if (true === v.isMap) {
            Object.keys(peg).forEach((k) => stack.push([peg[k], [...path, (0, aliasname_1.aliasPathSegment)(k)]]));
        }
        else if (true === v.isList) {
            peg.forEach((e, i) => stack.push([e, [...path, '' + i]]));
        }
        else if (true !== v.isConstraint) {
            [peg].flat().forEach((c) => stack.push([c, path]));
        }
        stack.push([v.spread?.cj, [...path, '&']]);
    }
    return least;
}
// What generation never reaches is refused all the same: first what vet
// refuses a schema for, then any value the parser refused.
function unreached(v, refused) {
    const held = nilWithin(v);
    if (undefined === held && undefined !== refused) {
        refused[0].path = refused[1];
        return refused[0];
    }
    return held;
}
// A declaration that lands under a key takes its elisions with it.
function landElisions(v, from, to) {
    walkVals(v, (n) => {
        if (true === n.isNil && from === n.declaredAt) {
            n.declaredAt = to;
        }
        return true;
    }, new Set());
}
function eachPart(root, visit) {
    const seen = new Set();
    const stack = [root];
    while (0 < stack.length) {
        const v = stack.pop();
        if (true !== v?.isVal || seen.has(v)) {
            continue;
        }
        seen.add(v);
        visit(v);
        const peg = v.peg;
        const kids = Array.isArray(peg) ? peg : true === peg?.isVal ? [peg] :
            null != peg && 'object' === typeof peg ? Object.values(peg) : [];
        kids.forEach((kid) => stack.push(kid));
        stack.push(v.spread?.cj);
    }
}
// Whether a value still reads a path or a variable.
function holdsReference(root) {
    let holds = false;
    eachPart(root, (v) => { holds = holds || true === v.isRef || true === v.isVar; });
    return holds;
}
//# sourceMappingURL=walk.js.map