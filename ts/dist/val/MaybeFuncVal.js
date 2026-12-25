"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.MaybeFuncVal = void 0;
const err_1 = require("../err");
const unify_1 = require("../unify");
const walk_1 = require("../walk");
const AbsentVal_1 = require("./AbsentVal");
const ConjunctVal_1 = require("./ConjunctVal");
const ConstraintVal_1 = require("./ConstraintVal");
const PrefVal_1 = require("./PrefVal");
const FuncBaseVal_1 = require("./FuncBaseVal");
const top_1 = require("./top");
const yetToRead = (v) => true === v.isConjunct ? v.peg.some(yetToRead) :
    true === v.isFunc && FuncBaseVal_1.WRAPPERS.has(v.funcname()) ? v.peg.slice(0, 1).some(yetToRead) :
        (true === v.isRef || true === v.isFunc) && !v.done;
// A recursion with nothing met, which may yet be a path to something absent.
const unsure = (v) => true === v.isConjunct ? v.peg.some(unsure) : true === v.isRecurse && !v.done;
class MaybeFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isMaybeFunc = true;
        this.forgives = true;
        // A reference that has not resolved YET is not a reference to nothing.
        this.staged = true;
        this.waits = false;
        this.hit = false;
    }
    funcname() {
        return 'maybe';
    }
    // Null so the base drives nothing: on the CALLER's context NilVal.make records the miss before resolve runs.
    prepare(_ctx, _args) {
        return null;
    }
    unify(peer, ctx) {
        this.hit = !ctx.settle && this.hits(ctx);
        if (!this.due(ctx)) {
            return this.residuate(peer, ctx);
        }
        this.waits = false;
        // Taken first, as a choice decides its arms in place.
        const again = (0, ConjunctVal_1.holdsRef)(this.peg[0], true) ? this.clone(ctx, { dup: true }) : this;
        const out = super.unify(peer, ctx);
        // A path or a call that still waits keeps its maybe(), which forgives it once it's read, and so does
        // whatever still waits in a check's argument, which the check reads.
        return (true === ctx.checkArg || this.waits || unsure(out)) && !out.done && !out.isNil ?
            this.residuate(peer, ctx) :
            (0, unify_1.rereadCall)(ctx, out, again.peg, peer, () => again, 'chooses');
    }
    due(ctx) {
        return this.hit || true === ctx.settle;
    }
    // Only a miss waits for what the document adds, but for a choice, whose chains a settled pass reads at once, a
    // read that comes back here, and what holds a recursion, whose definition a path copies as written meanwhile.
    hits(ctx) {
        const arg = this.peg[0];
        if (arg.isDisjunct || arg.isPref || (0, ConstraintVal_1.readsPlace)(arg, this.path)) {
            return false;
        }
        const { out, back } = this.read(ctx, arg.clone(ctx, { dup: true }), []);
        return !back && out.done && !out.isNil && !out.isAbsent && !(0, walk_1.holdsRecurse)(out);
    }
    get askedAt() {
        return [this.site.url, this.site.row, this.site.col, ...this.path].join('\u0000');
    }
    // Whether a path that stops here is all that is being asked: it has only itself to wait for, and finds nothing.
    asksOnly(ctx, path) {
        let arg = this;
        while (true === arg.isMaybeFunc) {
            arg = arg.peg[0];
        }
        return ctx._asking.has(this.askedAt) && true === arg.isRef && arg.site.url === path.site.url &&
            arg.site.row === path.site.row && arg.site.col === path.site.col;
    }
    // What the argument comes to, and whether it read this place: a cycle, which a choice drops with its arm.
    read(ctx, arg, sink) {
        const at = this.askedAt;
        if (ctx._asking.has(at)) {
            ctx._asking.set(at, true);
            sink.push((0, err_1.makeNilErr)(undefined, 'unify_cycle', arg, (0, top_1.top)()));
            return { out: sink[0], back: true };
        }
        ctx._asking.set(at, false);
        // Cloned rather than swapped and restored, the own-property hazard trialUnify documents at length.
        const actx = ctx.clone({ err: sink, collect: true });
        actx._trialMode = false;
        actx.aside = ctx.aside;
        actx.judged = ctx.judged || true === ctx._trialMode;
        const out = (0, unify_1.unite)(actx, arg, (0, top_1.top)(), 'maybe');
        const back = true === ctx._asking.get(at);
        ctx._asking.delete(at);
        return { out, back };
    }
    resolve(ctx, args) {
        const sink = [];
        const { out, back } = this.read(ctx, args[0], sink);
        this.waits = back || yetToRead(out);
        if (true === out.isRef && !out.done && ctx.still &&
            (0, PrefVal_1.strayHeld)(ctx, [].concat(out.plainRefPath()))) {
            return this.place(new AbsentVal_1.AbsentVal({}, ctx));
        }
        // ONLY a missing referent: a conflict inside the argument stays an error.
        if (out.isNil && 'reference' === out.class) {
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