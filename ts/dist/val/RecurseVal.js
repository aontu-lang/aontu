"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.isRelative = exports.RecurseVal = exports.around = void 0;
exports.underCalls = underCalls;
exports.standingPath = standingPath;
exports.standsNow = standsNow;
exports.throughWrap = throughWrap;
exports.throughRider = throughRider;
exports.declaration = declaration;
exports.recursionAt = recursionAt;
exports.bumpRecurse = bumpRecurse;
exports.containsRecurseOf = containsRecurseOf;
exports.leadsAs = leadsAs;
exports.leadsBack = leadsBack;
exports.markCopied = markCopied;
exports.unmarked = unmarked;
exports.walkTarget = walkTarget;
const type_1 = require("../type");
const err_1 = require("../err");
const aliasname_1 = require("../aliasname");
const FeatureVal_1 = require("./FeatureVal");
const PrefVal_1 = require("./PrefVal");
const IdentFuncVal_1 = require("./IdentFuncVal");
const ConjunctVal_1 = require("./ConjunctVal");
const BagVal_1 = require("./BagVal");
const top_1 = require("./top");
const unify_1 = require("../unify");
const utility_1 = require("../utility");
const walk_1 = require("../walk");
const SealVal_1 = require("./SealVal");
const OpenFuncVal_1 = require("./OpenFuncVal");
const RefVal_1 = require("./RefVal");
const Val_1 = require("./Val");
class RecurseVal extends FeatureVal_1.FeatureVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isRecurse = true;
        this.isGenable = true;
        // LAST in a conjunct fold, after even the graph atoms: it expands against the assembled structure.
        this.cjo = 47000;
        // Copied by a path to where the relative one, which is `was` in a default, would name another place.
        this.away = false;
        // The copy() and the open() around it, which each level is under too.
        this.calls = [];
        this.seals = false;
        this.target = spec.target ?? [];
        this.counts = spec.counts;
        this.xc = spec.xc ?? 0;
        this.reask = spec.reask;
        this.rel = spec.rel;
        this.lifted = 0;
        // A settled residual: a type() body carrying one must settle, and it's its own value until data arrives.
        this.dc = undefined === this.reask ? type_1.DONE : 0;
    }
    clone(ctx, spec) {
        const out = super.clone(ctx, spec);
        out.target = this.target;
        out.counts = this.counts;
        out.xc = this.xc;
        out.rel = this.rel;
        out.away = this.away;
        out.was = this.was;
        out.lifted = this.lifted;
        out.calls = this.calls;
        out.seals = this.seals;
        out.reask = this.reask?.clone(ctx, { path: out.path });
        if (undefined !== out.reask) {
            out.reask.template = this.reask.template;
        }
        out.dc = this.dc;
        return out;
    }
    // The parent type of the recursion, which no path asks again: a level reads whatever its target comes to.
    lift(ctx) {
        const out = this.clone(ctx, { path: this.path });
        out.lifted++;
        out.reask = undefined;
        out.dc = type_1.DONE;
        return this.place(out);
    }
    within(call) {
        this.calls = this.calls.includes(call) ? this.calls : [...this.calls, call].sort();
    }
    // A close() over a copy leaves the definition the seal that the copy lifts.
    uncopied() {
        this.calls = this.calls.filter((call) => 'copy' !== call);
    }
    sameTarget(peer) {
        return true === peer?.isRecurse && this.key === peer.key && this.sameRel(peer);
    }
    // Met with itself under fewer calls: the seals and the marks they leave are the meet's.
    overCalled(peer) {
        return true === peer.isRecurse && this.lifted === peer.lifted && peer.calls.length < this.calls.length &&
            peer.calls.every((call) => this.calls.includes(call)) &&
            this.target.join('\u0000') === peer.target.join('\u0000') && this.sameRel(peer);
    }
    sameRel(peer) {
        return this.rel === peer.rel || true === this.rel?.samePath(peer.rel);
    }
    same(peer) {
        return this.sameTarget(peer) && (undefined === this.reask) === (undefined === peer.reask);
    }
    // What the path comes to now: this recursion again, or a value that doesn't lead back.
    asked(ctx) {
        const path = this.reask;
        (0, Val_1.repathInstance)(path, this.path);
        path.mark.type = this.mark.type;
        path.mark.hide = this.mark.hide;
        path.copied = this.copied;
        path.rxc = this.xc;
        return underCalls(this, path.unify((0, top_1.top)(), ctx));
    }
    // A term the recursion waits with, which is settled beside a settled one until data arrives.
    beside(peer, ctx, waits) {
        const out = new ConjunctVal_1.ConjunctVal({ peg: [this, peer] }, ctx);
        (0, utility_1.propagateMarks)(this, out);
        out.path = this.path;
        out.waits = waits;
        if (!waits && true === peer.done) {
            out.dc = type_1.DONE;
        }
        return out;
    }
    get ofName() {
        return 1 === this.target.length && aliasname_1.ALIAS_NAME_RE.test((0, aliasname_1.aliasBareName)(this.target[0]));
    }
    // What the recursion unfolds, and whether a path reads it, which reads its top where it stands, as a name doesn't.
    body(ctx) {
        let byPath = !this.ofName;
        let place = [];
        const read = (path, counts) => {
            const at = (root) => {
                const there = standsNow(root, path, counts);
                const node = walkTarget(root, there);
                place = null != node ? there : place;
                return node;
            };
            // A relative path reads the data that stand there too.
            const [first, last] = undefined === this.rel ? [ctx._fixroot, ctx.root] : [ctx.root, ctx._fixroot];
            return at(first) ?? at(last);
        };
        // A hide() or type() still to settle marks the definition, not what a use of it unfolds, and one that is a path
        // unfolds as what it names.
        const seen = new Set();
        let node = read(this.target, this.counts);
        while (null != node && !seen.has(node)) {
            seen.add(node);
            const named = true === node.isRef ? namedPlace(node) : undefined;
            const to = named ?? (byPath && true === node.isRef && isRelative(node) ? node.plainRefPath(place) : undefined);
            if (undefined !== to) {
                const next = read(to, node.counts(undefined === named ? node.keeps(place) : 0));
                byPath = null == next ? byPath : undefined === node.aliasKey;
                node = next ?? node;
            }
            else if ((true === node.isHideFunc || true === node.isTypeFunc) && !node.done) {
                node = node.peg?.[0] ?? node;
            }
        }
        // A pass changes a definition where it stands, so every use of it unfolds one copy, whichever is read first.
        const at = place.join('\u0000');
        const kept = ctx.bodies.get(at);
        if (undefined !== kept || null == node) {
            return [kept, byPath];
        }
        const copy = node.clone(ctx, { dup: true, path: node.path });
        ctx.bodies.set(at, copy);
        return [copy, byPath];
    }
    // What each level unfolds in a document, undefined where a relative path makes the levels differ.
    definition(root) {
        return undefined === this.rel ? walkTarget(root, this.target) : undefined;
    }
    // Each level lifts as a default holding it does: read on its own first, before any data. The schema's own tree has
    // the level's names under others, so they're read in this one.
    lifts(ctx, level) {
        if (0 === this.lifted) {
            return level;
        }
        let out = level;
        const lctx = ctx.clone({});
        lctx._names = ctx.root;
        lctx._lifting = [...ctx._lifting ?? [], this.key];
        for (let n = 0; n < this.lifted; n++) {
            const path = out.path;
            markCopied(out, this.key);
            const held = new PrefVal_1.PrefVal({ peg: out }, ctx);
            held.path = path;
            out = held.typeOver(lctx, true);
        }
        return out;
    }
    // One level of the definition, once it has assembled, as its own path copies it here.
    level(ctx) {
        const [body, byPath] = this.body(ctx);
        if (undefined === body || (undefined !== this.rel && (0, RefVal_1.pendingCall)(body)) ||
            (0 < this.lifted && true !== ctx.still && body.holdsStaged) ||
            // The parent type of a meet is that of what it makes.
            (true === body.isConjunct && !body.done &&
                (0 < this.lifted || undefined !== this.rel && body.peg.some((t) => t.isDisjunct)))) {
            return undefined;
        }
        const level = (0, IdentFuncVal_1.undeclared)(body.clone(ctx, { dup: true, path: [...ctx.path] }));
        (0, Val_1.repathInstance)(level, level.path);
        if (byPath) {
            (0, RefVal_1.asRead)(level);
            for (const t of true === level.isConjunct ? level.peg : []) {
                const to = true === t.isRef && isRelative(t) ? t.plainRefPath(body.path) : undefined;
                if (undefined !== to) {
                    t.fromTop(to);
                }
            }
        }
        // The calls go round the lift, as one still to be made has no parent type.
        return underCalls(this, this.lifts(ctx, (0, SealVal_1.liftCopy)((0, RefVal_1.rereadAt)(ctx, level, ctx.path, undefined, undefined === this.rel ? ctx.path : undefined), this.seals && !this.calls.includes('copy'))));
    }
    // A term that a path from the top brings opens a level, but not one of a relative path: two could open without end.
    get copier() {
        return (undefined === this.rel ? '' : '.') + this.key;
    }
    fromTop(term) {
        const by = term.copied.split('\u0000');
        return undefined !== this.rel && !by[0].startsWith('.') && by.slice(1).join('\u0000') !== this.target.join('\u0000');
    }
    unify(peer, ctx) {
        const p = peer;
        if (null == peer || true === p.isTop) {
            return undefined === this.reask ? this : this.asked(ctx);
        }
        if (this.sameTarget(p)) {
            return undefined === this.reask ? this : peer;
        }
        if (this.overCalled(p) || (true === p.isRecurse && p.overCalled(this))) {
            return this.calls.length < p.calls?.length ? this : peer;
        }
        if (true === p.isDisjunct) {
            return peer.unify(this, ctx);
        }
        const concrete = true === p.isMap || true === p.isList || true === p.isScalar ||
            true === p.isScalarKind || true === p.isMapKind || true === p.isListKind ||
            (true === p.isConstraint && null != p.domain && null == p.pending);
        // CONCRETE STRUCTURE, or a kind or a scalar's bound, picks the body's branch: expand one level against it. An
        // expansion's own copy is not data, and waits for some: decision 7 of sketch/DEFINITION.0.md section 7.
        const key = this.key;
        // A lift waits in a lift of its own level, read before any data.
        if (concrete && (undefined === p.copied || this.fromTop(p)) &&
            true !== ctx._lifting?.includes(key)) {
            if (ctx.budget.depth <= this.xc) {
                return (0, err_1.makeNilErr)(ctx, 'recursion_budget', this, peer, 'recurse', { target: this.targetSpelling });
            }
            // A definition this evaluation has refused as a cycle is not unfolded again, nor, in one pass, one that ran
            // past the depth budget with the same value: where a level is tried twice, each would double the work.
            const refused = ctx._depth.of.get(key);
            if (undefined !== refused) {
                if (ctx.stands(refused)) {
                    return refused;
                }
                if ((ctx.tooDeep.get(key + '\u0000' + peer.canon) ?? Infinity) <= this.xc) {
                    ctx._depth.cycles++;
                    ctx.refuses();
                    return (0, err_1.makeNilErr)(ctx, 'unify_cycle', this, peer);
                }
            }
            const level = this.level(ctx);
            if (undefined === level) {
                // The definition has not assembled yet (an early pass).
                return this.beside(peer, ctx, true);
            }
            markCopied(level, this.copier);
            bumpRecurse(level, this.xc + 1);
            const cycles = ctx._depth.cycles;
            let term = peer;
            // A default over another recursion opens against the term that opened this level.
            if (undefined !== peer.copied && true === level.isPref && true === (0, PrefVal_1.prefInnerPeg)(level).isRecurse) {
                term = peer.clone(ctx, { dup: true });
                term.copied = undefined;
            }
            const out = metData((0, unify_1.unite)(ctx, level, term, 'recurse-expand'));
            // A level still to be read keeps the meet that holds it open.
            if (true === out.isConjunct && !out.done) {
                out.waits = true;
            }
            if (cycles !== ctx._depth.cycles) {
                ctx.tooDeep.set(key + '\u0000' + peer.canon, this.xc);
                ctx._depth.of.set(key, ctx._depth.cycle);
            }
            return out;
        }
        return this.beside(peer, ctx, undefined !== this.reask);
    }
    // A residual spells as the reference that made it, an alias by name.
    get targetSpelling() {
        if (undefined !== this.rel && !this.away) {
            return this.rel.canon;
        }
        const path = this.target.map(aliasname_1.aliasPathSegment);
        return 1 === path.length && aliasname_1.ALIAS_NAME_RE.test(path[0]) ? path[0] :
            '$.' + path.join('.');
    }
    get key() {
        return [this.lifted + this.calls.join(), ...this.target].join('\u0000');
    }
    get canon() {
        return this.spelled([]);
    }
    // The calls lift seals, which the hash form writes and canon leaves out.
    spelled(under) {
        const calls = [...Array(this.lifted).fill('super'), ...under];
        return calls.map((call) => call + '(').join('') + this.targetSpelling + ')'.repeat(calls.length);
    }
    gen(ctx) {
        (0, err_1.makeNilErr)(ctx, 'recursion_unexpanded', this, undefined, 'recurse', { target: this.targetSpelling });
        return undefined;
    }
}
exports.RecurseVal = RecurseVal;
const shuts = (t) => true === t.isSeal || (true === t.isCloseFunc && 0 === t.peg.length);
// What a level still waits for is opened once it is there, so that the level stays the map it is.
function openLater(v) {
    if (true === v.done) {
        return v;
    }
    if (true === v.isBag || (true === v.isJunction && !v.peg.some(shuts))) {
        for (const k of Object.keys(v.peg)) {
            v.peg[k] = openLater(v.peg[k]);
        }
    }
    else if (true === v.isPref) {
        v.peg = openLater(v.peg);
    }
    else if (true === v.isRef || true === v.isFunc || true === v.isConjunct) {
        const open = v.place(new OpenFuncVal_1.OpenFuncVal({ peg: [v] }));
        open.path = v.path;
        return open;
    }
    return v;
}
// A level of a recursion, which the copy() and the open() around it reach as they reach any other value.
function underCalls(rec, level) {
    if (rec.calls.includes('open')) {
        (0, SealVal_1.sealBag)(level, false);
        level = openLater(level);
    }
    return rec.calls.includes('copy') ?
        (0, SealVal_1.plainCopy)(level, !rec.ofName) : level;
}
// walkTarget answers the node at a target, read as a path reads one while the tree still unifies.
function walkTarget(root, target) {
    let node = root;
    for (const seg of target) {
        node = unmarked(node);
        node = true === node?.isConjunct ? declaration(node, seg) :
            true === node?.isMap || true === node?.isList ? node.peg[seg] : undefined;
    }
    return null != node && true === node.isVal ? node : undefined;
}
// What each term of a meet still to make holds at a place.
function termsAt(node, at) {
    const v = unmarked(node);
    return undefined === node || 0 === at.length ? [node].filter((t) => undefined !== t) :
        true === v?.isConjunct ? v.peg.flatMap((t) => termsAt(t, at)) :
            termsAt(walkTarget(node, at.slice(0, 1)), at.slice(1));
}
const LIST_INDEX = /^(0|[1-9][0-9]*)$/;
// A path with each position as where its element stands now, whatever the list has dropped since (rulings 18 and 24): a
// path counts an element found absent, but none that its own mark leaves out. Undefined is a path to an absent element;
// one through it is read in the value the document comes to, whose lists count neither: `final`.
function standingPath(root, path, counts, final = false) {
    const moves = (at) => LIST_INDEX.test(path[at]) && undefined !== counts(at);
    if (!path.some((_, at) => moves(at))) {
        return path;
    }
    const out = [...path];
    const above = { hide: false, type: false };
    let node = root;
    for (let at = 0; at < path.length && null != node; at++) {
        for (const v of [throughWrap(node), node = unmarked(node)]) {
            above.hide ||= true === v?.isHideFunc || true === v?.mark?.hide;
            above.type ||= true === v?.isTypeFunc || true === v?.mark?.type;
        }
        if (true === node?.isList && moves(at)) {
            const to = standsAt(node, Number(path[at]), counts(at), above, final);
            if (!final && (0 > to || true === node.peg[to]?.isAbsent)) {
                return path.length - 1 === at ? undefined : standingPath(root, path, counts, true);
            }
            out[at] = '' + to;
        }
        node = true === node?.isMap || true === node?.isList ? node.peg[out[at]] :
            true === node?.isConjunct ? declaration(node, out[at]) : undefined;
    }
    return out;
}
// The same, and as written where it ends at an absent element.
function standsNow(root, path, counts) {
    return standingPath(root, path, counts) ?? path;
}
// Where a position's element stands. One before it that could still be left out holds a path back, which waits with it.
function standsAt(list, at, how, above, final) {
    const { peg, was } = list;
    if (1 === how && undefined === was) {
        return at;
    }
    let places = 1 === how ? was[1] : final ? undefined : list.counted;
    if (undefined === places) {
        places = [];
        for (const to of !final && undefined !== was ? was[0] : peg.keys()) {
            const e = peg[to];
            if (undefined !== e && couldLeave(e, above, final)) {
                return places[at] ?? to;
            }
            if (undefined === e || !(marks(e, above) || (final && true === e.isAbsent))) {
                places.push(to);
            }
            if (final && at < places.length) {
                return to;
            }
        }
        list.counted = final ? undefined : places;
    }
    return places[at] ?? peg.length;
}
function couldLeave(e, above, final) {
    return !e.done && ((final && (0, BagVal_1.undecided)(e)) ||
        ((true === e.isMatchFunc || true === e.isMaybeFunc) && e.peg.some((arg) => marks(arg, above))));
}
// Whether an element's own mark, one its list has not, leaves it out.
function marks(e, above) {
    e = throughWrap(e);
    return (!above.hide && (true === e.mark.hide || true === e.isHideFunc)) ||
        (!above.type && (true === e.mark.type || true === e.isTypeFunc)) ||
        (true === e.isConjunct && e.peg.some((t) => marks(t, above)));
}
// A seal's value is its argument, as a rider's is: a path reads a member through one that waits.
function throughWrap(v) {
    v = throughRider(v);
    while (true === v?.isFunc && (true === v.isCloseFunc || true === v.isOpenFunc) && !v.done &&
        null != v.peg?.[0]) {
        v = throughRider(v.peg[0]);
    }
    return v;
}
function unmarked(v) {
    v = throughWrap(v);
    return true === v?.isFunc && (true === v.isHideFunc || true === v.isTypeFunc) && !v.done &&
        null != v.peg?.[0] ? unmarked(v.peg[0]) : v;
}
// A rider still being resolved stands for its value, which the walk reads as it does through a pending mark.
function throughRider(v) {
    while (true === v?.isFunc
        && (true === v.isMetaFunc || true === v.isDeprecateFunc || true === v.isIdentFunc)
        && !v.done && null != v.peg?.[0]) {
        v = v.peg[0];
    }
    return v;
}
// The declaration an alias names, held by the map term of a meet still folding: no other term adds to it.
function declaration(cj, key) {
    for (const t of cj.peg) {
        const term = throughRider(t);
        const decl = true === term?.isConjunct ? declaration(term, key) :
            true === term?.isMap && term.aliasKeys.includes(key) ? term.peg[key] : undefined;
        if (undefined !== decl) {
            return decl;
        }
    }
    return undefined;
}
// Whether what a value names comes back to a name on the way there; each name is followed once.
function recurs(root, v, trail, done) {
    let found = false;
    (0, walk_1.walkVals)(v, (e) => {
        const to = true === e.isRef && !found ? namedPlace(e) : undefined;
        const key = to?.join('\u0000');
        found ||= true === e.isRecurse || (undefined !== key && trail.includes(key));
        if (undefined !== key && !found && !done.has(key)) {
            done.add(key);
            found = recurs(root, walkTarget(root, to), [...trail, key], done);
        }
        return !found;
    }, new Set());
    return found;
}
function recursionAt(root, ref) {
    const target = namedPlace(ref);
    if (undefined === target || !recurs(root, ref, [], new Set())) {
        return undefined;
    }
    return ref.place(new RecurseVal({ target, xc: ref.rxc, counts: ref.counts(0) }));
}
function namedPlace(ref) {
    return undefined !== ref.aliasKey ? [ref.aliasKey] :
        ref.absolute && 0 < ref.peg.length && ref.peg.every((p) => 'string' === typeof p) ?
            ref.peg : undefined;
}
// A level that met data is data, whichever arm stands.
function metData(v) {
    v.copied = undefined;
    for (const arm of true === v.isDisjunct ? v.peg : true === v.isPref ? [v.peg] : []) {
        metData(arm);
    }
    return v;
}
function markCopied(level, target) {
    (0, utility_1.walkPrefs)(level, (_key, v) => {
        v.copied = target;
        return v;
    });
}
// bumpRecurse stamps the expansion depth onto every residual in a fresh level, so descent is charged along the chain.
function bumpRecurse(v, xc) {
    if (null == v || true !== v.isVal) {
        return;
    }
    if (true === v.isRecurse) {
        v.xc = Math.max(v.xc, xc);
        return;
    }
    if (true === v.isRef) {
        v.rxc = Math.max(v.rxc ?? 0, xc);
        return;
    }
    const peg = v.peg;
    if (true === v.isMap && null != peg) {
        for (const k of Object.keys(peg)) {
            bumpRecurse(peg[k], xc);
        }
    }
    else if (true === v.isList && Array.isArray(peg)) {
        for (const e of peg) {
            bumpRecurse(e, xc);
        }
    }
    else if (true === v.isConjunct && Array.isArray(peg)) {
        for (const e of peg) {
            bumpRecurse(e, xc);
        }
    }
    if (null != v.spread?.cj) {
        bumpRecurse(v.spread.cj, xc);
    }
}
const writtenAt = (v) => [v.site.url, v.site.row, v.site.col].join('\u0000');
// How a place is reached: in the open, in a call or a default that reads it, or in a call that may answer without it.
const OPEN = 0, HELD = 1, PICKED = 2;
// What a default or a call holds to answer with, beside what it chooses by, and how it holds it.
function answers(v) {
    return true === v.isCopyFunc || true === v.isMoveFunc || true === v.isPrefFunc ? [v.peg, OPEN] :
        true === v.isPref ? [[v.peg], HELD] :
            true === v.isMaybeFunc || true === v.isSuperFunc ? [v.peg, HELD] :
                true === v.isFilterFunc ? [v.peg.slice(1), HELD] :
                    true === v.chooses ? [v.peg.filter((a) => !v.choice().includes(a)), PICKED] :
                        true !== v.isConstraint ? [[], OPEN] :
                            'must' === v.pending?.atom ? [v.pending.args.slice(0, 1), HELD] :
                                [[...(0, walk_1.trialSchemas)(v), ...v.musts.map((m) => m.v)], 'when' === v.pending?.atom ? PICKED : HELD];
}
// Each name or path v holds is followed to what it names too, given the root. A relative path, given as `rel`, leads back
// where it comes to one written alike, and through others where `across`; what stands beside a recursion copies it.
function waysBack(v, target, root, links = false, rel, across = false) {
    const held = new Map();
    let called = false;
    // The places followed, and how each was reached.
    const seen = new Map();
    const named = links || (1 === target.length && aliasname_1.ALIAS_NAME_RE.test((0, aliasname_1.aliasBareName)(target[0])));
    // `way` is how the walk came here, `inside` whether v is written in a call, and `each` whether in a template, whose
    // calls are read at its members. `past` is whether a key or an element lies between, `by` whether a relative path.
    const follow = (v, place, way, inside, each, past, by) => {
        // What a seal puts around a template that is a path is no call of the template's.
        const written = true === v?.arrives ? v.peg[0] : v;
        v = unmarked(written);
        if (null == v || true !== v.isVal) {
            return false;
        }
        if (each && written !== v) {
            way = Math.max(way, HELD);
            inside = true;
        }
        const within = (e) => follow(e, place, way, inside, each, past, by);
        const member = (e, k) => follow(e, [...place, String(k)], way, inside, each, true, by);
        // A level the data has reached still leads where the path it read does.
        if ((undefined !== rel || across) && true === v.reread?.some(within) || across && undefined === rel && undefined !== v.arms && within(v.arms)) {
            return true;
        }
        const peg = v.peg;
        if (true === v.isRecurse || (true === v.isRef && Array.isArray(peg))) {
            const path = true === v.isRecurse ? v.rel : v;
            const at = true === v.isRecurse ? v.target :
                isRelative(v) ? v.plainRefPath(place) : namedPlace(v);
            // A path from the top to a place around it is a recursion of its own, which a relative one beside it copies.
            if (undefined !== rel && undefined === (v.rel ?? v.was) && !(true === v.isRef && isRelative(v)) &&
                undefined !== at && (0, exports.around)(at, v.path)) {
                return false;
            }
            const spelt = undefined !== rel ? at : undefined === v.rel ? v.target ?? peg : undefined;
            if ((undefined !== rel || !across || by) && (undefined === rel || (past && true === (path ?? v.was)?.samePath(rel))) && spelt?.length === target.length &&
                spelt.every((s, i) => s === target[i])) {
                const here = writtenAt(v);
                if (inside) {
                    held.set(here, Math.min(way, held.get(here) ?? PICKED));
                }
                called ||= OPEN !== way;
                return OPEN === way;
            }
            // A residual or a path reaches what the place it names reaches, as a name does.
            if (undefined === root || undefined === at || (!across && undefined !== path && isRelative(path))) {
                return false;
            }
            const over = by || (undefined !== path && isRelative(path));
            const key = [past, over, ...at].join('\u0000');
            if ((seen.get(key) ?? Infinity) <= way) {
                return false;
            }
            seen.set(key, way);
            const one = walkTarget(root, at);
            const to = undefined === one && across && over ? termsAt(root, at) : [one];
            called ||= undefined === to[0];
            return to.some((t) => follow(t, at, way, false, false, past, over));
        }
        // A relative path leads through a default as through what the default holds.
        const [given, from] = undefined !== rel && true === v.isMaybeFunc ? [[], OPEN] :
            (by || undefined !== rel) && true === v.isPref ? [[v.peg], OPEN] : answers(v);
        const how = each ? Math.max(from, HELD) : from;
        const back = true === v.isMap && null != peg ? Object.keys(peg).some((k) => member(peg[k], k)) :
            true === v.isList && Array.isArray(peg) ? peg.some(member) :
                true === v.isDisjunct && 1 < peg.length ?
                    peg.some((arm) => !((undefined !== rel || by) && standsWithout(arm, place)) && within(arm)) :
                    (true === v.isConjunct || true === v.isDisjunct) && Array.isArray(peg) ? peg.some(within) :
                        given.some((e) => follow(e, place, Math.max(way, how), inside || OPEN !== how, each, past, by));
        return back || (true !== v.isConstraint && null != v.spread?.cj && follow(v.spread.cj, [...place, '&'], way, inside, true, true, by)) ||
            (named && (true === v.isRelateFunc ? peg : [v.tval, ...(v.relates ?? [])]).some(within));
    };
    return { open: follow(v, target, OPEN, false, false, false, false), called, held };
}
function containsRecurseOf(v, target, root, links = false) {
    return waysBack(v, target, root, links).open;
}
const around = (place, path) => place.length < path.length && place.every((s, i) => s === '' + path[i]);
exports.around = around;
const isRelative = (ref) => !ref.absolute && undefined === ref.froot;
exports.isRelative = isRelative;
function leadsAs(ref, target) {
    return isRelative(ref) && ref.peg.join('\u0000') !== target.join('\u0000') ? ref : undefined;
}
// Whether what a path reads leads back to it. A way by a call may open as the pass makes the call: it's looked for again.
// One by a call that may answer without this path is undefined until a settled pass changes nothing.
function leadsBack(ctx, ref, v, target) {
    ref.across = false;
    let back = leadsVia(ctx, ref, v, target);
    if (false === back) {
        ref.across = true;
        back = leadsVia(ctx, ref, v, target);
    }
    const rel = leadsAs(ref, target);
    // Data that met a level on the way hides it, so the schema's own tree answers too.
    const own = false === back && undefined !== rel ? walkTarget(ctx._ownroot, target) : undefined;
    const led = undefined === own ? back : waysBack(own, target, ctx._ownroot, ref.template, rel, true).open;
    return false === led && isRelative(ref) ? topReturns(ctx, v, target) : led;
}
// Whether the value of a place read its top by a relative path that leads back to the place.
function topReturns(ctx, v, place) {
    return (v?.reread ?? []).some((t) => true === t.isRef && isRelative(t) &&
        waysBack(t, place, ctx.root, false, undefined, true).open);
}
// Whether a choice stands without its default, a relative path to a place that isn't around it.
function standsWithout(arm, place) {
    const held = true === arm.isPref ? arm.peg : undefined;
    const terms = undefined === held ? [] : true === held.isConjunct ? held.peg : [...held.reread ?? [], held];
    return terms.some((t) => true === t.isRef && isRelative(t) && !(0, exports.around)(t.plainRefPath(place) ?? [], place));
}
function leadsVia(ctx, ref, v, target) {
    const rel = leadsAs(ref, target);
    // A place that the path stands in is one it leads back to, though it's still to assemble or to open.
    if (undefined !== rel && (0, exports.around)(target, ref.path) && ((0, RefVal_1.pendingCall)(v) || (0, walk_1.holdsRecurse)(v))) {
        return true;
    }
    const key = [ref.template, ref.across, rel?.canon, ...target].join('\u0000');
    let of = ctx.ways.get(v);
    if (undefined === of) {
        ctx.ways.set(v, of = new Map());
    }
    const known = of.get(key);
    if (undefined !== known) {
        return known;
    }
    const ways = waysBack(v, target, ctx.root, ref.template, rel, ref.across);
    if (ways.open || !ways.called) {
        of.set(key, ways.open);
    }
    const held = ways.held.get(writtenAt(ref));
    return ways.open || (PICKED === held ? true === ctx.still || undefined : HELD === held);
} /* node:coverage ignore next 13 */
//# sourceMappingURL=RecurseVal.js.map