"use strict";
/* Copyright (c) 2024 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.OpBaseVal = void 0;
const type_1 = require("../type");
const err_1 = require("../err");
const unify_1 = require("../unify");
const utility_1 = require("../utility");
const ConjunctVal_1 = require("./ConjunctVal");
const FeatureVal_1 = require("./FeatureVal");
class OpBaseVal extends FeatureVal_1.FeatureVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        // An op sorts BEFORE the kinds in a conjunct: only it knows to wait
        // for a staged operand, and a kind met first refuses it outright.
        this.cjo = 48000;
        this.isOp = true;
        this.peg = [];
        for (let pI = 0; pI < spec.peg.length; pI++) {
            this.append(spec.peg[pI]);
        }
    }
    append(part) {
        this.peg.push(part);
    }
    make(ctx, _spec) {
        return (0, err_1.makeNilErr)(ctx, 'op:' + this.opname(), this, undefined, 'make');
    }
    opname() {
        return 'op';
    }
    unify(peer, ctx) {
        const te = ctx.explain && (0, utility_1.explainOpen)(ctx, ctx.explain, 'Op:' + this.opname(), this, peer);
        let out;
        if (this.id == peer.id) {
            return this;
        }
        let pegdone = true;
        let newpeg = [];
        for (let arg of this.peg) {
            if (!arg.done) {
                arg = (0, unify_1.driveArg)(ctx, arg);
                // It reads the value beside a check that waits.
                arg = (ctx.awaits && arg.isConjunct && arg.peg.find((t) => t.isScalar)) || arg;
            }
            pegdone &&= arg.done;
            newpeg.push(arg);
        }
        // An operation is over once an operand is refused: driven again, it would raise the refusal again.
        const refused = newpeg.find((v) => v.isNil && 'literal_nil' !== v.why);
        if (undefined !== refused) {
            out = refused;
        }
        else if (pegdone) {
            // `|| this` makes result truthy, so an op that cannot compute yet
            // takes the OpBaseVal arm below rather than a separate null arm.
            let result = this.operate(ctx, newpeg) || this;
            if (result instanceof OpBaseVal) {
                if (peer.isTop) {
                    out = this;
                }
                else if (peer.isNil) {
                    out = (0, err_1.makeNilErr)(ctx, 'op[' + this.peg + ']', this, peer);
                }
                else if (this.canon === peer.canon) {
                    out = this;
                }
                else {
                    this.dc = type_1.DONE === this.dc ? type_1.DONE : this.dc + 1;
                    out = new ConjunctVal_1.ConjunctVal({ peg: [this, peer] }, ctx);
                }
            }
            else {
                // One driven before has no span, and keeps its document: what it makes stands in its place.
                if (0 > this.site.len && 0 > result.site.row && !result.isNil) {
                    this.sited(result);
                }
                out = result.done && peer.isTop ? result :
                    (0, unify_1.unite)(te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'RES') }) : ctx, result, peer, 'op');
                out = (0, unify_1.rereadCall)(ctx, out, newpeg, peer, () => {
                    const again = this.make(ctx, { peg: newpeg });
                    again.path = this.path;
                    return again;
                });
            }
            out.dc = type_1.DONE === out.dc ? type_1.DONE : this.dc + 1;
        }
        else if (peer.isTop) {
            this.notdone();
            // The data may still narrow a kind, so a path that reads one is read again.
            out = this.sited(this.make(ctx, {
                peg: newpeg.map((v, i) => true === this.peg[i].isRef && v.done && true !== v.isScalar ? this.peg[i] : v)
            }));
            out.path = this.path;
            ctx.prov?.drove(this, out);
        }
        else if (peer.isNil) {
            this.notdone();
            out = peer;
        }
        else {
            this.notdone();
            out = this.sited(new ConjunctVal_1.ConjunctVal({ peg: [this, peer] }, ctx));
            out.path = this.path;
        }
        (0, utility_1.explainClose)(te, out);
        return out;
    }
    sited(v) {
        v.site.row = this.site.row;
        v.site.col = this.site.col;
        v.site.url = this.site.url;
        return v;
    }
    same(peer) {
        return this.constructor === peer?.constructor && this.sameParts(peer);
    }
    clone(ctx, spec) {
        let out = super.clone(ctx, {
            ...spec,
            peg: this.peg,
        });
        // THE PER-DESTINATION INSTANTIATION RULE: an operation
        // inside a template clones its operands as instances — the
        // default clone shares them (see FuncBaseVal.clone). Every
        // operand is a Val by construction, as in the Go twin's []Val.
        if (true === spec?.dup) {
            out.peg = this.peg.map((a) => a.clone(ctx, { dup: true }));
        }
        return out;
    }
    operate(ctx, _args) {
        return (0, err_1.makeNilErr)(ctx, 'op:' + this.opname(), this, undefined, 'operate');
    }
    get canon() {
        return 'op';
    }
    primatize(v) {
        const t = typeof v;
        if (null == v || 'string' === t || 'number' === t || 'boolean' === t) {
            return v;
        }
        else if (v?.isVal) {
            return this.primatize(v.peg);
        }
        else if (v?.toString) {
            return '' + v;
        }
        else {
            return undefined;
        }
    }
    gen(ctx) {
        // An operation still to be made waits for its operands, as a call does.
        let nil = (0, err_1.makeNilErr)(ctx, 'no_gen', this, undefined);
        nil.path = this.path;
        nil.site.url = this.site.url;
        nil.site.row = this.site.row;
        nil.site.col = this.site.col;
        (0, err_1.descErr)(nil, ctx);
        if (ctx) {
            ctx.adderr(nil);
        }
        else {
            throw new err_1.AontuError(nil.msg);
        }
        return undefined;
    }
} /* node:coverage ignore next 6 */
exports.OpBaseVal = OpBaseVal;
//# sourceMappingURL=OpBaseVal.js.map