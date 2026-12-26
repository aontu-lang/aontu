"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.CloseFuncVal = void 0;
exports.arrived = arrived;
exports.mayBag = mayBag;
const err_1 = require("../err");
const FuncBaseVal_1 = require("./FuncBaseVal");
const SealVal_1 = require("./SealVal");
// Whether a seal has a map or a list to take where a term arrives: a name by what it names, a path, a
// variable, a meet of such terms, beside `map` or `list` too, and a call but for the calls that say
// themselves whether it is sealed. One sealed or held open already stays as it is, a choice and a
// preference are sealed in no position, and a scalar has nothing to seal.
function mayBag(v) {
    if (true === v.isMap || true === v.isList) {
        return true !== v.closed && true !== v.opened;
    }
    if (true === v.isRef) {
        return undefined === v.expansion || mayBag(v.expansion);
    }
    if (true === v.isConjunct) {
        return v.peg.some(mayBag) &&
            v.peg.every((t) => true === t.isMapKind || true === t.isListKind || mayBag(t));
    }
    return true === v.isVar || (true === v.isFunc && true !== v.isCloseFunc && true !== v.isOpenFunc);
}
function later(cj, lent) {
    if (!mayBag(cj)) {
        return undefined;
    }
    const out = new CloseFuncVal({ peg: [cj], arrives: true, lent });
    out.path = cj.path;
    out.site = cj.site;
    return out;
}
// A value as a seal reads it where it arrives: sealed as a member is, its own templates too.
function arrived(ctx, v, lent = false) {
    return (0, SealVal_1.sealChild)(ctx, v, false, later, lent);
}
class CloseFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isCloseFunc = true;
        // That call met its template unsealed too, and a member meets the two's value from its own side.
        this.joined = false;
        this.arrives = true === spec.arrives;
        this.lent = true === spec.lent;
        this.validateArgs(spec.peg, 1);
        if (0 === spec.peg.length) {
            this.cjo = (0, SealVal_1.sealCjo)(true);
        }
    }
    make(_ctx, spec) {
        return new CloseFuncVal({ ...spec, arrives: this.arrives, lent: this.lent });
    }
    clone(ctx, spec) {
        const out = super.clone(ctx, { arrives: this.arrives, lent: this.lent, ...(spec ?? {}) });
        out.joined = this.joined;
        return out;
    }
    funcname() {
        return 'close';
    }
    // The seal on a template that arrives is its bag's to write, as canon writes a literal's.
    get canon() {
        return this.arrives ? this.peg[0].canon : super.canon;
    }
    get framed() {
        return this.arrives ? (0, err_1.framed)(this.peg[0]) : super.framed;
    }
    resolve(ctx, args) {
        let argval = args[0];
        if (null == argval) {
            return this.place(new SealVal_1.SealVal({ closed: true }, ctx));
        }
        if (this.arrives) {
            return arrived(ctx, argval, this.lent);
        }
        (0, SealVal_1.sealBag)(argval, true, false, ctx, later);
        return argval;
    }
} /* node:coverage ignore next 8 */
exports.CloseFuncVal = CloseFuncVal;
//# sourceMappingURL=CloseFuncVal.js.map