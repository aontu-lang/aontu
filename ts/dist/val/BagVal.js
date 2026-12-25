"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.BagVal = void 0;
exports.templateKey = templateKey;
exports.joinSeals = joinSeals;
exports.keyTable = keyTable;
exports.putKey = putKey;
exports.templateDeclares = templateDeclares;
exports.sizingResidue = sizingResidue;
exports.bagGenable = bagGenable;
exports.unexpanded = unexpanded;
exports.undecided = undecided;
const utility_1 = require("../utility");
const err_1 = require("../err");
const hints_1 = require("../hints");
const walk_1 = require("../walk");
const Val_1 = require("./Val");
const admission_1 = require("./admission");
const ConjunctVal_1 = require("./ConjunctVal");
const NilVal_1 = require("./NilVal");
const FeatureVal_1 = require("./FeatureVal");
const ExpectVal_1 = require("./ExpectVal");
const keyorder_1 = require("../keyorder");
const aliasname_1 = require("../aliasname");
const genwrite_1 = require("./genwrite");
class BagVal extends FeatureVal_1.FeatureVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isBag = true;
        this.isGenable = true;
        this.closed = false;
        this.opened = false;
        // Sealed by a bare close(), taking every term at its place (decision 44); the data, which it refuses.
        this.dirSealed = false;
        this.isData = false;
        // Closed by a close() around the template that holds it, which a copy lifts (ruling 164).
        this.lent = false;
        // What a close() around it covers and a copy brings back: a bare close()'s seal, and an open().
        this.dirUnder = false;
        this.openUnder = false;
        this.optionalKeys = [];
        this.aliasKeys = [];
        // THE NAMES THIS FILE PUBLISHES, read at parse time by a destructure,
        // so they do not travel through unify the way aliasKeys does.
        this.exportKeys = [];
        this.spread = {
            cj: undefined,
        };
    }
    clone(ctx, spec) {
        const bag = super.clone(ctx, spec);
        // Its own spread, so a template the clone is given stays the clone's.
        bag.spread = { cj: this.spread.cj };
        return bag;
    }
    // Members share a template that reads nothing where it stands.
    spreadClone(ctx) {
        return this.isPathDependent ? super.spreadClone(ctx) : this;
    }
    handleExpectedVal(key, val, parent, ctx) {
        if (val.isGenable || val.isOp || [val, this].some((v) => v.mark.type || v.mark.hide)) {
            return val;
        }
        const expectVal = new ExpectVal_1.ExpectVal({ peg: val.isExpect ? val.peg : val }, ctx);
        expectVal.key = key;
        expectVal.parent = parent;
        return expectVal;
    }
    same(peer) {
        if (this === peer) {
            return true;
        }
        if (null == peer || true !== peer.isBag) {
            return false;
        }
        if (this.isMap !== peer.isMap ||
            this.closed !== peer.closed ||
            this.mark.type !== peer.mark.type ||
            this.mark.hide !== peer.mark.hide) {
            return false;
        }
        const scj = this.spread?.cj;
        const pcj = peer.spread?.cj;
        if ((null == scj) !== (null == pcj) ||
            (null != scj && null != pcj && templateKey(scj, false) !== templateKey(pcj, false))) {
            return false;
        }
        const keys = Object.keys(this.peg);
        if (keys.length !== Object.keys(peer.peg).length) {
            return false;
        }
        if (this.optionalKeys.length !== peer.optionalKeys.length ||
            this.optionalKeys.some((k) => !peer.optionalKeys.includes(k))) {
            return false;
        }
        for (const k of keys) {
            const mine = this.peg[k];
            const theirs = peer.peg[k];
            if (null == mine || null == theirs || !this.samePart(mine, theirs)) {
                return false;
            }
        }
        return true;
    }
    gen(ctx) {
        let out = this.isMap ? {} : [];
        if ((this.mark.type || this.mark.hide) && true !== ctx?.probe) {
            return undefined;
        }
        const outer = ctx?.genat;
        let entries = (0, utility_1.items)(this.peg);
        if (this.isMap) {
            entries = entries
                .slice()
                .sort((a, b) => (0, keyorder_1.cmpCodePoint)(String(a[0]), String(b[0])));
        }
        let stalled = false;
        for (let item of entries) {
            const p = item[0];
            let child = item[1];
            const at = [...this.path, String(p)];
            if (true !== child.isScalar && true !== child.isExpect && true !== child.isNil && child.path.join('\u0000') !== at.join('\u0000')) {
                child = child.clone(ctx, { path: at });
                (0, Val_1.repathInstance)(child, at);
            }
            if ((child.mark.type || child.mark.hide || (0, Val_1.pendingMarkWrapper)(child)) && true !== ctx?.probe) {
                continue;
            }
            // An alias declaration contributes no field, and unlike a marked
            // one it is skipped even under `probe`: the probe descends
            // through output marks to check what a `--at` anchor really
            // holds, and an alias is not part of the document at all.
            if (this.aliasKeys.includes('' + p)) {
                continue;
            }
            const optional = this.optionalKeys.includes('' + p);
            // Past a member that can't generate, the rest still say what else is incomplete.
            if (stalled) {
                if (null != ctx && !optional && bagGenable(child)) {
                    const sctx = ctx.clone({ err: [], collect: true });
                    child.gen(towardAt(this, sctx, p, out, at));
                    sctx.err.filter((e) => 'incomplete' === (0, hints_1.codeClass)(e.why))
                        .forEach((e) => ctx.adderr(e));
                }
                continue;
            }
            // Lists append compactly, as in Go: a skipped element leaves no hole at its index.
            const put = (v) => {
                if (this.isMap) {
                    putKey(out, String(p), v);
                }
                else {
                    out.push(v);
                }
            };
            // An optional disjunct is dropped unresolved or empty, as any optional is.
            if (child.isDisjunct && optional) {
                const dctx = ctx.clone({ err: [], collect: true });
                let cval = child.gen(towardAt(this, dctx, p, out, at));
                if (raiseParse(dctx, child, ctx) || undefined === cval || (0, Val_1.empty)(cval)) {
                    continue;
                }
                put(cval);
            }
            else if (bagGenable(child) && !heldRefuses(child, ctx)) {
                const cctx = optional ? ctx.clone({ err: [], collect: true }) : ctx;
                let cval = child.gen(towardAt(this, cctx, p, out, at));
                if (optional &&
                    (raiseParse(cctx, child, ctx) || undefined === cval || (0, Val_1.empty)(cval))) {
                    continue;
                }
                // A child that generates nothing contributes nothing: setting
                // `undefined` would leave husk entries like {"q k": undefined}
                // (the Go port also drops such children). Any real failure has
                // already been recorded on ctx and raises below.
                if (undefined === cval) {
                    continue;
                }
                put(cval);
            }
            else if (child.isNil) {
                ctx.adderr(child);
            }
            else if (!optional) {
                const prefix = this.isMap ? 'map' : 'list';
                let code = this.closed ? prefix + 'val_required' : prefix + 'val_no_gen';
                let va = child;
                let vb = undefined;
                if (va.isExpect) {
                    code = prefix + 'val_spread_required';
                    if (va.parent) {
                        vb = new NilVal_1.NilVal({}, ctx);
                        va.parent.place(vb);
                    }
                    va = va.peg;
                }
                const details = { key: p };
                const nerr = (0, err_1.makeNilErr)(ctx, code, va, vb, undefined, details);
                nerr.path = [...this.path, p];
                stalled = true;
            }
        }
        if (null != ctx) {
            ctx.genat = outer;
        }
        return (0, genwrite_1.genWrites)(ctx, this) ? (0, genwrite_1.genWriteBag)(ctx, this, out) : out;
    }
} /* node:coverage ignore next 6 */
exports.BagVal = BagVal;
function towardAt(bag, ctx, p, out, at) {
    const tctx = undefined === ctx?._toward ? ctx :
        (0, admission_1.towardMember)(ctx, bag.isMap ? String(p) : out.length);
    if (null != tctx) {
        tctx.genat = at;
    }
    return tctx;
}
// An optional key drops what does not resolve, never a parse refusal.
function raiseParse(gctx, child, ctx) {
    const refusal = 0 < gctx.err.length ? (0, walk_1.parseNilIn)(child) : undefined;
    if (undefined === refusal) {
        return false;
    }
    refusal.gen(ctx);
    return true;
}
// A key is data, never a property lookup: a key table has no prototype.
// A template's identity: its canon, and the pending links and the seals that canon leaves out.
function templateKey(cj, lent = true) {
    const links = true === cj.isPendingLink ? [cj]
        : true === cj.isConjunct ? cj.peg.filter((t) => true === t.isPendingLink) : [];
    return cj.canon + links.map((l) => '\x00' + l.tval.canon).join('') + seals(cj, '', lent);
}
// Each seal a value holds, by its place: a sealed bag, and a seal that arrives. With `lent`, a seal a copy
// lifts from a template is told from one it keeps.
function seals(v, at, lent) {
    const peg = v.peg;
    const kids = true === v.isMap ? Object.keys(peg).sort().map((k) => [k, peg[k]]) :
        true === v.isPref ? [['', peg]] :
            true === v.isList || true === v.isConjunct || true === v.isDisjunct || true === v.isFunc ?
                peg.map((t, i) => [i, t]) : [];
    return (true === v.closed || true === v.arrives ? (lent && v.lent && !v.dirUnder ? '\x03' : '\x01') + at : '') +
        kids.map(([k, t]) => seals(t, at + '\x02' + k, lent)).join('') +
        (null == v.spread?.cj ? '' : seals(v.spread.cj, at + '\x02&', lent));
}
// What a copy makes of the seal on the meet of two bags: a seal lent on each side is lent, and a bare close()'s
// is kept where no close() written beside it seals the other.
function joinSeals(out, a, b) {
    const sealed = [a, b].filter((v) => true === v.closed);
    const dir = (v) => true === v.dirSealed || true === v.dirUnder;
    const kept = sealed.filter((v) => true !== v.lent || dir(v));
    out.lent = sealed.some((v) => true === v.lent) && sealed.every((v) => true === v.lent || true === v.dirSealed);
    out.dirUnder = 0 < kept.length && kept.every(dir);
    out.openUnder = true === a.openUnder || true === b.openUnder;
}
function keyTable() {
    return Object.create(null);
}
// A generated object keeps its prototype, so `__proto__` is defined.
function putKey(out, key, val) {
    if ('__proto__' === key) {
        Object.defineProperty(out, key, {
            value: val, writable: true, enumerable: true, configurable: true,
        });
    }
    else {
        out[key] = val;
    }
}
// A template stands below the root, so a declaration in it is refused there.
function templateDeclares(bag, ctx) {
    const cj = bag.spread?.cj;
    const t = undefined === cj ? undefined : (0, ConjunctVal_1.unmarkedTemplate)(cj, ctx);
    if (true !== t?.isMap) {
        return undefined;
    }
    const named = (0, aliasname_1.declaredName)(t.aliasKeys) ??
        (0 < (t.exportKeys ?? []).length ? aliasname_1.EXPORT_DECL_NAME : undefined);
    if (undefined === named) {
        return undefined;
    }
    const nv = new NilVal_1.NilVal({ why: 'alias_not_toplevel' });
    nv.site = t.site;
    nv.path = [...bag.path, named];
    return nv;
}
// A conjunct of exactly one sizing constraint and one container: the
// shape ConstraintVal.admitContainer leaves when its reading is still
// provisional, and the one ConjunctVal.gen knows how to finish. Kept
// here rather than as a flag on the conjunct because it is a question
// about the TERMS, and they can change until the meet converges.
function sizingResidue(v) {
    if (true !== v?.isConjunct || 2 !== v.peg?.length) {
        return undefined;
    }
    const [a, b] = v.peg;
    const con = true === a?.isConstraint ? a :
        true === b?.isConstraint ? b : undefined;
    const bag = true === a?.isConstraint ? b : a;
    return undefined !== con && (true === bag?.isMap || true === bag?.isList) ?
        { con, bag } : undefined;
}
// A path value whose held residual refuses its address waits, as a kind does.
function heldRefuses(child, ctx) {
    const refused = child.heldBy?.refusalOf(child, ctx);
    return undefined !== refused && 'trial_budget' !== refused.why;
}
function bagGenable(child) {
    // The recursive residual carries its own generation refusal
    // (recursion_unexpanded), which names the schema and the site --
    // the bag's generic residue error would bury both.
    return undefined !== unexpanded(child)
        || true === child.isScalar
        || true === child.isAbsent
        || true === child.isMap
        || true === child.isList
        || true === child.isPref
        || (true === child.isRef && !child.stalled())
        || true === child.isDisjunct
        || true === child.isNil
        || true === child.isGraphAtom
        || undefined !== sizingResidue(child);
}
// The recursion that a value comes to with nothing beside it but what an expansion copied.
function unexpanded(v) {
    const rest = true === v.isConjunct ? v.peg.filter((t) => undefined === t.copied || true === t.isRecurse) : [v];
    return 1 === rest.length && true === rest[0].isRecurse ? rest[0] : undefined;
}
// A container template waits for a member that has not decided: a maybe still to answer, or a call or a
// meet over one. Where `marks`, a hide() or a type() still to be made counts too.
function undecided(child, marks = false) {
    if (true === child.done) {
        return false;
    }
    if (true === child.isMaybeFunc || (marks && (true === child.isHideFunc || true === child.isTypeFunc))) {
        return true;
    }
    return (true === child.isFunc || true === child.isOp || true === child.isConjunct) &&
        child.peg.some((a) => undecided(a, marks));
}
//# sourceMappingURL=BagVal.js.map