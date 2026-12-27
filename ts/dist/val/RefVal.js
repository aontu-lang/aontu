"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.RefVal = exports.reads = void 0;
exports.asData = asData;
exports.byPlace = byPlace;
exports.holdsReread = holdsReread;
exports.landPaths = landPaths;
exports.landedAt = landedAt;
exports.landsOnly = landsOnly;
exports.member = member;
exports.lentAny = lentAny;
exports.meetTemplates = meetTemplates;
exports.asRead = asRead;
exports.pendingCall = pendingCall;
exports.rereadAt = rereadAt;
const utility_1 = require("../utility");
const type_1 = require("../type");
const aliasname_1 = require("../aliasname");
const err_1 = require("../err");
const site_1 = require("../site");
const RecurseVal_1 = require("./RecurseVal");
const SealVal_1 = require("./SealVal");
const unify_1 = require("../unify");
const top_1 = require("./top");
const StringVal_1 = require("./StringVal");
const IntegerVal_1 = require("./IntegerVal");
const NumberVal_1 = require("./NumberVal");
const ConjunctVal_1 = require("./ConjunctVal");
const FuncBaseVal_1 = require("./FuncBaseVal");
const BagVal_1 = require("./BagVal");
const PrefVal_1 = require("./PrefVal");
const VarVal_1 = require("./VarVal");
const AbsentVal_1 = require("./AbsentVal");
const PrefVal_2 = require("./PrefVal");
const FeatureVal_1 = require("./FeatureVal");
const Val_1 = require("./Val");
const walk_1 = require("../walk");
const numkind_1 = require("./numkind");
const BigIntegerVal_1 = require("./BigIntegerVal");
const BigDecimalVal_1 = require("./BigDecimalVal");
// A path segment no spelling can produce, used when append meets a Val
// class it has no rule for. A key cannot contain a NUL, so this can never
// match, which turns a silent path-shortening bug into a visible miss.
const UNSPELLABLE_SEGMENT = '\u0000unspellable';
// A longer numeral lexes as a number that does not read back as its key.
const BARE_SEGMENT_RE = /^(?:[A-Za-z_][A-Za-z0-9_]*|[0-9]{1,15})$/;
const LITERAL_WORDS = ['_', 'true', 'false', 'null', 'nil'];
function sameSteps(a = [], b = []) {
    return a.length === b.length &&
        a.every((s, i) => s === b[i] || (true === s.isVal && s.canon === b[i].canon));
}
function printedSegment(seg) {
    return UNSPELLABLE_SEGMENT === seg ||
        (BARE_SEGMENT_RE.test(seg) && !LITERAL_WORDS.includes(seg)) ?
        seg : JSON.stringify(seg);
}
// A wrapper's value is its argument, as `copy`'s is.
const holder = (v) => true === v.isFunc && (FuncBaseVal_1.WRAPPERS.has(v.funcname()) || true === v.isCopyFunc);
// A copy reads again the arguments of a call it makes again (`made`), and of what waits in it but for a staged call.
// At the top of a path's copy (`false`) a call is the place's own, and reads there.
function rereadKids(v, made) {
    const waits = !v.done && (false !== made || holder(v));
    const args = (true === made || true === v.folds || waits) && Array.isArray(v.peg) &&
        (true === v.isFunc || true === v.isOp || null != v.pending);
    return true === v.isMap || true === v.isList || args || true === v.isConjunct ||
        true === v.isDisjunct ? v.peg : true === v.isPref ? v : undefined;
}
const beneath = (v, made) => false === made && (true === v.isMap || true === v.isList || true === v.isPref) ? undefined : made;
function holdsReread(v, made) {
    const kids = rereadKids(v, made);
    return undefined !== v.reread || (true === v.isPref ? holdsReread(v.peg) :
        Object.keys(kids ?? {}).some((k) => holdsReread(kids[k], beneath(v, made))));
}
// A path's copy keeps what its target read, but `key()` and its kind, and what a choice's own arm reads.
function asRead(v, arm = false) {
    if (!(v.reread ?? []).some((t) => placed(t))) {
        v.reread = undefined;
    }
    if (true === v.isRecurse) {
        v.away = undefined === v.reread;
    }
    else if (true === v.isConjunct) {
        v.peg.forEach((t) => asRead(t, arm));
    }
    else if (true === v.isDisjunct) {
        v.peg.forEach((t) => true === t.fromPlace && asRead(t, true));
    }
    else if (true === v.isPref && (arm || true === v.fromPlace)) {
        asRead(v.peg, true);
    }
}
// Whether a default is still to read a path that names a place around the one that reads it.
function toReturn(v, at, from = v.path) {
    const terms = (t) => true === t.isConjunct ? t.peg : [t];
    return terms(v).some((t) => true === t.isPref && terms(t.peg).some((p) => {
        const to = true === p.isRef ? p.plainRefPath(from) : undefined;
        return undefined !== to && (0, RecurseVal_1.around)(to, at);
    }));
}
// A default that leads back to a place around the one that copies it leads there wherever it's copied.
function returns(v, at) {
    for (const t of true === v.isConjunct ? v.peg : [v]) {
        const r = true === t.isPref ? t.peg : undefined;
        if (true === r?.isRecurse && (0, RecurseVal_1.around)(r.target, at)) {
            r.reread = undefined;
            r.was = r.rel ?? r.was;
            r.rel = undefined;
        }
    }
}
// A value that reads its place by a path, which another place may answer otherwise.
const reads = (v) => holdsReread(v) || (!v.done && (0, ConjunctVal_1.holdsRef)(v, true));
exports.reads = reads;
// What a call reads by a path stays as its target reads it in every copy of the call; a member
// the call answers is a copy itself, and takes its paths `back`.
function asData(v, back = false) {
    if (undefined !== (back ? v.dataRead : v.reread)) {
        [v.reread, v.dataRead] = back ? [v.dataRead, undefined] : [undefined, v.reread];
    }
    const kids = true === v.isPref ? [v.peg] : Object.values(rereadKids(v) ?? {});
    kids.forEach((k) => asData(k, back));
    return v;
}
const isTyped = (v) => true === v?.mark?.type || true === v?.isTypeFunc ||
    (true === v?.isHideFunc && isTyped(v.peg[0]));
