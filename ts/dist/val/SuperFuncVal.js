"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.SuperFuncVal = void 0;
exports.superOf = superOf;
exports.probeOf = probeOf;
exports.unprobe = unprobe;
const FuncBaseVal_1 = require("./FuncBaseVal");
const MapVal_1 = require("./MapVal");
const BagVal_1 = require("./BagVal");
const ListVal_1 = require("./ListVal");
const DisjunctVal_1 = require("./DisjunctVal");
const ScalarKindVal_1 = require("./ScalarKindVal");
const top_1 = require("./top");
const Val_1 = require("./Val");
const aliasname_1 = require("../aliasname");
class SuperFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isSuperFunc = true;
    }
    make(_ctx, spec) {
        return new SuperFuncVal(spec);
    }
    funcname() {
        return 'super';
    }
    deferResolve(_ctx, args) {
        return true === args?.[0]?.isRecurse;
    }
    resolve(ctx, args) {
        // One argument, always a Val: funcArity pins super at [1,1]
        // before any resolve, and the parser builds arguments as Vals --
        // a guarded fallback here is dead code under ADR-103.
        return this.place(superOf(ctx, args[0]));
    }
}
exports.SuperFuncVal = SuperFuncVal;
const PROBE = aliasname_1.RESERVED_KEY_PREFIX + 'probe';
// Ruling 40: a template reads its paths at a member, so the lift gives each one a member to read at.
function probeOf(ctx, v) {
    if (true !== v.isMap) {
        return undefined;
    }
    const peg = (0, BagVal_1.keyTable)();
    for (const k of Object.keys(v.peg)) {
        const kid = probeOf(ctx, v.peg[k]);
        if (undefined !== kid) {
            peg[k] = kid;
        }
    }
    const tmpl = v.spread?.cj;
    const inner = null == tmpl ? undefined : probeOf(ctx, tmpl);
    if (undefined !== inner || (null != tmpl && (0, DisjunctVal_1.unread)(tmpl))) {
        peg[PROBE] = inner ?? (true === tmpl.isMap ? new MapVal_1.MapVal({ peg: (0, BagVal_1.keyTable)() }, ctx) : (0, top_1.top)());
    }
    return 0 < Object.keys(peg).length ? new MapVal_1.MapVal({ peg }, ctx) : undefined;
}
// The member a template was read at is the template's lift.
function unprobe(v) {
    if (true === v.isMap) {
        Object.keys(v.peg).forEach((k) => unprobe(v.peg[k]));
        if (undefined !== v.peg[PROBE]) {
            v.spread.cj = v.peg[PROBE];
            delete v.peg[PROBE];
        }
    }
    return v;
}
// A template written as `close(t)` lifts as `t` does, sealed still (ruling 105).
function superTemplate(ctx, cj) {
    return true === cj.isCloseFunc && 1 === cj.peg.length ?
        cj.place(cj.make(ctx, { peg: [superOf(ctx, cj.peg[0])] })) : superOf(ctx, cj);
}
// superOf answers the immediate parent type of a RESOLVED value (the
// caller drives arguments before resolve fires, so pending forms --
// held conjuncts, unresolved references, holes -- never arrive).
function superOf(ctx, v, opens) {
    const inner = true === opens?.deep ? opens : undefined;
    if (true === v.isRecurse) {
        const call = new SuperFuncVal({ peg: [v.clone(ctx)] }, ctx);
        return v.place(call);
    }
    if (true === v.isMap) {
        const peg = (0, BagVal_1.keyTable)();
        for (const k of Object.keys(v.peg)) {
            peg[k] = superOf(ctx, v.peg[k], inner);
        }
        const out = new MapVal_1.MapVal({ peg }, ctx);
        out.optionalKeys = [...v.optionalKeys];
        out.closed = v.closed;
        out.dirSealed = v.dirSealed;
        if (null != v.spread?.cj) {
            out.spread.cj = superTemplate(ctx, v.spread.cj);
        }
        return v.place(out);
    }
    if (true === v.isList) {
        const peg = v.peg.map((e) => superOf(ctx, e, inner));
        const out = new ListVal_1.ListVal({ peg }, ctx);
        out.closed = v.closed;
        out.dirSealed = v.dirSealed;
        if (null != v.spread?.cj) {
            out.spread.cj = superTemplate(ctx, v.spread.cj);
        }
        return v.place(out);
    }
    if (true === v.isPref) {
        return superOf(ctx, v.peg, opens);
    }
    // A choice lifts arm by arm: super(1|2) is integer, super(1|"a") is
    // integer|string. An arm whose lift is top absorbs the whole answer
    // -- a disjunct carrying top says nothing -- and duplicate lifts
    // collapse so the common case answers as the one kind it is.
    if (true === v.isDisjunct) {
        const arms = [];
        const seen = {};
        for (const a of v.peg) {
            const lift = superOf(ctx, a, inner);
            if (true === lift.isTop) {
                return v.place((0, top_1.top)());
            }
            if (true !== seen[lift.canon]) {
                seen[lift.canon] = true;
                arms.push(lift);
            }
        }
        if (1 === arms.length) {
            return v.place(arms[0]);
        }
        return v.place(new DisjunctVal_1.DisjunctVal({ peg: arms }, ctx));
    }
    if (undefined !== opens && true === v.isConjunct && (opens.deep || !v.peg.some(Val_1.awaitedCheck))) {
        return v.peg.filter((t) => !(0, Val_1.awaitedCheck)(t))
            .reduce((out, term) => opens.meet(out, superOf(ctx, term, opens)), (0, top_1.top)());
    }
    // A check that waits for the data beside a kind lifts as that kind does.
    if (true === v.isConjunct && v.peg.some(Val_1.awaitedCheck)) {
        const lift = v.peg.filter((t) => !(0, Val_1.awaitedCheck)(t)).map((t) => superOf(ctx, t))
            .find((l) => true !== l.isTop);
        if (undefined !== lift) {
            return lift;
        }
    }
    if (true === v.isConstraint) {
        if (null != v.kind) {
            return v.place(new ScalarKindVal_1.ScalarKindVal({ peg: v.kind }));
        }
        if ('number' === v.domain) {
            return v.place(new ScalarKindVal_1.ScalarKindVal({ peg: Number }));
        }
        if ('string' === v.domain) {
            return v.place(new ScalarKindVal_1.ScalarKindVal({ peg: String }));
        }
        return v.place((0, top_1.top)());
    }
    if (true === v.isFunc && undefined !== opens) {
        const opened = opens.wrap(v);
        if (true !== opened.isFunc) {
            return superOf(ctx, opened, inner);
        }
        // A wrapper still unmade around a starred value lifts as that value does, and a mark as what it marks.
        const name = opened.funcname();
        if (Val_1.WRAPPERS.has(name) && 0 < opened.peg.length &&
            (true === opened.peg[0].isPref || (opens.deep && 'close' !== name && 'open' !== name))) {
            return superOf(ctx, opened.peg[0], opens);
        }
        // A maybe() still to be made lifts as what it reads.
        const read = opens.deep && true === opened.isMaybeFunc && 1 === opened.peg.length ?
            opens.read(opened.peg[0]) : undefined;
        return undefined === read ? opened.place((0, top_1.top)()) : superOf(ctx, read, opens);
    }
    if (true === v.isFunc || true === v.isOp) {
        return v.place((0, top_1.top)());
    }
    const sup = v.superior();
    if (null != sup && true !== sup.isTop) {
        return sup;
    }
    return v.place((0, top_1.top)());
} /* node:coverage ignore next 8 */
//# sourceMappingURL=SuperFuncVal.js.map