"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.takes = exports.SealVal = void 0;
exports.sealCjo = sealCjo;
exports.shutLater = shutLater;
exports.shutTerms = shutTerms;
exports.sealTree = sealTree;
exports.sealBag = sealBag;
exports.sealChild = sealChild;
exports.bagOf = bagOf;
exports.joinSeals = joinSeals;
exports.fixSeals = fixSeals;
exports.markedElement = markedElement;
exports.plainCopy = plainCopy;
exports.liftCopy = liftCopy;
exports.dropPendingMarkWrappers = dropPendingMarkWrappers;
const type_1 = require("../type");
const utility_1 = require("../utility");
const ConjunctVal_1 = require("./ConjunctVal");
const aliasname_1 = require("../aliasname");
const FeatureVal_1 = require("./FeatureVal");
const top_1 = require("./top");
const Val_1 = require("./Val");
// `close()` and `open()` with no argument. `close()` folds LAST in a conjunct, so it closes the whole meet rather than
// the first term it finds; `open()` folds first, so it lifts a seal before anything is added.
class SealVal extends FeatureVal_1.FeatureVal {
    constructor(spec, ctx) {
        super({ ...spec, peg: [] }, ctx);
        this.isSeal = true;
        this.closed = true === spec.closed;
        this.beneath = true === spec.beneath;
        this.lent = true === spec.lent;
        this.cjo = sealCjo(this.closed);
        this.dc = type_1.DONE;
    }
    clone(ctx, spec) {
        return super.clone(ctx, { closed: this.closed, beneath: this.beneath, lent: this.lent, ...(spec ?? {}) });
    }
    unify(peer, ctx) {
        const p = peer;
        if (null == p || true === p.isTop) {
            return this;
        }
        if (true === p.isSeal) {
            return this.closed || !p.closed ? this : p;
        }
        // A copy, not the peer: a disjunction trials every alternative against one, and a seal set in place would leak.
        if (true === p.isMap || true === p.isList) {
            if (this.beneath) {
                return sealChild(ctx, p, true, undefined, this.lent);
            }
            const out = p.clone(ctx, { dup: true });
            sealBag(out, this.closed, true);
            return out;
        }
        return this.closed ? shutLater(ctx, p) : peer;
    }
    get canon() {
        return this.closed ? 'close()' : 'open()';
    }
    same(peer) {
        return true === peer?.isSeal && this.closed === peer.closed;
    }
} /* node:coverage ignore next 2 */
exports.SealVal = SealVal;
function sealCjo(closed) {
    return closed ? 130000 : 25000;
}
// A name's body stands where the name is used, so its bare close() waits on a term that holds no key (ruling 161).
function shutLater(ctx, t) {
    if ((true !== t.isMapKind && true !== t.isListKind && true !== t.isConstraint) ||
        !aliasname_1.ALIAS_NAME_RE.test((0, aliasname_1.aliasBareName)('' + ctx.path[0]))) {
        return t;
    }
    const out = t.clone(ctx, { path: t.path });
    out.shuts = true;
    return out;
}
// The terms a term adds to a meet: the close() that waits on it acts there.
function shutTerms(t) {
    if (true !== t.shuts) {
        return [t];
    }
    const bare = Object.assign(Object.create(Object.getPrototypeOf(t)), t);
    bare.shuts = undefined;
    return [bare, new SealVal({ closed: true })];
}
// Where a seal is lifted and none is set.
function arms(v) {
    return true === v?.isJunction ? v.peg : true === v?.isPref ? [v.peg] : [];
}
// The one map or list a meet holds beside its checks, whose keys are the meet's; any other value itself.
function bagOf(v) {
    const held = true === v?.isConjunct ? v.peg.filter((t) => true !== t.isConstraint) : [];
    return 1 === held.length ? held[0] : v;
}
// Closing is recursive, except into a subtree an explicit `open()`
// holds; opening is recursive and marks each bag so a later close stops.
// Given a context, a template is sealed too: a new template to the members that met it open, which its
// bag meets again. A literal is sealed as a copy (ruling 105), and `later` seals one that arrives (ruling 119).
// `lent` says that the seal reached the value through a template.
function sealTree(v, closed, dir = false, ctx, later, lent = false, fits = false, under = false) {
    const bag = bagOf(v);
    if (bag !== v) {
        const again = sealTree(bag, closed, dir, ctx, later, lent, fits, under);
        v.dc = again ? 0 : v.dc;
        return again;
    }
    if (!closed) {
        arms(v).forEach((arm) => sealTree(arm, false));
        if (true === v?.isRecurse) {
            v.within('open');
        }
    }
    else if (true === v?.isRecurse) {
        v.uncopied();
    }
    // A close() reaches into no choice, so only what met the template sealed took its seal.
    if (closed && fits && (true === v.isPref || true === v.isDisjunct)) {
        const again = arms(v).map((arm) => sealTree(arm, closed, dir, ctx, later, lent, true, true)).includes(true);
        v.dc = again ? 0 : v.dc;
        return again;
    }
    const held = closed && true === v?.opened;
    under = fits && (under || held);
    if ((true !== v?.isMap && true !== v?.isList) || (under ? true !== v.reshut : held)) {
        return false;
    }
    lent ||= under;
    // A bare close() over a sealed bag adds no key to it.
    v.lent = closed && (v.lent || (lent && (!v.closed || v.dirSealed)));
    v.dirUnder = closed && (v.dirUnder || (v.dirSealed && !dir));
    v.dirSealed = closed && dir && (!v.closed || v.dirSealed);
    v.closed = closed;
    v.opened = held || !closed;
    v.reshut = undefined;
    const cj = v.spread.cj;
    let tmpl = undefined;
    if (undefined !== ctx && (true === cj?.isMap || true === cj?.isList)) {
        if (true !== cj.closed) {
            tmpl = cj.clone(ctx, { path: cj.path });
            tmpl._sid = undefined;
            sealTree(tmpl, true, false, ctx, later, true, fits);
        }
    }
    else if (undefined !== ctx && null != cj) {
        tmpl = later?.(cj, true);
    }
    let again = undefined !== tmpl;
    const was = again && !dir ? (0, Val_1.spreadId)(cj) : undefined;
    if (again) {
        tmpl._org = (0, Val_1.originId)(cj);
        v.spread.cj = tmpl;
    }
    for (const key of Object.keys(v.peg)) {
        const child = v.peg[key];
        // What a member still to be made comes to is sealed once it is there.
        const has = undefined !== was && was === child._fits && true === child.done && meetsAlike(child);
        const made = true === child.isMap || true === child.isList || true === child.done ? undefined : later?.(child, lent);
        v.peg[key] = made ?? child;
        again = undefined !== made || sealTree(child, closed, dir, ctx, later, lent, fits || has, under) || again;
        if (has) {
            child._spr = (0, Val_1.spreadId)(tmpl);
        }
    }
    if (again) {
        v.dc = 0;
    }
    return again;
}
// A value with no map or list in it, which takes no seal and meets itself as itself.
function sealless(v) {
    if (true === v.isConstraint) {
        return undefined === v.pending && 0 === v.nofs.length + v.whens.length + v.contains.length + v.rests.length &&
            v.musts.every((must) => sealless(must.v));
    }
    return true === v.isScalar || true === v.isScalarKind || (true === v.isExpect && sealless(v.peg)) ||
        ((true === v.isDisjunct || true === v.isPref) && arms(v).every(sealless));
}
// What meets a template sealed as it met it unsealed: nothing in it is still to come, or held
// open with a seal no copy noted.
function meetsAlike(v, under = false) {
    if (true === v.isMap || true === v.isList) {
        under ||= v.opened;
        if (true === v.openUnder || (under && undefined === v.reshut)) {
            return false;
        }
        return (null == v.spread?.cj || meetsAlike(v.spread.cj)) && Object.values(v.peg).every((kid) => meetsAlike(kid, under));
    }
    if (true === v.isConjunct) {
        return v.peg.every((term) => meetsAlike(term, under));
    }
    if (true === v.isPref || true === v.isDisjunct) {
        return arms(v).every((arm) => meetsAlike(arm, true));
    }
    return sealless(v) || (true === v.isCopyFunc && !givesSeal(v, false));
}
function markedElement(list, e) {
    if (true === e?.isTypeFunc || true === e?.isHideFunc) {
        return !e.done;
    }
    return (true === e?.mark?.hide && true !== list.mark.hide) ||
        (true === e?.mark?.type && true !== list.mark.type);
}
const LIFTED = ['hide', 'type', 'close', 'copy'];
// Whether its template closed it, before a copy lifted that seal.
function noteShut(v) {
    const lent = true === v.spread?.cj?.lent;
    v.reshut = !v.closed && !lent ? false : v.lent && !v.dirSealed && !v.dirUnder && (null == v.spread?.cj || lent) ? true : undefined;
}
function callHeld(v) {
    while (1 === v.peg?.length && true === v.isFunc && LIFTED.includes(v.funcname())) {
        v = v.peg[0];
    }
    return v;
}
// What copy() makes of a value: no mark and no seal, each reference in it the copy's, and what each call in
// it makes a copy too. A bare close() seals its own place, which a path's copy leaves; open() holds a copy.
function plainCopy(v, path) {
    return copied(v, path)[0];
}
// With whether it lifted a seal, or will on what a path or a call brings, and whether a member has to meet its
// template again: a seal written in a template stays, so a member that took it from there takes it in the copy too.
function copied(v, path) {
    v = callHeld(v);
    if (path && (true === v.isCloseFunc || (true === v.isSeal && v.closed))) {
        return [(0, top_1.top)(), false, false];
    }
    let opened = false;
    let again = false;
    if (true === v.isList) {
        v.peg = v.peg.filter((e) => !markedElement(v, e));
    }
    v.mark.type = false;
    v.mark.hide = false;
    if (true === v.isRecurse) {
        v.within('copy');
        opened = true;
    }
    else if (true === v.isRef) {
        v.copyFound = opened = true;
    }
    else if (true === v.isFunc) {
        // A bare directive acts where it stands, and a one-argument parse() on what it meets: neither makes a value.
        v.copyMade = opened = !(0, ConjunctVal_1.bareDirective)(v) && (true !== v.isParseFunc || 1 < v.peg.length);
    }
    else if (true === v.isPref) {
        [v.peg, opened, again] = copied(v.peg, path);
    }
    else if (true === v.isJunction || true === v.isMap || true === v.isList) {
        const sealed = true === v.closed;
        noteShut(v);
        v.closed = !path && (true === v.dirSealed || true === v.dirUnder);
        v.dirSealed = v.closed;
        v.opened ||= v.openUnder;
        v.lent = v.dirUnder = v.openUnder = false;
        // A member that met its template sealed fits it, unsealed here and sealed again by a close() around the copy.
        const was = true === v.spread?.cj?.lent ? (0, Val_1.spreadId)(v.spread.cj) : undefined;
        liftSpread(v);
        if (null != v.spread?.cj) {
            v.spread.cj = unlent(v.spread.cj);
        }
        const gives = null != v.spread?.cj && (v.closed || givesSeal(v.spread.cj, path));
        opened = sealed && !v.closed;
        for (const key of Object.keys(v.peg)) {
            const [kid, lifted, within] = copied(v.peg[key], path);
            const meets = lifted && gives && undefined !== kid._spr;
            const fits = !gives && undefined !== was && was === kid._spr;
            kid._spr = meets ? undefined : fits ? (0, Val_1.spreadId)(v.spread.cj) : kid._spr;
            kid._fits = fits ? kid._spr : undefined;
            v.peg[key] = kid;
            opened ||= lifted;
            again ||= meets || within;
        }
    }
    v.dc = again ? 0 : v.dc;
    return [v, opened, again];
}
// Whether a member that meets a template again could take a seal from it. A copy() of a path has none left, and one of
// a name none but what a copy by a path lifts: to meet it at each level of a chain of copies doubles the cost. A
// relative path reads another value where the copy stands.
function givesSeal(t, path) {
    if (true === t.isCopyFunc) {
        const of = callHeld(t);
        return true !== of.isRef ? givesSeal(of, path) :
            undefined !== of.aliasKey ? path : true !== of.absolute;
    }
    if (true === t.isConjunct || true === t.isMap || true === t.isList) {
        return true === t.closed || (null != t.spread?.cj && givesSeal(t.spread.cj, path)) ||
            Object.values(t.peg).some((kid) => givesSeal(kid, path));
    }
    return !sealless(t);
}
// A template as it was before a close() around it reached in (ruling 164); a seal written in it stays, with
// what it closed.
function unlent(t) {
    if (true === t.lent && (true === t.isCloseFunc || true === t.isSeal)) {
        return true === t.isSeal ? (0, top_1.top)() : unlent(t.peg[0]);
    }
    if (true === t.isPref) {
        t.peg = unlent(t.peg);
    }
    else if (true === t.isJunction || ((true === t.isMap || true === t.isList) && (t.lent || !t.closed))) {
        noteShut(t);
        if (true === t.lent) {
            t.closed = t.dirSealed = t.dirUnder;
            t.lent = t.dirUnder = false;
        }
        for (const key of Object.keys(t.peg)) {
            t.peg[key] = unlent(t.peg[key]);
        }
        if (null != t.spread?.cj) {
            t.spread.cj = unlent(t.spread.cj);
        }
    }
    return t;
}
// A copy takes `x` from a pending NESTED `hide(x)`/`type(x)`; a root
// wrapper is left for the caller, which defers on it. So is an `each`'s
// template, whose mark leaves every instance out of the list it makes.
function dropPendingMarkWrappers(v) {
    return (0, utility_1.walk)(v, (key, val, parent) => {
        const held = undefined === key || (true === parent?.isEachFunc && 1 === Number(key));
        const out = held ? val : withinMarks(val);
        if (true === out.isPref) {
            const peg = dropPendingMarkWrappers(withinMarks(out.peg));
            if (peg !== out.peg) {
                out.peg = peg;
                out.resuper();
            }
        }
        return out;
    });
}
function withinMarks(v) {
    return (true === v?.isTypeFunc || true === v?.isHideFunc) && !v.done && null != v.peg?.[0] ?
        withinMarks(v.peg[0]) : v;
}
// A list holds no position for an element its own mark leaves out, so a
// copy drops the element where clearing the mark would show it.
function dropMarkedElements(v) {
    return (0, utility_1.walkPrefs)(v, (_key, val) => {
        if (true === val.isList && Array.isArray(val.peg)) {
            val.peg = val.peg.filter((e) => !markedElement(val, e));
        }
        return val;
    });
}
function liftCopy(v, typed) {
    let out = v;
    // A type() or hide() that a mark left unmade, or that a move() takes, is read through.
    for (; true === out.isTypeFunc || true === out.isHideFunc; out = out.peg[0]) {
        typed ||= true === out.isTypeFunc;
    }
    out = liftMarks(out);
    if (typed) {
        sealTree(out, true);
    }
    return out;
}
// A member the copy meets with its template takes the template's marks.
function liftSpread(bag) {
    if (null != bag.spread?.cj) {
        bag.spread.cj = liftMarks(withinMarks(bag.spread.cj));
    }
}
function liftMarks(v) {
    return dropPendingMarkWrappers((0, utility_1.walkPrefs)(dropMarkedElements(v), (_key, val) => {
        // A marked call is left unmade, and stamped done; its copy has it to make.
        if (true === val.isFunc && val.done) {
            val.dc = 0;
        }
        val.mark.type = false;
        val.mark.hide = false;
        liftSpread(val);
        // The copy carries a held constraint without its type.
        return true === val.isConstraintKind && null != val.held ? val.held : val;
    }));
}
// What a copy makes of the seal on a meet of bags: a seal lent on each side is lent, and a bare close()'s
// is kept where no close() written beside it seals the other.
function joinSeals(out, a, b) {
    const sealed = [a, b].filter((v) => true === v.closed);
    const dir = (v) => true === v.dirSealed || true === v.dirUnder;
    const kept = sealed.filter((v) => true !== v.lent || dir(v));
    out.lent = sealed.some((v) => true === v.lent) && sealed.every((v) => true === v.lent || true === v.dirSealed);
    out.dirUnder = 0 < kept.length && kept.every(dir);
    out.openUnder = true === a.openUnder || true === b.openUnder;
}
// A copy stands at another place, so a seal its target's place made is a seal of the value there.
function fixSeals(v) {
    if (true === v?.isMap || true === v?.isList) {
        v.dirSealed = v.dirUnder = false;
        for (const key of Object.keys(v.peg)) {
            fixSeals(v.peg[key]);
        }
    }
    else {
        arms(v).forEach(fixSeals);
    }
}
// An explicit seal: the bag it names obeys whatever it said before.
function sealBag(v, closed, dir = false, ctx, later) {
    const bag = bagOf(v);
    if (true === bag?.isMap || true === bag?.isList) {
        bag.openUnder = closed && (bag.openUnder || bag.opened);
        bag.opened = false;
    }
    sealTree(v, closed, dir, ctx, later);
}
// A child of a closed bag closes as a copy (a reference answers a shared value).
function sealChild(ctx, child, dir = false, later, lent = false) {
    const bag = bagOf(child);
    if ((true !== bag?.isMap && true !== bag?.isList) || true === bag.closed || true === bag.opened) {
        return child;
    }
    const out = child.clone(ctx);
    sealTree(out, true, dir, undefined === later ? undefined : ctx, later, lent);
    return out;
}
// A directive's seal takes the keys of the other terms at its place, and refuses the data's.
const takes = (bag, peer) => true === bag.dirSealed && true !== peer?.isData; /* node:coverage ignore next 19 */
exports.takes = takes;
//# sourceMappingURL=SealVal.js.map