// A copy reads each relative path again where it stands (ruling 26), and a call made again (`made`) its arguments.
// A level of a recursion keeps what a path within it, from `root`, read.
function rereadAt(ctx, v, path, made, root) {
    const out = (t) => t.back || true === t.isRef && !(0, RecurseVal_1.around)(root, [].concat(t.plainRefPath(path)));
    const terms = undefined === root || undefined !== v.rel || v.reread?.some(out) ?
        v.reread : undefined;
    if (undefined !== terms) {
        const again = terms.map((t) => {
            const c = t.clone(ctx, { path, dup: true });
            (0, Val_1.repathInstance)(c, path);
            c.reread = undefined;
            c.again = true === c.isRef;
            c.back = false;
            return rereadAt(ctx, c, path, true);
        });
        const out = 1 === again.length ? again[0] :
            new ConjunctVal_1.ConjunctVal({ peg: again, path }, ctx);
        out.dc = 0;
        out.fromPlace = v.fromPlace;
        return out;
    }
    const kids = rereadKids(v, made);
    for (const k of true === v.isPref ? ['peg'] : Object.keys(kids ?? {})) {
        // A list's position is a number in a path, as the parser records it.
        const at = true === v.isMap ? [...path, k] : true === v.isList ? [...path, +k] : path;
        const kid = rereadAt(ctx, kids[k], at, beneath(v, made), root);
        if (kid !== kids[k]) {
            kids[k] = kid;
            v.dc = 0;
        }
        else if (true !== kid.done && true === v.done) {
            v.dc = 0;
        }
    }
    return v;
}
// A staged call's copy shares its arguments with the call it copies, an operation its operands, and a preference
// and a member a map expects their value, so each takes its own before the copy changes.
function ownArgs(ctx, v) {
    return (0, utility_1.walk)(v, (_key, val) => {
        if (null != val.spread?.cj) {
            val.spread.cj = ownArgs(ctx, val.spread.cj);
        }
        if (true === val.isPref && true === val.peg?.isVal) {
            const pref = val.clone(ctx, { path: [...val.path] });
            pref.peg = ownArgs(ctx, val.peg.clone(ctx, { path: [...val.peg.path] }));
            return pref;
        }
        if (true === val.isExpect) {
            return val.clone(ctx, { path: [...val.path], peg: ownArgs(ctx, val.peg.clone(ctx, { path: [...val.peg.path] })) });
        }
        const waits = null != val.pending;
        if ((true !== val.isFunc && true !== val.isOp && !waits) || !Array.isArray(val.peg)) {
            return val;
        }
        const out = val.clone(ctx, { path: [...val.path] });
        out.path = [...val.path];
        // A fold's argument reads where the fold stands (ruling 26).
        out.peg = val.peg.map((a) => a.clone(ctx, { path: [...(true === val.folds ? val.path : a.path)] }));
        if (waits) {
            out.pending = { atom: val.pending.atom, args: out.peg };
        }
        return out;
    });
}
// A value's own checks: its terms', and those a choice met, which stand in each arm where an arm's stand in one alone.
function ownChecks(v) {
    if (true === v.isPref) {
        v.superpeg = v.superpeg.clone(undefined, { path: v.superpeg.path });
        return [...ownChecks(v.peg), ...ownChecks(v.superpeg)];
    }
    if (true === v.isDisjunct) {
        const arms = v.peg.map(ownChecks);
        return arms.flat().filter((check) => arms.every((arm) => arm.some((other) => sameSite(check.site, other.site))));
    }
    const held = true === v.isConjunct || holder(v) ? v.peg : true === v.isExpect ? [v.peg] : undefined;
    return undefined !== held ? held.flatMap(ownChecks) : true === v.isConstraint && null != v.pending ? [v] : [];
}
const sameSite = (a, b) => a.row === b.row && a.col === b.col && a.url === b.url;
// A path's copy holds the checks of its target, which read where the target stands (ruling 104).
function readFrom(ctx, v, target) {
    for (const check of ownChecks(v)) {
        check.peg = check.pending.args.map((arg) => arg.clone(ctx, { dup: true }));
        check.pending = { atom: check.pending.atom, args: check.peg };
        check.peg.forEach((arg) => (0, walk_1.walkVals)(arg, (t) => {
            const to = true === t.isRef && !t.absolute ?
                t.plainRefPath([...target, ...t.path.slice(check.path.length)]) : undefined;
            // What the check reads in the value it is asked of, the copy has too.
            if (undefined !== to && target.some((seg, i) => seg !== to[i])) {
                t.fromTop(to);
            }
            return true;
        }, new Set()));
    }
}
const waitingWrap = (t) => t !== (0, RecurseVal_1.throughWrap)(t);
const readsAsBag = (t) => true === (0, RecurseVal_1.throughWrap)(t)?.isMap || true === (0, RecurseVal_1.throughWrap)(t)?.isList;
// A call, an operation or a check still to be made, or a path a meet holds: what a place computes its value by.
// A copy makes a default again, and a call that reads where it stands, `key()` and its kind, at any depth.
function pendingCall(v) {
    if (true === v.isConjunct && Array.isArray(v.peg)) {
        return v.peg.some((t) => (true === t.isRef && undefined === t.aliasKey) || pendingCall(t));
    }
    if (true === v.isDisjunct) {
        return v.peg.some((t) => true === t.fromPlace && pendingCall((0, PrefVal_2.prefInnerPeg)(t)));
    }
    if (true === v.isConstraint) {
        return null != v.pending ? 'data' !== v.kept : true === v.overKind;
    }
    if (!v.done && holder(v) && null != v.peg[0]) {
        return true === v.peg[0].isRef || (!(0, FuncBaseVal_1.keepsChecks)(v) && pendingCall(v.peg[0]));
    }
    return (true === v.isFunc || true === v.isOp) && !v.done && true !== v.isPrefFunc && !placed(v);
}
const stuck = (v) => true === v.isConjunct ?
    v.peg.every((t) => !(0, Val_1.pendingMarkWrapper)(t) || stuck(t)) : true === v.stuck || (0, FuncBaseVal_1.keepsChecks)(v);
