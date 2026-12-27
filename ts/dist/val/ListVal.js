"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.ListVal = void 0;
const type_1 = require("../type");
const unify_1 = require("../unify");
const SealVal_1 = require("./SealVal");
const utility_1 = require("../utility");
const err_1 = require("../err");
const top_1 = require("./top");
const ConjunctVal_1 = require("./ConjunctVal");
const RefVal_1 = require("./RefVal");
const BagVal_1 = require("./BagVal");
const Val_1 = require("./Val");
const provenance_1 = require("../provenance");
const PathVal_1 = require("./PathVal");
const rider_1 = require("../rider");
const leftOut = (list, e) => (e.mark.hide && !list.mark.hide) || (e.mark.type && !list.mark.type);
const mayLeave = (e) => (0, BagVal_1.undecided)(e, true);
// The elements a list holds a position for: none for absence, nor for
// one its own mark leaves out, a mark the list doesn't carry. Undefined
// while an element is undecided, since its answer moves every position
// after it.
function standing(list, peg) {
    const out = [];
    for (const key in peg) {
        const e = peg[key];
        if (mayLeave(e)) {
            return undefined;
        }
        if (true !== e.isAbsent && !leftOut(list, e)) {
            out.push(e);
        }
    }
    return out;
}
const count = (n) => Array.from({ length: n }, (_, i) => i);
function numbered(list, peg, was) {
    let at = 0;
    const to = peg.map((e) => leftOut(list, e) ? undefined : e.isAbsent ? -1 : at++);
    const [paths, files] = was ?? [count(peg.length), count(peg.length)];
    return [paths.flatMap((i) => 0 > i ? i : to[i] ?? []), files.map((i) => to[i] ?? -1)];
}
// A meet's: a position the lists met count apart is the meet's own.
function numberedMeet(mine, len, theirs, plen) {
    return undefined === mine && undefined === theirs ? undefined : [0, 1].map((how) => {
        const left = mine?.[how] ?? count(len);
        const right = theirs?.[how] ?? count(plen);
        return count(Math.max(left.length, right.length)).map((at) => {
            const [a, b] = [left[at] ?? -1, right[at] ?? -1];
            return 0 > a || 0 > b || a === b ? Math.max(a, b) : at;
        });
    });
}
function placed(list, from, kept, ctx) {
    ctx.prov?.moved(ctx.path, list.teller, kept.map((e) => from.indexOf(e)));
    return kept.map((e, i) => {
        if (String(e.path[e.path.length - 1]) === String(i)) {
            return e;
        }
        const moved = e.clone(ctx);
        (0, Val_1.repathInstance)(moved, [...list.path, i]);
        return moved;
    });
}
// A list's elements where it keeps them: each that could be absent answers first, and moves those after it.
function askedFirst(list, ctx, spread_cj) {
    const asked = list.peg.map(mayLeave);
    const was = list.was;
    if (!asked.includes(true)) {
        return { own: list.peg, asked, was };
    }
    const answers = new Set();
    const own = list.peg.map((e, i) => {
        if (!asked[i]) {
            return e;
        }
        (0, utility_1.propagateMarks)(list, e);
        const keyctx = ctx.descend('' + i);
        let out = (0, unify_1.unite)(keyctx, e, (0, top_1.top)(), 'list-own');
        if (undefined !== e._spr) {
            out._spr = e._spr;
        }
        // The template may still refuse what its own mark leaves out.
        if (!spread_cj.isTop && out._spr !== (0, Val_1.spreadId)(spread_cj) && leftOut(list, out)) {
            out = (0, unify_1.unite)(keyctx, out, spread_cj.spreadClone(keyctx), 'list-own');
        }
        answers.add(out);
        return out;
    });
    const kept = standing(list, own);
    return undefined === kept || kept.length === own.length ? { own, asked, was } :
        { own: placed(list, own, kept, ctx), asked: kept.map((e) => answers.has(e)), was: numbered(list, own, was) };
}
class ListVal extends BagVal_1.BagVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isList = true;
        if (null == this.peg) {
            throw new err_1.AontuError('ListVal spec.peg undefined');
        }
        let spread = this.peg[type_1.SPREAD];
        delete this.peg[type_1.SPREAD];
        if (spread) {
            if ('&' === spread.o) {
                // Multiple same-level spreads conjoin; an unequal spread from
                // another statement meets this one in unify's combination
                // below (see the MapVal constructor note — the combined
                // template is stateless, BUGS.md §6-§7).
                this.spread.cj =
                    Array.isArray(spread.v) ?
                        1 < spread.v.length ?
                            new ConjunctVal_1.ConjunctVal({ peg: spread.v }, ctx) :
                            spread.v[0] :
                        spread.v;
            }
        }
    }
    // NOTE: order of keys is not preserved!
    // not possible in any case - consider {a,b} unify {b,a}
    get teller() {
        return this.told ?? this.id;
    }
    unify(peer, ctx) {
        return undefined === ctx.prov ? this.met(peer, ctx) :
            ctx.prov.within(ctx.path.length, this.teller, () => this.met(peer, ctx));
    }
    met(peer, ctx) {
        ctx.holds(false);
        const declared = (0, BagVal_1.templateDeclares)(this, ctx);
        if (undefined !== declared) {
            return declared;
        }
        // A relate() peer drives: the relation constraint rewrites this list
        // leaf by leaf (RELATIONS.0.md §3.2); see the twin arm in MapVal.
        if (true === peer?.isRelate) {
            return peer.unify(this, ctx);
        }
        const TOP = (0, top_1.top)();
        peer = peer ?? TOP;
        if (true === peer.isConstraint) {
            return peer.unify(this, ctx);
        }
        if (true === ctx._trialMode && (true === peer.isMap || true === peer.isScalar || true === peer.isScalarKind)) {
            return (0, err_1.makeNilErr)(ctx, 'list', this, peer);
        }
        if (true === ctx._trialMode && true === peer.isList
            && null == this.spread.cj && null == peer.spread.cj) {
            const mineNow = standing(this, this.peg);
            const theirsNow = standing(peer, peer.peg);
            if (undefined !== mineNow && undefined !== theirsNow && mineNow.length !== theirsNow.length) {
                return (0, err_1.makeNilErr)(ctx, 'list_length', this, peer);
            }
        }
        const te = ctx.explain && (0, utility_1.explainOpen)(ctx, ctx.explain, 'List', this, peer);
        let done = true;
        let exit = false;
        // A list met with its kind is the list met with nothing.
        const alone = peer.isTop || true === peer.isListKind;
        // NOTE: not a clone! needs to be constructed.
        let out = (alone ? this : new ListVal({ peg: [] }, ctx));
        out.copied = alone || this.copied === peer.copied ? this.copied : undefined;
        out.told = this.teller;
        out.closed = this.closed;
        out.dirSealed = this.dirSealed && (true !== peer.closed || true === peer.dirSealed);
        (0, SealVal_1.joinSeals)(out, this, peer);
        // A member any term holds open stays open, whichever side holds it.
        out.opened = this.opened || true === peer.opened;
        out.optionalKeys = [...this.optionalKeys];
        out.spread.cj = this.spread.cj;
        out.relates = this.relates;
        out.relroot = this.relroot;
        out.site = this.site;
        // A side sealed with no spread fixes the length, and the meet then keeps no spread.
        let fixed = false;
        if (peer instanceof ListVal) {
            if (!this.closed && peer.closed) {
                out = peer.unify(this, te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'PMC') }) : ctx);
                exit = true;
            }
            else {
                fixed = (this.closed && null == this.spread.cj) || (peer.closed && null == peer.spread.cj);
                out.closed = out.closed || peer.closed;
                out.relates = (0, PathVal_1.joinRelates)(out.relates, peer.relates);
                out.relroot = out.relroot || peer.relroot;
                out.spread.cj = null == out.spread.cj ? peer.spread.cj : (null == peer.spread.cj ? out.spread.cj :
                    (0, BagVal_1.templateKey)(out.spread.cj) === (0, BagVal_1.templateKey)(peer.spread.cj) ? out.spread.cj :
                        (0, RefVal_1.meetTemplates)(out.spread.cj, peer.spread.cj, te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'SPR') }) : ctx, 'list-peer'));
            }
        }
        if (!exit) {
            out.dc = this.dc + 1;
            let spread_cj = (0, ConjunctVal_1.unmarkedTemplate)(out.spread.cj || TOP, ctx);
            // A template's path names its target where the template stands, as a map's does (ruling 148).
            if (spread_cj.isRef && spread_cj.find) {
                (0, Val_1.spreadWaits)(ctx, spread_cj, undefined === spread_cj.find(ctx, true));
            }
            if (fixed) {
                out.spread.cj = undefined;
            }
            const { own, asked, was } = askedFirst(this, ctx, spread_cj);
            if (out.was !== was) {
                out.was = was;
                out.counted = undefined;
            }
            if (alone) {
                out.peg = own;
            }
            const open = own.findIndex(mayLeave);
            if (0 <= open || 0 < ctx._undecided.size) {
                ctx._undecided.set(ctx.path.join('\u0000'), 0 <= open ? open : Infinity);
            }
            // Always unify children first
            for (let key in own) {
                const keyctx = ctx.descend(key);
                const child = own[key];
                (0, utility_1.propagateMarks)(this, child);
                let oval;
                if (!spread_cj.isTop
                    && child._spr === (0, Val_1.spreadId)(spread_cj)) {
                    oval = child.done || asked[key] ? child :
                        (0, unify_1.unite)(te ? keyctx.clone({ explain: (0, utility_1.ec)(te, 'PEG:' + key) }) : keyctx, child, TOP, 'list-own');
                    oval._spr = (0, Val_1.spreadId)(spread_cj);
                }
                else if ((0, BagVal_1.undecided)(child) || (spread_cj.isTop ? asked[key] : child.isAbsent)) {
                    oval = child;
                }
                else if (!spread_cj.isTop && peer instanceof ListVal
                    && peer.peg[key]?._spr === (0, Val_1.spreadId)(spread_cj)) {
                    oval = child;
                }
                else {
                    // No spread: the shared top, which nothing writes on.
                    const key_spread_cj = TOP === spread_cj ? TOP : spread_cj.spreadClone(keyctx);
                    // The spread mark the provenance recorder reads (G7 phase 3),
                    // as in MapVal: this is where a template becomes a per-element
                    // contribution. Instrumented runs only.
                    if (undefined !== keyctx.prov) {
                        (0, provenance_1.markSpread)(key_spread_cj);
                    }
                    // child is non-nullish: propagateMarks above dereferences it.
                    oval =
                        child.isNil ? child :
                            key_spread_cj.isNil ? key_spread_cj :
                                (0, rider_1.bare)(key_spread_cj) && child.done
                                    && undefined === keyctx.prov ? child :
                                    (0, rider_1.bare)(child) && key_spread_cj.done ? key_spread_cj :
                                        (0, unify_1.unite)(te ? keyctx.clone({ explain: (0, utility_1.ec)(te, 'PEG:' + key) }) : keyctx, child, key_spread_cj, 'list-own');
                    if (!spread_cj.isTop && !oval.isNil) {
                        ;
                        oval._spr = (0, Val_1.spreadId)(spread_cj);
                    }
                }
                out.peg[key] = oval;
                done = (done && type_1.DONE === oval.dc);
            }
            const mine = standing(this, out.peg);
            if (undefined !== mine && mine.length !== Object.keys(out.peg).length) {
                out.was = numbered(this, out.peg, was);
                out.counted = undefined;
                out.peg = placed(out, out.peg, mine, ctx);
            }
            const allowedKeys = this.closed ? Object.keys(out.peg) : [];
            let bad = undefined;
            if (peer instanceof ListVal) {
                let upeer = peer.done ? peer : (0, unify_1.unite)(te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'PER') }) : ctx, peer, TOP, 'list-peer-list');
                // Pairing by position waits until each list knows which of its elements stand: a maybe() knows once the tree
                // settles, a hide() or type() once what it marks is made.
                const theirs = standing(upeer, upeer.peg);
                const marks = !ctx.still && true !== ctx._trialMode &&
                    [...out.peg, ...upeer.peg].some((e) => mayLeave(e) && !(0, BagVal_1.undecided)(e));
                if ((undefined === mine || undefined === theirs) && (!ctx.settle || marks)) {
                    out.dc = this.dc + 1;
                    const held = new ConjunctVal_1.ConjunctVal({ peg: [out, upeer] }, ctx);
                    held.dc = out.dc;
                    held.waits = true;
                    ctx.explain && (0, utility_1.explainClose)(te, held);
                    return held;
                }
                const stand = undefined === theirs || theirs.length === Object.keys(upeer.peg).length;
                const peerpeg = stand ? upeer.peg : placed(upeer, upeer.peg, theirs, ctx);
                ctx.prov?.joined(ctx.path, upeer.teller, this.teller);
                out.was = numberedMeet(out.was, out.peg.length, stand ? upeer.was : numbered(upeer, upeer.peg, upeer.was), peerpeg.length);
                if (upeer.closed && null == upeer.spread.cj && !(0, SealVal_1.takes)(upeer, this) &&
                    peerpeg.length < out.peg.length) {
                    bad = (0, err_1.makeNilErr)(ctx, 'closed', out.peg[peerpeg.length], undefined);
                }
                // NOTE: peerkey is the index
                for (let peerkey in peerpeg) {
                    let peerchild = peerpeg[peerkey];
                    // A spread declares every element, so a closed list with one
                    // fixes nothing here; the template judges the element.
                    if (this.closed && !(0, SealVal_1.takes)(this, upeer) && null == this.spread.cj &&
                        !allowedKeys.includes(peerkey)) {
                        bad = (0, err_1.makeNilErr)(ctx, 'closed', peerchild, undefined);
                    }
                    let child = out.peg[peerkey];
                    const peerctx = ctx.descend(peerkey);
                    if (this.closed && undefined !== child) {
                        child = out.peg[peerkey] = (0, ConjunctVal_1.sealsMade)(peerctx, (0, SealVal_1.sealChild)(peerctx, child, this.dirSealed, undefined, this.lent), this.lent);
                    }
                    let oval = out.peg[peerkey] =
                        undefined === child ? peerchild :
                            (0, rider_1.bare)(child) && peerchild.done ? peerchild :
                                child.isNil ? child :
                                    peerchild.isNil ? peerchild :
                                        (0, unify_1.unite)(te ? peerctx.clone({ explain: (0, utility_1.ec)(te, 'CHD') }) : peerctx, child, peerchild, 'list-peer');
                    // The spread meets an element once, and a meet with a marked element
                    // keeps the mark: met again, a recursive spread expanded at every meet.
                    if (undefined !== child) {
                        if (!spread_cj.isTop && !oval.isNil &&
                            (child._spr === (0, Val_1.spreadId)(spread_cj) ||
                                peerchild._spr === (0, Val_1.spreadId)(spread_cj))) {
                            ;
                            oval._spr = (0, Val_1.spreadId)(spread_cj);
                        }
                    }
                    else if (this.spread.cj && (0, BagVal_1.undecided)(oval)) {
                        done = false;
                    }
                    else if (this.spread.cj && !oval.isAbsent) {
                        let key_spread_cj = spread_cj.spreadClone(peerctx);
                        if (undefined !== peerctx.prov) {
                            (0, provenance_1.markSpread)(key_spread_cj);
                        }
                        oval = out.peg[peerkey] =
                            (0, unify_1.unite)(te ? peerctx.clone({ explain: (0, utility_1.ec)(te, 'PSP:' + peerkey) }) : peerctx, out.peg[peerkey], key_spread_cj, 'list-spread');
                        if (!spread_cj.isTop && !oval.isNil) {
                            ;
                            oval._spr = (0, Val_1.spreadId)(spread_cj);
                        }
                    }
                    done = (done && type_1.DONE === oval.dc);
                }
            }
            else if (true === peer.isContainerKind) {
                // The container KIND delegates to its own arm, exactly as a
                // scalar delegates to a ScalarKindVal peer (MapVal has the
                // same arm).
                out = peer.unify(this, ctx);
            }
            else if (!peer.isTop) {
                out = (0, err_1.makeNilErr)(ctx, 'list', this, peer);
            }
            if (null != bad) {
                out = bad;
            }
            if (!out.isNil && out.closed) {
                for (const key of Object.keys(out.peg)) {
                    out.peg[key] = (0, SealVal_1.sealChild)(ctx.descend(key), out.peg[key], out.dirSealed, undefined, out.lent);
                }
            }
            if (!out.isNil) {
                ;
                (out.uh ??= []).push(peer.id);
                out.dc = done ? type_1.DONE : out.dc;
                (0, utility_1.propagateMarks)(peer, out);
                (0, utility_1.propagateMarks)(this, out);
            }
        }
        ctx.explain && (0, utility_1.explainClose)(te, out);
        return out;
    }
    clone(ctx, spec) {
        let out = super.clone(ctx, spec);
        // The instantiation flag descends with the mark: a
        // template's elements are part of the instance.
        const childspec = spec?.mark || spec?.dup ?
            { mark: spec?.mark, dup: spec?.dup } : {};
        for (let entry of Object.entries(this.peg)) {
            out.peg[entry[0]] =
                entry[1]?.isVal ? entry[1].clone(ctx, {
                    ...childspec,
                    path: [...out.path, entry[0]],
                }) : entry[1];
        }
        if (this.spread.cj) {
            out.spread.cj = this.spread.cj.clone(ctx, { ...childspec, path: [...out.path, '&'] });
        }
        out.closed = this.closed;
        out.opened = this.opened;
        out.dirSealed = this.dirSealed;
        out.lent = this.lent;
        out.dirUnder = this.dirUnder;
        out.openUnder = this.openUnder;
        out.reshut = this.reshut;
        out.isData = this.isData;
        out.was = this.was;
        out.told = this.told;
        out.optionalKeys = [...this.optionalKeys];
        return out;
    }
    get canon() {
        let keys = Object.keys(this.peg);
        const spread = this.spread.cj ? (0, utility_1.canonRiders)(this.spread.cj) : '';
        return (0, PathVal_1.relateText)(this) +
            '[' +
            ('' === spread ? '' : '&:' + spread + (0 < keys.length ? ',' : '')) +
            keys.map(k => (0, utility_1.canonRiders)(this.peg[k])).join(',') +
            ']';
    }
} /* node:coverage ignore next 8 */
exports.ListVal = ListVal;
//# sourceMappingURL=ListVal.js.map