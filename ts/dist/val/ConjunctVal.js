"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.ConjunctVal = exports.sealish = exports.bareDirective = void 0;
exports.norm = norm;
exports.pends = pends;
exports.waitsDefault = waitsDefault;
exports.sealsMade = sealsMade;
exports.holdsRef = holdsRef;
exports.placeTerms = placeTerms;
exports.unmarkedTemplate = unmarkedTemplate;
const type_1 = require("../type");
const err_1 = require("../err");
const unify_1 = require("../unify");
const rider_1 = require("../rider");
const err_2 = require("../err");
const FuncBaseVal_1 = require("./FuncBaseVal");
const JunctionVal_1 = require("./JunctionVal");
const SealVal_1 = require("./SealVal");
const BagVal_1 = require("./BagVal");
const Val_1 = require("./Val");
const walk_1 = require("../walk");
const utility_1 = require("../utility");
const top_1 = require("./top");
class ConjunctVal extends JunctionVal_1.JunctionVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isConjunct = true;
        this.isGenable = true;
        this.cjo = 40000;
        this.waits = false;
        // What a kind refused, left as written for the copies: no progress.
        this.left = false;
        // Made by `&`: `written` while no parenthesis is around it yet, `infix` whatever is.
        this.written = false;
        this.infix = false;
        this.own = false;
        // The meet with its data that a default left unmade over the mark that is its value.
        this.unmade = false;
        this.mark.type = !!spec.mark?.type;
        this.mark.hide = !!spec.mark?.hide;
        this.peg = (Array.isArray(this.peg) ? this.peg : [])
            .filter((p) => null != p && p.isVal);
    }
    same(peer) {
        const within = (a, b) => a.every((t) => b.some((u) => this.samePart(t, u)));
        return true === peer?.isConjunct && within(this.peg, peer.peg) && within(peer.peg, this.peg);
    }
    unify(peer, ctx) {
        peer = peer ?? (0, top_1.top)();
        const te = ctx.explain && (0, utility_1.explainOpen)(ctx, ctx.explain, 'Conjunct', this, peer);
        if (undefined !== this.clash) {
            const nil = (0, err_1.makeNilErr)(ctx, 'seal_clash', this.clash[0], this.clash[1]);
            (0, utility_1.explainClose)(te, nil);
            return nil;
        }
        const carried = [];
        this.peg = norm(this.peg, carried, true === peer.isTop);
        if (true === peer.isData && this.sealsOwn(ctx)) {
            const alone = this.apart(peer, ctx);
            if (undefined !== alone) {
                return alone;
            }
        }
        // A value and its checks meet a disjunction as one: term by term, each would take every arm.
        if (true === peer.isDisjunct && 1 < this.peg.length && !this.peg.some(unify_1.drives)) {
            const out = peer.unify(this, ctx);
            (0, utility_1.explainClose)(te, out);
            return out;
        }
        // Unify each term of conjunct against peer
        let upeer = [];
        let newtype = this.mark.type || peer.mark.type;
        let newhide = this.mark.hide || peer.mark.hide;
        for (let vI = 0; vI < this.peg.length; vI++) {
            newtype = this.peg[vI].mark.type || newtype;
            newhide = this.peg[vI].mark.hide || newhide;
        }
        const data = this.peg.find((t) => true === t.isData);
        const lit = this.peg.some(chooses) ? this.peg.find((t) => isBag(t) && true !== t.isData) : undefined;
        const beside = undefined === data && undefined === lit ? ctx : ctx.holdBeside(this.path, data, lit);
        // A default that settles does so with what the rest of the meet may supply in view.
        const apart = (at, rest) => at.settle ? at.holdRest(this.path, rest()) : at;
        for (let vI = 0; vI < this.peg.length; vI++) {
            const octx = apart(true === this.peg[vI].own || chooses(this.peg[vI]) ? beside : ctx, () => this.peg.filter((_, i) => i !== vI));
            upeer[vI] = (this.peg[vI].done && peer.isTop) ? this.peg[vI] :
                (0, unify_1.unite)(te ? octx.clone({ explain: (0, utility_1.ec)(te, 'OWN') }) : octx, this.peg[vI], peer, 'cj-own');
            newtype = newtype || upeer[vI].mark.type;
            newhide = newhide || upeer[vI].mark.hide;
            if (upeer[vI].isNil) {
                return upeer[vI];
            }
        }
        upeer = norm(upeer, carried, false);
        // Unify terms against each other
        let outvals = [];
        let val;
        let open = false;
        let unmet = false;
        let unmade = false;
        let t0 = upeer[0];
        // next_term:
        for (let pI = 0; pI < upeer.length; pI++) {
            let t1 = upeer[pI + 1];
            if (null == t1) {
                outvals.push(t0);
            }
            // Can't unite with a RefVal, unless also a RefVal with same path.
            // else if (t0 instanceof RefVal && !(t1 instanceof RefVal)) {
            else if (t0.isRef && !(t1.isRef)) {
                outvals.push(t0);
                t0 = t1;
            }
            else if (t1.isRef && !(t0.isRef)) {
                outvals.push(t0);
                t0 = t1;
            }
            // A close() a term that is no bag would drop seals the bag met before it, or waits for one to come.
            else if (closes(t1) && !bagOrDrives(t0)) {
                const bagI = outvals.map(isBag).lastIndexOf(true);
                if (0 <= bagI) {
                    outvals[bagI] = (0, unify_1.unite)(ctx, outvals[bagI], t1, 'cj-seal');
                }
                else if (outvals.some(pending)) {
                    outvals.push(t0);
                    t0 = t1;
                }
                else {
                    unmet = true;
                }
            }
            else if (closes(t0) && !bagOrDrives(t1) && outvals.some(pending)) {
                outvals.push(t0);
                t0 = t1;
            }
            else {
                const u0 = this.unheld(t0, t1, ctx);
                const u1 = this.unheld(t1, t0, ctx);
                val = (0, unify_1.unite)(apart(te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'DEF') }) : ctx, () => [...outvals, ...upeer.slice(pI + 2)]), u0, u1, 'cj-peer-t0t1');
                newtype = newtype || val.mark.type;
                newhide = newhide || val.mark.hide;
                // A conjunct answer is no progress, unless it is a sizing residue
                // of other terms: a decided disjunction or one level of an
                // expanded recursion is the meet so far.
                const moved = undefined !== (0, BagVal_1.sizingResidue)(val) && !sameTerms(val, u0, u1);
                if (val.isConjunct && !moved &&
                    (true === val.left || !(t0.isDisjunct || t1.isDisjunct) || sameTerms(val, u0, u1))) {
                    open = open || true === val.waits;
                    unmade = unmade || true === val.unmade;
                    outvals.push(t0);
                    t0 = t1;
                }
                else if (val.isNil) {
                    return val;
                }
                else {
                    t0 = val;
                }
            }
        }
        if (unmet) {
            outvals = outvals.map((v) => (0, SealVal_1.shutLater)(ctx, v));
        }
        let out;
        if (0 === outvals.length) {
            // Empty conjuncts evaporate.
            out = (0, top_1.top)();
        }
        else if (1 === outvals.length) {
            out = outvals[0];
            out.mark.type = newtype;
            out.mark.hide = newhide;
        }
        else {
            out = new ConjunctVal({ peg: outvals, mark: { type: newtype, hide: newhide } }, ctx);
            out.own = this.own;
            out.unmade = unmade;
            out.site.row = this.site.row;
            out.site.col = this.site.col;
            out.site.url = this.site.url;
            out.site.len = this.site.len;
            out.site.src = this.site.src;
        }
        // A residual still waiting for its definition keeps the meet open.
        out.dc = !open && outvals.every((v) => type_1.DONE === v.dc) ? type_1.DONE : this.dc + 1;
        // A meet flattened in leaves its riders on the whole.
        for (const c of carried) {
            out = (0, unify_1.rideOn)(ctx, out, c, undefined);
        }
        (0, utility_1.explainClose)(te, out);
        return out;
    }
    // A rider lands on a copy of a term the meet holds, as a `+` writes it.
    unheld(t, other, ctx) {
        return ((0, rider_1.rides)(other) || null != other.reldecl) && this.peg.includes(t) ?
            t.clone(ctx, { path: t.path }) : t;
    }
    // Whether a directive seals its terms, or a member they share, in a name's body too (ruling 161).
    sealsOwn(ctx) {
        let found = this.peg.some(sealish);
        const seen = new Set();
        const visit = (t) => {
            found = found || sealish(t);
            if (!found && true === t.isRef) {
                (0, walk_1.walkVals)(t.declared(ctx), visit, seen);
            }
            return !found;
        };
        if (!found && 1 < this.peg.length) {
            this.peg.forEach((t) => (0, walk_1.walkVals)(t, visit, seen));
        }
        return found;
    }
    // A directive's seal covers the place's own terms, not the data's (decision 44): they meet first.
    apart(peer, ctx) {
        if (this.peg.some(pending)) {
            this.own = true;
            const out = this.place(new ConjunctVal({ peg: [this, peer] }, ctx));
            out.dc = this.dc + 1;
            return out;
        }
        const bags = this.peg.every((t) => sealish(t) || true === t.isMap || true === t.isList);
        return bags ? (0, unify_1.unite)(ctx, this.unify((0, top_1.top)(), ctx), peer, 'cj-apart') : undefined;
    }
    clone(ctx, spec) {
        let out = super.clone(ctx, spec);
        out.own = this.own;
        out.unmade = this.unmade;
        out.clash = this.clash;
        return out;
    }
    getJunctionSymbol() {
        return '&';
    }
    gen(ctx) {
        const residue = (0, BagVal_1.sizingResidue)(this);
        if (undefined !== residue && null == residue.con.pending) {
            return residue.con.settleContainer(residue.bag, ctx).gen(ctx);
        }
        const recursion = (0, BagVal_1.unexpanded)(this);
        if (undefined !== recursion) {
            return recursion.gen(ctx);
        }
        // Unresolved conjunct cannot be generated, so always an error.
        let nil = (0, err_1.makeNilErr)(ctx, 'conjunct', this, // (formatPath(this.peg, this.absolute) as any),
        undefined);
        nil.path = this.path;
        nil.site.url = this.site.url;
        nil.site.row = this.site.row;
        nil.site.col = this.site.col;
        if (null == ctx) {
            throw new err_2.AontuError(nil.msg);
        }
        return undefined;
    }
}
exports.ConjunctVal = ConjunctVal;
function sameTerms(cj, t0, t1) {
    return 2 === cj.peg.length && cj.peg.includes(t0) && cj.peg.includes(t1);
}
const bareDirective = (t) => (true === t.isCloseFunc || true === t.isOpenFunc) && 0 === t.peg.length;
exports.bareDirective = bareDirective;
const isBag = (t) => true === t.isMap || true === t.isList;
const closes = (t) => true === t.isSeal && t.closed;
// A selection or a must that waits, or a choice or a wrapper with one in it: each reads what stands beside it.
const chooses = (t) => (true === t.isMatchFunc && true !== t.done) || 'must' === t.pending?.atom ||
    ((true === t.isDisjunct || true === t.isConjunct) && t.peg.some(chooses)) || (true === t.isPref && chooses(t.peg)) ||
    (true === t.isFunc && FuncBaseVal_1.WRAPPERS.has(t.funcname()) && t.peg.slice(0, 1).some(chooses));
