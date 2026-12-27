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
const ConjunctVal_1 = require("./ConjunctVal");
const DisjunctVal_1 = require("./DisjunctVal");
const ScalarKindVal_1 = require("./ScalarKindVal");
const RecurseVal_1 = require("./RecurseVal");
const top_1 = require("./top");
const walk_1 = require("../walk");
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
// Ruling 40: a template reads its paths at a member or an element, so the lift gives each one some to read at.
function probeOf(ctx, v) {
    if (true === v.isMap) {
        const peg = (0, BagVal_1.keyTable)();
        for (const k of Object.keys(v.peg)) {
            const kid = probeOf(ctx, v.peg[k]);
            if (undefined !== kid) {
                peg[k] = kid;
            }
        }
        const inner = probeAt(ctx, v.spread?.cj);
        if (undefined !== inner) {
            peg[PROBE] = inner;
        }
        if (0 < Object.keys(peg).length) {
            const out = new MapVal_1.MapVal({ peg }, ctx);
            out.optionalKeys = [...v.optionalKeys];
            return out;
        }
    }
    else if (true === v.isList) {
        const kids = v.peg.map((e) => probeOf(ctx, e));
        const inner = probeAt(ctx, v.spread?.cj);
        if (undefined !== inner || kids.some((kid) => undefined !== kid)) {
            return new ListVal_1.ListVal({ peg: [...kids.map((kid) => kid ?? (0, top_1.top)()), ...undefined === inner ? [] : [inner]] }, ctx);
        }
    }
    return undefined;
}
function probeAt(ctx, tmpl) {
    return null == tmpl ? undefined : probeOf(ctx, tmpl) ?? (!(0, DisjunctVal_1.unread)(tmpl) ? undefined :
        true === tmpl.isMap ? new MapVal_1.MapVal({ peg: (0, BagVal_1.keyTable)() }, ctx) :
            true === tmpl.isList ? new ListVal_1.ListVal({ peg: [] }, ctx) : (0, top_1.top)());
}
// The member or the element a template was read at is the template's lift, and `was` is what was probed.
function unprobe(v, was) {
    if (true === v.isMap && true === was?.isMap) {
        if (undefined !== v.peg[PROBE]) {
            v.spread.cj = unprobe(v.peg[PROBE], was.spread.cj);
            delete v.peg[PROBE];
        }
        Object.keys(v.peg).forEach((k) => unprobe(v.peg[k], was.peg[k]));
    }
    else if (true === v.isList && true === was?.isList) {
        const at = was.peg.length;
        if (at < v.peg.length) {
            v.spread.cj = unprobe(v.peg[at], was.spread.cj);
            v.peg.length = at;
        }
        v.peg.forEach((e, i) => unprobe(e, was.peg[i]));
    }
    return v;
}
// What stands beside a recursion in a lift, as a term or an arm, is no data for it to unfold against: such lifts,
// met, would unfold against each other for ever.
function besideRecursion(lift) {
    let rec = undefined;
    (0, walk_1.walkVals)(lift, (v) => {
        rec = rec ?? (true === v.isRecurse ? v : undefined);
        return undefined === rec;
    }, new Set());
    undefined !== rec && (0, RecurseVal_1.markCopied)(lift, rec.key);
    return undefined !== rec;
}
// A template written as `close(t)` lifts as `t` does, sealed still (ruling 105).
function superTemplate(ctx, cj, arm) {
    return true === cj.isCloseFunc && 1 === cj.peg.length ?
        cj.place(cj.make(ctx, { peg: [superOf(ctx, cj.peg[0], arm)] })) : superOf(ctx, cj, arm);
}
// The immediate parent type of a RESOLVED value. `arm` is the lift a default
// takes data by, whose recursion unfolds where they reach it, and answers what
// a path left in it lifts to; a call the document wrote has none, and
// keeps a recursion symbolic.
function superOf(ctx, v, arm) {
    if (undefined !== arm) {
        const lift = true === v.isRecurse ? v.lift(ctx) : true === v.isRef ? arm(v) : undefined;
        if (undefined !== lift) {
            return lift;
        }
        if (true === v.isConjunct) {
            const out = new ConjunctVal_1.ConjunctVal({ peg: v.peg.map((t) => superOf(ctx, t, arm)) }, ctx);
            return v.place(besideRecursion(out) || out.peg.some((t) => (0, ConjunctVal_1.holdsRef)(t)) ? out : (0, top_1.top)());
        }
    }
    else if (true === v.isRecurse && 0 === v.lifted) {
        const call = new SuperFuncVal({ peg: [v.clone(ctx)] }, ctx);
        return v.place(call);
    }
    if (true === v.isMap) {
        const peg = (0, BagVal_1.keyTable)();
        for (const k of Object.keys(v.peg)) {
            peg[k] = superOf(ctx, v.peg[k], arm);
        }
        const out = new MapVal_1.MapVal({ peg }, ctx);
        out.optionalKeys = [...v.optionalKeys];
        out.closed = v.closed;
        out.dirSealed = v.dirSealed;
        out.lent = v.lent;
        if (null != v.spread?.cj) {
            out.spread.cj = superTemplate(ctx, v.spread.cj, arm);
        }
        return v.place(out);
    }
    if (true === v.isList) {
        const peg = v.peg.map((e) => superOf(ctx, e, arm));
        const out = new ListVal_1.ListVal({ peg }, ctx);
        out.closed = v.closed;
        out.dirSealed = v.dirSealed;
        out.lent = v.lent;
        if (null != v.spread?.cj) {
            out.spread.cj = superTemplate(ctx, v.spread.cj, arm);
            // A template that stays a path is read at an element alone, so the list waits for one as it did.
            if (true === out.spread.cj.isRef && 0 === peg.length) {
                out.dc = v.dc;
            }
        }
        return v.place(out);
    }
    if (true === v.isPref || undefined !== arm && true === v.isPrefFunc && 1 === v.peg.length) {
        return superOf(ctx, true === v.isPref ? v.peg : v.peg[0], arm);
    }
    // A choice lifts arm by arm: super(1|2) is integer, super(1|"a") is
    // integer|string. An arm whose lift is top absorbs the whole answer
    // -- a disjunct carrying top says nothing -- and duplicate lifts
    // collapse so the common case answers as the one kind it is.
    if (true === v.isDisjunct) {
        const arms = [];
        const seen = {};
        for (const a of v.peg) {
            const lift = superOf(ctx, a, arm);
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
        const out = new DisjunctVal_1.DisjunctVal({ peg: arms }, ctx);
        undefined !== arm && besideRecursion(out);
        return v.place(out);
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
    // A call here is one still waiting on a hole, and an unmade call's
    // parent type is any, whatever its superior() says it would make.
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