function callToCome(v) {
    return true === v?.isConjunct ? v.peg.some((t) => callToCome(t)) :
        (true === v?.isFunc || true === v?.isOp) && !v.done;
}
function placed(v) {
    if (true !== v?.isVal || true === v.isRef) {
        return false;
    }
    if (true === v.isKeyFunc || true === v.isPathFunc || true === v.isMoveFunc ||
        true === v.isSuperFunc || (true === v.isFunc && 'relate' === v.funcname())) {
        return true;
    }
    const peg = v.peg;
    const kids = true === peg?.isVal ? [peg] :
        null != peg && 'object' === typeof peg ? Object.values(peg) : [];
    return kids.some((k) => placed(k)) || placed(v.spread?.cj);
}
// The same, or a bare `close()` or `open()`, or a type, which seals its copies.
function byPlace(v) {
    let found = placed(v);
    (0, walk_1.walkVals)(v, (t) => !(found = found || true === t.isTypeFunc || (0, ConjunctVal_1.bareDirective)(t)), new Set());
    return found;
}
// The map or list a term holds, under a rider, a seal, a hide() or a type().
function bagIn(t) {
    const v = (0, RecurseVal_1.throughWrap)(t);
    const held = true === v?.isHideFunc || true === v?.isTypeFunc ? v.peg?.[0] : v;
    return true === held?.isMap || true === held?.isList ? held : undefined;
}
// The child a term of the walk can supply for one path segment, if any:
// a map's or a list's own member, or a PENDING type()/hide()'s argument's,
// as the wrapper only marks and its argument is what the path names.
function markedChild(v, part) {
    const bag = bagIn(v);
    return undefined === bag ? undefined : member(bag, part);
}
// What a meet's terms hold of a member, met as the place will meet it where each is known and settled.
function termsHold(ctx, terms, kids, part) {
    if (1 === kids.length) {
        return kids[0];
    }
    const known = (t) => (0, FuncBaseVal_1.keptCheck)(t) || (undefined !== bagIn(t) &&
        (null == bagIn(t).spread.cj || undefined !== markedChild(t, part)?._spr));
    // A path in what is met here leads back to it: the terms as they stand are what it reads.
    const tctx = ctx.finding([terms, part]);
    let met = undefined !== tctx && terms.every(known) && kids.every((k) => k.done) ? kids[0] : undefined;
    for (const kid of kids.slice(1)) {
        met = undefined === met ? met : (0, FuncBaseVal_1.trialUnify)(tctx, met.clone(ctx), kid.clone(ctx));
    }
    return met ?? new ConjunctVal_1.ConjunctVal({ peg: kids, path: kids[0].path }, ctx);
}
function childAt(v, parts) {
    return parts.reduce((at, part) => undefined === at ? undefined : markedChild(at, part), v);
}
// Every member a template reaches shares it, so it meets another as a copy.
function templateCopy(cj, ctx) {
    const t = (0, ConjunctVal_1.unmarkedTemplate)(cj, ctx);
    return t.clone(ctx, { path: t.path });
}
// Whether a path leads out of a template, its own or one in what it names, and so is read from each member's place.
function leadsOut(tmpl, root, named, depth = 0) {
    let out = false;
    (0, walk_1.walkVals)(tmpl, (t) => {
        if (out) {
            return false;
        }
        if (true === t.isRef && t.absolute) {
            const to = t.plainRefPath();
            const at = undefined === to ? undefined : childAt(root, to);
            out = undefined === at || (!named.has(at) && leadsOut(at, root, named.add(at)));
        }
        else if (true === t.isRef) {
            let level = depth - 1;
            out = 0 > level || t.peg.some((step) => 0 > (level += '.' === step ? -1 : 1));
        }
        else if (true === t.isBag) {
            out = leadsOut(t.spread.cj, root, named) ||
                Object.values(t.peg).some((kid) => leadsOut(kid, root, named, depth + 1));
            return false;
        }
        return !out;
    }, new Set());
    return out;
}
// A default's parent type holds any for a call, which a close() around it seals.
function lentAny(t) {
    return true === t?.isCloseFunc && true === t.lent && true === t.peg[0].isTop;
}
// A template still to be read that meets itself sealed: the sealed one, for met as two every level below meets both.
function oneTemplate(a, b, ctx) {
    if (lentAny(a) || lentAny(b)) {
        return lentAny(a) ? b : a;
    }
    const lent = [a, b].find((t) => true === t.isCloseFunc && true === t.lent);
    if (undefined === lent || (0, Val_1.originId)(a) !== (0, Val_1.originId)(b) || [a, b].some((t) => true === t.isMap || true === t.isList)) {
        return undefined;
    }
    (0, Val_1.spreadId)(lent);
    return lent.clone(ctx, { path: lent.path });
}
// Templates meet as one, but where a path leads out of either: there both stand, and each member reads them.
function meetTemplates(a, b, ctx, why) {
    const one = oneTemplate(a, b, ctx);
    if (undefined !== one) {
        return one;
    }
    const [own, met] = [templateCopy(a, ctx), templateCopy(b, ctx)];
    if (![own, met].some((t) => leadsOut(t, ctx.root, new Set()))) {
        // However late they meet, each member makes a template's calls.
        const tctx = ctx.setAside(true);
        tctx.settle = tctx.still = false;
        return (0, unify_1.unite)(tctx, own, met, why);
    }
    const terms = (t) => true === t.isConjunct ? t.peg : [t];
    const known = new Set(terms(own).map((t) => (0, BagVal_1.templateKey)(t)));
    const more = terms(met).filter((t) => !known.has((0, BagVal_1.templateKey)(t)));
    return 0 === more.length ? a : a.place(new ConjunctVal_1.ConjunctVal({ peg: [...terms(own), ...more], path: a.path }, ctx));
}
// A declaration is no member, so no other term answers for a name.
function below([term, parts]) {
    return parts.reduce((v, part) => undefined === v || true === v.aliasKeys?.includes(part) ? undefined :
        markedChild(v, part), term);
}
// What answers for the members a held arm (Decls.armChosen) lacks: its peer and the other terms of the meets around it.
function besideArm(ctx, [, peer, own], refpath, at) {
    const beside = undefined === peer ? [] : [[peer, refpath.slice(at)]];
    return own ? beside : beside.concat((0, PrefVal_1.restTerms)(ctx, refpath));
}
function heldAt(ctx, refpath, pI) {
    const held = ctx._armAt?.get(refpath.slice(0, pI).join('\u0000'));
    return undefined === held || undefined === markedChild(held[0], refpath[pI]) &&
        !besideArm(ctx, held, refpath.slice(0, pI + 1), pI).some((r) => undefined !== below(r)) ? undefined : held;
}
// A held arm answers from its own level, however the levels above it stand.
function heldFrom(ctx, refpath, pI) {
    for (let hI = refpath.length - 1; undefined !== ctx._armAt && pI < hI; hI--) {
        if (undefined !== heldAt(ctx, refpath, hI)) {
            return hI;
        }
    }
    return pI;
}
// A path written in a call's argument reads what the call holds, not the place around it.
function callHolds(ctx, refpath) {
    const at = heldFrom(ctx, refpath, 0);
    return ctx._callAt === refpath.slice(0, at).join('\u0000') && undefined !== heldAt(ctx, refpath, at);
}
// Met with what they have; one a later meet could still narrow waits (null). A path read while they meet
// takes only what is done there, as it can lead back here, and one that does waits.
function heldMet(ctx, mine, held, refpath, at) {
    let met = mine;
    let waits = true !== ctx.settle;
    const around = ctx._meetsHeld ?? [];
    const here = refpath.join('\u0000');
    if (around.includes(here)) {
        return null;
    }
    const mctx = Object.create(ctx);
    mctx._meetsHeld = [...around, here];
    for (const beside of besideArm(ctx, held, refpath, at)) {
        const theirs = below(beside);
        waits ||= undefined === theirs ? (0, PrefVal_1.lends)(...beside) : !theirs.done;
        if (undefined !== theirs && true !== met.isScalar && met.done &&
            (theirs.done || 0 === around.length)) {
            met = (0, FuncBaseVal_1.trialUnify)(mctx, met.clone(ctx, { path: met.path }), (0, PrefVal_1.freshPeer)(ctx, theirs)) ?? met;
        }
    }
    return held[2] || true === met.isScalar || !waits ? met : null;
}
const CANONICAL_LIST_INDEX = /^(0|[1-9][0-9]*)$/;
// Whether a template may still give a member something at the rest of a path, so that the path waits
// until the two have met. What the member holds there is read at once in the path's own place, or as a scalar.
function gives(t, rest, root) {
    const [step, ...below] = rest;
    if (true === t.isTop || undefined === step) {
        return true !== t.isTop;
    }
    if (true === t.isMap || true === t.isList) {
        const at = member(t, step) ?? t.spread.cj;
        return undefined !== at && gives(at, below, root);
    }
    if (true === t.isConjunct || true === t.isDisjunct) {
        return t.peg.some((a) => gives(a, rest, root));
    }
    if (true === t.isPref) {
        return gives(t.peg, rest, root);
    }
    const to = undefined !== root && true === t.isRef ? t.plainRefPath() : undefined;
    const at = undefined === to ? undefined : childAt(root, to);
    return undefined !== at ? gives(at, rest) :
        true !== t.isScalar && true !== t.isScalarKind && true !== t.isContainerKind;
}
function member(v, part) {
    if (true === v.isList && !CANONICAL_LIST_INDEX.test(String(part))) {
        return undefined;
    }
    return v.peg[part];
}
// A path of a template's file in a name a landing hoisted: it reads where the name's use stands.
function memberShort(v) {
    return v instanceof RefVal && undefined !== v.froot && v.froot.includes('&') && (0, aliasname_1.landedName)(v.path);
}
// A link's template reads where it lands, at the link's target, a rooted path below its root and a
// relative one inside it (ruling 50); one that climbs past the template reads where the link is written.
function landPaths(tmpl, base) {
    (0, walk_1.walkVals)(tmpl, (t) => {
        if (true === t.isRef && (t.absolute || undefined !== t.froot)) {
            t.lands = t.lands || t !== tmpl;
        }
        else if (true === t.isRef) {
            let climbs = 0;
            while ('.' === t.peg[climbs]) {
                climbs++;
            }
            t.lands = t.lands || climbs < t.path.length - base.length;
        }
        return true;
    }, new Set());
}
// Whether a template waits for nothing but the paths it reads where it lands.
function landsOnly(tmpl) {
    let lands = false;
    let other = false;
    (0, walk_1.walkVals)(tmpl, (t) => {
        lands = lands || (true === t.isRef && t.lands);
        other = other || (true === t.isRef && !t.lands) ||
            (true === t.isFunc && 0 === t.peg.length && !t.done);
        return !other;
    }, new Set());
    return lands && !other;
}
// The template as it lands: each such path read at the target.
function landedAt(ctx, tmpl, to) {
    const out = tmpl.clone(ctx, { dup: true });
    if (landsOnly(tmpl)) {
        (0, Val_1.repathInstance)(out, to);
    }
    (0, walk_1.walkVals)(out, (t) => {
        t.lands = false;
        return true;
    }, new Set());
    return out;
}
const aliasname_2 = require("../aliasname");
const rider_1 = require("../rider");
const IdentFuncVal_1 = require("./IdentFuncVal");
// A copy of a reading, its calls' arguments standing where they do.
function placedCopy(v, ctx) {
    const out = v.clone(ctx, { dup: true, path: v.path });
    (0, Val_1.repathInstance)(out, out.path);
    return out;
}
const recorded = (ctx, errs) => errs.filter((e) => !ctx.err.includes(e)).forEach((e) => ctx.err.push(e));
class RefVal extends FeatureVal_1.FeatureVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isRef = true;
        this.isGenable = true;
        this.cjo = 32500;
        this.absolute = false;
        // The value an alias reference canons as, attached by expandAliases
        // after unification (see `canon` below). Not a ValSpec field: it is
        // a rendering of the settled tree, never a parse-time property.
        this.expansion = undefined;
        this.rxc = 0;
        // A relative path in a link's template, which reads where the template lands (ruling 50).
        this.lands = false;
        // The place of the call a path waits for.
        this.waits = undefined;
        this.leads = undefined;
        this.template = false;
        this.prefix = false;
        this.copyFound = false;
        // `$."%a"` written quoted is a key, not an alias, and prints quoted so it reads back.
        this.quoted = false;
        // `$$`: the global root, wherever the path is written.
        this.global = false;
        // A `$` path from a file included below the top: where the file landed, `&` where a template's member stands.
        this.froot = undefined;
        this.fdepth = 0;
        // A relative path an emit's body writes as a spread, which the binding leaves to the node (ruling 146).
        this.unbound = false;
        // The path as written that this is a copy of.
        this.written = this.id;
        this.peg = [];
        // The field initialiser (absolute = false) has just run, so only
        // the spec can carry absoluteness in (RefVal.clone re-passes it).
        this.absolute = true === spec.absolute;
        this.prefix = true === spec.prefix;
        for (let pI = 0; pI < spec.peg.length; pI++) {
            this.append(spec.peg[pI]);
        }
    }
    append(part) {
        let partval;
        if ('string' === typeof part) {
            partval = part;
            this.peg.push(partval);
        }
        else if (part instanceof StringVal_1.StringVal) {
            partval = part.peg;
            this.peg.push(partval);
        }
        else if (part instanceof IntegerVal_1.IntegerVal) {
            partval = part.src;
            this.peg.push(partval);
        }
        else if (part instanceof NumberVal_1.NumberVal) {
            let partvals = part.src.split('.');
            this.peg.push(...partvals);
        }
        else if (part instanceof BigIntegerVal_1.BigIntegerVal || part instanceof BigDecimalVal_1.BigDecimalVal) {
            this.peg.push(...part.src.split('.'));
        }
        else if (part instanceof VarVal_1.VarVal) {
            partval = part;
            this.peg.push(partval);
        }
        else if (part instanceof RefVal) {
            if (part.absolute) {
                this.absolute = true;
                this.global = this.global || part.global;
            }
            if (this.prefix) {
                if (part.prefix) {
                    this.peg.push('.');
                }
            }
            else {
                if (part.prefix) {
                    if (0 === this.peg.length) {
                        this.prefix = true;
                    }
                    else if (0 < this.peg.length) {
                        this.peg.push('.');
                    }
                }
            }
            this.peg.push(...part.peg);
        }
        else if (true === part?.isScalarKind || true === part?.isContainerKind ||
            true === part?.isTop ||
            (true === part?.isConstraintKind && null == part.held)) {
            this.peg.push(part.canon);
        }
        else {
            this.peg.push(UNSPELLABLE_SEGMENT);
        }
    }
    unify(peer, ctx) {
        peer = peer ?? (0, top_1.top)();
        const te = ctx.explain && (0, utility_1.explainOpen)(ctx, ctx.explain, 'Ref', this, peer);
        let out = this;
        if (this.id !== peer.id) {
            // The meet is made here, not where a reading begins or ends: a recursion takes this frame at every level.
            const begun = this.lands ? undefined : this.begin(ctx, te);
            // `?? this` makes resolved non-nullish, so an unresolved reference
            // takes the RefVal arm below rather than a separate null arm.
            const resolved = (undefined === begun?.rctx ? begun?.found :
                this.end(ctx, begun, (0, unify_1.unite)(begun.rctx, begun.found, (0, top_1.top)(), 'ref'))) ?? this;
            // A path a copy reads again resolves here; any other reference found waits for its own place.
            if (resolved instanceof RefVal && (resolved === this || true !== resolved.again)) {
                if (peer.isTop) {
                    out = this;
                }
                else if (peer.isNil) {
                    out = (0, err_1.makeNilErr)(ctx, 'ref[' + this.peg + ']', this, peer);
                }
                else if (this.samePath(peer)) {
                    // Beside the path itself, a copy() of it opens nothing.
                    out = this.copyFound ? peer : this;
                }
                else {
                    this.dc = type_1.DONE === this.dc ? type_1.DONE : this.dc + 1;
                    out = new ConjunctVal_1.ConjunctVal({ peg: [this, peer] }, ctx);
                }
            }
            else {
                const rctx = undefined === ctx._callAt ? ctx : Object.assign(Object.create(ctx), { _callAt: undefined });
                out = peer.isTop ? resolved : (0, unify_1.unite)(te ? rctx.clone({ explain: (0, utility_1.ec)(te, 'MET') }) : rctx, resolved, peer, 'ref');
                if (!this.absolute && !out.isNil) {
                    const kept = peer.isTop || true === out.isConjunct ? out :
                        out.clone(ctx, { path: out.path });
                    kept.reread = [this, ...(0, unify_1.rereadTerms)(peer)];
                    out = kept;
                }
            }
            out.dc = type_1.DONE === out.dc ? type_1.DONE : this.dc + 1;
        }
        (0, utility_1.explainClose)(te, out);
        return out;
    }
    readingKey(ctx) {
        return [this.written, this.mark.type, this.mark.hide, this.mark._hide_found, this.copyFound, this.rxc,
            this.template, ctx.path.length, ...ctx.path, ...this.path].join('\u0000');
    }
    // What it names, met with top where it stands. The copies of a written path share that: what a second reading at a
    // place makes is kept for the pass, and one met inside its own reading leads back with no key between: a cycle, both.
    begin(ctx, te) {
        const key = this.readingKey(ctx);
        const here = ctx.taken.get(key) ?? [];
        const open = here.find((r) => undefined === r.met && r.root === ctx.root);
        if (undefined !== open) {
            // Each maybe() asked since is led back to, too.
            Array.from(ctx._asking.keys()).slice(open.asked).forEach((at) => ctx.asksBack(at));
            open.back = (0, err_1.makeNilErr)(ctx, 'path_cycle', this);
            return { found: open.back };
        }
        const was = here.find((r) => ctx.metAgain(r.met));
        if (undefined !== was?.val) {
            recorded(ctx, was.errs);
            this.waits = this.leads = undefined;
            return { found: was.val.isNil ? was.val : placedCopy(was.val, ctx) };
        }
        const from = ctx._read.length;
        const found = this.find(ctx);
        if (null == found || (found instanceof RefVal && true !== found.again)) {
            return { found };
        }
        // A NAME IS WHERE THE VALUE ENTERED THIS PATH; find() answers a clone, so the use travels with it.
        const aname = this.aliasName;
        if (undefined !== aname) {
            found.site.via = {
                row: this.site.row, col: this.site.col,
                url: this.site.url, src: this.site.src, name: aname,
            };
        }
        // One to be asked again is asked once a pass.
        if (found.done || undefined !== found.reask) {
            return { found: found.done ? (0, unify_1.unite)(ctx, found, (0, top_1.top)(), 'ref') : found };
        }
        const mine = was ?? { root: ctx.root, asked: 0 };
        mine.met = mine.back = undefined;
        mine.asked = ctx._asking.size;
        ctx.taken.set(key, undefined === was ? here.concat(mine) : here);
        const err = [];
        const rctx = Object.assign(Object.create(te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'RES') }) : ctx), { _callAt: undefined, err, _around: ctx.around(err) });
        return { found, rctx, mine, again: undefined !== was, from };
    }
    end(ctx, begun, read) {
        const [mine, err] = [begun.mine, begun.rctx.err];
        const out = err.find((e) => e === mine.back) ?? read;
        recorded(ctx, err);
        if (begun.again) {
            Object.assign(mine, { val: out.isNil ? out : placedCopy(out, ctx), errs: err });
        }
        mine.met = ctx.metSince(begun.from);
        return out;
    }
    // A path waits for a call, but one of those being `made`, with the paths it leads through.
    stalled(made = []) {
        const seen = new Set();
        for (let at = this; undefined !== at && !seen.has(at); at = at.leads) {
            if (undefined !== at.waits) {
                return !made.includes(at.waits);
            }
            seen.add(at);
        }
        return false;
    }
    find(ctx, snap) {
        let out = undefined;
        this.waits = undefined;
        this.leads = undefined;
        if (memberShort(this) || (ctx.tmpl && !this.absolute)) {
            return undefined;
        }
        // Check if self.path starts with the peg of a path from a root (cycle detection).
        // Element-by-element comparison avoids string join+startsWith allocations.
        const spelled = undefined === this.froot ? this.peg : [...this.scope(), ...this.peg];
        const pegged = (0, RecurseVal_1.standsNow)(ctx.root, spelled, this.counts(0));
        let isprefixpath = (this.absolute || undefined !== this.froot) && pegged.length <= this.path.length &&
            !(this.absolute && undefined !== ctx._callAt && callHolds(ctx, pegged));
        if (isprefixpath) {
            for (let i = 0; i < pegged.length; i++) {
                if (pegged[i] !== this.path[i] && String(pegged[i]) !== String(this.path[i])) {
                    isprefixpath = false;
                    break;
                }
            }
        }
        // Degenerate case: peg is all empty strings (e.g. path("")) and path is empty.
        if (!isprefixpath && this.peg.length > 0 && this.path.length === 0) {
            let allEmpty = true;
            for (let i = 0; i < this.peg.length; i++) {
                if ('' !== this.peg[i]) {
                    allEmpty = false;
                    break;
                }
            }
            isprefixpath = allEmpty;
        }
        let refpath = [];
        let pI = 0;
        if (isprefixpath) {
            ctx.readsAt(pegged);
            let degenerate = 0 === this.path.length;
            let target = [];
            for (let i = 0; i < spelled.length && !degenerate; i++) {
                if ('string' !== typeof spelled[i] || '' === spelled[i]) {
                    degenerate = true;
                    break;
                }
                target.push(spelled[i]);
            }
            if (degenerate) {
                out = (0, err_1.makeNilErr)(ctx, 'path_cycle', this);
            }
            else {
                out = this.residual(target, 0, ctx);
            }
        }
        else {
            let parts = [];
            for (let pI = 0; pI < this.peg.length; pI++) {
                let part = this.peg[pI];
                if (UNSPELLABLE_SEGMENT === part) {
                    return (0, err_1.makeNilErr)(ctx, 'no_path', this);
                }
                if (part instanceof VarVal_1.VarVal) {
                    {
                        part = part.unify((0, top_1.top)(), ctx);
                        if (part.isNil) {
                            return part;
                        }
                        else if (true !== part.isScalar || true === part.isNull) {
                            return (0, err_1.makeNilErr)(ctx, 'no_path', this);
                        }
                        else {
                            parts.push(part.isInteger ?
                                (0, numkind_1.integerDigits)(part.peg) : '' + part.peg);
                        }
                    }
                }
                else {
                    parts.push(part);
                }
            }
            const scope = this.scope();
            refpath = scope.concat(parts);
            // A PARENT STEP OFF THE TOP names nothing, and underflows; so does one out of a file's root.
            const floor = undefined === this.froot ? 0 : scope.length;
            let offtop = false;
            let own = scope.length;
            const reduced = [];
            for (const part of refpath) {
                if ('.' === part) {
                    if (floor >= reduced.length) {
                        offtop = true;
                        break;
                    }
                    reduced.length = reduced.length - 1;
                    own = Math.min(own, reduced.length);
                    continue;
                }
                reduced.push(part);
            }
            const there = offtop ? reduced : (0, RecurseVal_1.standingPath)(ctx.root, reduced, this.counts(own));
            if (undefined === there) {
                const absent = new AbsentVal_1.AbsentVal({}, ctx);
                absent.site = new site_1.Site(this.site);
                absent.path = [...this.path];
                return absent;
            }
            refpath = there;
            ctx.readsAt(refpath);
            let node = ctx.root;
            let nopath = offtop;
            let held;
            let back;
            if (!offtop && null != node) {
                pI = heldFrom(ctx, refpath, pI);
                for (; pI < refpath.length; pI++) {
                    let part = refpath[pI];
                    const arm = heldAt(ctx, refpath, pI);
                    if (undefined !== arm) {
                        node = arm[0];
                        held = [arm, pI];
                    }
                    node = (0, RecurseVal_1.throughWrap)(node);
                    const marked = node.isHideFunc || node.isTypeFunc ? node.peg?.[0] : undefined;
                    if (true === marked?.isMap || true === marked?.isList) {
                        node = marked;
                    }
                    if (node.isMap || node.isList) {
                        const kid = member(node, part);
                        const below = refpath.slice(pI + 1);
                        const there = childAt(kid ?? undefined, below);
                        if (null != kid && !held && !node.done && null != node.spread.cj && undefined === kid._spr &&
                            true !== ctx.still && true !== node.aliasKeys?.includes(part) && true !== there?.isScalar &&
                            !(null != there && refpath.join('\u0000') === this.path.join('\u0000')) &&
                            gives((0, ConjunctVal_1.unmarkedTemplate)(node.spread.cj, ctx), below, ctx.root)) {
                            break;
                        }
                        node = kid;
                    }
                    else if (true === node.isConjunct && undefined !== this.aliasKey
                        && Array.isArray(node.peg) && !(0, Val_1.pendingMarkWrapper)(node)) {
                        const decl = (0, RecurseVal_1.declaration)(node, part);
                        if (undefined === decl) {
                            break;
                        }
                        node = decl;
                    }
                    else if (true === node.isConjunct
                        && Array.isArray(node.peg)
                        && (0, Val_1.pendingMarkWrapper)(node)) {
                        const kids = [];
                        for (const term of node.peg) {
                            const kid = markedChild(term, part);
                            if (undefined !== kid && null !== kid) {
                                kids.push(kid);
                            }
                        }
                        // No term has it YET. Not a miss: the conjunct is still
                        // folding, and the member may arrive with the fold.
                        if (0 === kids.length) {
                            break;
                        }
                        node = termsHold(ctx, node.peg, kids, part);
                    }
                    // A meet can't fold while its rider, its seal or a check of its own waits on this very member: each term answers.
                    else if (true === node.isConjunct && Array.isArray(node.peg) &&
                        node.peg.some((t) => waitingWrap(t) || (0, FuncBaseVal_1.keptCheck)(t))) {
                        const kids = node.peg.map((t) => markedChild(t, part))
                            .filter((k) => null != k);
                        if (0 === kids.length || !node.peg.every((t) => readsAsBag(t) || (0, FuncBaseVal_1.keptCheck)(t))) {
                            break;
                        }
                        node = termsHold(ctx, node.peg, kids, part);
                    }
                    // A choice inside a held arm is read before the arm: wait for it.
                    else if (node.done && !(undefined !== held && (true === node.isDisjunct ||
                        true === node.isPref))) {
                        node = undefined;
                    }
                    else {
                        break;
                    }
                    if (null == node && undefined !== held) {
                        node = besideArm(ctx, held[0], refpath.slice(0, pI + 1), held[1]).map(below).find((kid) => undefined !== kid);
                    }
                    if (null == node) {
                        nopath = undefined === held || held[0][2];
                        break;
                    }
                }
                if (undefined !== held && !nopath && pI === refpath.length) {
                    node = heldMet(ctx, node, held[0], refpath, held[1]);
                }
            }
            const fixroot = ctx._fixroot ?? (undefined === this.aliasKey ? undefined : ctx._names);
            if (!offtop && null != fixroot
                && (nopath || this.absolute && pI !== refpath.length)) {
                const stopped = [nopath, pI, refpath];
                nopath = false;
                pI = 0;
                refpath = (0, RecurseVal_1.standsNow)(fixroot, reduced, this.counts(own));
                let fnode = fixroot;
                for (; pI < refpath.length; pI++) {
                    const part = refpath[pI];
                    fnode = (0, RecurseVal_1.throughRider)(fnode);
                    if (true === fnode.isMap || true === fnode.isList) {
                        fnode = member(fnode, part);
                    }
                    else if (true === fnode.isConjunct && undefined !== this.aliasKey) {
                        fnode = (0, RecurseVal_1.declaration)(fnode, part);
                    }
                    else {
                        break;
                    }
                    if (null == fnode) {
                        break;
                    }
                }
                if (null != fnode && pI === refpath.length) {
                    node = fnode;
                }
                else {
                    [nopath, pI, refpath] = stopped;
                }
            }
            if (nopath || (pI !== refpath.length && true === node?.asksOnly?.(ctx, this))) {
                out = (0, err_1.makeNilErr)(ctx, 'no_path', this);
            }
            else if (pI === refpath.length) {
                out = node;
                const target = (0, RecurseVal_1.isRelative)(this) ? reduced : spelled;
                if (undefined !== ctx.reads && null != node) {
                    // The root's own address is `$`, as the coverage walk spells
                    // it: a dot with nothing after it would match no path there.
                    // An alias is addressed by the NAME its source spells.
                    const aname = this.aliasName;
                    const addr = undefined === aname ?
                        '$' + refpath.map((seg) => '.' + seg).join('') :
                        '$.' + aname;
                    // AN ALIAS IS NOT A PATH. `%wire` names a value the document
                    // holds unevaluated and the tree never carries, so it is an
                    // address a rule can be reported AT and never a path coverage
                    // could call dead: it is stamped, and it is not in the set
                    // the model is measured against.
                    if (!refpath[0]?.startsWith('%')) {
                        ctx.reads.add(addr);
                    }
                    if (null == node.origin) {
                        ;
                        node.origin = addr;
                    }
                }
                if (null != out && (out.isRef || out.isFunc) &&
                    this.detectRefCycle(ctx)) {
                    out = (0, err_1.makeNilErr)(ctx, 'path_cycle', this);
                }
                else if (null != out && !snap && true === ctx.argsnap &&
                    (!out.done || (!this.mark._hide_found && (0, Val_1.pendingMarkWrapper)(out)))) {
                    out = undefined;
                }
                // A check's own member that names the one it is met with copies it, and a path back in the copy is the recursion.
                else if (null != out && !snap && refpath.join('\u0000') !== this.path.join('\u0000') &&
                    (true === (back = (0, RecurseVal_1.leadsBack)(ctx, this, out, target)) ||
                        (undefined === back && (undefined !== this.aliasKey || !pendingCall(out))))) {
                    const typed = isTyped(out);
                    out = this.residual([...target], own, ctx, undefined === back);
                    // A type() closes its members at every depth, but no arm of a choice.
                    const arm = true === ctx._armAt?.has(this.path.join('\u0000'));
                    out.seals = (true === this.across || (0, RecurseVal_1.isRelative)(this) && !arm) && !this.copyFound && typed;
                }
                // A hide() or type() still to settle is waited for, unless it reached back here above, or it never will.
                else if (null != out && !snap && !this.mark._hide_found && true !== ctx.still &&
                    (0, Val_1.pendingMarkWrapper)(out) && !stuck(out)) {
                    this.waits = JSON.stringify(refpath);
                    out = undefined;
                }
                // A path reads the value a place computes where the place stands (ruling 104), so it waits for it.
                else if (null != out && !snap && undefined === this.aliasKey &&
                    (pendingCall(out) || true !== ctx.still && ((0, PrefVal_1.readsOwnArm)(out) || toReturn(out, this.path)))) {
                    this.waits = JSON.stringify(refpath);
                    out = undefined;
                }
                // Types and hidden values are cloned and made concrete
                else if (null != out) { //  && (out.mark.type || out.mark.hide)) {
                    this.leads = out instanceof RefVal ? out : undefined;
                    if (this.mark.type || this.mark.hide) {
                        out.mark.type = this.mark.type;
                        out.mark.hide = this.mark.hide;
                    }
                    if (this.mark._hide_found) {
                        out.mark.hide = true;
                    }
                    const lifted = true !== ctx.argsnap || true === ctx.argseen
                        || true === out.mark.type || true === out.mark.hide;
                    const typed = true === out.mark.type;
                    const staged = out.holdsStaged;
                    // The copy stands at the reference's own place, on arguments of its own: the walk writes into each.
                    const moved = (staged || ctx.path.length !== out.path.length) && !out.path.includes('&');
                    const short = memberShort(out);
                    out = out.clone(ctx, moved ? { dup: !staged, path: [...ctx.path] } : { dup: !staged });
                    if (short) {
                        out.again = true;
                    }
                    if (staged) {
                        out = ownArgs(ctx, out);
                    }
                    if (moved) {
                        (0, Val_1.repathInstance)(out, out.path);
                    }
                    out = (0, IdentFuncVal_1.undeclared)(out);
                    // A path reads through a place that is a relative path; a name's use, and a place that holds `key()` or its kind, read it again (ruling 106).
                    if (undefined === this.aliasKey) {
                        returns(out, this.path);
                        asRead(out);
                    }
                    // A staged call's argument is a value read, with no place of its own.
                    if (true !== ctx.argsnap) {
                        const made = undefined === this.aliasKey ? false : undefined;
                        out = holdsReread(out, made) ? rereadAt(ctx, out, ctx.path, made) : out;
                    }
                    else if (undefined === this.aliasKey) {
                        asData(out);
                    }
                    if (ctx.awaits && undefined === this.aliasKey) {
                        readFrom(ctx, out, refpath);
                    }
                    // A name stands for what it is written as, so a bare close() in its body is the place's (ruling 161).
                    if (undefined === this.aliasKey) {
                        (0, SealVal_1.fixSeals)(out);
                    }
                    if (lifted) {
                        out = (0, SealVal_1.liftCopy)(out, typed && !this.copyFound);
                    }
                    if (this.copyFound) {
                        out = (0, SealVal_1.plainCopy)(out, undefined === this.aliasKey);
                    }
                    // An alias's copy remembers it; copy() unseals, so may admit more.
                    else if (undefined !== this.aliasKey) {
                        out.via = (0, rider_1.unionVia)(out.via, [this.aliasKey]);
                    }
                    // A path reads what the data gives at its target (ruling 130).
                    if (undefined === this.aliasKey) {
                        out.through = (0, rider_1.unionVia)(out.through, [refpath.join('\u0000')]);
                    }
                    // What a recursion's level reads is its definition's, not data.
                    if (undefined !== this.copied) {
                        (0, RecurseVal_1.markCopied)(out, this.copied);
                    }
                }
            }
            // It stops on its way at a call still to be made, or at another path, and waits with it.
            else {
                this.waits = callToCome(node) ? JSON.stringify(refpath.slice(0, pI)) : undefined;
                this.leads = node instanceof RefVal ? node : undefined;
            }
        }
        return out;
    }
    // The recursion this path is, written where the path is.
    residual(target, own, ctx, unsure) {
        const reask = unsure ? this.clone(ctx, { path: this.path }) : undefined;
        if (undefined !== reask) {
            reask.template = this.template;
        }
        const rec = new RecurseVal_1.RecurseVal({ target, xc: this.rxc, counts: this.counts(own), reask, rel: (0, RecurseVal_1.leadsAs)(this, target) }, ctx);
        this.back = undefined !== rec.rel;
        rec.site = new site_1.Site(this.site);
        rec.path = [...this.path];
        if (this.copyFound) {
            rec.within('copy');
        }
        return rec;
    }
    detectRefCycle(ctx) {
        const chase = (ref, ancestors, at) => {
            const rp = ref.plainRefPath(at);
            if (null == rp) {
                return false;
            }
            const key = rp.join('\u0000');
            if (ancestors.has(key)) {
                return true;
            }
            let node = ctx.root;
            for (let i = 0; i < rp.length && null != node; i++) {
                node = (node.isMap || node.isList) ? member(node, rp[i]) : undefined;
            }
            if (null == node) {
                return false;
            }
            // Terminates: each level adds a path to `ancestors` and refuses a repeat, and the tree's paths are finite.
            ancestors.add(key);
            let found = false;
            if (node.isRef) {
                found = chase(node, ancestors);
            }
            else if (node.isFunc && Array.isArray(node.peg)) {
                // Nothing reads a match's result before it's taken.
                const args = node.isMatchFunc ? node.choice() : node.peg;
                found = args.some((arg, i) => {
                    const at = (0, PrefVal_1.argPlace)(node, i, rp);
                    return true === arg?.isRef && (arg.absolute || null !== at) && chase(arg, ancestors, at);
                });
            }
            ancestors.delete(key);
            return found;
        };
        return chase(this, new Set());
    }
    // The resolved absolute path of a reference whose segments are all
    // plain strings; undefined when the ref has variable segments (no
    // cycle proof is attempted for those). Mirrors find's refpath
    // computation for the plain case, including the `.` prefix reduction.
    plainRefPath(at) {
        const parts = [];
        for (const p of this.peg) {
            if ('string' !== typeof p) {
                return undefined;
            }
            parts.push(p);
        }
        const scope = this.scope(at);
        const floor = undefined === this.froot ? 0 : scope.length;
        const refpath = scope.concat(parts);
        const reduced = [];
        for (const p of refpath) {
            if ('.' === p) {
                // A parent step off the top of the path proves nothing.
                if (floor >= reduced.length) {
                    return undefined;
                }
                reduced.length = reduced.length - 1;
            }
            else {
                reduced.push(p);
            }
        }
        return reduced;
    }
    // Writes the path as the steps from the top to what it reads.
    fromTop(to) {
        this.peg = to;
        this.absolute = true;
        this.quoted = true;
    }
    // How many segments of the scope at a place the path keeps, its steps all written.
    keeps(place) {
        let depth = this.scope(place).length;
        let own = depth;
        for (const part of this.peg) {
            depth += '.' === part ? -1 : 1;
            own = Math.min(own, depth);
        }
        return own;
    }
    // How its segments count a list's elements, the first `own` being its own place's.
    counts(own) {
        const froot = this.froot;
        return (at) => undefined === froot ? (at < own ? undefined : 0) :
            '&' === froot[at] ? undefined : at < froot.length ? 1 : 0;
    }
    // Where the written segments start: the root, the sibling scope, or the root of the file the path is written in.
    scope(at) {
        const place = at ?? this.path;
        const member = !(0, aliasname_1.landedName)(place);
        return undefined !== this.froot ?
            this.froot.map((seg, i) => '&' === seg && i < place.length && member ? String(place[i]) : seg) :
            this.absolute ? [] : place.slice(0, Math.max(0, place.length - 1));
    }
    // Not by spelling: a key can hold a dot, and each file can declare its own `%c`.
    samePath(peer) {
        return true === peer?.isRef && this.absolute === peer.absolute && this.global === peer.global &&
            sameSteps(this.froot, peer.froot) && sameSteps(this.peg, peer.peg);
    }
    same(peer) {
        return this.samePath(peer) && this.waits === peer.waits && this.copyFound === peer.copyFound;
    }
    clone(ctx, spec) {
        let out = super.clone(ctx, {
            peg: this.peg,
            absolute: this.absolute,
            ...(spec || {})
        });
        out.expansion = this.expansion;
        // The recursion seed travels with the clone: a spread template is
        // cloned per destination, and each clone's residual must start
        // where the level it came from left off.
        out.rxc = this.rxc;
        out.copyFound = this.copyFound;
        out.lands = this.lands;
        out.quoted = this.quoted;
        out.global = this.global;
        out.fdepth = this.fdepth;
        out.unbound = this.unbound;
        out.froot = (0, Val_1.landing)(this, out.path);
        out.written = this.written;
        out.back = this.back;
        return out;
    }
    // THE KEY THIS REFERENCE RESOLVES AGAINST, or undefined for a path
    // reference. `%u` is spelled internally as the root reference `$.%u`
    // (ALIASES.0.md), so an alias reference is an absolute reference of
    // one segment that is a name -- carrying the url of the file the
    // reference was WRITTEN in (ALIAS-FILE-SCOPE.0.md).
    get aliasKey() {
        return this.absolute && !this.quoted && 1 === this.peg.length &&
            'string' === typeof this.peg[0] &&
            aliasname_2.ALIAS_NAME_RE.test((0, aliasname_2.aliasBareName)(this.peg[0])) ?
            this.peg[0] : undefined;
    }
    // The value of the name it is, as it stands.
    declared(ctx) {
        const key = this.aliasKey;
        return undefined === key ? undefined :
            (0, RecurseVal_1.declaration)({ peg: [ctx.root, ctx._fixroot].filter((r) => null != r) }, key);
    }
    // What the source spells: the key without its scope.
    get aliasName() {
        const key = this.aliasKey;
        return undefined === key ? undefined : (0, aliasname_2.aliasBareName)(key);
    }
    // THE REFERENCE'S OWN SPELLING: the alias name, or the path. With its
    // site it keys the snapshot of a ref spread, which `canon` below
    // can't once an expansion is attached.
    get spelling() {
        return this.spelt(false);
    }
    spelt(printed) {
        const name = this.aliasName;
        if (undefined !== name) {
            return name;
        }
        return (this.global ? '$$' : this.absolute || undefined !== this.froot ? '$' : '') +
            (0 < this.peg.length ? '.' : '') +
            this.peg.map((p) => '.' === p ? '' :
                (p.isVal ? p.canon :
                    printed ? printedSegment(p) : '' + p))
                .join('.');
    }
    get canon() {
        if (undefined !== this.expansion) {
            return this.expansion.canon;
        }
        return this.spelt(true);
    }
    gen(ctx) {
        // Unresolved ref cannot be generated, so always an error: the call's, where it waits for one.
        let nil = (0, err_1.makeNilErr)(ctx, this.stalled() ? 'no_gen' : 'ref', this, // (formatPath(this.peg, this.absolute) as any),
        undefined);
        nil.path = this.path;
        nil.site.url = this.site.url;
        nil.site.row = this.site.row;
        nil.site.col = this.site.col;
        return undefined;
    }
    inspection() {
        return [
            this.absolute ? 'absolute' : '',
            this.prefix ? 'prefix' : '',
        ].filter(p => '' != p).join(',');
    }
} /* node:coverage ignore next 18 */
exports.RefVal = RefVal;
//# sourceMappingURL=RefVal.js.map