const bagOrDrives = (t) => isBag(t) || true === t.isSeal || true === t.isTop || (0, unify_1.drives)(t);
// A path or a call whose value is still to come, which a seal at its place waits for (ruling 121).
const pending = (t) => true === t.isRef || (true === t.isFunc && !bareDirective(t) && type_1.DONE !== t.dc);
// A seal, or a call that says itself whether its value is sealed.
const sealsItself = (t) => true === t.isSeal || true === t.isCloseFunc || true === t.isOpenFunc;
// A member a sealed bag finds still to be made takes a seal of its own, which waits for its value (ruling 128).
function sealsMade(ctx, child) {
    const terms = true === child.isConjunct ? child.peg : [child];
    if (!terms.some(pending) || terms.some(sealsItself)) {
        return child;
    }
    const seal = new SealVal_1.SealVal({ closed: true, beneath: true }, ctx);
    const out = child.place(new ConjunctVal({ peg: [...terms, seal] }, ctx));
    out.path = child.path;
    return out;
}
// A bare directive still to fold, or a bag one sealed.
const sealish = (t) => true === t.isSeal || bareDirective(t) || true === t.dirSealed || true === t.shuts;
exports.sealish = sealish;
// Where `driven`, a staged call is read as it came to stand: a fold that waits shows its arguments as written.
function holdsRef(v, relative = false, driven = false) {
    let found = false;
    const seen = new Set();
    const visit = (t) => {
        found = found || (true === t.isRef && !(relative && t.absolute));
        const args = driven && true === t.staged ? t.given ?? t.written : undefined;
        args?.forEach((a) => (0, walk_1.walkVals)(a, visit, seen));
        return !found && undefined === args;
    };
    (0, walk_1.walkVals)(v, visit, seen);
    return found;
}
// A bare directive in the argument of copy, pref or super acts where the value lands, beside the
// call (decision 46); not in a meet with a peer or beside a path, which may hold or read the data.
// An open() leaves only copy's, as the value of pref or super keeps its argument's seals.
function landed(t, lift) {
    if (lift && (true === t.isCopyFunc || true === t.isPrefFunc || true === t.isSuperFunc) &&
        1 === t.peg.length && !holdsRef(t.peg[0])) {
        const inner = placeTerms(t.peg[0]);
        const lifts = (u) => bareDirective(u) && (true === t.isCopyFunc || true === u.isCloseFunc);
        const rest = inner.filter((u) => !lifts(u));
        if (0 < rest.length && rest.length < inner.length) {
            const call = t.make(undefined, {
                peg: [1 === rest.length ? rest[0] : new ConjunctVal({ peg: rest })],
                mark: { type: t.mark.type, hide: t.mark.hide },
            });
            call.site = t.site;
            call.path = t.path;
            call.copyMade = t.copyMade;
            return [...inner.filter(lifts), call];
        }
    }
    return [t];
}
// The terms a meet holds at its place, written as a chain or not.
function placeTerms(t) {
    return true === t.isConjunct && undefined === t.clash ? t.peg.flatMap(placeTerms) : landed(t, true);
}
// Normalize Conjunct:
// - flatten child conjuncts
// - consistent sorting of terms
function pends(v) {
    return true !== v.done && (true === v.isRef || true === v.isFunc || true === v.isConjunct);
}
// A default whose value is a call still to be made.
function waitsDefault(v) {
    return true === v.isPref ? (true === v.peg.isPref ? waitsDefault(v.peg) : pends(v.peg)) :
        true === v.isDisjunct && v.peg.some(waitsDefault);
}
function norm(terms, carried, lift) {
    let expand = [];
    for (const t of terms) {
        if (t.isConjunct && true !== t.own && undefined === t.clash) {
            if ((0, rider_1.rides)(t)) {
                carried.push(t);
            }
            for (const u of t.peg) {
                expand.push(...landed(u, lift).flatMap(SealVal_1.shutTerms));
            }
        }
        else {
            expand.push(...landed(t, lift).flatMap(SealVal_1.shutTerms));
        }
    }
    // Consistent ordering ensures order independent unification.
    // Skip sort when already in order (common case).
    let sorted = true;
    for (let i = 1; i < expand.length; i++) {
        if (expand[i - 1].cjo > expand[i].cjo) {
            sorted = false;
            break;
        }
    }
    if (!sorted) {
        expand.sort((a, b) => a.cjo - b.cjo);
    }
    // A repeated waiting match, check or default adds nothing, nor a residual met again.
    const seen = new Set();
    return expand.filter((t) => {
        const key = true === t.isRecurse ?
            '\u0000' + t.target.join('\u0000') :
            null != t.pending ? t.canon + '\u0000' + t.path.join('\u0000') :
                (true === t.isMatchFunc && true !== t.done) || (waitsDefault(t) && !(0, rider_1.rides)(t)) ? t.canon : undefined;
        return undefined === key || seen.size !== seen.add(key).size;
    });
}
// A spread's template meets each member without the marks written around
// it (ruling 39), through a meet and the other riders; a term rebuilt
// without them keeps its source's identity (spreadId), as members record it.
function unmarkedTemplate(cj, ctx) {
    const t = cj;
    if ((true === t.isHideFunc || true === t.isTypeFunc) && 0 < t.peg.length) {
        return unmarkedTemplate(t.peg[0], ctx);
    }
    const rider = true === t.isMetaFunc || true === t.isDeprecateFunc || true === t.isIdentFunc ||
        true === t.arrives;
    if (!rider && true !== t.isConjunct) {
        return cj;
    }
    if (undefined === t._unmarked) {
        const peg = rider ? [unmarkedTemplate(t.peg[0], ctx), ...t.peg.slice(1)] :
            t.peg.map((p) => unmarkedTemplate(p, ctx));
        t._unmarked = cj;
        if (peg.some((p, i) => p !== t.peg[i])) {
            t._unmarked = cj.clone(ctx);
            t._unmarked.peg = peg;
            t._unmarked._sid = (0, Val_1.spreadId)(cj);
        }
    }
    return t._unmarked;
} /* node:coverage ignore next 14 */
//# sourceMappingURL=ConjunctVal.js.map