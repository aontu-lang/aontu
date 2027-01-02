"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.DisjunctVal = void 0;
exports.meetRanked = meetRanked;
exports.unread = unread;
exports.unsettled = unsettled;
const type_1 = require("../type");
const err_1 = require("../err");
const exactjson_1 = require("../exactjson");
const unify_1 = require("../unify");
const rider_1 = require("../rider");
const utility_1 = require("../utility");
const top_1 = require("./top");
const NilVal_1 = require("../val/NilVal");
const PrefVal_1 = require("../val/PrefVal");
const FuncBaseVal_1 = require("../val/FuncBaseVal");
const RefVal_1 = require("../val/RefVal");
const admission_1 = require("../val/admission");
const JunctionVal_1 = require("../val/JunctionVal");
const ConjunctVal_1 = require("../val/ConjunctVal");
const PathVal_1 = require("../val/PathVal");
class DisjunctVal extends JunctionVal_1.JunctionVal {
    constructor(spec, ctx, _sites) {
        super(spec, ctx);
        this.isDisjunct = true;
        this.isGenable = true;
        this.cjo = 35000;
        this.prefsRanked = false;
        // An arm was lost to a kind, so a copy may have it.
        this.lostArm = false;
    }
    // NOTE: mutation!
    append(peer) {
        super.append(peer);
        this.prefsRanked = false;
        return this;
    }
    same(peer) {
        return true === peer?.isDisjunct && this.sameParts(peer) &&
            this.peg.every((arm, i) => arm.rank === peer.peg[i].rank);
    }
    unify(peer, ctx) {
        peer = peer ?? (0, top_1.top)();
        const te = ctx.explain && (0, utility_1.explainOpen)(ctx, ctx.explain, 'Disjunct', this, peer);
        // Reading an arm can change it in place.
        const written = undefined === this.reread && this.peg.some(RefVal_1.reads) ?
            this.clone(ctx, { path: this.path, dup: true }) : undefined;
        // An arm that isn't read yet is read, the peer held, before the disjunction meets the peer:
        // a default that reaches the arm stands as the arm it is whenever it settles (ruling 89).
        if (!peer.isTop && this.peg.some(ConjunctVal_1.pends) && !this.readArms(peer, ctx, written)) {
            const held = this.place(new ConjunctVal_1.ConjunctVal({ peg: [this, peer] }, ctx));
            (0, utility_1.explainClose)(te, held);
            return held;
        }
        if (!this.prefsRanked) {
            const ranked = this.rankPrefs(ctx);
            // A clash between equal-rank defaults refuses for the whole
            // disjunction (R2): the disagreement IS the answer.
            if (null != ranked && ranked.isNil) {
                return ranked;
            }
        }
        // What a path or a call gives meets the whole choice: arm by arm, each default would stand alone.
        const p = peer;
        if (!p.done && (true === p.isRef || true === p.isVar || true === p.isFunc)) {
            const out = peer.unify(this, ctx);
            (0, utility_1.explainClose)(te, out);
            return out;
        }
        let done = true;
        let oval = [];
        // The peer's annotations ride the result once, not each member, so a
        // disjunction met with itself is itself.
        const annotated = null != peer.meta || null != peer.deprecation ||
            null != peer.via || null != peer.through || null != peer.reldecl;
        const member = annotated ? peer.clone(ctx, { path: peer.path }) : peer;
        if (annotated) {
            member.meta = undefined;
            member.deprecation = undefined;
            member.via = undefined;
            member.through = undefined;
            member.reldecl = undefined;
        }
        if (member instanceof PrefVal_1.PrefVal ||
            member instanceof DisjunctVal && undefined !== (leadRank(this) ?? leadRank(member))) {
            const out = meetRanked(ctx, this, member);
            if (annotated) {
                (0, unify_1.ride)(out, undefined, peer);
            }
            (0, utility_1.explainClose)(te, out);
            return out;
        }
        const savedErr = ctx.err;
        const savedTrialMode = ctx._trialMode;
        const ownErr = Object.prototype.hasOwnProperty.call(ctx, 'err');
        const ownTrialMode = Object.prototype.hasOwnProperty.call(ctx, '_trialMode');
        ctx._trialMode = true;
        const ownUntaken = Object.prototype.hasOwnProperty.call(ctx, 'untaken');
        const savedUntaken = ctx.untaken;
        ctx.untaken = undefined;
        let gate = undefined;
        let waits = undefined;
        let lost = this.lostArm;
        try {
            for (let vI = 0; vI < this.peg.length; vI++) {
                const v = this.peg[vI];
                const trialErr = [];
                ctx.err = trialErr;
                const placed = true === v.fromPlace || (!peer.isTop && !(0, RefVal_1.reads)(v));
                const mine = (0, PrefVal_1.freshPeer)(ctx, member);
                oval[vI] = (0, unify_1.unite)((te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'DIST:' + vI) }) : ctx)
                    .holdArm(this.path, (0, PrefVal_1.prefInnerPeg)(v), member), v, mine, 'dj-peer');
                // An arm's path into its own place that names nothing fails the arm, once all has settled.
                if (0 < trialErr.length || holdsUnmetNil(oval[vI]) ||
                    (ctx.settle && !ctx.aside && undefined !== (0, PrefVal_1.strayIn)(ctx, oval[vI], this.path))) {
                    oval[vI] = NilVal_1.TRIAL_NIL;
                    lost = this.lose(written, trialErr) || lost;
                }
                else if (v instanceof PrefVal_1.PrefVal && !peer.isTop) {
                    // A candidate for the admission gate below: a non-pref,
                    // non-top peer met a preference inside this disjunction.
                    ;
                    (gate = gate ?? []).push([vI, mine]);
                }
                else if (true === v.parentType) {
                    oval[vI] = parentMarked(ctx, oval[vI], true);
                }
                if (!oval[vI].isNil) {
                    oval[vI].fromPlace = placed;
                }
                done = done && type_1.DONE === oval[vI].dc;
            }
            if (undefined !== gate) {
                // An arm `*x` is the arm `x` of rank one, with no parent type:
                // a peer its own value refuses kills it.
                for (const gated of gate) {
                    const gI = gated[0];
                    // The trial is against a CLONE: the preferred value must
                    // stay pristine for the surviving preference (the
                    // MatchFuncVal.resolve precedent).
                    const pref = this.peg[gI];
                    const tried = pref.tried?.[0] === gated[1] ? pref.tried.slice(1) :
                        pref.meetArm(ctx, (0, PrefVal_1.prefInnerPeg)(pref), member);
                    const met = tried[0];
                    if (undefined === met) {
                        oval[gI] = NilVal_1.TRIAL_NIL;
                        lost = this.lose(written, tried[1]) || lost;
                    }
                    else if (unsettled(met)) {
                        // Its gate can't answer yet, so the arm stands with no parent type to fall back on, where paths can read it.
                        const reads = unread(met);
                        const stands = oval[gI] instanceof PrefVal_1.PrefVal && (true === peer.isBag || !reads);
                        waits = reads ? !stands || true === waits : waits;
                        oval[gI] = stands ? oval[gI].armAlone(ctx) : oval[gI];
                    }
                }
            }
        }
        finally {
            if (ownTrialMode) {
                ctx._trialMode = savedTrialMode;
            }
            else {
                delete ctx._trialMode;
            }
            if (ownUntaken) {
                ;
                ctx.untaken = savedUntaken;
            }
            else {
                delete ctx.untaken;
            }
            if (ownErr) {
                ctx.err = savedErr;
            }
            else {
                delete ctx.err;
            }
        }
        // Remove duplicates, and normalize
        if (1 < oval.length) {
            for (let vI = 0; vI < oval.length; vI++) {
                oval.splice(vI, 1, ...flatArms(oval[vI]));
            }
            dedupArms(ctx, oval, false);
        }
        // Outside the 1<length block: a SINGLE-member disjunction (e.g. a
        // rankPrefs collapse) whose one member fails the trial or the
        // admission gate must reach the `empty` refusal below, not
        // return the trial sentinel as if it were the answer.
        oval = oval.filter(v => !v.isNil);
        // The last arm left is no choice, so while its gate can't answer the meet is tried again.
        if (true !== ctx.still && undefined !== waits && (waits || 1 === oval.length)) {
            const held = this.place(new ConjunctVal_1.ConjunctVal({ peg: [this, peer] }, ctx));
            (0, utility_1.explainClose)(te, held);
            return held;
        }
        let out;
        if (1 == oval.length) {
            out = oval[0] instanceof PrefVal_1.PrefVal ? oval[0].armAlone(ctx) : parentMarked(ctx, oval[0], false);
        }
        else if (0 == oval.length) {
            const nil = (0, err_1.makeNilErr)(ctx, 'empty', this, peer);
            return lost ? (0, err_1.overKind)(ctx, nil) : nil;
        }
        else {
            out = new DisjunctVal({ peg: oval }, ctx);
            this.place(out);
            out.dc = done ? type_1.DONE : this.dc + 1;
        }
        if (annotated) {
            (0, unify_1.ride)(out, undefined, peer);
        }
        (0, utility_1.explainClose)(te, out);
        return out;
    }
    // A copy makes again, where it lands, an arm lost to the kind a path read here (ruling 26).
    lose(written, errs) {
        const over = (0, err_1.lostToKind)(errs);
        if (over && undefined !== written) {
            written.lostArm = true;
            this.reread = [written];
        }
        return over;
    }
    // Reads each arm that isn't read yet; false where one still waits.
    readArms(peer, ctx, written) {
        const arms = [];
        for (const v of this.peg) {
            if (!(0, ConjunctVal_1.pends)(v)) {
                arms.push(v);
                continue;
            }
            const rctx = ctx.holdArm(this.path, (0, PrefVal_1.prefInnerPeg)(v), peer).holdRest(this.path, [peer]);
            rctx.err = [];
            rctx._trialMode = true;
            rctx.untaken = undefined;
            const read = (0, FuncBaseVal_1.offKind)(rctx, (0, PrefVal_1.prefInnerPeg)(v), peer) ?? (0, unify_1.unite)(rctx, v, (0, top_1.top)(), 'dj-read');
            if (0 === rctx.err.length && !read.isNil &&
                !(ctx.settle && !ctx.aside && undefined !== (0, PrefVal_1.strayIn)(rctx, read, this.path))) {
                read.fromPlace = v.fromPlace;
                arms.push(...flatArms(read));
            }
            else {
                this.lostArm = this.lose(written, rctx.err) || this.lostArm;
            }
        }
        this.peg = arms;
        this.prefsRanked = false;
        // An arm that waits for a check alone meets the peer as it is, once all has settled.
        return !arms.some((v) => (0, ConjunctVal_1.pends)(v) && !(true === ctx.settle && true === v.isConjunct && !v.peg.some(ConjunctVal_1.pends)));
    }
    rankPrefs(ctx) {
        const prefs = [];
        // A star over a call or a path adds to the rank of what it reads as (ruling 89).
        for (let vI = 0; vI < this.peg.length; vI++) {
            const v = this.peg[vI];
            if (v instanceof PrefVal_1.PrefVal && !v.peg.done && (true === v.peg.isRef || true === v.peg.isPrefFunc)) {
                const rctx = ctx.clone({ err: [], collect: true });
                const read = (0, unify_1.unite)(rctx, v.clone(ctx), (0, top_1.top)(), 'dj-rank');
                if (0 < rctx.err.length || true === read.isNil) {
                    continue;
                }
                if (!read.peg?.done) {
                    return undefined;
                }
                this.peg[vI] = read;
            }
        }
        for (let vI = 0; vI < this.peg.length; vI++) {
            const v = this.peg[vI];
            if (v.isDisjunct) {
                const subrank = v.rankPrefs(ctx);
                if (null != subrank && subrank.isNil) {
                    return subrank;
                }
                if (subrank instanceof PrefVal_1.PrefVal) {
                    this.peg[vI] = subrank;
                }
            }
            if (this.peg[vI] instanceof PrefVal_1.PrefVal) {
                prefs.push(vI);
            }
        }
        // Only the defaults the rank rule picks fold.
        const lead = Math.min(...prefs.map((vI) => this.peg[vI].rank));
        const written = this.peg.slice();
        let first = undefined;
        let at = undefined;
        for (const vI of prefs) {
            const pref = this.peg[vI];
            if (lead === pref.rank && undefined === at) {
                at = vI;
            }
            else if (lead === pref.rank) {
                // Twins that differ in their output records do not fold into one.
                const folded = (0, rider_1.sameRec)(pref, this.peg[at]) ? pref.unify(this.peg[at], ctx) :
                    (0, err_1.makeNilErr)(ctx, 'pref_rank_clash', pref, this.peg[at], 'unify');
                if (folded.isNil) {
                    return folded;
                }
                this.peg[at] = folded;
                // The arms the fold stands for stay at rank 0, so the disjunction admits no wider.
                this.peg[vI] = unranked(written[vI], ctx);
                first = at;
            }
        }
        if (undefined !== first) {
            this.peg.splice(first + 1, 0, unranked(written[first], ctx));
        }
        this.peg = this.peg.filter((p) => null != p);
        this.prefsRanked = true;
        if (1 === this.peg.length && this.peg[0] instanceof PrefVal_1.PrefVal) {
            return this.peg[0];
        }
        return undefined;
    }
    clone(ctx, spec) {
        let out = super.clone(ctx, spec);
        return out;
    }
    getJunctionSymbol() {
        return '|';
    }
    gen(ctx) {
        if (0 < this.peg.length) {
            // Ranking may not have run when gen is reached without a prior
            // unify (a library caller generating a freshly parsed tree), and
            // it is what guarantees at most one preference stands here.
            if (!this.prefsRanked) {
                this.rankPrefs(ctx);
            }
            const toward = ctx?._toward;
            if (undefined !== toward && 1 < this.peg.length && this.peg.some((arm) => (0, admission_1.armAdmits)(true === arm.isPref ? arm.peg : arm, ctx, toward.v))) {
                return toward.v;
            }
            const best = this.arm();
            if (!(best instanceof PrefVal_1.PrefVal) && 1 < this.peg.length) {
                const read = armsAlike(this.peg, ctx, true);
                const alike = undefined === read || true === ctx.plain ? read : armsAlike(this.peg, ctx, false);
                if (undefined !== alike) {
                    return alike.out;
                }
                const nerr = (0, err_1.makeNilErr)(ctx, 'disjunct_no_gen', this);
                (0, err_1.descErr)(nerr, ctx);
                ctx?.adderr(nerr);
                if (null == ctx || !ctx.collect) {
                    throw new err_1.AontuError(nerr.msg, [nerr]);
                }
                return undefined;
            }
            return best.gen(ctx);
        }
        return super.gen(ctx);
    }
    // What the choice comes to: its best default, or any of its arms where they are alike.
    arm() {
        const prefs = this.peg.filter((v) => v instanceof PrefVal_1.PrefVal);
        return 0 === prefs.length ? this.peg[0] : prefs.reduce((best, p) => p.rank < best.rank ? p : best);
    }
}
exports.DisjunctVal = DisjunctVal;
// A default's parent type is no arm of the disjunction the default reaches (ruling 89).
function flatArms(v) {
    const arms = true === v.isDisjunct ? v.peg.filter((m) => true !== m.parentType) : [v];
    arms.forEach((m) => m.fromPlace = v.fromPlace);
    return arms;
}
// The arm preferring nothing, however deep its disjunctions go.
function unranked(v, ctx) {
    const arm = (0, PrefVal_1.prefInnerPeg)(v);
    return true === arm.isDisjunct ?
        arm.place(new DisjunctVal({ peg: arm.peg.map((a) => unranked(a, ctx)) }, ctx)) : arm;
}
function inParts(v, which) {
    const parts = true === v.isBag || true === v.isJunction || true === v.isFunc || true === v.isOp;
    return parts && Object.values(v.peg).some(which);
}
function unread(v, which) {
    const n = (0, PrefVal_1.prefInnerPeg)(v);
    return true === n.isRef ? undefined === which || which(n) : inParts(n, (k) => unread(k, which));
}
// Whether a path, a call, a sum, or a check in it still waits; a kind that nothing meets waits for nothing.
function unsettled(v) {
    const n = true === v.isExpect ? v.peg : (0, PrefVal_1.prefInnerPeg)(v);
    return true !== n.done && (true === n.isRef || true === n.isFunc || true === n.isOp || null != n.pending ||
        inParts(n, unsettled));
}
// A mark on one arm cannot hide its visible twin. Compare a marked bag
// without the marks the wrapper put on its members, leaving the arm intact.
function unmarkedBagArm(ctx, v) {
    if (!v.isBag) {
        return v;
    }
    return (0, utility_1.walk)(v.clone(ctx, { dup: true }), (_, t) => {
        t.mark.type = false;
        t.mark.hide = false;
        return t;
    });
}
function dedupArms(ctx, oval, ranked) {
    // Dedup: duplicate Vals in the disjunct are replaced with the
    // trial sentinel, which is filtered out a few lines below.
    for (let vI = 0; vI < oval.length; vI++) {
        for (let kI = vI + 1; kI < oval.length; kI++) {
            const a = oval[vI];
            const b = oval[kI];
            // Twin defaults leave the value at rank 0 beside the default, as the fold does.
            const plain = !ranked && true === a.isPref && true === b.isPref && a.rank === b.rank ?
                unranked(a, ctx) : NilVal_1.TRIAL_NIL;
            const markedA = a.mark.hide || a.mark.type;
            const markedB = b.mark.hide || b.mark.type;
            const [keep, drop] = markedA && !markedB ? [b, a] : [a, b];
            const other = markedA !== markedB && keep.isBag ? unmarkedBagArm(ctx, drop) : drop;
            if (other.same(keep) && (0, rider_1.sameRec)(b, a)) {
                oval[vI] = eitherRead(ctx, keepRiders(ctx, keep, drop), a, b);
                oval[kI] = plain;
                continue;
            }
            if (true === a.isPref && true === b.isPref
                && (0, PrefVal_1.prefInnerPeg)(a).same((0, PrefVal_1.prefInnerPeg)(b)) && (0, rider_1.sameRec)(a, b)) {
                if (a.rank <= b.rank) {
                    oval[vI] = eitherRead(ctx, keepRiders(ctx, a, b), a, b);
                    oval[kI] = plain;
                }
                else {
                    oval[kI] = eitherRead(ctx, keepRiders(ctx, b, a), a, b);
                    oval[vI] = plain;
                    break;
                }
            }
            // A plain arm the ranked meet makes beside a preferred one of the
            // same value adds nothing to it.
            else if (ranked && (true === a.isPref) !== (true === b.isPref)
                && (0, PrefVal_1.prefInnerPeg)(a).same((0, PrefVal_1.prefInnerPeg)(b)) && (0, rider_1.sameRec)(a, b)) {
                oval[vI] = eitherRead(ctx, true === a.isPref ? keepRiders(ctx, a, b) : keepRiders(ctx, b, a), a, b);
                oval[kI] = NilVal_1.TRIAL_NIL;
            }
        }
    }
}
// Arms alike where the choice stands may read apart in a copy, so the one kept stands for each there.
function eitherRead(ctx, kept, a, b) {
    if (!(0, RefVal_1.holdsReread)(a) && !(0, RefVal_1.holdsReread)(b)) {
        return kept;
    }
    const written = [a, b].map((v) => {
        const terms = (0, unify_1.rereadTerms)(v);
        return 0 === terms.length ? v : 1 === terms.length ? terms[0] : v.place(new ConjunctVal_1.ConjunctVal({ peg: terms }, ctx));
    });
    const out = kept.clone(ctx, { path: kept.path });
    out.reread = [a.place(new DisjunctVal({ peg: written }, ctx))];
    out.fromPlace = a.fromPlace && b.fromPlace;
    return out;
}
// With such a default the two are held, and meet once it's made: arm by arm, each meet before that would multiply the arms.
function meetRanked(ctx, a, b) {
    if (true !== ctx.still && ((0, ConjunctVal_1.waitsDefault)(a) || (0, ConjunctVal_1.waitsDefault)(b))) {
        const held = a.place(new ConjunctVal_1.ConjunctVal({ peg: [a, b] }, ctx));
        held.waits = true;
        return held;
    }
    const arms = meetArms(ctx, a, b);
    return 0 === arms.length ? (0, err_1.makeNilErr)(ctx, 'empty', a, b) : armsVal(ctx, a, arms);
}
function nodeOf(v) {
    return v instanceof DisjunctVal || v instanceof PrefVal_1.PrefVal;
}
// A preferred arm's preference layers carry its riders through the meet.
function armOf(v, par) {
    return v instanceof PrefVal_1.PrefVal ? [[v.rank + 1, (0, PrefVal_1.prefInnerPeg)(v), prefLayers(v)]] :
        v instanceof DisjunctVal ? v.peg.flatMap((m) => armOf(m, m.parentType)) : [[0, v, [], par]];
}
function prefLayers(v) {
    const out = [];
    for (let p = v; true === p?.isPref; p = p.peg) {
        out.push(p);
    }
    return out;
}
// A lone preference `*x` is `x | super(x)`, the second arm marked as its parent type.
function armsOf(v, par) {
    return v instanceof PrefVal_1.PrefVal ? [[v.rank + 1, (0, PrefVal_1.prefInnerPeg)(v), []], [0, v.superpeg, [], true]] : armOf(v, par);
}
function leadRank(v) {
    const ranks = armsOf(v).map((p) => p[0]).filter((r) => 0 < r);
    return 0 === ranks.length ? undefined : Math.min(...ranks);
}
// A parent type keeps its mark where it narrows, and gives way to an arm a document wrote.
function meetArms(ctx, a, b, ka, kb) {
    if (!nodeOf(a) && !nodeOf(b)) {
        const met = (0, FuncBaseVal_1.trialUnify)(ctx, (0, PrefVal_1.freshPeer)(ctx, a), (0, PrefVal_1.freshPeer)(ctx, b));
        return undefined === met ? [] :
            armsOf(met, ('par' === ka || 'par' === kb) && 'writ' !== ka && 'writ' !== kb);
    }
    const ra = leadRank(a);
    const rb = leadRank(b);
    if (undefined !== ra && ra === rb) {
        return tieArms(ctx, ra, a, b);
    }
    return undefined !== ra && (undefined === rb || ra < rb) || undefined === rb && nodeOf(a) ?
        spread(ctx, a, armsOf(a), (x, kx) => meetArms(ctx, x, b, kx, kb)) :
        spread(ctx, a, armsOf(b), (y, ky) => meetArms(ctx, a, y, ka, ky));
}
function spread(ctx, home, arms, meet) {
    return arms.flatMap(([r, v, s, par]) => ranked(ctx, home, r, meet(v, 0 < r ? undefined : par ? 'par' : 'writ'), s));
}
function ranked(ctx, home, r, arms, s) {
    return 0 === arms.length ? [] : 0 === r ? arms : [[r, armsVal(ctx, home, arms), s]];
}
function tieArms(ctx, r, a, b) {
    const at = (v) => armsOf(v).filter((p) => p[0] === r);
    const off = (v) => armsOf(v).filter((p) => p[0] !== r);
    const pairs = at(a).flatMap((p) => at(b).map((q) => [meetArms(ctx, p[1], q[1]), [...p[2], ...q[2]]]));
    const live = pairs.some((m) => 0 < m[0].length);
    const k = live ? r + 1 : r;
    const arms = [
        ...pairs.flatMap((m) => ranked(ctx, a, r, m[0], m[1])),
        ...at(a).flatMap((p) => ranked(ctx, a, k, spread(ctx, a, off(b), (y, ky) => meetArms(ctx, p[1], y, undefined, ky)), p[2])),
        ...at(b).flatMap((q) => ranked(ctx, a, k, spread(ctx, a, off(a), (x, kx) => meetArms(ctx, x, q[1], kx)), q[2])),
    ];
    // Parent types on both sides meet in the parent type of the default the sides make.
    const kind = (arms) => arms.every((p) => true === p[3]) ? 'par' : 'writ';
    const rest = meetArms(ctx, armsVal(ctx, a, off(a)), armsVal(ctx, a, off(b)), kind(off(a)), kind(off(b)));
    return [...(live ? ranked(ctx, a, r, arms, []) : arms), ...rest];
}
// A member's mark is set on a copy, so the value met stays as it was.
function parentMarked(ctx, v, par) {
    if (par === (true === v.parentType)) {
        return v;
    }
    const out = v.clone(ctx, { path: v.path });
    out.parentType = par ? true : undefined;
    return out;
}
function armsVal(ctx, home, arms) {
    const pegs = arms.map(([r, v, s, par]) => {
        for (let rI = 0; rI < r; rI++) {
            v = (rI === r - 1 ? s[0] ?? v : v).place(new PrefVal_1.PrefVal({ peg: v }, ctx));
        }
        for (const layer of s) {
            (0, unify_1.ride)(v, layer, undefined);
        }
        return 0 === r ? parentMarked(ctx, v, true === par) : v;
    });
    dedupArms(ctx, pegs, true);
    const kept = pegs.filter((v) => !v.isNil);
    if (1 === kept.length) {
        const one = (0, PrefVal_1.prefInnerPeg)(kept[0]).clone(ctx);
        // A preferred arm carries its own marks, even when the value inside it is hidden.
        one.mark.hide = kept[0].mark.hide;
        one.mark.type = kept[0].mark.type;
        (0, unify_1.ride)(one, kept[0], undefined);
        one.parentType = undefined;
        return one;
    }
    const out = home.place(new DisjunctVal({ peg: kept }, ctx));
    out.dc = arms.every((p) => type_1.DONE === p[1].dc) ? type_1.DONE : home.dc + 1;
    return out;
}
// Generated output with the number KINDS the JSON loses: `1` and
// `1.0` generate the same digits, and are still different values.
// A member dropped as a duplicate leaves its riders on the survivor, at
// every depth, so the join is as order-free as the meet.
function keepRiders(ctx, keep, drop, sends = true) {
    if (!ridden(drop)) {
        return keep;
    }
    const out = keep.clone(ctx, { dup: true });
    (0, unify_1.ride)(out, keep, drop);
    // The twins' links are both sent only where neither outranks the other.
    sends = sends && !(true === keep.isPref && true === drop.isPref && keep.rank !== drop.rank);
    if (sends) {
        out.flows = (0, PathVal_1.joinFlows)(out.flows, drop.flows);
    }
    if (true === drop.isPref && true !== out.isPref) {
        // A twin of a higher rank holds one more preference layer.
        return keepRiders(ctx, out, drop.peg, sends);
    }
    if (true === out.isPref) {
        out.peg = keepRiders(ctx, out.peg, drop.peg, sends);
        return out;
    }
    for (const k of inParts(out, () => true) ? Object.keys(out.peg) : []) {
        const twins = true === out.isConjunct ? drop.peg.filter((t) => t.same(out.peg[k])) : [drop.peg[k]];
        out.peg[k] = twins.reduce((kept, t) => keepRiders(ctx, kept, t, sends), out.peg[k]);
    }
    return out;
}
function ridden(v) {
    return null != v.deprecation || null != v.meta || null != v.flows || null != v.reldecl ||
        inParts(v, ridden) || (true === v.isPref && ridden(v.peg));
}
// Read plain first: values that differ stay apart though an option writes them alike.
function armsAlike(arms, ctx, plain) {
    const gctx = ctx.clone({ err: [], collect: true });
    gctx.plain = plain;
    let first;
    for (let gI = 0; gI < arms.length; gI++) {
        const gout = arms[gI].gen(gctx);
        if (0 < gctx.err.length || undefined === gout) {
            return undefined;
        }
        if (0 === gI) {
            first = gout;
        }
        else if (genShape(arms[gI], gout) !== genShape(arms[0], first)) {
            return undefined;
        }
    }
    return { out: first };
}
function genShape(v, out) {
    // A bag may stand beside its checks.
    const held = true === v?.isPref ? v.peg : true === v?.isDisjunct ? v.arm() :
        true === v?.isConjunct ? v.peg.find((t) => true === t.isBag) : undefined;
    if (undefined !== held) {
        return genShape(held, out);
    }
    if ('number' === typeof out && true === v?.isScalar) {
        return (true === v.isInteger ? 'i' : true === v.isNumber ? 'f' : 'n') + (0, exactjson_1.exactJSON)(out);
    }
    if (null != out && 'object' === typeof out && !Array.isArray(out) && true === v?.isMap) {
        return '{' + Object.keys(out).sort().map((k) => JSON.stringify(k) + ':' + genShape(v.peg[k], out[k])).join(',') + '}';
    }
    // Generation drops marked and absent elements, so pair what remains.
    const kids = true === v?.isList ? v.peg.filter((c) => !(c.mark?.type || c.mark?.hide) && true !== c.isAbsent &&
        true !== c.isMaybeFunc) : [];
    if (Array.isArray(out) && kids.length === out.length) {
        return '[' + out.map((o, i) => genShape(kids[i], o)).join(',') + ']';
    }
    return (0, exactjson_1.exactJSON)(out);
}
// An arm that holds a written nil at a member it must have refuses (ruling 54).
function holdsUnmetNil(v) {
    const unmet = (c) => (true === c?.isNil && 'literal_nil' === c.why) || holdsUnmetNil(c);
    return true === v?.isMap ?
        Object.keys(v.peg).some((k) => !v.optionalKeys.includes(k) && unmet(v.peg[k])) :
        true === v?.isList && v.peg.some(unmet);
} /* node:coverage ignore next 9 */
//# sourceMappingURL=DisjunctVal.js.map