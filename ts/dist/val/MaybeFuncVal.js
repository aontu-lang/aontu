"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.MaybeFuncVal = void 0;
const unify_1 = require("../unify");
const AbsentVal_1 = require("./AbsentVal");
const PrefVal_1 = require("./PrefVal");
const FuncBaseVal_1 = require("./FuncBaseVal");
const top_1 = require("./top");
class MaybeFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isMaybeFunc = true;
        this.forgives = true;
        // A reference that has not resolved YET is not a reference to nothing.
        this.staged = true;
        this.pathWaits = false;
    }
    funcname() {
        return 'maybe';
    }
    due(ctx) {
        return ctx.settle || ctx.freeze;
    }
    // Null so the base drives nothing: on the CALLER's context NilVal.make records the miss before resolve runs.
    prepare(_ctx, _args) {
        return null;
    }
    unify(peer, ctx) {
        if (!this.due(ctx)) {
            return this.residuate(peer, ctx);
        }
        this.pathWaits = false;
        const out = super.unify(peer, ctx);
        // A path that still waits keeps its maybe(), which forgives it once it's read, and so does whatever
        // still waits in a check's argument, which the check reads.
        return (true === ctx.checkArg || this.pathWaits) && !out.done && !out.isNil ?
            this.residuate(peer, ctx) : out;
    }
    resolve(ctx, args) {
        // Cloned rather than swapped and restored, the own-property hazard trialUnify documents at length.
        const sink = [];
        const actx = ctx.clone({ err: sink, collect: true });
        actx._trialMode = false;
        const out = (0, unify_1.unite)(actx, args[0], (0, top_1.top)(), 'maybe');
        this.pathWaits = true === out.isRef && !out.done;
        if (this.pathWaits && ctx.freeze && (0, PrefVal_1.strayHeld)(ctx, [].concat(out.plainRefPath()))) {
            return this.place(new AbsentVal_1.AbsentVal({}, ctx));
        }
        // ONLY a missing referent: a conflict inside the argument, or a deeper path that names nothing, stays an error.
        const at = args[0].path;
        const inside = at.length < out.path.length && at.every((p, i) => p === out.path[i]);
        if (out.isNil && 'reference' === out.class && !inside) {
            return this.place(new AbsentVal_1.AbsentVal({}, ctx));
        }
        for (const err of sink) {
            ctx.adderr(err);
        }
        return out;
    }
} /* node:coverage ignore next 6 */
exports.MaybeFuncVal = MaybeFuncVal;
//# sourceMappingURL=MaybeFuncVal.js.map