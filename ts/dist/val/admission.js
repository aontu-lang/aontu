"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.fillDiff = fillDiff;
exports.sameJson = sameJson;
exports.withoutOptionalFills = withoutOptionalFills;
exports.admitsJson = admitsJson;
exports.genToward = genToward;
exports.towardMember = towardMember;
exports.armAdmits = armAdmits;
exports.sealedMiss = sealedMiss;
exports.ownJson = ownJson;
exports.unmarkedTrial = unmarkedTrial;
exports.trialMeet = trialMeet;
exports.admitsSettled = admitsSettled;
const type_1 = require("../type");
const unify_1 = require("../unify");
const utility_1 = require("../utility");
const BagVal_1 = require("./BagVal");
const PrefVal_1 = require("./PrefVal");
const genwrite_1 = require("./genwrite");
const SealVal_1 = require("./SealVal");
const top_1 = require("./top");
function isObject(v) {
    return null != v && 'object' === typeof v && !Array.isArray(v);
}
// Own keys only: a generated object may carry a key spelt like an
// inherited property (`toString`, `__proto__`).
function hasOwn(v, k) {
    return Object.prototype.hasOwnProperty.call(v, k);
}
function member(val, seg) {
    return Array.isArray(val?.peg) ? val.peg[Number(seg)] : val?.peg?.[seg];
}
// The members `generated` holds that `data` lacks, as paths, but for a key
// the settled value `val` makes optional: that is the schema's to supply.
function fillDiff(generated, data, val, path = [], out = []) {
    const settled = (0, PrefVal_1.prefInnerPeg)(val);
    val = (0, BagVal_1.sizingResidue)(settled)?.bag ?? settled;
    if (isObject(generated) && isObject(data)) {
        const optional = val?.optionalKeys ?? [];
        for (const k of Object.keys(generated)) {
            if (!hasOwn(data, k)) {
                if (!optional.includes(k)) {
                    out.push([...path, k]);
                }
            }
            else {
                fillDiff(generated[k], data[k], member(val, k), [...path, k], out);
            }
        }
    }
    else if (Array.isArray(generated) && Array.isArray(data)) {
        for (let i = 0; i < generated.length; i++) {
            if (data.length <= i) {
                out.push([...path, String(i)]);
            }
            else {
                fillDiff(generated[i], data[i], member(val, String(i)), [...path, String(i)], out);
            }
        }
    }
    return out;
}
function sameJson(a, b) {
    if (isObject(a) && isObject(b)) {
        const ka = Object.keys(a).sort();
        const kb = Object.keys(b).sort();
        return ka.length === kb.length &&
            ka.every((k, i) => k === kb[i] && sameJson(a[k], b[k]));
    }
    if (Array.isArray(a) && Array.isArray(b)) {
        return a.length === b.length && a.every((v, i) => sameJson(v, b[i]));
    }
    if ('bigint' === typeof a || 'bigint' === typeof b) {
        return ('bigint' === typeof a || 'number' === typeof a) &&
            ('bigint' === typeof b || 'number' === typeof b) && BigInt(a) === BigInt(b);
    }
    return a === b;
}
// What the data carries: past fillDiff, every other member is optional.
function withoutOptionalFills(generated, data) {
    if (isObject(generated) && isObject(data)) {
        const out = {};
        for (const k of Object.keys(generated)) {
            if (hasOwn(data, k)) {
                (0, BagVal_1.putKey)(out, k, withoutOptionalFills(generated[k], data[k]));
            }
        }
        return out;
    }
    if (Array.isArray(generated) && Array.isArray(data)) {
        return generated.map((v, i) => withoutOptionalFills(v, data[i]));
    }
    return generated;
}
function admitsJson(met, out, own) {
    return 0 === fillDiff(out, own, met).length &&
        sameJson(withoutOptionalFills(out, own), own);
}
// The generation an admission reads: a disjunction with an arm that
// admits the data as written generates the data there, whatever its
// default, since a rank picks the output and takes no part in admission.
function genToward(value, ctx, own) {
    const tctx = ctx.clone({});
    tctx._toward = { v: own };
    return (0, genwrite_1.genPlain)(value, tctx);
}
function towardMember(ctx, key) {
    const data = ctx._toward?.v;
    const tctx = ctx.clone({});
    tctx._toward = undefined;
    if ('number' === typeof key ? Array.isArray(data) && key < data.length :
        isObject(data) && hasOwn(data, key)) {
        tctx._toward = { v: data[key] };
    }
    return tctx;
}
function armAdmits(arm, ctx, own) {
    const actx = ctx.clone({ err: [], collect: true });
    const out = (0, genwrite_1.genPlain)(arm, actx);
    return 0 === actx.err.length && undefined !== out && admitsJson(arm, out, own);
}
// A list literal in a pattern is sealed to its own length.
function sealedMiss(pattern, own) {
    if (true === pattern?.isList && null == pattern.spread?.cj && Array.isArray(own)) {
        const elements = pattern.peg.filter((p) => !(0, SealVal_1.markedElement)(pattern, p));
        return own.length !== elements.length ||
            elements.some((p, i) => sealedMiss(p, own[i]));
    }
    if (true === pattern?.isMap && isObject(own)) {
        return Object.keys(pattern.peg).some((k) => hasOwn(own, k) && sealedMiss(pattern.peg[k], own[k]));
    }
    return false;
}
function ownJson(value, ctx) {
    const gctx = ctx.clone({ err: [], collect: true });
    const own = (0, genwrite_1.genPlain)(value.clone(gctx), gctx);
    return 0 < gctx.err.length ? undefined : own;
}
const WRAPS = ['meta', 'deprecate', 'ident', 'close', 'open'];
// A schema tried against a value is asked for whole, so a mark on it hides none of it: a `filter`'s condition
// loses its own marks, and any other trial (`all`) those of its members too, a marked element being none.
function unmarkedTrial(v, ctx, all) {
    while (1 === v.peg?.length && (true === v.isTypeFunc || true === v.isHideFunc)) {
        v = v.peg[0];
    }
    const { type, hide } = v.mark;
    if (true === type || true === hide) {
        (0, utility_1.walkPrefs)(v, (_k, held) => {
            held.mark.type = held.mark.type && !type;
            held.mark.hide = held.mark.hide && !hide;
            return held;
        });
    }
    if (all && true === v.isList) {
        v.peg = v.peg.filter((e) => !(0, SealVal_1.markedElement)(v, e));
    }
    if (all && true === v.isPref) {
        v.peg = unmarkedTrial(v.peg, ctx, all);
    }
    else if (true === v.isConjunct || (all && (true === v.isDisjunct || true === v.isMap || true === v.isList))) {
        for (const key of Object.keys(v.peg)) {
            v.peg[key] = unmarkedTrial(v.peg[key], ctx, all);
        }
    }
    else if (true === v.isFunc && 0 < v.peg.length && WRAPS.includes(v.funcname())) {
        v.peg[0] = unmarkedTrial(v.peg[0], ctx, all);
    }
    if (all && null != v.spread?.cj) {
        v.spread.cj = unmarkedTrial(v.spread.cj.clone(ctx, { dup: true }), ctx, all);
    }
    return v;
}
// The meet run to a fixpoint as the document is, the calls that wait for
// a settled tree, `match` among them, resolving once a pass changes nothing.
function trialMeet(tctx, trial, value) {
    tctx.settle = false;
    tctx.still = false;
    tctx.begins(0);
    let met = (0, unify_1.unite)(tctx, trial, value.clone(tctx), 'nof');
    let last = '';
    for (let cc = 1; cc < tctx.budget.passes && type_1.DONE !== met.dc; cc++) {
        const now = met.canon;
        tctx.still = tctx.settle && now === last;
        tctx.settle = now === last;
        last = now;
        tctx.begins(cc);
        met = (0, unify_1.unite)(tctx, met, (0, top_1.top)(), 'nof');
    }
    return met;
}
// The trial inside the engine: `trial` admits the settled `value`, whose
// JSON is `own`, at `path`. One verdict per position, trial and value in
// an evaluation, and undefined once the trial budget is spent. A trial
// that is `marked` keeps the marks it has.
function admitsSettled(ctx, trial, value, own, path, marked = false) {
    if (true === trial.isNil) {
        return false;
    }
    const trials = ctx._trials;
    const key = JSON.stringify([path, trial.canon, value.canon, marked]);
    const known = trials.memo.get(key);
    if (undefined !== known) {
        return known;
    }
    if (ctx.budget.trials <= trials.n) {
        return undefined;
    }
    trials.n++;
    const verdict = trialVerdict(ctx, trial, value, own, marked);
    trials.memo.set(key, verdict);
    return verdict;
}
function trialVerdict(ctx, trial, value, own, marked) {
    const tctx = ctx.clone({ err: [], collect: true });
    tctx.untaken = undefined;
    const met = trialMeet(tctx, marked ? trial.clone(tctx) :
        unmarkedTrial(trial.clone(tctx, { dup: true }), tctx, true), value);
    if (true === met.isNil || 0 < tctx.err.length) {
        return false;
    }
    const out = genToward(met, tctx, own);
    return 0 === tctx.err.length && undefined !== out && admitsJson(met, out, own);
}
//# sourceMappingURL=admission.js.map