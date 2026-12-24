"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.MapVal = void 0;
exports.spreadSnapKey = spreadSnapKey;
const type_1 = require("../type");
const unify_1 = require("../unify");
const SealVal_1 = require("./SealVal");
const utility_1 = require("../utility");
const err_1 = require("../err");
const top_1 = require("./top");
const RefVal_1 = require("./RefVal");
const ConjunctVal_1 = require("./ConjunctVal");
const NilVal_1 = require("./NilVal");
const BagVal_1 = require("./BagVal");
const Val_1 = require("./Val");
const keyorder_1 = require("../keyorder");
const rider_1 = require("../rider");
const aliasname_1 = require("../aliasname");
const provenance_1 = require("../provenance");
const walk_1 = require("../walk");
const PathVal_1 = require("./PathVal");
function spreadSnapKey(cj) {
    return cj.spelling + '~' + cj.site.url + '~' + cj.site.row + ':' + cj.site.col;
}
function snapshotRefSpread(cj, ctx) {
    let snapmap = ctx.snapmap;
    if (undefined === snapmap) {
        // Direct Val.unify use without a Unify run: degrade to a ctx-local
        // map (snapshots then live only for that subtree, as before).
        snapmap = new Map();
        ctx.snapmap = snapmap;
    }
    const sk = spreadSnapKey(cj);
    let snap = snapmap.get(sk);
    if (undefined === snap) {
        // snap mode: the pending-mark-wrapper defer in find must not
        // apply here — the snapshot WANTS the pre-resolution structure.
        let tgt = cj.find(ctx, true);
        (0, Val_1.spreadWaits)(ctx, cj, undefined === tgt);
        // A ref to a type() resolves to its inner template — snapshot that,
        // so a type-wrapped ref behaves like a plain-map ref spread.
        if (tgt && tgt.isTypeFunc)
            tgt = tgt.peg?.[0];
        if (tgt && (0, Val_1.pendingMarkWrapper)(tgt)) {
            return undefined;
        }
        // Only snapshot a found, path-dependent target. If the target is not
        // present yet (it may be introduced by a later conjunct/merge), do
        // NOT cache — retry on the next fixpoint pass.
        if (tgt && tgt.isVal && tgt.isPathDependent) {
            snap = tgt.clone(ctx);
            // Clear TYPE marks on the snapshot (recursively): a type() template
            // constrains values but must not make the spread destination
            // type-invisible at any depth. HIDE marks are preserved.
            (0, utility_1.walk)(snap, (_k, v) => {
                v.mark.type = false;
                return v;
            });
            snap = (0, RefVal_1.dropPendingMarkWrappers)(snap);
            snapmap.set(sk, snap);
        }
    }
    return snap;
}
// A written `nil` meets a supplied value as itself, keeping the
// value's site for the finding a key it then leaves unmet makes.
function literalNilMeets(n, v) {
    return 'literal_nil' === n.why && true === v.isGenable && !v.isTop && !v.isNil &&
        !(true === v.isDisjunct && !v.peg.some((m) => true === m.isPref));
}
class MapVal extends BagVal_1.BagVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isMap = true;
        if (null == this.peg) {
            throw new err_1.AontuError('MapVal spec.peg undefined');
        }
        if (null !== Object.getPrototypeOf(this.peg)) {
            Object.setPrototypeOf(this.peg, null);
        }
        this.mark.type = !!spec.mark?.type;
        this.mark.hide = !!spec.mark?.hide;
        let spread = this.peg[type_1.SPREAD];
        delete this.peg[type_1.SPREAD];
        if (spread) {
            if ('&' === spread.o) {
                this.spread.cj =
                    Array.isArray(spread.v) ?
                        1 < spread.v.length ?
                            new ConjunctVal_1.ConjunctVal({ peg: spread.v }, ctx) :
                            spread.v[0] :
                        spread.v;
            }
        }
    }
    // An `export` answers to the root rule a declaration does.
    aliasDeclarationsAreRooted(ctx) {
        const named = (0, aliasname_1.declaredName)(this.aliasKeys) ??
            (0 < this.exportKeys.length ? aliasname_1.EXPORT_DECL_NAME : undefined);
        if (undefined === named || 0 === this.path.length) {
            return undefined;
        }
        const nv = new NilVal_1.NilVal({ why: 'alias_not_toplevel' }, ctx);
        nv.site = this.site;
        nv.path = [...this.path, named];
        return nv;
    }
    unify(peer, ctx) {
        ctx.holds(true);
        const arooted = this.aliasDeclarationsAreRooted(ctx) ?? (0, BagVal_1.templateDeclares)(this);
        if (undefined !== arooted) {
            return arooted;
        }
        const TOP = (0, top_1.top)();
        peer = peer ?? TOP;
        if (true === peer.isConstraint) {
            return peer.unify(this, ctx);
        }
        // A default tries its value and then its kind at every level, and each would drive the whole map.
        if (true === ctx._trialMode && (true === peer.isList || true === peer.isScalar || true === peer.isScalarKind)) {
            return (0, err_1.makeNilErr)(ctx, 'map', this, peer);
        }
        const te = ctx.explain && (0, utility_1.explainOpen)(ctx, ctx.explain, 'Map', this, peer);
        let done = true;
        let exit = false;
        // NOTE: not a clone! needs to be constructed.
        let out = (peer.isTop ? this : new MapVal({ peg: (0, BagVal_1.keyTable)() }, ctx));
        out.copied = peer.isTop || this.copied === peer.copied ? this.copied : undefined;
        out.closed = this.closed;
        out.dirSealed = this.dirSealed && (true !== peer.closed || true === peer.dirSealed);
        // A member any term holds open stays open, whichever side holds it.
        out.opened = this.opened || true === peer.opened;
        out.optionalKeys = [...this.optionalKeys];
        out.aliasKeys = [...this.aliasKeys];
        out.spread.cj = this.spread.cj;
        out.relates = this.relates;
        out.relroot = this.relroot;
        out.site = this.site;
        if (true === peer?.isRelate) {
            return peer.unify(this, te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'REL') }) : ctx);
        }
        if (peer instanceof MapVal) {
            if (!this.closed && peer.closed) {
                out = peer.unify(this, te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'PMC') }) : ctx);
                exit = true;
            }
            // ensure determinism of unification
            else if (this.closed && peer.closed) {
                const peerkeys = Object.keys(peer.peg);
                const selfkeys = Object.keys(this.peg);
                if (peerkeys.length < selfkeys.length
                    || (peerkeys.length === selfkeys.length
                        && peerkeys.join('~') < selfkeys.join('~'))) {
                    out = peer.unify(this, te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'SPC') }) : ctx);
                    exit = true;
                }
            }
            if (!exit) {
                out.relates = (0, PathVal_1.joinRelates)(out.relates, peer.relates);
                out.relroot = out.relroot || peer.relroot;
                out.spread.cj = null == out.spread.cj ? peer.spread.cj : (null == peer.spread.cj ? out.spread.cj :
                    (0, BagVal_1.templateKey)(out.spread.cj) === (0, BagVal_1.templateKey)(peer.spread.cj) ? out.spread.cj :
                        (0, unify_1.unite)(te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'SPR') }) : ctx, (0, ConjunctVal_1.templateCopy)(out.spread.cj, ctx), (0, ConjunctVal_1.templateCopy)(peer.spread.cj, ctx), 'map-self'));
            }
        }
        else {
        }
        if (!exit) {
            out.dc = this.dc + 1;
            let spread_cj = (0, ConjunctVal_1.unmarkedTemplate)(out.spread.cj ?? TOP, ctx);
            if (spread_cj.isRef && spread_cj.find) {
                const snap = snapshotRefSpread(spread_cj, ctx);
                if (snap)
                    spread_cj = snap;
            }
            // Always unify own children first
            for (let key in this.peg) {
                const child = this.peg[key];
                const declared = this.aliasKeys.includes(key);
                const keyctx = declared ? ctx.descend(key).setAside() : ctx.descend(key);
                (0, utility_1.propagateMarks)(this, child);
                let oval;
                // A DECLARATION IS NOT A CHILD: no template reaches it.
                if (declared) {
                    oval = child.done || true === ctx._tableNames?.has(key) ? child :
                        (0, unify_1.unite)(te ? keyctx.clone({ explain: (0, utility_1.ec)(te, 'KEY:' + key) }) : keyctx, child, TOP, 'map-own');
                    // AN ELIDED VALUE IN A DECLARATION is refused there, used or not.
                    (0, walk_1.elisionsIn)(oval, key).forEach((e) => ctx.adderr(e));
                }
                // No `undefined !== child` here: propagateMarks above already
                // dereferenced it, so a missing child would have thrown there.
                else if (!spread_cj.isTop
                    && child._spr === (0, Val_1.spreadId)(spread_cj)) {
                    oval = child.done ? child :
                        (0, unify_1.unite)(te ? keyctx.clone({ explain: (0, utility_1.ec)(te, 'KEY:' + key) }) : keyctx, child, TOP, 'map-own');
                    oval._spr = (0, Val_1.spreadId)(spread_cj);
                }
                else if (!spread_cj.isTop && (child.isAbsent || (0, BagVal_1.undecided)(child))) {
                    oval = child.isAbsent ? child :
                        (0, unify_1.unite)(te ? keyctx.clone({ explain: (0, utility_1.ec)(te, 'KEY:' + key) }) : keyctx, child, TOP, 'map-own');
                    // Decided to be there: the template applies next pass.
                    done = done && oval.isAbsent;
                }
                else {
                    // No spread: the shared top, which nothing writes on.
                    const key_spread_cj = TOP === spread_cj ? TOP : spread_cj.spreadClone(keyctx);
                    // The one place a spread is APPLIED, so the one place that
                    // knows a contribution came from a template rather than
                    // from the key itself (G7 phase 3). Only when someone is
                    // recording: the walk is O(template) per key per pass.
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
                                        (0, unify_1.unite)(te ? keyctx.clone({ explain: (0, utility_1.ec)(te, 'KEY:' + key) }) : keyctx, child, key_spread_cj, 'map-own');
                    if (!spread_cj.isTop && !oval.isNil) {
                        ;
                        oval._spr = (0, Val_1.spreadId)(spread_cj);
                    }
                }
                out.peg[key] = oval;
                done = (done && type_1.DONE === oval.dc);
            }
            const allowedKeys = this.closed ? Object.keys(this.peg) : [];
            let bad = undefined;
            if (peer instanceof MapVal) {
                let upeer = peer.done ? peer : (0, unify_1.unite)(te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'PER') }) : ctx, peer, TOP, 'map-peer-map');
                for (let peerkey in upeer.peg) {
                    let peerchild = upeer.peg[peerkey];
                    // An optional key the closed side lacks is one no instance holds.
                    if (this.closed && !(0, SealVal_1.takes)(this, upeer) && !allowedKeys.includes(peerkey) &&
                        !upeer.aliasKeys.includes(peerkey)) {
                        if (upeer.optionalKeys.includes(peerkey)) {
                            continue;
                        }
                        bad = (0, err_1.makeNilErr)(ctx, 'closed', peerchild, undefined);
                    }
                    // REQUIRED WINS: a key is optional only where every
                    // side that declares it says so.
                    const oi = out.optionalKeys.indexOf(peerkey);
                    if (upeer.optionalKeys.includes(peerkey)) {
                        if (!(peerkey in this.peg) && -1 === oi) {
                            out.optionalKeys.push(peerkey);
                        }
                    }
                    else if (-1 !== oi) {
                        out.optionalKeys.splice(oi, 1);
                    }
                    if (upeer.aliasKeys.includes(peerkey) && !out.aliasKeys.includes(peerkey)) {
                        out.aliasKeys.push(peerkey);
                    }
                    let child = out.peg[peerkey];
                    const peerctx = ctx.descend(peerkey);
                    if (this.closed && undefined !== child) {
                        child = out.peg[peerkey] = (0, ConjunctVal_1.sealsMade)(peerctx, (0, SealVal_1.sealChild)(peerctx, child, this.dirSealed));
                    }
                    let oval = out.peg[peerkey] =
                        undefined === child
                            ? ((undefined !== peerctx.prov && peerchild.isGenable) ||
                                upeer.aliasKeys.includes(peerkey)
                                ? (0, unify_1.unite)(peerctx, peerchild, TOP, 'map-peer-only')
                                : this.handleExpectedVal(peerkey, peerchild, this, ctx)) :
                            (0, rider_1.bare)(child) && peerchild.done ? peerchild :
                                child.isNil ? (literalNilMeets(child, peerchild) ?
                                    (0, err_1.makeNilErr)(undefined, 'literal_nil', child, peerchild) : child) :
                                    peerchild.isNil ? (literalNilMeets(peerchild, child) ?
                                        (0, err_1.makeNilErr)(undefined, 'literal_nil', peerchild, child) : peerchild) :
                                        (0, unify_1.unite)(te ? peerctx.clone({ explain: (0, utility_1.ec)(te, 'CHD') }) : peerctx, child, peerchild, 'map-peer');
                    // A member the spread has met keeps its mark, as a list's element does.
                    if (undefined !== child && !spread_cj.isTop && !oval.isNil &&
                        (child._spr === (0, Val_1.spreadId)(spread_cj) ||
                            peerchild._spr === (0, Val_1.spreadId)(spread_cj))) {
                        ;
                        oval._spr = (0, Val_1.spreadId)(spread_cj);
                    }
                    if (this.spread.cj && (0, BagVal_1.undecided)(oval)) {
                        done = false;
                    }
                    else if (this.spread.cj && !oval.isAbsent && !out.aliasKeys.includes(peerkey)) {
                        // Applied once, as in the own-key loop: a value marked with
                        // the constraint's id only self-unifies in later passes.
                        if (oval._spr !== (0, Val_1.spreadId)(spread_cj)) {
                            let key_spread_cj = spread_cj.spreadClone(peerctx);
                            if (undefined !== peerctx.prov) {
                                (0, provenance_1.markSpread)(key_spread_cj);
                            }
                            oval = out.peg[peerkey] =
                                (0, unify_1.unite)(te ? peerctx.clone({ explain: (0, utility_1.ec)(te, 'PSP:' + peerkey) }) : peerctx, oval, key_spread_cj, 'map-peer-spread');
                            if (!spread_cj.isTop && !oval.isNil) {
                                ;
                                oval._spr = (0, Val_1.spreadId)(spread_cj);
                            }
                        }
                    }
                    done = (done && type_1.DONE === oval.dc);
                }
            }
            else if (true === peer.isContainerKind) {
                // The container KIND delegates to its own arm, as a scalar does to its kind.
                out = peer.unify(this, ctx);
            }
            else if (!peer.isTop) {
                out = (0, err_1.makeNilErr)(ctx, 'map', this, peer);
            }
            // Both sides closed: each must declare the other's keys too.
            if (null == bad && this.closed && peer instanceof MapVal && peer.closed && !(0, SealVal_1.takes)(peer, this) &&
                !out.isNil) {
                for (const key of [...allowedKeys].sort(keyorder_1.cmpCodePoint)) {
                    if (!(key in peer.peg) && !this.aliasKeys.includes(key)) {
                        if (out.optionalKeys.includes(key)) {
                            delete out.peg[key];
                            out.optionalKeys =
                                out.optionalKeys.filter((k) => k !== key);
                        }
                        else if (null == bad) {
                            bad = (0, err_1.makeNilErr)(ctx, 'closed', this.peg[key], undefined);
                        }
                    }
                }
            }
            if (null != bad) {
                out = bad;
            }
            if (!out.isNil && out.closed) {
                for (const key of Object.keys(out.peg)) {
                    out.peg[key] = (0, SealVal_1.sealChild)(ctx.descend(key), out.peg[key], out.dirSealed);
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
    spreadClone(ctx) {
        if (!this.isPathDependent)
            return this;
        let allScalarKind = true;
        for (let key in this.peg) {
            if (!this.peg[key]?.isScalarKind) {
                allScalarKind = false;
                break;
            }
        }
        if (!allScalarKind) {
            // A full instance (`dup`), paths normalised to the
            // destination: see Val.spreadClone and repathInstance.
            const out = this.clone(ctx, { dup: true });
            (0, Val_1.repathInstance)(out, out.path);
            return out;
        }
        let out = super.clone(ctx);
        out.peg = (0, BagVal_1.keyTable)();
        for (let entry of Object.entries(this.peg)) {
            out.peg[entry[0]] = entry[1];
        }
        // Must create a new spread object to avoid mutating the original.
        out.spread = {
            cj: this.spread.cj ? this.spread.cj.spreadClone(ctx) : undefined,
        };
        out.closed = this.closed;
        out.opened = this.opened;
        out.dirSealed = this.dirSealed;
        out.isData = this.isData;
        out.optionalKeys = [...this.optionalKeys];
        out.aliasKeys = [...this.aliasKeys];
        return out;
    }
    clone(ctx, spec) {
        let out = super.clone(ctx, spec);
        out.peg = (0, BagVal_1.keyTable)();
        for (let entry of Object.entries(this.peg)) {
            out.peg[entry[0]] =
                entry[1]?.isVal ?
                    entry[1].clone(ctx, {
                        mark: spec?.mark ?? {},
                        path: [...out.path, entry[0]],
                        // The instantiation flag descends: a template's
                        // children are part of the instance.
                        dup: spec?.dup,
                    }) :
                    entry[1];
        }
        if (this.spread.cj) {
            out.spread.cj = this.spread.cj.clone(ctx, spec?.mark || spec?.dup ?
                { mark: spec?.mark, dup: spec?.dup } : {});
        }
        out.closed = this.closed;
        out.opened = this.opened;
        out.dirSealed = this.dirSealed;
        out.isData = this.isData;
        out.optionalKeys = [...this.optionalKeys];
        out.aliasKeys = [...this.aliasKeys];
        return out;
    }
    get canon() {
        let keys = Object.keys(this.peg)
            .filter(k => !this.aliasKeys.includes(k))
            .sort(keyorder_1.cmpCodePoint);
        const spread = this.spread.cj ? (0, utility_1.canonRiders)(this.spread.cj) : '';
        return (0, PathVal_1.relateText)(this) +
            // this.errcanon() +
            // (this.mark.type ? '<type>' : '') +
            // (this.id + '=') +
            '{' +
            ('' === spread ? '' : '&:' + spread + (0 < keys.length ? ',' : '')) +
            keys
                .map(k => [
                JSON.stringify(k) +
                    (this.optionalKeys.includes(k) ? '?' : '') +
                    ':' +
                    (true === this.peg[k]?.isVal
                        ? (0, utility_1.canonRiders)(this.peg[k]) : this.peg[k])
            ])
                .join(',') +
            '}'; // + '<' + (this.mark.hide ? 'H' : '') + '>'
    }
    inspection(d) {
        return this.spread.cj ? '&:' + this.spread.cj.inspect(null == d ? 0 : d + 1) : '';
    }
} /* node:coverage ignore next 6 */
exports.MapVal = MapVal;
//# sourceMappingURL=MapVal.js.map