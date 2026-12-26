"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.Site = exports.Lang = void 0;
exports.includeFormat = includeFormat;
exports.widens = widens;
exports.operandFormat = operandFormat;
exports.filedPaths = filedPaths;
const node_fs_1 = require("node:fs");
const node_path_1 = require("node:path");
const jsonic_1 = require("@tabnas/jsonic");
const sig_1 = require("./sig");
const json_1 = require("@tabnas/json");
const toml_1 = require("@tabnas/toml");
const jsonc_1 = require("@tabnas/jsonc");
const json5_1 = require("@tabnas/json5");
const yaml_1 = require("@tabnas/yaml");
const ini_1 = require("@tabnas/ini");
const debug_1 = require("@tabnas/debug");
const multisource_1 = require("@tabnas/multisource");
const jsonic_2 = require("@tabnas/multisource/processor/jsonic");
const aontumodel_1 = require("./aontumodel");
const mod_1 = require("./mod");
const encode_1 = require("./encode");
const expr_1 = require("@tabnas/expr");
const path_1 = require("@tabnas/path");
const type_1 = require("./type");
const site_1 = require("./site");
Object.defineProperty(exports, "Site", { enumerable: true, get: function () { return site_1.Site; } });
const top_1 = require("./val/top");
const ScalarKindVal_1 = require("./val/ScalarKindVal");
const BigDecimalVal_1 = require("./val/BigDecimalVal");
const BigIntegerVal_1 = require("./val/BigIntegerVal");
const Decimal_1 = require("./val/Decimal");
const BooleanVal_1 = require("./val/BooleanVal");
const ConjunctVal_1 = require("./val/ConjunctVal");
const DisjunctVal_1 = require("./val/DisjunctVal");
const IntegerVal_1 = require("./val/IntegerVal");
const ListVal_1 = require("./val/ListVal");
const MapVal_1 = require("./val/MapVal");
const BagVal_1 = require("./val/BagVal");
const Val_1 = require("./val/Val");
const walk_1 = require("./walk");
const ctx_1 = require("./ctx");
const err_1 = require("./err");
const NilVal_1 = require("./val/NilVal");
const NullVal_1 = require("./val/NullVal");
const NumberVal_1 = require("./val/NumberVal");
const numkind_1 = require("./val/numkind");
const PrefVal_1 = require("./val/PrefVal");
const RefVal_1 = require("./val/RefVal");
const StringVal_1 = require("./val/StringVal");
const VarVal_1 = require("./val/VarVal");
const PlusOpVal_1 = require("./val/PlusOpVal");
const UpperFuncVal_1 = require("./val/UpperFuncVal");
const LowerFuncVal_1 = require("./val/LowerFuncVal");
const CopyFuncVal_1 = require("./val/CopyFuncVal");
const KeyFuncVal_1 = require("./val/KeyFuncVal");
const IndexFuncVal_1 = require("./val/IndexFuncVal");
const TypeFuncVal_1 = require("./val/TypeFuncVal");
const HideFuncVal_1 = require("./val/HideFuncVal");
const AbnfFuncVal_1 = require("./val/AbnfFuncVal");
const DeprecateFuncVal_1 = require("./val/DeprecateFuncVal");
const MetaFuncVal_1 = require("./val/MetaFuncVal");
const IdentFuncVal_1 = require("./val/IdentFuncVal");
const GenFuncVal_1 = require("./val/GenFuncVal");
const RelateFuncVal_1 = require("./val/RelateFuncVal");
const GraphAtomVal_1 = require("./val/GraphAtomVal");
const PackFuncVal_1 = require("./val/PackFuncVal");
const CmpFuncVal_1 = require("./val/CmpFuncVal");
const TypedFuncVal_1 = require("./val/TypedFuncVal");
const scalartype_1 = require("./scalartype");
const TypedVal_1 = require("./val/TypedVal");
const MaybeFuncVal_1 = require("./val/MaybeFuncVal");
const NomFuncVal_1 = require("./val/NomFuncVal");
const TranslateFuncVal_1 = require("./val/TranslateFuncVal");
const EachFuncVal_1 = require("./val/EachFuncVal");
const ApplyFuncVal_1 = require("./val/ApplyFuncVal");
const FilterFuncVal_1 = require("./val/FilterFuncVal");
const AtFuncVal_1 = require("./val/AtFuncVal");
const RangeFuncVal_1 = require("./val/RangeFuncVal");
const OuterFuncVal_1 = require("./val/OuterFuncVal");
const MatchFuncVal_1 = require("./val/MatchFuncVal");
const EmitFuncVal_1 = require("./val/EmitFuncVal");
const StrFuncVal_1 = require("./val/StrFuncVal");
const ArithFuncVal_1 = require("./val/ArithFuncVal");
const AggFuncVal_1 = require("./val/AggFuncVal");
const PlaceVal_1 = require("./val/PlaceVal");
const MoveFuncVal_1 = require("./val/MoveFuncVal");
const PathFuncVal_1 = require("./val/PathFuncVal");
const ContainerKindVal_1 = require("./val/ContainerKindVal");
const ConstraintKindVal_1 = require("./val/ConstraintKindVal");
const EmptyVal_1 = require("./val/EmptyVal");
const PathVal_1 = require("./val/PathVal");
const PrefFuncVal_1 = require("./val/PrefFuncVal");
const CloseFuncVal_1 = require("./val/CloseFuncVal");
const OpenFuncVal_1 = require("./val/OpenFuncVal");
const SuperFuncVal_1 = require("./val/SuperFuncVal");
const ConstraintVal_1 = require("./val/ConstraintVal");
const asPlugin = (p) => p;
function negsrc(src) {
    return src.startsWith('-') ? src.slice(1) : '-' + src;
}
// A data number under exactNumbers: the leaf its value selects.
function exactNumberVal(n, src) {
    return 'integer' === n.leaf ? new IntegerVal_1.IntegerVal({ peg: n.int, src }) :
        'biginteger' === n.leaf ? new BigIntegerVal_1.BigIntegerVal({ peg: n.int, src }) :
            'bigdecimal' === n.leaf ?
                new BigDecimalVal_1.BigDecimalVal({ peg: new Decimal_1.Decimal(n.unscaled, n.scale), src }) :
                new NilVal_1.NilVal({ why: n.code });
}
function bigVal(res) {
    const lit = (0, Decimal_1.readBigLiteral)(res);
    const src = res[0];
    return 'biginteger' === lit.leaf ? new BigIntegerVal_1.BigIntegerVal({ peg: lit.int, src }) :
        'bigdecimal' === lit.leaf ? new BigDecimalVal_1.BigDecimalVal({ peg: lit.dec, src }) :
            new NilVal_1.NilVal({ why: lit.code });
}
// Char codes of the literal's fixed opening, for the guard below.
const CC_0 = 48;
const CC_d = 100;
const CC_D = 68;
const CC_PCT = 37;
const aliasname_1 = require("./aliasname");
const langversion_1 = require("./langversion");
const CC_EQ = 61;
const CC_SP = 32;
const CC_TAB = 9;
const CC_OB = 123;
const WS_RE = /\s/;
let SCOPE_SEQ = 0;
const MERGE_KEY = aliasname_1.RESERVED_KEY_PREFIX + 'merge';
const ALIAS_MARK_KEY = aliasname_1.RESERVED_KEY_PREFIX + 'alias';
const FILE_ROOT_MARK = aliasname_1.RESERVED_KEY_PREFIX + 'fileroot';
const LANDED_KEYS_MARK = aliasname_1.RESERVED_KEY_PREFIX + 'landedkeys';
const OPTIONAL_MARK_KEY = aliasname_1.RESERVED_KEY_PREFIX + 'optional';
// Keys a merged statement declared REQUIRED, so required wins.
const REQUIRED_MARK_KEY = aliasname_1.RESERVED_KEY_PREFIX + 'required';
// `{ %a } = @"f.aontu"` is the pair `<head>: <include>`, so the head is
// one token and the grammar needs nothing new.
const IMPORT_HEAD_RE = new RegExp('^(' + aliasname_1.ALIAS_SET + ')[ \\t]*=(?!=)');
const EXPORT_RE = /^export[ \t]*\([ \t]*([^()\s][^()]*?)[ \t]*\)/;
const CC_9 = 57;
const CC_A = 65;
const CC_Z = 90;
const CC_a = 97;
const CC_z = 122;
const CC_E = 69;
const CC_e = 101;
const CC_US = 95;
const CC_MINUS = 45;
const CC_PLUS = 43;
// Beyond ASCII a letter, a digit or a combining mark is text (`café`);
// a dash, a symbol or a space of any other kind is not.
const UNICODE_TEXT_RE = /^[\p{L}\p{N}\p{M}]$/u;
function textChar(c) {
    return (CC_0 <= c && c <= CC_9) ||
        (CC_a <= c && c <= CC_z) ||
        (CC_A <= c && c <= CC_Z) ||
        CC_US === c ||
        CC_MINUS === c ||
        (127 < c && UNICODE_TEXT_RE.test(String.fromCodePoint(c)));
}
// The lexer's text ender, at i. The regexp is the text matcher's own
// ender alternation (cfg.rePart.ender) made sticky, built once per
// config and cached on it.
function enderAt(cfg, src, i) {
    let re = cfg.aontu_ender_re;
    if (null == re) {
        re = cfg.aontu_ender_re = new RegExp(cfg.rePart.ender.join(''), 'y');
    }
    re.lastIndex = i;
    return re.test(src);
}
function scanBareRun(cfg, src, start, expo) {
    let i = start;
    let bad = -1;
    let ch = '';
    while (i < src.length) {
        const c = src.codePointAt(i);
        const w = 0xffff < c ? 2 : 1;
        if (textChar(c)) {
            i += w;
            continue;
        }
        if (expo && CC_PLUS === c && start < i) {
            const p = src.charCodeAt(i - 1);
            const n = src.charCodeAt(i + 1);
            if ((CC_e === p || CC_E === p) && CC_0 <= n && n <= CC_9) {
                i += 1;
                continue;
            }
        }
        if (enderAt(cfg, src, i)) {
            break;
        }
        if (-1 === bad) {
            bad = i;
            ch = String.fromCodePoint(c);
        }
        i += w;
    }
    return { end: i, bad, ch };
}
// A run the number matcher may lex: its own number grammar, less the
// fraction -- `.` is a fixed token, so a run never holds one, and the
// matcher reads it past the run by itself (`1.5` is the run `1`).
const NUMBER_RUN_RE = /^[-+]?(?:0(?:[xX][0-9a-fA-F_]+|[oO][0-7_]+|[bB][01_]+)|[0-9][0-9_]*(?:[eE][-+]?[0-9][0-9_]*)?)$/;
// The number matcher's hook result where the run is not its to lex.
const NOT_A_NUMBER = { done: true, token: undefined };
let AontuJsonic = function AontuLang(jsonic) {
    jsonic.use(asPlugin(path_1.Path));
    let dotRef = (r, ctx, terms, op) => {
        terms = dropUnfilled(terms);
        if (0 === terms.length)
            return incompleteNil(r, ctx);
        const at = op.prefix ? atOp(op) : atTerm(terms[0]);
        // A refusal stands where the whole reference is written.
        const refused = terms.find((t) => 'alias_in_path' === t?.why);
        if (undefined !== refused) {
            return siteAt(refused, at);
        }
        // A quoted segment is verbatim; only an alias reference is refused.
        if (terms.some((t) => t instanceof RefVal_1.RefVal && undefined !== t.aliasKey)) {
            return opsite(new NilVal_1.NilVal({ why: 'alias_in_path' }), r, ctx, at);
        }
        return opsite(new RefVal_1.RefVal({ peg: terms, prefix: op.prefix }), r, ctx, at);
    };
    jsonic.options({ comment: { def: null } });
    jsonic.options({
        comment: {
            lex: true,
            def: {
                hash: { line: true, start: '#', lex: true },
            },
        },
    });
    jsonic.options({
        number: {
            exclude: /__|^[-+]?0[xXoObB]_|_$/,
            check: (lex) => {
                const pnt = lex.pnt;
                const src = lex.src;
                const c = src.charCodeAt(pnt.sI);
                if (!(CC_0 <= c && c <= CC_9)) {
                    return NOT_A_NUMBER;
                }
                const run = scanBareRun(lex.cfg, src, pnt.sI, true);
                if (-1 !== run.bad || !NUMBER_RUN_RE.test(src.slice(pnt.sI, run.end))) {
                    return NOT_A_NUMBER;
                }
                return undefined;
            },
        },
    });
    // THE FIXED MATCHER'S CHECK RUNS AT EVERY POSITION: `{` opens a fixed
    // token the text check never sees.
    jsonic.options({
        fixed: {
            check: (lex) => {
                const pnt = lex.pnt;
                const ex = lex.aontu_export;
                // The `(` is the pair's separator, the argument its value.
                if (null != ex && pnt.sI === ex.cl) {
                    const cltkn = lex.token('#CL', undefined, '(', pnt);
                    pnt.cI += ex.arg - pnt.sI;
                    pnt.sI = ex.arg;
                    return { done: true, token: cltkn };
                }
                if (null != ex && pnt.sI === ex.arg) {
                    delete lex.aontu_export;
                    const atkn = lex.token('#TX', ex.src, ex.src, pnt);
                    pnt.cI += ex.end - pnt.sI;
                    pnt.sI = ex.end;
                    return { done: true, token: atkn };
                }
                // THE SHORTHAND IS READ OFF THE SOURCE: a name lexes as its pair.
                const sh = lex.aontu_shorthand;
                if (null != sh && pnt.sI === sh.at) {
                    if (1 === sh.stage) {
                        sh.stage = 2;
                        return { done: true, token: lex.token('#CL', undefined, ':', pnt) };
                    }
                    delete lex.aontu_shorthand;
                    return {
                        done: true, token: lex.token('#VL', (r, ctx) => addsite(new RefVal_1.RefVal({ peg: [(0, aliasname_1.aliasScopedKey)(sh.name, srcUrl(ctx))], absolute: true }), r, ctx), sh.name, pnt)
                    };
                }
                if (CC_OB === lex.src.charCodeAt(pnt.sI)) {
                    const sres = aliasname_1.ALIAS_SHORTHAND_RE.exec(lex.refwd());
                    if (null != sres) {
                        lex.aontu_shorthand_end = pnt.sI + sres[0].length;
                    }
                    const hres = IMPORT_HEAD_RE.exec(lex.refwd());
                    if (null != hres) {
                        const hsrc = hres[1];
                        lex.aontu_eq_at = pnt.sI + hres[0].length - 1;
                        const htkn = lex.token('#TX', hsrc, hsrc, pnt, {
                            aontu_import: (0, aliasname_1.aliasSetItems)(hsrc),
                        });
                        pnt.sI += hsrc.length;
                        pnt.cI += hsrc.length;
                        return { done: true, token: htkn };
                    }
                }
                return undefined;
            },
        },
    });
    jsonic.options({
        text: {
            check: (lex) => {
                const pnt = lex.pnt;
                const src = lex.src;
                const ares = CC_PCT === src.charCodeAt(pnt.sI) ?
                    aliasname_1.ALIAS_RE.exec(lex.refwd()) : null;
                if (null != ares) {
                    const asrc = ares[0];
                    let j = pnt.sI + asrc.length;
                    while (j < src.length &&
                        (CC_SP === src.charCodeAt(j) || CC_TAB === src.charCodeAt(j))) {
                        j++;
                    }
                    if (CC_EQ === src.charCodeAt(j) && CC_EQ !== src.charCodeAt(j + 1)) {
                        lex.aontu_eq_at = j;
                    }
                    // The name is the KEY; separator and reference follow it.
                    const shend = lex.aontu_shorthand_end;
                    if (null != shend && pnt.sI < shend) {
                        let k = pnt.sI + asrc.length;
                        while (k < src.length && WS_RE.test(src[k])) {
                            k++;
                        }
                        const ktkn = lex.token('#TX', asrc.substring(1), asrc, pnt);
                        pnt.cI += k - pnt.sI;
                        pnt.sI = k;
                        lex.aontu_shorthand = { at: k, name: asrc, stage: 1 };
                        if (shend - 1 <= k) {
                            delete lex.aontu_shorthand_end;
                        }
                        return { done: true, token: ktkn };
                    }
                    const atkn = lex.token('#VL', (r, ctx) => addsite(new RefVal_1.RefVal({ peg: [(0, aliasname_1.aliasScopedKey)(asrc, srcUrl(ctx))], absolute: true }), r, ctx), asrc, pnt);
                    pnt.sI += asrc.length;
                    pnt.cI += asrc.length;
                    return { done: true, token: atkn };
                }
                // `export(...)`: the word is the key, spelled unwritably.
                if (CC_e === src.charCodeAt(pnt.sI)) {
                    const eres = EXPORT_RE.exec(lex.refwd());
                    if (null != eres) {
                        const open = eres[0].indexOf('(');
                        const arg = eres[0].indexOf(eres[1], open);
                        lex.aontu_export = {
                            cl: pnt.sI + open,
                            arg: pnt.sI + arg,
                            end: pnt.sI + eres[0].length,
                            src: eres[1],
                        };
                        const etkn = lex.token('#TX', (0, aliasname_1.exportHoldKey)(), aliasname_1.EXPORT_DECL_NAME, pnt, { aontu_export: true, aontu_export_items: (0, aliasname_1.aliasSetItems)(eres[1]) });
                        pnt.sI += aliasname_1.EXPORT_DECL_NAME.length;
                        pnt.cI += aliasname_1.EXPORT_DECL_NAME.length;
                        return { done: true, token: etkn };
                    }
                }
                if (CC_EQ === src.charCodeAt(pnt.sI) && lex.aontu_eq_at === pnt.sI) {
                    delete lex.aontu_eq_at;
                    const eqtkn = lex.token('#CL', undefined, '=', pnt, { aontu_eq: true });
                    pnt.sI += 1;
                    pnt.cI += 1;
                    return { done: true, token: eqtkn };
                }
                if (CC_0 === src.charCodeAt(pnt.sI)) {
                    const c1 = src.charCodeAt(pnt.sI + 1);
                    if (CC_d === c1 || CC_D === c1) {
                        const res = Decimal_1.BIG_LITERAL_RE.exec(lex.refwd());
                        if (null != res) {
                            const msrc = res[0];
                            const tkn = lex.token('#VL', (r, ctx) => addsite(bigVal(res), r, ctx), msrc, pnt);
                            pnt.sI += msrc.length;
                            pnt.cI += msrc.length;
                            return { done: true, token: tkn };
                        }
                    }
                }
                const run = scanBareRun(lex.cfg, src, pnt.sI, false);
                const msrc = src.slice(pnt.sI, run.end);
                if (-1 !== run.bad) {
                    const ch = run.ch;
                    const tkn = lex.token('#VL', (r, ctx) => {
                        const nv = addsite(new NilVal_1.NilVal({ why: 'bare_punct' }), r, ctx);
                        nv.details = { char: ch, text: msrc };
                        return nv;
                    }, msrc, pnt, { aontu_bad: ch });
                    pnt.sI += msrc.length;
                    pnt.cI += msrc.length;
                    return { done: true, token: tkn };
                }
                if (-1 !== msrc.indexOf('-')) {
                    const tkn = lex.token('#TX', msrc, msrc, pnt);
                    pnt.sI += msrc.length;
                    pnt.cI += msrc.length;
                    return { done: true, token: tkn };
                }
                return undefined;
            },
        },
    });
    const NO_SITE = { row: -1, col: -1, src: '', len: -1 };
    const tokenSite = (tkn) => {
        const src = tkn.src;
        const bad = tkn.use?.aontu_bad;
        if (null != bad) {
            const ch = '' + bad;
            return { row: tkn.rI, col: tkn.cI + src.indexOf(ch), src: ch, len: ch.length };
        }
        return { row: tkn.rI, col: tkn.cI, src, len: '' === src ? -1 : src.length };
    };
    const siteAt = (v, ts) => {
        v.site.row = ts.row;
        v.site.col = ts.col;
        v.site.src = ts.src;
        v.site.len = ts.len;
        return v;
    };
    // An elided value stands where its value was due, and keeps that site
    // when it stands for its map.
    const dueSited = new WeakSet();
    const elidedAt = (v, due) => {
        dueSited.add(v);
        return siteAt(v, tokenSite(due));
    };
    const dueOf = (child) => child.u.aontu_due ?? child.o0;
    // An elision is the declaration's that wrote it, not a copy's.
    const declareElisions = (v, key) => (0, walk_1.walkVals)(v, (n) => {
        if (true === n.isNil && 'elided_value' === n.why) {
            n.declaredAt ??= key;
        }
        return true;
    }, new Set());
    // A key's elision reaches a map that loads it as a value, and outranks
    // the map's own elision of that key.
    const keyElided = new WeakSet();
    const elisionOf = (v) => keyElided.has(v) ? v :
        true === v?.isConjunct ?
            v.peg.map(elisionOf).find((e) => null != e) : undefined;
    // `export` publishes a name; it renames none, and `{%}` is theirs.
    const publishedNames = (items) => undefined === items || 0 === items.length ? undefined :
        items.every((i) => i.local === i.remote) ?
            items.map((i) => i.local) : undefined;
    // A ROOT MAY BE WRAPPED: a file's names are its MAP'S, not open()'s.
    const declaringMap = (val) => {
        let cur = val;
        while (true === cur?.isFunc && 1 === cur.peg?.length) {
            cur = cur.peg[0];
        }
        return cur;
    };
    // The file a value was written in, and so any alias name's scope. A
    // DOCUMENT IS ITS OWN SCOPE too, so a fileless parse is tagged.
    const srcUrl = (ctx) => {
        const url = ctx.meta.multisource && ctx.meta.multisource.path;
        return url ? url : (ctx.meta.aontu_scope ??= '#' + (++SCOPE_SEQ));
    };
    // A value another file wrote keeps the site that file gave it (ruling
    // 50), whatever `@` or `(` is written around it here.
    const writtenElsewhere = (v, ctx) => !!v.site.url && v.site.url !== (ctx.meta.multisource && ctx.meta.multisource.path);
    let addsite = (v, r, ctx) => {
        // The source text comes from the SAME token the row and column
        // come from. jsonic has carried it all along; not reading it is
        // what left a site uneditable (ts/src/site.ts).
        siteAt(v, null == r.o0 ? NO_SITE : tokenSite(r.o0));
        v.site.url = ctx.meta.multisource?.path ?? '';
        // A keyed rule always carries a path array; a keyless one has none.
        v.path = r.k ? [...r.k.path] : [];
        return v;
    };
    const isAliasDecl = (ktkn, sep) => null != ktkn && VL === ktkn.tin && aliasname_1.ALIAS_RE.test('' + ktkn.src) &&
        true === sep?.use?.aontu_eq;
    const isAliasKey = (ktkn, sep) => null != ktkn && VL === ktkn.tin && aliasname_1.ALIAS_RE.test('' + ktkn.src) && ':' === sep?.src;
    const keyName = (ktkn) => 'string' === typeof ktkn?.val ? ktkn.val : '' + ktkn?.src;
    // EVERY `%aontu` A FILE DECLARES is read as written, before anything
    // evaluates, and refused at what is wrong in it.
    const readAnnotation = (ntkn, val, ctx) => {
        if (langversion_1.ANNOTATION_NAME !== '' + ntkn.src) {
            return;
        }
        const refusal = (0, langversion_1.annotationRefusal)(val, { row: ntkn.rI, col: ntkn.cI }, (v) => !writtenElsewhere(v, ctx) && null == v.site.load && 0 < v.site.row);
        if (undefined !== refusal) {
            const err = new Error(refusal.msg);
            err.code = refusal.code;
            err.lineNumber = refusal.at.row;
            err.columnNumber = refusal.at.col;
            err.meta = ctx.meta;
            throw err;
        }
        (0, langversion_1.noteAnnotation)(val.peg.version);
    };
    const keyRefusalOf = (ktkn, _sep) => {
        // THE SENTINEL NAMESPACE IS THE ENGINE'S; it writes `export` here.
        if (keyName(ktkn).startsWith(aliasname_1.RESERVED_KEY_PREFIX) &&
            true !== ktkn.use?.aontu_export) {
            return { why: 'reserved_key' };
        }
        if (null == ktkn || VL !== ktkn.tin) {
            return undefined;
        }
        const kname = '' + ktkn.src;
        const bad = ktkn.use?.aontu_bad;
        return null == bad ? undefined :
            { why: 'bare_punct', details: { char: '' + bad, text: kname } };
    };
    jsonic.options({
        hint: {
            unknown: `
Since the error is unknown, this is probably a bug. Please consider
posting a github issue - thanks!

Code: {code}, Details: 
{details}`,
            unexpected: `
The character(s) {src} were not expected at this point as they do not
match the expected syntax. Use the # character to comment out lines to
help isolate the syntax error.`,
        },
        error: {
            include_operand: '@ takes the string right after it as the path to load',
        },
        errmsg: {
            name: 'aontu',
            suffix: false,
        },
        fixed: {
            token: {
                '#QM': '?'
            },
        },
        value: {
            def: {
                'string': {
                    val: (r, ctx) => addsite(new ScalarKindVal_1.ScalarKindVal({ peg: String }), r, ctx)
                },
                // `number` is a pure supertype: it matches a concrete value of
                // any numeric leaf and never tags one itself. `integer` and
                // `float` are the leaves (see ScalarKindVal for the lattice).
                'number': {
                    val: (r, ctx) => addsite(new ScalarKindVal_1.ScalarKindVal({ peg: Number }), r, ctx)
                },
                'integer': {
                    val: (r, ctx) => addsite(new ScalarKindVal_1.ScalarKindVal({ peg: ScalarKindVal_1.Integer }), r, ctx)
                },
                'float': {
                    val: (r, ctx) => addsite(new ScalarKindVal_1.ScalarKindVal({ peg: ScalarKindVal_1.Float }), r, ctx)
                },
                'biginteger': {
                    val: (r, ctx) => addsite(new ScalarKindVal_1.ScalarKindVal({ peg: ScalarKindVal_1.BigInteger }), r, ctx)
                },
                'bigdecimal': {
                    val: (r, ctx) => addsite(new ScalarKindVal_1.ScalarKindVal({ peg: ScalarKindVal_1.BigDecimal }), r, ctx)
                },
                'boolean': {
                    val: (r, ctx) => addsite(new ScalarKindVal_1.ScalarKindVal({ peg: Boolean }), r, ctx)
                },
                'nil': {
                    val: (r, ctx) => addsite(new NilVal_1.NilVal({ why: 'literal_nil' }), r, ctx)
                },
                'any': { val: (r, ctx) => addsite((0, top_1.top)(), r, ctx) },
                'map': {
                    val: (r, ctx) => addsite(new ContainerKindVal_1.MapKindVal({}), r, ctx)
                },
                'list': {
                    val: (r, ctx) => addsite(new ContainerKindVal_1.ListKindVal({}), r, ctx)
                },
                'path': {
                    val: (r, ctx) => addsite(new PathVal_1.PathKindVal({}), r, ctx)
                },
                ...Object.fromEntries(scalartype_1.SCALAR_TYPES.map((t) => [t.name, {
                        val: (r, ctx) => addsite(new ScalarKindVal_1.ScalarKindVal({ peg: t }), r, ctx)
                    }])),
                'constraint': {
                    val: (r, ctx) => addsite(new ConstraintKindVal_1.ConstraintKindVal({}), r, ctx)
                },
                // G8 phase 3: the placeholder. A BARE `_` is the hole; `"_"`
                // quoted, and any longer bare word containing it, stay text.
                // Reserving it is a breaking change, pinned by place.tsv.
                '_': {
                    val: (r, ctx) => addsite(new PlaceVal_1.PlaceVal({}), r, ctx)
                },
            }
        },
        map: {
            merge: (prev, curr, r, ctx) => {
                // A DECLARATION IS NOT A FIELD: it waits until the map is built.
                const holder = r.parent;
                const kname = keyName(r.o0);
                const declared = true ===
                    holder?.u?.aontu_alias_keys?.some((d) => d.name === kname);
                const aside = (holder.u.aontu_alias_vals ||= {});
                if (isAliasDecl(r.o0, r.o1)) {
                    if (undefined !== aside[kname]) {
                        aside[kname] = addsite(new ConjunctVal_1.ConjunctVal({ peg: [aside[kname], curr] }), aside[kname], ctx);
                        return prev;
                    }
                    if (!declared) {
                        aside[kname] = curr;
                        return prev;
                    }
                }
                else if (declared && undefined === aside[kname]) {
                    aside[kname] = prev;
                    return curr;
                }
                let pval = prev;
                let cval = curr;
                // The map refuses an elided key as it closes.
                if (pval?.isVal && null == cval) {
                    return prev;
                }
                if (pval?.isVal && cval?.isVal) {
                    if (pval.isConjunct && cval.isConjunct) {
                        pval.append(cval);
                        return pval;
                    }
                    else if (pval.isConjunct) {
                        pval.append(cval);
                        return pval;
                    }
                    else {
                        return addsite(new ConjunctVal_1.ConjunctVal({ peg: [pval, cval] }), prev, ctx);
                    }
                }
                // Handle defered conjuncts, where MapVal does not yet
                // exist, by creating ConjunctVal later.
                else {
                    if (true === cval?.isMap) {
                        const lm = cval;
                        const required = (prev[REQUIRED_MARK_KEY] ||= []);
                        for (const k of Object.keys(lm.peg)) {
                            const own = prev[k];
                            prev[k] = (null == own) ? lm.peg[k] :
                                (own?.isVal
                                    ? new ConjunctVal_1.ConjunctVal({ peg: [own, lm.peg[k]] })
                                    : lm.peg[k]);
                            if (!lm.optionalKeys.includes(k) && !required.includes(k)) {
                                required.push(k);
                            }
                        }
                        if (null != lm.spread?.cj) {
                            ;
                            prev[type_1.SPREAD] =
                                (prev[type_1.SPREAD] || { o: '&', v: [] });
                            prev[type_1.SPREAD].v.push(lm.spread.cj);
                        }
                        prev[OPTIONAL_MARK_KEY] = (prev[OPTIONAL_MARK_KEY] || []);
                        for (const k of lm.optionalKeys) {
                            prev[OPTIONAL_MARK_KEY].push(k);
                        }
                        prev[ALIAS_MARK_KEY] = (prev[ALIAS_MARK_KEY] || []);
                        for (const k of lm.aliasKeys) {
                            prev[ALIAS_MARK_KEY].push(k);
                        }
                        if (FILE_ROOTS.has(lm)) {
                            // The file's names land in the host; a name the host declares itself stays its own.
                            prev[FILE_ROOT_MARK] = true;
                            prev[LANDED_KEYS_MARK] = [...(prev[LANDED_KEYS_MARK] ?? []), ...lm.aliasKeys];
                        }
                        return prev;
                    }
                    prev[MERGE_KEY] = (prev[MERGE_KEY] || []);
                    prev[MERGE_KEY].push(curr);
                    return prev;
                }
            }
        }
    });
    // With no prototype, as every table a document's names are looked up in.
    const funcMap = {
        __proto__: null,
        upper: UpperFuncVal_1.UpperFuncVal,
        lower: LowerFuncVal_1.LowerFuncVal,
        copy: CopyFuncVal_1.CopyFuncVal,
        key: KeyFuncVal_1.KeyFuncVal,
        index: IndexFuncVal_1.IndexFuncVal,
        type: TypeFuncVal_1.TypeFuncVal,
        hide: HideFuncVal_1.HideFuncVal,
        move: MoveFuncVal_1.MoveFuncVal,
        path: PathFuncVal_1.PathFuncVal,
        pref: PrefFuncVal_1.PrefFuncVal,
        close: CloseFuncVal_1.CloseFuncVal,
        open: OpenFuncVal_1.OpenFuncVal,
        super: SuperFuncVal_1.SuperFuncVal,
        min: ConstraintVal_1.MinConstraintVal,
        max: ConstraintVal_1.MaxConstraintVal,
        above: ConstraintVal_1.AboveConstraintVal,
        below: ConstraintVal_1.BelowConstraintVal,
        neq: ConstraintVal_1.NeqConstraintVal,
        mulof: ConstraintVal_1.MulofConstraintVal,
        // G1 phase 2: pattern membership, read and matched by aontu's own
        // engine (ADR-105).
        re: ConstraintVal_1.ReConstraintVal,
        len: ConstraintVal_1.LenConstraintVal,
        empty: EmptyVal_1.EmptyVal,
        unique: ConstraintVal_1.UniqueConstraintVal,
        must: ConstraintVal_1.MustConstraintVal,
        nof: ConstraintVal_1.NofConstraintVal,
        when: ConstraintVal_1.WhenConstraintVal,
        contains: ConstraintVal_1.ContainsConstraintVal,
        rest: ConstraintVal_1.RestConstraintVal,
        format: ConstraintVal_1.FormatConstraintVal,
        abnf: AbnfFuncVal_1.AbnfFuncVal,
        parse: AbnfFuncVal_1.ParseFuncVal,
        // G3 phase 4: the deprecation mark. Unification-transparent; the
        // record rides the result (Val.deprecation) and canon renders the
        // call back (canonRiders).
        deprecate: DeprecateFuncVal_1.DeprecateFuncVal,
        meta: MetaFuncVal_1.MetaFuncVal,
        ident: IdentFuncVal_1.IdentFuncVal,
        gen: GenFuncVal_1.GenFuncVal,
        relate: RelateFuncVal_1.RelateFuncVal,
        // RELATIONS P2 (sketch/RELATIONS.0.md §3.3): the graph
        // atoms, conjoined at the field whose key is the predicate they
        // govern. Lattice-inert; the verdict lands at generation.
        acyclic: GraphAtomVal_1.AcyclicFuncVal,
        inverse: GraphAtomVal_1.InverseFuncVal,
        pack: PackFuncVal_1.PackFuncVal,
        each: EachFuncVal_1.EachFuncVal,
        apply: ApplyFuncVal_1.ApplyFuncVal,
        filter: FilterFuncVal_1.FilterFuncVal,
        match: MatchFuncVal_1.MatchFuncVal,
        add: ArithFuncVal_1.AddFuncVal,
        sub: ArithFuncVal_1.SubFuncVal,
        mul: ArithFuncVal_1.MulFuncVal,
        div: ArithFuncVal_1.DivFuncVal,
        mod: ArithFuncVal_1.ModFuncVal,
        rem: ArithFuncVal_1.RemFuncVal,
        sum: AggFuncVal_1.SumFuncVal,
        least: AggFuncVal_1.LeastFuncVal,
        greatest: AggFuncVal_1.GreatestFuncVal,
        maybe: MaybeFuncVal_1.MaybeFuncVal,
        pick: AggFuncVal_1.PickFuncVal,
        at: AtFuncVal_1.AtFuncVal,
        range: RangeFuncVal_1.RangeFuncVal,
        outer: OuterFuncVal_1.OuterFuncVal,
        sort: AggFuncVal_1.SortFuncVal,
        join: AggFuncVal_1.JoinFuncVal,
        emit: EmitFuncVal_1.EmitFuncVal,
        esc: StrFuncVal_1.EscFuncVal,
        usc: StrFuncVal_1.UscFuncVal,
        encode: StrFuncVal_1.EncodeFuncVal,
        decode: StrFuncVal_1.DecodeFuncVal,
        rep: StrFuncVal_1.RepFuncVal,
        split: StrFuncVal_1.SplitFuncVal,
        ...CmpFuncVal_1.CMP_FUNCS,
        ...TypedFuncVal_1.TYPED_FUNCS,
        nom: NomFuncVal_1.NomFuncVal,
        translate: TranslateFuncVal_1.TranslateFuncVal,
    };
    const dropUnfilled = (terms) => terms.filter((t) => null != t);
    const incompleteNil = (r, ctx) => addsite(new NilVal_1.NilVal({ why: 'incomplete_expression' }), r, ctx);
    // Build a call from a NAME and the argument terms as the author
    // wrote them: the arity check, the comma-group rule and the
    // raw-value conversion, stated once.
    const buildCall = (r, ctx, fname, argterms) => {
        const funcval = funcMap[fname];
        const arity = funcArity[fname];
        // A SPREAD IS NO ARGUMENT, and is refused before the arguments are counted.
        const written = writtenArgs(argterms);
        if (written.some(isSpreadMark)) {
            const nil = new NilVal_1.NilVal({ why: null == arity ? 'unknown_function' : 'invalid-arg' });
            nil.refusedCall = {
                name: fname,
                args: written.flatMap((a) => isSpreadMark(a) ? a.slice(1) : [a]).map(rawToVal),
            };
            return addsite(nil, r, ctx);
        }
        if (null != arity) {
            const got = writtenArgCount(argterms);
            if (got < arity[0] || (-1 !== arity[1] && got > arity[1])) {
                const nil = new NilVal_1.NilVal({ why: 'func_arity' });
                nil.details = {
                    func: fname,
                    want: arityText(arity[0], arity[1]),
                    got: '' + got,
                };
                nil.refusedCall = { name: fname, args: writtenArgs(argterms).map(rawToVal) };
                return addsite(nil, r, ctx);
            }
        }
        let terms = argterms;
        if (true === POSITIONAL_ARG_FUNCS[fname] && 1 === terms.length &&
            Array.isArray(terms[0])) {
            terms = terms[0];
        }
        const args = terms.map(rawToVal);
        // keyed IS CARRIED OUT BY THE MATCH ON key(0) IT MEANS, and keeps its name.
        if ('keyed' === fname) {
            const up = addsite(new IntegerVal_1.IntegerVal({ peg: 0 }), r, ctx);
            const key = addsite(new KeyFuncVal_1.KeyFuncVal({ peg: [up] }), r, ctx);
            return new MatchFuncVal_1.KeyedFuncVal({
                peg: [key, args[0], args[1], args[2] ?? addsite((0, top_1.top)(), r, ctx)],
            });
        }
        const val = null == funcval ?
            new NilVal_1.NilVal({ why: 'unknown_function' }) :
            new funcval({ peg: args });
        if (null == funcval) {
            val.refusedCall = { name: fname, args };
        }
        else if (true === val.isConstraint && args.some((a) => undefined !== (0, walk_1.refusedIn)(a))) {
            val.refuseArg();
        }
        return val;
    };
    // AN OPERATOR'S RESULT STANDS WHERE IT IS WRITTEN: a prefix's at its own
    // token, an infix's at its first term, not at the rule's first token.
    const opsite = (v, r, ctx, at) => siteAt(addsite(v, r, ctx), at);
    const atOp = (op) => tokenSite(op.token);
    const atTerm = (term) => {
        const { row, col, src, len } = new site_1.Site(term);
        return { row, col, src, len };
    };
    // The leaves of terms in order, `step` giving a term's own or undefined
    // for a leaf: a loop, as each `&` walks the chain so far.
    const walkTerms = (peg, step) => {
        const out = [];
        const stack = peg.slice().reverse();
        while (0 < stack.length) {
            const t = stack.pop();
            const inner = step(t);
            if (undefined === inner) {
                out.push(t);
                continue;
            }
            for (let k = inner.length - 1; 0 <= k; k--) {
                stack.push(inner[k]);
            }
        }
        return out;
    };
    // The terms one written `&` chain holds, through its own steps and
    // no parenthesis.
    const chainTerms = (peg) => walkTerms(peg, (t) => true === t?.isConjunct && true === t.written ? t.peg : undefined);
    // The operands one `&` chain writes, a parenthesised chain read through; an include's are its file's.
    const operands = (peg, ctx) => walkTerms(peg, (t) => true === t?.isVal && writtenElsewhere(t, ctx) ? [] :
        true === t?.isConjunct && true === t.infix ? t.peg : undefined);
    const sealClash = (peg, ctx) => {
        const ops = operands(peg, ctx);
        const lifts = ops.find((t) => true === t?.isOpenFunc && 0 === t.peg.length);
        const seals = ops.find((t) => true === t?.isCloseFunc);
        return undefined === lifts || undefined === seals ? undefined : [lifts, seals];
    };
    const plainString = (t) => true === t?.isScalarKind && String === t.peg && true !== t.emptyOk;
    // `string & empty()` is a kind of its own, not a meet (decision 3): a
    // chain that writes both reads them as it, where the first `string` stood.
    const foldEmpty = (r, ctx, chain) => {
        const words = (t) => plainString(t) || true === t?.folded;
        if (!chain.some((t) => true === t?.isEmptyConstraint || true === t?.folded) ||
            !chain.some(plainString)) {
            return chain;
        }
        const head = chain.find(words);
        const kind = true === head.folded ? head : opsite(new ScalarKindVal_1.ScalarKindVal({ peg: String, emptyOk: true }), r, ctx, atTerm(head));
        kind.folded = true;
        return chain.filter((t) => t === head || !(words(t) || true === t?.isEmptyConstraint))
            .map((t) => t === head ? kind : t);
    };
    let opmap = {
        'conjunct-infix': (r, ctx, _op, terms) => {
            let peg = dropUnfilled(terms);
            const chain = chainTerms(peg);
            const read = foldEmpty(r, ctx, chain);
            if (read !== chain) {
                if (1 === read.length) {
                    return read[0];
                }
                peg = read;
            }
            const out = new ConjunctVal_1.ConjunctVal({ peg });
            out.written = true;
            out.infix = true;
            out.clash = sealClash(peg, ctx);
            return opsite(out, r, ctx, atTerm(peg[0]));
        },
        'disjunct-infix': (r, ctx, _op, terms) => {
            const peg = dropUnfilled(terms);
            return opsite(new DisjunctVal_1.DisjunctVal({ peg }), r, ctx, atTerm(peg[0]));
        },
        // `.a` (prefix) and `a.b` (infix) build the same reference; only the
        // prefix flag differs, and both need the same missing-operand guard,
        // so they share one builder.
        'dot-prefix': (r, ctx, op, terms) => dotRef(r, ctx, terms, op),
        'dot-infix': (r, ctx, op, terms) => dotRef(r, ctx, terms, op),
        'star-prefix': (r, ctx, op, terms) => {
            if (null == terms[0])
                return incompleteNil(r, ctx);
            const bag = terms[0];
            if ((bag.isMap && '{' !== bag.site.src) ||
                (bag.isList && '[' !== bag.site.src)) {
                return opsite(new NilVal_1.NilVal({ why: 'pref_implicit_bag' }), r, ctx, atOp(op));
            }
            return opsite(new PrefVal_1.PrefVal({ peg: terms[0] }), r, ctx, atOp(op));
        },
        'dollar-prefix': (r, ctx, op, terms) => {
            if (null == terms[0])
                return incompleteNil(r, ctx);
            // A refusal from the dot rule below (an alias used as a path
            // segment) rides straight through: wrapping it in a VarVal would
            // replace `alias_in_path` with a var whose peg is a nil.
            if (terms[0]?.isNil) {
                return 'alias_in_path' === terms[0].why ? siteAt(terms[0], atOp(op)) : terms[0];
            }
            // `$%foo` -- the sigil directly after the root -- reaches here
            // as the alias reference rather than through the dot rule, and
            // is refused for the same reason.
            if (terms[0] instanceof RefVal_1.RefVal && undefined !== terms[0].aliasKey) {
                return opsite(new NilVal_1.NilVal({ why: 'alias_in_path' }), r, ctx, atOp(op));
            }
            if (terms[0] instanceof RefVal_1.RefVal) {
                terms[0].global = terms[0].absolute;
                terms[0].absolute = true;
                terms[0].quoted = undefined !== terms[0].aliasKey;
                return siteAt(terms[0], atOp(op));
            }
            // `$` takes a name or a path; anything else is refused where written.
            if (!('string' === typeof terms[0] || true === terms[0]?.isString)) {
                return opsite(new NilVal_1.NilVal({ why: 'var_name' }), r, ctx, atOp(op));
            }
            return opsite(new VarVal_1.VarVal({ peg: terms[0] }), r, ctx, atOp(op));
        },
        'plus-infix': (r, ctx, _op, terms) => {
            if (null == terms[0] || null == terms[1])
                return incompleteNil(r, ctx);
            return opsite(new PlusOpVal_1.PlusOpVal({ peg: [terms[0], terms[1]] }), r, ctx, atTerm(terms[0]));
        },
        'negative-prefix': (r, ctx, op, terms) => {
            let val = terms[0];
            if (null == val)
                return incompleteNil(r, ctx);
            if (val instanceof BigIntegerVal_1.BigIntegerVal) {
                return opsite(new BigIntegerVal_1.BigIntegerVal({ peg: -val.peg, src: negsrc(val.src) }), r, ctx, atOp(op));
            }
            if (val instanceof BigDecimalVal_1.BigDecimalVal) {
                return opsite(new BigDecimalVal_1.BigDecimalVal({ peg: val.peg.negate(), src: negsrc(val.src) }), r, ctx, atOp(op));
            }
            // Negating a non-numeric operand (`k-x` splits into k, -x) is an
            // error nil, not NaN (mirrors negate() in go/lang.go).
            if (!(val instanceof IntegerVal_1.IntegerVal) && !(val instanceof NumberVal_1.NumberVal)) {
                return opsite(new NilVal_1.NilVal({ why: 'negative' }), r, ctx, atOp(op));
            }
            let peg = -1 * val.peg;
            // Normalize -0 to 0 (keeps the AST and canon free of negative zero).
            if (0 === peg)
                peg = 0;
            const out = val instanceof IntegerVal_1.IntegerVal && (0, numkind_1.isIntegerKind)(peg)
                ? new IntegerVal_1.IntegerVal({ peg })
                : new NumberVal_1.NumberVal({ peg });
            return opsite(out, r, ctx, atOp(op));
        },
        'positive-prefix': (r, ctx, op, terms) => {
            let val = terms[0];
            if (null == val)
                return incompleteNil(r, ctx);
            return opsite(val, r, ctx, atOp(op));
        },
        'func-paren': (r, ctx, _op, terms) => {
            let val = terms[1];
            // `path` and each scalar type are both the type keyword and a
            // function name, and the keyword has already been lexed as a value
            // by the time the paren arrives.
            const fname = true === terms[0]?.isPathKind ? 'path' :
                true === terms[0]?.isScalarKind ? (0, scalartype_1.scalarType)(terms[0].peg)?.name ?? terms[0] : terms[0];
            if ('' !== fname) {
                val = buildCall(r, ctx, fname, terms.slice(1));
            }
            // `a:()` — grouping parens with nothing inside.
            if (null == val)
                return incompleteNil(r, ctx);
            // A parenthesis ends the chain a `string & empty()` is read in.
            if (true === val?.written) {
                val.written = false;
            }
            else if (true === val?.folded) {
                val.folded = false;
            }
            // ... and the same for a GROUPING paren, whose value is passed
            // straight through: `(([]%))` yielded a raw array, and addsite went
            // on to write a site onto it, throwing a TypeError that escaped the
            // unifier entirely ("Cannot set properties of undefined").
            const grouped = Array.isArray(val) ? bareList(val, r.k.path) : rawToVal(val);
            const out = writtenElsewhere(grouped, ctx) || dueSited.has(grouped) ?
                grouped : addsite(grouped, r, ctx);
            // A later argument was pathed as an element of the argument list,
            // and reads from the call's place, as the first does.
            if ('' !== fname && (true === out.isFunc || true === out.isConstraint)) {
                out.peg.forEach((arg) => argumentAt(arg, out.path));
            }
            return out;
        },
    };
    jsonic
        .use(asPlugin(expr_1.Expr), {
        op: {
            'conjunct': {
                infix: true, src: '&', left: 16_000_000, right: 17_000_000
            },
            'disjunct': {
                infix: true, src: '|', left: 14_000_000, right: 15_000_000
            },
            'plus-infix': {
                src: '+',
                infix: true,
                left: 20_000_000,
                right: 21_000_000,
            },
            'negative': {
                src: '-',
                prefix: true,
                right: 22_000_000,
            },
            'positive': {
                src: '+',
                prefix: true,
                right: 22_000_000,
            },
            'dollar-prefix': {
                src: '$',
                prefix: true,
                right: 31_000_000,
            },
            'dot-infix': {
                src: '.',
                infix: true,
                left: 25_000_000,
                right: 24_000_000,
            },
            'dot-prefix': {
                src: '.',
                prefix: true,
                right: 24_000_000,
            },
            'star': {
                src: '*',
                prefix: true,
                right: 24_000_000,
            },
            'func': {
                paren: true,
                preval: {
                    active: true,
                    // allow: ['floor'], //Object.keys(funcMap)
                },
                osrc: '(',
                csrc: ')',
            },
            plain: null,
            addition: null,
            subtraction: null,
            multiplication: null,
            division: null,
            remainder: null,
        },
        evaluate: (r, ctx, op, terms) => {
            if ('func-paren' === op.name
                && !r.u?.paren_preval) {
                terms = ['', ...terms];
            }
            let val = opmap[op.name](r, ctx, op, terms);
            return val;
        }
    });
    const CJ = jsonic.token['#E&'];
    const CL = jsonic.token.CL;
    const ST = jsonic.token.ST;
    const TX = jsonic.token.TX;
    const NR = jsonic.token.NR;
    const QM = jsonic.token.QM;
    const VL = jsonic.token.VL;
    // A value keyword is a key wherever a key is written, optional or not.
    const OPTKEY = [TX, ST, NR, VL];
    jsonic.rule('expr', (rs) => {
        rs.close([
            { s: [CJ, CL], b: 2, n: { expr: 0 }, g: 'expr,expr-end,spread' },
            // An argument after the first closes into the list its call holds, which the plugin would make a member of itself.
            { c: endsArgument, n: { expr: 0 }, g: 'expr,expr-end,aontu-argument' },
        ]);
        return rs;
    });
    jsonic.rule('val', (rs) => {
        rs
            // @tabnas/path keeps one set of path arrays, and a nested parse writes over it.
            .bo((r) => { r.k.path = [...r.k.path]; })
            // Before the core implicit-map alts: a value prefix, not a key.
            .open([
            {
                s: [VL, CL],
                c: (r) => 0 !== r.d && isAliasDecl(r.o0, r.o1),
                p: 'val',
                a: (r) => { r.u.aontu_alias_val = '' + r.o0.src; },
                g: 'aontu-alias-val',
            },
        ], { append: false })
            .open([
            {
                s: [CJ, CL], p: 'map', b: 2, n: { pk: 1 },
                // @tabnas seeds a descended rule's node from its parent; without
                // a fresh node here the nested spread map (`a:&:{x:1}`) would
                // share the parent map's node object and self-reference.
                a: (r) => { r.node = (0, BagVal_1.keyTable)(); },
                g: 'spread'
            },
            {
                s: [OPTKEY, QM],
                c: (r) => 0 == r.d,
                p: 'map',
                b: 2,
                // Fresh node (see spread alt above): the optional dive descends
                // to a map and must not share the parent's node object.
                a: (r) => { r.node = (0, BagVal_1.keyTable)(); },
                g: 'pair,jsonic,top,aontu-optional',
            },
            {
                s: [OPTKEY, QM],
                p: 'map',
                b: 2,
                n: { pk: 1 },
                a: (r) => { r.node = (0, BagVal_1.keyTable)(); },
                g: 'pair,jsonic,top,dive,aontu-optional',
            },
        ])
            .ac((r, ctx) => {
            const aname = r.u.aontu_alias_val;
            // A PREFIX WHOSE VALUE IS ELIDED leaves its place elided, declared where it was due.
            if (null != aname && null == r.child.node) {
                r.node = undefined;
                r.u.aontu_due = r.child.o0;
                const en = elidedAt(addsite(new NilVal_1.NilVal({ why: 'elided_value' }), r, ctx), r.child.o0);
                readAnnotation(r.o0, en, ctx);
                (ctx.aontu_alias_hoist ||= []).push({ name: (0, aliasname_1.aliasScopedKey)('' + aname, srcUrl(ctx)), val: en });
                return undefined;
            }
            let valnode = r.node;
            let valtype = typeof valnode;
            if ('string' === valtype) {
                valnode = addsite(new StringVal_1.StringVal({ peg: r.node }), r, ctx);
            }
            else if ('number' === valtype) {
                const exact = true === ctx.meta.aontu?.exactNumbers ?
                    (0, numkind_1.readExactNumber)(r.o0.src) : undefined;
                // An overflowing literal (1e999) lexes to Infinity; that is an
                // error value, not a number (mirrors not_number in go/lang.go).
                if (undefined !== exact) {
                    valnode = addsite(exactNumberVal(exact, r.o0.src), r, ctx);
                }
                else if (!Number.isFinite(r.node)) {
                    valnode = addsite(new NilVal_1.NilVal({ why: 'not_number' }), r, ctx);
                }
                else if ((0, numkind_1.isLossyIntegerLiteral)(r.node, r.o0.src)) {
                    const nil = new NilVal_1.NilVal({ why: 'lossy_integer_literal' });
                    nil.details = { src: r.o0.src };
                    valnode = addsite(nil, r, ctx);
                }
                // A literal is integer kind only if its source has no '.', its
                // value is integral, and it fits the int64 range: `1.0` is a
                // number, and so are 1e21 and 100000000000000000000 (see
                // isIntegerKind).
                else if ((0, numkind_1.isIntegerKind)(r.node, r.o0.src)) {
                    valnode = addsite(new IntegerVal_1.IntegerVal({ peg: r.node, src: r.o0.src }), r, ctx);
                }
                else {
                    valnode = addsite(new NumberVal_1.NumberVal({ peg: r.node, src: r.o0.src }), r, ctx);
                }
            }
            else if ('boolean' === valtype) {
                valnode = addsite(new BooleanVal_1.BooleanVal({ peg: r.node }), r, ctx);
            }
            else if (null === valnode) {
                valnode = addsite(new NullVal_1.NullVal({ peg: r.node }), r, ctx);
            }
            const here = ctx.meta.multisource?.path ?? '';
            // A prefix's value keeps the site its own rule gave it.
            if (null == aname && null != valnode && 'object' === typeof valnode && valnode.site) {
                if (!writtenElsewhere(valnode, ctx) && !dueSited.has(valnode) &&
                    !UNPLACED.has(valnode)) {
                    siteAt(valnode, tokenSite(r.o0));
                    valnode.site.url = here;
                }
                // Where this file loaded it, which is where its key is written.
                else if ('multisource' === r.child?.name) {
                    valnode.site.load = { row: r.o0.rI, col: r.o0.cI, url: here };
                }
            }
            // else { ERROR? }
            r.node = valnode;
            if (null != aname && null != valnode) {
                readAnnotation(r.o0, valnode, ctx);
                const hoist = (ctx.aontu_alias_hoist ||= []);
                hoist.push({ name: (0, aliasname_1.aliasScopedKey)('' + aname, srcUrl(ctx)), val: valnode });
            }
            return undefined;
        })
            .close([{ s: [CJ, CL], b: 2, g: 'spread,json,more' }])
            // `@` TAKES THE STRING RIGHT AFTER IT and nothing more (ruling 69),
            // so `@"a" | 3` is `(@"a") | 3`: the operand ends at its first
            // token, ahead of the expression rules, and only a string loads.
            .close([{
                c: (r) => 'multisource' === r.parent?.name,
                e: (r) => ST === r.o0.tin ? undefined : r.o0.bad('include_operand'),
                g: 'aontu-include-operand',
            }]);
        return rs;
    });
    jsonic.rule('map', (rs) => {
        rs
            .open([
            { s: [CJ, CL], p: 'pair', b: 2, g: 'spread' },
            { s: [OPTKEY, QM], p: 'pair', b: 2, g: 'pair,list,val,imp,jsonic,aontu-optional' },
        ])
            .bc((r, ctx) => {
            const optionalKeys = r.u.aontu_optional_keys ?? [];
            // REQUIRED WINS between the statements of one map.
            const requiredKeys = r.u.aontu_required_keys ?? [];
            for (const k of requiredKeys) {
                const oi = optionalKeys.indexOf(k);
                if (-1 !== oi) {
                    optionalKeys.splice(oi, 1);
                }
            }
            const aliasDecls = r.u.aontu_alias_keys ?? [];
            const aliasKeys = [];
            const exportKeys = [];
            let mo = r.node;
            const landsFile = true === mo[FILE_ROOT_MARK];
            const landedKeys = mo[LANDED_KEYS_MARK] ?? [];
            delete mo[FILE_ROOT_MARK];
            delete mo[LANDED_KEYS_MARK];
            // A REFUSED KEY TAKES NO KEY and is not OPTIONAL: its name is a
            // mark's, and the elision below would put it back.
            for (const kr of (r.u.aontu_key_refusals ?? [])) {
                if ('reserved_key' === kr.why) {
                    delete mo[kr.key];
                    const oi = optionalKeys.indexOf(kr.key);
                    if (-1 !== oi) {
                        optionalKeys.splice(oi, 1);
                    }
                }
            }
            for (const k in mo) {
                // A KEY ELIDED ANYWHERE IS REFUSED, whatever value it also met.
                const loaded = elisionOf(mo[k]);
                if ((null == mo[k] || null != loaded || null != r.u.aontu_elided_at?.[k]) &&
                    MERGE_KEY !== k && REQUIRED_MARK_KEY !== k &&
                    OPTIONAL_MARK_KEY !== k && ALIAS_MARK_KEY !== k) {
                    // Pathed at the KEY, not at the enclosing map. addsite takes
                    // the rule's path, which here is the map's, so the error
                    // would otherwise name the container and leave the reader to
                    // work out which key was elided.
                    const en = loaded ?? elidedAt(addsite(new NilVal_1.NilVal({ why: 'elided_value' }), r, ctx), r.u.aontu_elided_at[k]);
                    en.path = [...(r.k?.path ?? []), k];
                    keyElided.add(en);
                    mo[k] = en;
                    const oi = optionalKeys.indexOf(k);
                    if (-1 !== oi) {
                        optionalKeys.splice(oi, 1);
                    }
                }
                // So is a map or list refused for its elided spread.
                else if (dueSited.has(mo[k])) {
                    mo[k].path = [...(r.k?.path ?? []), k];
                }
            }
            for (const k of optionalKeys) {
                if (!(k in mo)) {
                    mo[k] = addsite(new NilVal_1.NilVal({ why: 'elided_value' }), r, ctx);
                }
            }
            const sp = mo[type_1.SPREAD];
            if (sp && sp.v.some((sv) => null == sv)) {
                r.node = elidedAt(addsite(new NilVal_1.NilVal({ why: 'elided_value' }), r, ctx), sp.due);
                return undefined;
            }
            const reservedRefusals = [];
            for (const { key, tkn, why, details } of (r.u.aontu_key_refusals ?? [])) {
                const en = siteAt(addsite(new NilVal_1.NilVal({ why }), r, ctx), tokenSite(tkn));
                if (null != details) {
                    en.details = details;
                }
                en.path = [...(r.k?.path ?? []), key];
                // A RESERVED KEY WAITS: its name is where the marks are kept.
                if ('reserved_key' === why) {
                    reservedRefusals.push([key, en]);
                }
                else {
                    mo[key] = en;
                }
            }
            // A NAME BELONGS TO THE FILE THAT DECLARED IT. Renamed here and
            // not at the key, so an elided value is still reported by the
            // name the source spells; rebuilt, as key order is resolution.
            const renamed = new Map();
            for (const { name, key } of aliasDecls) {
                renamed.set(name, key);
                if (!aliasKeys.includes(key)) {
                    aliasKeys.push(key);
                }
            }
            if (0 < renamed.size) {
                // A declaration set aside lands under its scoped key.
                const aside = r.u.aontu_alias_vals ?? {};
                const entries = Object.entries(mo);
                for (const [k] of entries) {
                    delete mo[k];
                }
                for (const [k, v] of entries) {
                    const key = renamed.get(k);
                    if (undefined === key || undefined !== aside[k]) {
                        mo[k] = v;
                    }
                    else {
                        mo[key] = v;
                        (0, Val_1.repathInstance)(v, [...(r.k?.path ?? []), key]);
                        declareElisions(v, key);
                    }
                }
                for (const [name, key] of renamed) {
                    if (undefined !== aside[name]) {
                        mo[key] = aside[name];
                        (0, Val_1.repathInstance)(aside[name], [...(r.k?.path ?? []), key]);
                        declareElisions(aside[name], key);
                    }
                }
            }
            // `export` PUBLISHES NAMES AND NOTHING ELSE; a bare name, a key
            // and the wildcard are refused, and the argument is erased.
            for (const { items, tkn } of (r.u.aontu_export_decls ?? [])) {
                delete mo[tkn.val];
                const names = publishedNames(items);
                if (undefined === names) {
                    const en = siteAt(addsite(new NilVal_1.NilVal({ why: 'export_arg' }), r, ctx), tokenSite(tkn));
                    en.path = [...(r.k?.path ?? []), aliasname_1.EXPORT_DECL_NAME];
                    mo[aliasname_1.EXPORT_DECL_NAME] = en;
                }
                else {
                    exportKeys.push(...names.map((n) => (0, aliasname_1.aliasScopedKey)(n, srcUrl(ctx))));
                }
            }
            // THE DESTRUCTURE IS ADDITIVE: the values land where the head
            // stands, each name binds in THIS file's scope, and a file
            // publishes only what IT declares. A DECLARATION IS THE
            // DOCUMENT'S, so the names go to the root and the values may
            // sit under a key.
            for (const im of (r.u.aontu_import_decls ?? [])) {
                const hoist = (ctx.aontu_alias_hoist ||= []);
                const iv = mo[im.key];
                delete mo[im.key];
                const dv = declaringMap(iv);
                const ex = dv.exportKeys ?? [];
                const ak = dv.aliasKeys ?? [];
                for (const k of ak) {
                    hoist.push({ name: k, val: dv.peg[k] });
                    delete dv.peg[k];
                }
                if (0 < ak.length + ex.length) {
                    dv.aliasKeys = [];
                    dv.exportKeys = [];
                }
                (0, Val_1.repathInstance)(iv, [...(r.k?.path ?? [])]);
                (mo[MERGE_KEY] = mo[MERGE_KEY] || []).push(iv);
                const binds = 0 === im.names.length ?
                    ex.map((k) => ({ local: (0, aliasname_1.aliasBareName)(k), remote: (0, aliasname_1.aliasBareName)(k) })) : im.names;
                for (const { local, remote } of binds) {
                    const from = ex.find((k) => (0, aliasname_1.aliasBareName)(k) === remote);
                    let bind;
                    if (undefined === from || !ak.includes(from)) {
                        bind = siteAt(addsite(new NilVal_1.NilVal({ why: 'import_not_exported' }), r, ctx), tokenSite(im.tkn));
                        bind.details = { name: remote };
                        const en = siteAt(addsite(new NilVal_1.NilVal({ why: 'import_not_exported' }), r, ctx), tokenSite(im.tkn));
                        en.details = { name: remote };
                        mo[MERGE_KEY].push(en);
                    }
                    else {
                        bind = addsite(new RefVal_1.RefVal({ peg: [from], absolute: true }), r, ctx);
                    }
                    hoist.push({ name: (0, aliasname_1.aliasScopedKey)(local, im.url), val: bind });
                }
            }
            // Marks carried over from a map include folded in the merge
            // hook above, applied here where the MapVal is built.
            if (mo[OPTIONAL_MARK_KEY] || mo[ALIAS_MARK_KEY] || mo[REQUIRED_MARK_KEY]) {
                const required = [...requiredKeys, ...(mo[REQUIRED_MARK_KEY] || [])];
                for (const k of required) {
                    const oi = optionalKeys.indexOf(k);
                    if (-1 !== oi) {
                        optionalKeys.splice(oi, 1);
                    }
                }
                for (const k of (mo[OPTIONAL_MARK_KEY] || [])) {
                    if (!optionalKeys.includes(k) && !required.includes(k)) {
                        optionalKeys.push(k);
                    }
                }
                delete mo[REQUIRED_MARK_KEY];
                for (const k of (mo[ALIAS_MARK_KEY] || [])) {
                    if (!aliasKeys.includes(k)) {
                        aliasKeys.push(k);
                    }
                }
                delete mo[OPTIONAL_MARK_KEY];
                delete mo[ALIAS_MARK_KEY];
            }
            // A value-prefix declaration lands here, at the document root
            // (ALIASES.0.md), as a copy pathed at its name.
            if (1 === r.d) {
                for (const { name, val } of (ctx.aontu_alias_hoist ?? [])) {
                    const acx = new ctx_1.AontuContext({ path: [name] });
                    const copy = val.clone(acx, { dup: true, path: [name] });
                    (0, Val_1.repathInstance)(copy, [name]);
                    mo[name] = null == mo[name] ? copy :
                        addsite(new ConjunctVal_1.ConjunctVal({ peg: [mo[name], copy] }), r, ctx);
                    if (!aliasKeys.includes(name)) {
                        aliasKeys.push(name);
                    }
                }
            }
            for (const k of aliasKeys) {
                declareIdent(mo[k]);
            }
            //  Handle defered conjuncts, e.g. `{x:1 @"foo"}`
            const deferred = mo[MERGE_KEY];
            delete mo[MERGE_KEY];
            const refuseReserved = (map) => reservedRefusals.forEach(([key, en]) => { map.peg[key] = en; });
            if (deferred) {
                let mop = { ...mo };
                let mopv = addsite(new MapVal_1.MapVal({ peg: mop }), r, ctx);
                mopv.optionalKeys = optionalKeys;
                mopv.aliasKeys = aliasKeys;
                mopv.exportKeys = exportKeys;
                refuseReserved(mopv);
                r.node =
                    addsite(new ConjunctVal_1.ConjunctVal({ peg: [mopv, ...deferred] }), r, ctx);
            }
            else {
                r.node = addsite(new MapVal_1.MapVal({ peg: mo }), r, ctx);
                r.node.optionalKeys = optionalKeys;
                r.node.aliasKeys = aliasKeys;
                r.node.exportKeys = exportKeys;
                refuseReserved(r.node);
            }
            if (landsFile) {
                for (const m of declaringMaps(r.node)) {
                    if (!FILE_ROOTS.has(m)) {
                        FILE_ROOTS.add(m);
                        LANDED_KEYS.set(m, landedKeys);
                    }
                }
            }
            return undefined;
        })
            .close([{ s: [CJ, CL], b: 2, g: 'spread,json,more' }]);
        return rs;
    });
    jsonic.rule('list', (rs) => {
        rs
            .bc((r, ctx) => {
            const optionalKeys = r.u.aontu_optional_keys ?? [];
            let ao = r.node;
            // A LIST WITHOUT BRACKETS is the array its first value's rule
            // holds, which the parse answers, so bareList makes it a list.
            const bare = true === r.prev?.u?.implist && ao === r.prev.node;
            const sp = ao[type_1.SPREAD];
            if (sp && sp.v.some((sv) => null == sv)) {
                r.node = elidedAt(addsite(new NilVal_1.NilVal({ why: 'elided_value' }), r, ctx), sp.due);
                if (bare && 0 === r.d) {
                    r.prev.node = r.node;
                }
                else if (bare) {
                    ao.push([SPREAD_MARK, r.node]);
                }
                return undefined;
            }
            if (bare) {
                if (null != sp) {
                    ao.push([SPREAD_MARK, ...sp.v]);
                }
                return undefined;
            }
            for (let i = 0; i < ao.length; i++) {
                if (null == ao[i]) {
                    // Pathed at the INDEX, for the same reason as the map case.
                    const en = addsite(new NilVal_1.NilVal({ why: 'elided_value' }), r, ctx);
                    en.path = [...(r.k?.path ?? []), '' + i];
                    ao[i] = en;
                }
                else if (dueSited.has(ao[i])) {
                    ao[i].path = [...(r.k?.path ?? []), '' + i];
                }
            }
            // No merge-key arm here: the deferred map.merge that writes it
            // only ever fires for a `pair` rule, whose parent is always a
            // `map` rule with a plain-object node — never a list.
            {
                r.node = addsite(new ListVal_1.ListVal({ peg: ao }), r, ctx);
                r.node.optionalKeys = optionalKeys;
                if (1 === r.d && 0 < (ctx.aontu_alias_hoist ?? []).length) {
                    r.node = addsite(new NilVal_1.NilVal({ why: 'alias_not_toplevel' }), r, ctx);
                }
            }
            return undefined;
        });
        return rs;
    });
    const pairkey = (r) => {
        const key_token = r.o0;
        const key = ST === key_token.tin || TX === key_token.tin
            ? key_token.val
            : key_token.src; // Was number, use original text
        r.u.key = key;
    };
    // A destructure head as a list element stands below the root, refused there under the first name it
    // takes; the wildcard, which takes them all, under its own spelling.
    const headBelowTop = (name, head, rule, ctx) => {
        const at = [...rule.k.path, '' + rule.node.length];
        const nv = siteAt(addsite(new NilVal_1.NilVal({ why: 'alias_not_toplevel' }), rule, ctx), tokenSite(head));
        nv.path = [...at, name];
        const mv = addsite(new MapVal_1.MapVal({ peg: { [name]: nv } }), rule, ctx);
        mv.path = at;
        return mv;
    };
    const asSlots = (r) => r.node;
    const snapshotPairSlot = (r, key) => {
        const node = asSlots(r);
        r.u.aontu_pair_slot = {
            key,
            had: Object.prototype.hasOwnProperty.call(node, key),
            was: node[key],
            len: node.length,
        };
    };
    const restorePairSlot = (r) => {
        const slot = r.u.aontu_pair_slot;
        if (null == slot) {
            return;
        }
        const node = asSlots(r);
        if (slot.had) {
            node[slot.key] = slot.was;
        }
        else {
            delete node[slot.key];
        }
        node.length = slot.len;
    };
    jsonic.rule('pair', (rs) => {
        rs
            .open([
            {
                s: [VL, CL], p: 'val',
                c: (r) => isAliasKey(r.o0, r.o1),
                u: { pair: true },
                a: (r) => { r.u.key = ('' + r.o0.src).substring(1); },
                g: 'aontu-alias-key',
            },
            {
                s: [CJ, CL], p: 'val',
                u: { spread: true },
                g: 'spread'
            },
            {
                s: [OPTKEY, QM], b: 1, r: 'pair', u: { aontu_optional: true },
                g: 'aontu-optional-key'
            },
            {
                s: [QM, CL],
                c: (r) => r.prev.u.aontu_optional,
                p: 'val',
                u: { pair: true },
                a: (r) => {
                    pairkey(r.prev);
                    r.u.key = r.prev.u.key;
                    r.parent.u.aontu_optional_keys = (r.parent.u.aontu_optional_keys || []);
                    r.parent.u.aontu_optional_keys.push('' + r.u.key);
                },
                g: 'aontu-optional-pair'
            }
        ])
            // NOTE: manually adjust path - @tabnas/path ignores as not pair:true
            .ao((r) => {
            if (0 < r.d && r.u.spread) {
                r.child.k.path = [...r.k.path, '&'];
                r.child.k.key = '&';
            }
        })
            // A DECLARATION'S ELISION IS ITS VALUE, not an elided key of its spelling.
            .bc(false, (rule, ctx) => {
            if (!isAliasDecl(rule.o0, rule.o1)) {
                return;
            }
            const key = '' + rule.u.key;
            if (null == rule.child.node) {
                const en = elidedAt(addsite(new NilVal_1.NilVal({ why: 'elided_value' }), rule, ctx), dueOf(rule.child));
                en.path = [...en.path, key];
                rule.child.node = en;
            }
            // A key that was elided keeps its slot.
            if (key in rule.node && null == rule.node[key]) {
                rule.node[key] = elidedAt(addsite(new NilVal_1.NilVal({ why: 'elided_value' }), rule, ctx), rule.parent.u.aontu_elided_at[key]);
            }
        })
            .bc((rule, ctx) => {
            // TRAVERSE PARENTS TO GET PATH
            // AN OPTIONAL PAIR OPENS ON ITS `?`: the rule before read the key.
            const ktkn = true === rule.prev?.u?.aontu_optional ?
                rule.prev.o0 : rule.o0;
            const holder = rule.parent;
            const kr = keyRefusalOf(ktkn, rule.o1);
            if (null != kr) {
                holder.u.aontu_key_refusals = (holder.u.aontu_key_refusals || []);
                holder.u.aontu_key_refusals.push({ key: keyName(ktkn), tkn: ktkn, url: srcUrl(ctx), ...kr });
            }
            else if (isAliasKey(ktkn, rule.o1) && null != rule.child.node) {
                readAnnotation(ktkn, rule.child.node, ctx);
                (ctx.aontu_alias_hoist ||= []).push({
                    name: (0, aliasname_1.aliasScopedKey)('' + ktkn.src, srcUrl(ctx)), val: rule.child.node,
                });
            }
            else if (isAliasDecl(ktkn, rule.o1)) {
                readAnnotation(ktkn, rule.child.node, ctx);
                holder.u.aontu_alias_keys = (holder.u.aontu_alias_keys || []);
                holder.u.aontu_alias_keys.push({
                    name: '' + ktkn.src,
                    key: (0, aliasname_1.aliasScopedKey)('' + ktkn.src, srcUrl(ctx)),
                });
            }
            else if (true === ktkn?.use?.aontu_export) {
                holder.u.aontu_export_decls = (holder.u.aontu_export_decls || []);
                holder.u.aontu_export_decls.push({ items: ktkn.use.aontu_export_items, tkn: ktkn });
            }
            else if (null != ktkn?.use?.aontu_import) {
                holder.u.aontu_import_decls = (holder.u.aontu_import_decls || []);
                holder.u.aontu_import_decls.push({
                    key: '' + ktkn.src,
                    names: ktkn.use.aontu_import,
                    url: srcUrl(ctx),
                    tkn: ktkn,
                });
            }
            else if (!rule.u.spread && true !== rule.prev?.u?.aontu_optional &&
                'multisource' !== rule.child?.name) {
                holder.u.aontu_required_keys = (holder.u.aontu_required_keys || []);
                holder.u.aontu_required_keys.push(keyName(ktkn));
            }
            if (rule.u.spread) {
                rule.node[type_1.SPREAD] =
                    (rule.node[type_1.SPREAD] || { o: rule.o0.src, v: [] });
                rule.node[type_1.SPREAD].v.push(rule.child.node);
                if (null == rule.child.node) {
                    rule.node[type_1.SPREAD].due ??= dueOf(rule.child);
                }
            }
            // `{,}` reads a pair that holds neither a key nor a value.
            else if (null == rule.child.node && ctx.NOTOKEN !== rule.child.o0) {
                (holder.u.aontu_elided_at ||= Object.create(null))['' + rule.u.key] ??=
                    dueOf(rule.child);
            }
            return undefined;
        })
            .close([
            { s: [CJ, CL], c: (r) => r.lte('pk', 0) || r.lte('dmap', 1), r: 'pair', b: 2, g: 'spread,json,pair' },
            { s: [CJ, CL], b: 2, g: 'spread,json,more' }
        ]);
        return rs;
    });
    jsonic.rule('elem', (rs) => {
        rs
            .open([
            {
                s: [VL, CL], p: 'val',
                c: (r) => isAliasKey(r.o0, r.o1),
                u: { spread: true, done: true, list: true, pair: true },
                a: (r) => {
                    r.u.key = ('' + r.o0.src).substring(1);
                    snapshotPairSlot(r, '' + r.u.key);
                },
                g: 'aontu-alias-key-elem',
            },
            {
                s: [CJ, CL],
                p: 'val',
                u: { spread: true, done: true, list: true },
                g: 'spread'
            },
            {
                s: [OPTKEY, QM], b: 1, r: 'elem', u: { aontu_optional: true },
                g: 'aontu-optional-key-elem'
            },
            {
                s: [QM, CL],
                c: (r) => r.prev.u.aontu_optional,
                p: 'val',
                u: {
                    spread: true, done: true, list: true, pair: true,
                    aontu_optional_elem: true,
                },
                a: (r) => {
                    pairkey(r.prev);
                    r.u.key = r.prev.u.key;
                    snapshotPairSlot(r, '' + r.u.key);
                },
                g: 'aontu-optional-elem'
            },
            {
                s: [OPTKEY, CL], p: 'val',
                u: { spread: true, done: true, list: true, pair: true },
                a: (r) => {
                    pairkey(r);
                    snapshotPairSlot(r, '' + r.u.key);
                },
                g: 'aontu-plain-pair-elem'
            }
        ])
            .ao((r) => {
            if (0 < r.d && r.u.spread && !r.u.pair) {
                r.k.index = r.k.index - 1;
                const seg = '&';
                r.child.k.path = [...r.k.path, seg];
                r.child.k.key = seg;
            }
            else if (0 < r.d && r.u.pair) {
                const at = '' + (r.node?.length ?? 0);
                const seg = '' + r.u.key;
                // A declaration prefixes the element, which keeps its path.
                const decl = isAliasDecl(true === r.u.aontu_optional_elem ? r.prev.o0 : r.o0, r.o1);
                r.child.k.path = decl ? [...r.k.path, at] : [...r.k.path, at, seg];
                r.child.k.key = decl ? at : seg;
            }
        })
            .bc((rule, ctx) => {
            // TRAVERSE PARENTS TO GET PATH
            // A list without brackets that an expression opens skips the list rule.
            if (rule.u.spread && !rule.u.pair && 'list' !== rule.parent.name) {
                rule.node.push([SPREAD_MARK, rule.child.node ??
                        elidedAt(addsite(new NilVal_1.NilVal({ why: 'elided_value' }), rule, ctx), dueOf(rule.child))]);
            }
            else if (rule.u.spread && !rule.u.pair) {
                rule.node[type_1.SPREAD] =
                    (rule.node[type_1.SPREAD] || { o: rule.o0.src, v: [] });
                rule.node[type_1.SPREAD].v.push(rule.child.node);
                if (null == rule.child.node) {
                    rule.node[type_1.SPREAD].due ??= dueOf(rule.child);
                }
            }
            restorePairSlot(rule);
            if (true === rule.u.pair) {
                const key = '' + rule.u.key;
                const ktkn = true === rule.u.aontu_optional_elem ?
                    rule.prev.o0 : rule.o0;
                let v = rule.child.node;
                const kr = keyRefusalOf(ktkn, rule.o1);
                const heads = ktkn?.use?.aontu_import;
                if (undefined !== heads) {
                    rule.node.push(headBelowTop(heads[0]?.local ?? '%', ktkn, rule, ctx));
                    return undefined;
                }
                if (null == v) {
                    v = elidedAt(addsite(new NilVal_1.NilVal({ why: 'elided_value' }), rule, ctx), dueOf(rule.child));
                    v.path = [...(rule.k?.path ?? []), '' + rule.node.length,
                        ...(null == kr && isAliasDecl(ktkn, rule.o1) ? [] : [key])];
                }
                // THE KEY IS HELD TO THE MAP'S RULES: a key the map rule would
                // refuse (a bare-text refusal) is refused
                // here too, in the value's place and sited at the key, rather
                // than generated as the element `[{"x=y": 1}]`.
                else if (null != kr) {
                    v = siteAt(addsite(new NilVal_1.NilVal({ why: kr.why }), rule, ctx), tokenSite(ktkn));
                    if (null != kr.details) {
                        v.details = kr.details;
                    }
                    v.path = [...(rule.k?.path ?? []),
                        '' + rule.node.length, key];
                }
                // An element is a value position, so the prefix form applies.
                if (null == kr && isAliasDecl(ktkn, rule.o1)) {
                    readAnnotation(ktkn, v, ctx);
                    (ctx.aontu_alias_hoist ||= [])
                        .push({ name: (0, aliasname_1.aliasScopedKey)(key, srcUrl(ctx)), val: v });
                    rule.node.push(v);
                    return undefined;
                }
                if (isAliasKey(ktkn, rule.o1) && null != rule.child.node) {
                    readAnnotation(ktkn, v, ctx);
                    (ctx.aontu_alias_hoist ||= []).push({
                        name: (0, aliasname_1.aliasScopedKey)('' + ktkn.src, srcUrl(ctx)), val: v,
                    });
                }
                const mv = addsite(new MapVal_1.MapVal({ peg: { [key]: v } }), rule, ctx);
                // The element's path is the list's plus its index, as any
                // element's is (and as the Go port paths it): the map rule's
                // "is this the top level" test reads the path, so an element
                // of a top-level list must not read as the root.
                mv.path = [...(rule.k?.path ?? []), '' + rule.node.length];
                // A REFUSED KEY IS NOT OPTIONAL: the refusal would be dropped.
                if (true === rule.u.aontu_optional_elem && null == kr) {
                    mv.optionalKeys = [key];
                }
                rule.node.push(mv);
            }
            return undefined;
        })
            .close([{ s: [CJ, CL], r: 'elem', b: 2, g: 'spread,json,more' }]);
        return rs;
    });
};
const INCLUDE_KINDS = {
    aontu: 'source',
    json: 'json',
    jsonld: 'json',
    jsonc: 'jsonc',
    json5: 'json5',
    jsonic: 'jsonic',
    jsc: 'jsonic',
    toml: 'toml',
    yaml: 'yaml',
    yml: 'yaml',
    ini: 'ini',
    txt: 'text',
};
function includeFormat(ext, textExt, bytesExt) {
    const known = INCLUDE_KINDS[ext];
    if (undefined !== known) {
        return known;
    }
    if (REFUSED_EXT.has(ext) || WITHDRAWN_EXT === ext) {
        return undefined;
    }
    return textExt?.includes(ext) ? 'text' : bytesExt?.includes(ext) ? 'bytes' : undefined;
}
function widens(ext) {
    return undefined === INCLUDE_KINDS[ext] && !REFUSED_EXT.has(ext) && WITHDRAWN_EXT !== ext;
}
// The data format an entry document is read in, where its extension
// names one. JSON stays aontu source, whose reading of a number is exact.
function operandFormat(path) {
    const format = includeFormat(extKindOf(path ?? ''));
    return 'source' === format || 'text' === format || 'json' === format ?
        undefined : format;
}
// Extensions no widening may reach. `js` executes under multisource's
// default processor; `''` is the no-extension fallback, which names no
// file type at all.
const REFUSED_EXT = new Set(['js', '']);
// The extension the language once accepted beside `.aontu`.
const WITHDRAWN_EXT = 'aon';
function extKindOf(full) {
    const seg = full.match(/[^\\/]*$/)[0];
    return (seg.match(/\.([^.]*)$/) || ['', ''])[1].toLowerCase();
}
// The refusal message, naming the extension -- because the extension is
// the whole reason, and a reader told only "not readable" has to guess
// which part of the path the engine objected to. Byte-identical to Go's
// extensionMsg.
function rebasePaths(v, cut, base, seen) {
    if (true !== v?.isVal || seen.has(v)) {
        return;
    }
    seen.add(v);
    if (Array.isArray(v.path) && cut <= v.path.length) {
        v.path = [...base, ...v.path.slice(cut)];
    }
    const peg = v.peg;
    const kids = Array.isArray(peg) ? peg : true === peg?.isVal ? [peg] :
        null != peg && 'object' === typeof peg ? Object.values(peg) : [];
    kids.forEach((c) => rebasePaths(c, cut, base, seen));
    rebasePaths(v.spread?.cj, cut, base, seen);
}
// A term of an operator in a later argument was pathed as that argument was.
function argumentAt(v, at) {
    if (true !== v?.isVal) {
        return;
    }
    if (at.length < v.path.length) {
        rebasePaths(v, v.path.length, at, new Set());
    }
    if (Array.isArray(v.peg) && true !== v.isList && true !== v.isFunc && true !== v.isConstraint) {
        v.peg.forEach((c) => argumentAt(c, at));
    }
}
// What an expression in a call goes on with, or the call.
const GOES_ON = ['&', '|', '.', '+', '(', ')', ']', '}', '?', ':', ''];
// Whether an argument after a call's first ends here, with no map, list or call between.
function endsArgument(_, ctx) {
    const over = (i) => ['expr', 'val'].includes(ctx.rs[i]?.name) ? over(i - 1) : i;
    const at = over(ctx.rsI - 1);
    return !GOES_ON.includes(ctx.t0.src) && 'elem' === ctx.rs[at]?.name && 'paren' === ctx.rs[over(at - 1)]?.name;
}
// An expression's evaluation copies a list without brackets element by
// element, so the list carries its spread as an element, headed so.
const SPREAD_MARK = {};
function isSpreadMark(e) {
    return Array.isArray(e) && SPREAD_MARK === e[0];
}
function markedSpreads(els) {
    return els.filter(isSpreadMark).flatMap((m) => m.slice(1));
}
// A spread written with no value refuses the list that holds it.
function elidedSpread(els) {
    return markedSpreads(els).find((v) => true === v.isNil && 'elided_value' === v.why);
}
// A list without brackets has no position, and keeps none where it
// loads: it keeps the file it was written in.
const UNPLACED = new WeakSet();
// The parser pathed each element of a list without brackets one place
// early, its spread too, and left an elided element empty.
function bareList(els, path) {
    const refused = elidedSpread(els);
    if (undefined !== refused) {
        refused.path = [...path];
        return refused;
    }
    const seen = new Set();
    markedSpreads(els).forEach((v) => rebasePaths(v, v.path?.length, [...path, '&'], seen));
    const list = rawToVal(els.map((el) => null == el ? new NilVal_1.NilVal({ why: 'elided_value' }) : el));
    list.peg.forEach((el, i) => rebasePaths(el, el.path.length, [...path, i], seen));
    return list;
}
function extensionMsg(path, ext) {
    const which = '' === ext ? 'no extension' : 'extension: .' + ext;
    return 'include not readable: ' + path + ' (' + which + ')';
}
const refuseProcessor = (res) => {
    // `full` is the one part a host resolution may leave out -- it is the
    // path the resolver CHOSE, and a resolver that answers from something
    // other than a filesystem need not have one. The written path always
    // reaches here, so it is the fallback.
    const err = new Error(extensionMsg(res.path, extKindOf(res.full ?? res.path)));
    err.code = 'include_extension';
    throw err;
};
// ONE READER PER FORMAT, BUILT ONCE. These are stateless parsers and
// building a jsonic instance is not free, so they are made at module
// load rather than per include. The file name is passed through so a
// syntax error inside an included `.toml` names the `.toml`.
const DATA_READERS = (() => {
    const viaPlugin = (plugin) => {
        const jsonic = jsonic_1.Jsonic.make().use(plugin);
        return (src, fileName) => jsonic(src, { fileName });
    };
    const toml = viaPlugin(toml_1.Toml);
    // The strict RFC 8259 reader is its own parser rather than a
    // plugin, and it is `make().parse` rather than the module's bare
    // `parse`: only the instance carries the meta bag, and without it
    // a syntax error in an included `.json` says `<no-file>`.
    const json = (0, json_1.make)();
    return {
        json: (src, fileName) => json.parse(src, { fileName }),
        jsonc: viaPlugin(jsonc_1.Jsonc),
        json5: viaPlugin(json5_1.Json5),
        // Plain jsonic needs no plugin: it IS the base parser.
        jsonic: (src, fileName) => (0, jsonic_1.Jsonic)(src, { fileName }),
        toml: (src, fileName) => tomlDates(toml(src, fileName)),
        yaml: viaPlugin(yaml_1.Yaml),
        ini: viaPlugin(ini_1.Ini),
    };
})();
function tomlDates(node) {
    if (Array.isArray(node)) {
        return node.map(tomlDates);
    }
    if (null === node || 'object' !== typeof node) {
        return node;
    }
    const keys = Object.keys(node);
    const mark = node.__toml__;
    if (1 === keys.length && '__toml__' === keys[0] && null != mark &&
        'string' === typeof mark.kind && 'string' === typeof mark.src) {
        return mark.src;
    }
    const out = (0, BagVal_1.keyTable)();
    for (const k of keys) {
        out[k] = tomlDates(node[k]);
    }
    return out;
}
const dataProcessor = (format) => (res) => {
    res.val = sitedAt(rawToVal(DATA_READERS[format](res.src, res.path)), res.full);
};
const textProcessor = (res) => {
    res.val = new StringVal_1.StringVal({ peg: res.src });
};
// The resolver keeps a bytes include's own bytes, which its text lost.
const bytesProcessor = (res) => {
    res.val = new TypedVal_1.TypedVal({
        peg: (0, encode_1.encodeBytes)(res.bytes ?? (0, encode_1.textBytes)(res.src), 'base64'),
        kind: (0, scalartype_1.scalarType)('bytes'),
    });
};
// A widened extension's reading, named by the include that decided it.
const TEXT_KIND = 'aontu-text';
const BYTES_KIND = 'aontu-bytes';
// ident() is the whole of a declaration's value, or of one declaration
// of a name declared more than once, whose values meet.
function declareIdent(v) {
    if (true === v?.isIdentFunc) {
        v.declared = true;
    }
    else if (true === v?.isConjunct) {
        v.peg.forEach(declareIdent);
    }
}
// How far below its file's root each `$` path of an included file stands, until the whole parse places it.
const FILE_DEPTH = new WeakMap();
function fileDepths(root) {
    // Off the native stack: this runs before the depth budget is checked.
    eachPlaced(root, [], (v) => {
        const text = true === v?.isPathFunc ? v.peg[0] : undefined;
        const addr = true === text?.isScalar && 'string' === typeof text.peg ? (0, PathVal_1.parseAddress)(text.peg) : undefined;
        if (addr?.absolute) {
            v.peg[0] = new RefVal_1.RefVal({ peg: addr.parts, absolute: true });
            v.peg[0].site = text.site;
        }
    });
    eachRef(root, [], (v, at) => {
        if (v.absolute && !v.global && undefined === v.aliasKey && !FILE_DEPTH.has(v)) {
            FILE_DEPTH.set(v, at.length);
        }
    });
}
// A `$` path in a file included below the top reads from where the file landed.
function rootPaths(root) {
    const listed = listedNames(root);
    if (undefined !== listed) {
        return listed;
    }
    landNames(root);
    eachRef(root, [], placeRootPath);
    return root;
}
// Where an include loaded v: an element that meets one with another value is a conjunct holding it as a term.
function loadOf(v) {
    if (undefined !== v.site.load || true !== v.isConjunct) {
        return v.site.load;
    }
    return v.peg.map(loadOf).find((l) => undefined !== l);
}
// A root list has no root to land a file's names at, so a file that declares one is refused at its element.
function listedNames(root) {
    if (true !== root?.isList) {
        return undefined;
    }
    for (const [i, el] of Object.entries(root.peg)) {
        let named;
        eachPlaced(el, [i], (v, at) => {
            if (undefined === named && FILE_ROOTS.has(v)) {
                const keys = LANDED_KEYS.get(v) ?? v.aliasKeys;
                named = 0 < keys.length ? { name: (0, aliasname_1.aliasBareName)(keys[0]), at } : undefined;
            }
        });
        if (undefined !== named) {
            const nv = new NilVal_1.NilVal({ why: 'alias_not_toplevel' });
            const load = loadOf(el);
            nv.site = undefined === load ? el.site :
                new site_1.Site({ row: load.row, col: load.col, url: load.url });
            nv.path = [...named.at, named.name];
            return nv;
        }
    }
    return undefined;
}
function placeRootPath(v, at) {
    const depth = FILE_DEPTH.get(v);
    if (undefined !== depth && depth < at.length) {
        v.absolute = false;
        v.froot = at.slice(0, at.length - depth);
        v.fdepth = depth;
        // `landing` reads a template's path, which keeps its `&`, as standing short of the member.
        if (v.froot.includes('&')) {
            v.path = [...at];
        }
    }
    FILE_DEPTH.delete(v);
}
// Each `$` path of an included file that reads from where the file landed below the top, with its place.
function filedPaths(root) {
    const out = [];
    eachRef(root, [], (ref, at) => {
        if (undefined !== ref.froot) {
            out.push({ ref, at });
        }
    });
    return out;
}
// The maps an included file declares its names in, until the whole parse places them.
const FILE_ROOTS = new WeakSet();
// The names a splice brought into a map from a file; unset where the map is a file's own root.
const LANDED_KEYS = new WeakMap();
function declaringMaps(v) {
    return true === v?.isMap ? [v] :
        true === v?.isConjunct ? v.peg.flatMap(declaringMaps) :
            true === v?.isFunc && 1 === v.peg?.length ? declaringMaps(v.peg[0]) : [];
}
// A file's names are its landing's: renamed for it and declared at the document root.
function landNames(root) {
    const home = declaringMaps(root)[0];
    const landed = [];
    eachPlaced(root, [], (v, at) => {
        if (FILE_ROOTS.has(v) && 0 < at.length) {
            landed.push([v, at]);
        }
    });
    landed.sort((a, b) => b[1].length - a[1].length);
    for (const [m, at] of undefined === home ? [] : landed) {
        m.exportKeys = [];
        const keys = (0, aliasname_1.declaredKeys)(LANDED_KEYS.get(m) ?? m.aliasKeys);
        LANDED_KEYS.delete(m);
        if (0 === keys.length) {
            continue;
        }
        const names = new Map(keys.map((k) => [k, k + aliasname_1.LANDED + at.join(aliasname_1.LANDED)]));
        const used = new Set();
        eachRef(root, [], (v, place) => {
            const to = names.get(v.aliasKey);
            if (undefined !== to && at.every((seg, i) => seg === place[i])) {
                v.peg = [to];
                used.add(to);
            }
        });
        for (const [k, to] of names) {
            const body = m.peg[k];
            delete m.peg[k];
            // A body nothing uses is still read at each member: the member holds a use of it as a declaration.
            if (at.includes('&') && !used.has(to)) {
                const use = new RefVal_1.RefVal({ peg: [to], absolute: true });
                use.site = body.site;
                m.peg[(0, aliasname_1.checkKey)(k)] = use;
                m.aliasKeys.push((0, aliasname_1.checkKey)(k));
            }
            eachRef(body, [...at, k], placeRootPath);
            (0, Val_1.repathInstance)(body, [to]);
            (0, walk_1.landElisions)(body, k, to);
            home.peg[to] = undefined === home.peg[to] ? body :
                new ConjunctVal_1.ConjunctVal({ peg: [home.peg[to], body] });
            if (!home.aliasKeys.includes(to)) {
                home.aliasKeys.push(to);
            }
        }
        m.aliasKeys = m.aliasKeys.filter((k) => !names.has(k));
    }
}
// Each reference in a parsed tree, with its place as an instance's path spells it, a template's `&` included.
function eachRef(v, at, fn) {
    eachPlaced(v, at, (kid, place) => kid instanceof RefVal_1.RefVal && fn(kid, place));
}
// Each value in a parsed tree with its place; a reference is a leaf.
// An explicit stack, so a document's depth is not the native stack's, which the budget corpora outgrow cold.
function eachPlaced(root, start, fn) {
    const stack = [[root, start]];
    while (0 < stack.length) {
        const [v, at] = stack.pop();
        fn(v, at);
        if (v instanceof RefVal_1.RefVal) {
            continue;
        }
        const kids = [];
        if (true === v?.isMap || true === v?.isList) {
            if (null != v.spread?.cj) {
                kids.push([v.spread.cj, [...at, '&']]);
            }
            for (const k of Object.keys(v.peg)) {
                kids.push([v.peg[k], [...at, k]]);
            }
        }
        else if (true === v?.isVal) {
            // First: a reference is placed at its first visit, so a template's `&` wins over the plain walk.
            for (const tmpl of generated(v)) {
                kids.push([tmpl, [...at, '&']]);
            }
            (0, walk_1.walkVals)(v, (kid) => kid === v || (kids.push([kid, at]), false), new Set());
        }
        // Pushed last, visited first: the stack keeps the walk's order.
        for (let i = kids.length - 1; 0 <= i; i--) {
            stack.push(kids[i]);
        }
    }
}
// The templates a generator instantiates at each member it makes: each and pack's template, emit's body pieces.
function generated(v) {
    if (true === v.isEachFunc || true === v.isPackFunc) {
        return v.peg.slice(1, 2);
    }
    if (true !== v.isEmitFunc) {
        return [];
    }
    const table = v.peg[1];
    const maps = true === table.isList ? table.peg : [table];
    return maps.flatMap((m) => true === m.isMap && true === m.peg.body?.isList ? m.peg.body.peg : []);
}
function includeProcessors(textExt, bytesExt) {
    const map = {
        // multisource's fallback for an extension no entry names, so it is
        // the one that catches whatever the resolver's gate did not.
        '': refuseProcessor,
        // ... and the one upstream default that would EXECUTE the file.
        js: refuseProcessor,
        [TEXT_KIND]: textProcessor,
        [BYTES_KIND]: bytesProcessor,
    };
    const parse = (0, jsonic_2.makeJsonicProcessor)();
    // A failure inside an included file carries that file's text out, so
    // its frame shows the file whatever reader the resolver used. The last
    // `@` written is the outermost, where the entry loaded the failure.
    const reading = (read) => (res, ...rest) => {
        try {
            return read(res, ...rest);
        }
        catch (e) {
            e.includedSrc ??= res.src;
            e.includedUrl ??= res.full;
            const at = rest[1].parent.o0;
            e.loadAt = { row: at.rI, col: at.cI };
            throw e;
        }
    };
    const source = reading((res, ...rest) => {
        const out = parse(res, ...rest);
        if (Array.isArray(res.val)) {
            res.val = bareList(res.val, rest[1].k.path);
            res.val.site.url = res.full;
            UNPLACED.add(res.val);
        }
        fileDepths(res.val);
        for (const m of declaringMaps(res.val)) {
            FILE_ROOTS.add(m);
            LANDED_KEYS.delete(m);
        }
        return out;
    });
    const forKind = (kind) => {
        const format = includeFormat(kind);
        if ('source' === format)
            return source;
        if ('text' === format)
            return textProcessor;
        return reading(dataProcessor(format));
    };
    for (const kind of Object.keys(INCLUDE_KINDS)) {
        map[kind] = forKind(kind);
    }
    // A host's own resolver names the extension, and the options read it.
    for (const [exts, read] of [[textExt, textProcessor], [bytesExt, bytesProcessor]]) {
        for (const ext of exts ?? []) {
            map[ext] ??= read;
        }
    }
    return map;
}
// Every file a path can name, in order (ADR-105: the list is aontu's own).
function sourceCandidates(full, sep = '/') {
    return full.slice(full.lastIndexOf(sep) + 1).includes('.') ? [full] :
        [full, full + '.aontu', full + sep + 'index.aontu'];
}
// The folder of a source, '' for a virtual key that has none.
function folderOf(path) {
    const dir = (0, node_path_1.dirname)(path);
    return '.' === dir && !path.startsWith('.') ? '' : dir;
}
function readsDisk(fs) {
    return null == fs || node_fs_1.readFileSync === fs.readFileSync;
}
// What a resolved include may reach, and how it is confined:
// docs/trust.md.
function makeModelResolver(options) {
    const capability = options.trust?.include ?? 'system';
    const memCapability = 'object' === typeof capability && null != capability.mem;
    // An EMPTY root denies: resolving it yields the process directory.
    const emptyRoot = 'object' === typeof capability && '' === capability.root;
    const rootDir = 'object' === typeof capability &&
        'string' === typeof capability.root &&
        '' !== capability.root
        ? (0, node_path_1.resolve)(capability.root) : undefined;
    const memFiles = { __proto__: null, ...(memCapability ? capability.mem : options.resolver?.mem) };
    const realpath = (p) => {
        try {
            return (0, node_fs_1.realpathSync)(p);
        }
        catch {
            const parent = (0, node_path_1.dirname)(p);
            if (parent === p) {
                return p;
            }
            return (0, node_path_1.join)(realpath(parent), (0, node_path_1.basename)(p));
        }
    };
    const outsideRoot = (root, full) => {
        const rootReal = realpath(root);
        const fullReal = realpath(full);
        return fullReal !== rootReal && !fullReal.startsWith(rootReal + node_path_1.sep);
    };
    const deny = (path) => {
        // Only 'none' and 'root' can deny: the mem capability's misses are
        // not-found (its set is the whole world), so there is no third arm.
        const capname = null == rootDir ? 'none' : 'root:' + rootDir;
        const err = new Error('include denied: ' + path + ' (capability: ' + capname + ')');
        err.code = 'include_denied';
        throw err;
    };
    const refuseExtension = (path, full) => {
        const err = new Error(extensionMsg(path, extKindOf(full)));
        err.code = 'include_extension';
        throw err;
    };
    // A language-supplied model that does not exist throws, as a denial
    // does: a typo in an `aontu:` name must not go looking on disk.
    const modelNotFound = (path) => {
        const err = new Error('source not found: ' + path +
            ' (the language-supplied models are ' + aontumodel_1.AONTU_MODELS.join(', ') + ')');
        err.code = 'multisource_not_found';
        throw err;
    };
    const flags = { text: options.textExt ?? [], bytes: options.bytesExt ?? [] };
    // A Lang made without an Aontu has no evaluator to read a package file.
    const readsPackages = !memCapability && true !== options.packageFile &&
        null != options.mod?.eval;
    // The innermost directory at or above dir that holds a package file,
    // looking no further than a root.
    const packageOf = (ctx, dir) => {
        const known = ctx.meta.aontu.packageDirs;
        if (!known.has(dir)) {
            const up = (0, node_path_1.dirname)(dir);
            known.set(dir, null != rootDir && outsideRoot(rootDir, dir) ? undefined :
                modFs(ctx).existsSync((0, node_path_1.join)(dir, mod_1.PKG_FILE)) ? dir :
                    up === dir ? undefined : packageOf(ctx, up));
        }
        return known.get(dir);
    };
    const declared = (ctx, dir) => {
        const known = ctx.meta.aontu.packageReads;
        if (!known.has(dir)) {
            const file = (0, node_path_1.join)(dir, mod_1.PKG_FILE);
            if (null != rootDir && outsideRoot(rootDir, file)) {
                deny(file);
            }
            const { gen, failed } = options.mod.eval(modFs(ctx).readFileSync(file, 'utf8'), file, 'lists', ctx.meta.aontu.loaded);
            known.set(dir, failed ? { ...mod_1.NO_READS, failed } : (0, mod_1.packageReads)(gen?.pkg));
        }
        return known.get(dir);
    };
    // What an include written in a file of dir reads as text and as bytes
    // (ruling 138): a package file's lists, for that package's own files,
    // and the flags, outside any package but the entry's.
    const widening = (ctx, dir, full) => {
        const pkg = readsPackages ? packageOf(ctx, dir) : undefined;
        if (undefined === pkg) {
            return flags;
        }
        const rel = (0, node_path_1.relative)(pkg, full);
        const own = '..' !== rel.split(node_path_1.sep)[0] && !(0, node_path_1.isAbsolute)(rel) ?
            declared(ctx, pkg) : mod_1.NO_READS;
        if (pkg !== packageOf(ctx, ctx.meta.aontu.entryDir)) {
            return own;
        }
        const named = [...own.text, ...own.bytes];
        return {
            ...own,
            text: [...own.text, ...flags.text.filter((e) => !named.includes(e))],
            bytes: [...own.bytes, ...flags.bytes.filter((e) => !named.includes(e))],
        };
    };
    // An extension only the lists could name asks for the package file, which failed.
    const needed = (ctx, reads, ext, from) => {
        if (widens(ext) && undefined !== reads.failed) {
            (0, mod_1.refusePackageFile)(reads.failed, (0, node_path_1.join)(packageOf(ctx, from), mod_1.PKG_FILE));
        }
    };
    // The gate every leg that RESOLVES A NAME passes through. The aontu:
    // and module legs do not: both state `kind: 'aontu'` because what they
    // serve is Aontu source by construction, not by its spelling.
    const gateExtension = (ctx, res, full, from) => {
        const ext = extKindOf(full);
        const exts = widening(ctx, from, full);
        needed(ctx, exts, ext, from);
        if (widens(ext) && undefined !== exts.refused) {
            (0, mod_1.refusePackageExt)(exts.refused, (0, node_path_1.join)(packageOf(ctx, from), mod_1.PKG_FILE));
        }
        const format = includeFormat(ext, exts.text, exts.bytes);
        if (undefined === format) {
            refuseExtension(res.path, full);
        }
        res.kind = 'text' === format ? TEXT_KIND : 'bytes' === format ? BYTES_KIND : res.kind;
    };
    // A bytes include is read again, raw, through the same filesystem.
    const keepBytes = (ctx, res) => {
        if (BYTES_KIND === res.kind) {
            res.bytes = [...Buffer.from((ctx.meta.fs ?? { readFileSync: node_fs_1.readFileSync }).readFileSync(res.full))];
        }
    };
    // The user cache: whatever the host named, else the platform rule
    // (`modCacheDir`, ts/src/mod.ts) the tooling writes by.
    const modCache = (opts) => {
        const named = opts.mod?.cache;
        return 'string' === typeof named ? named : (0, mod_1.modCacheDir)();
    };
    // The directory an include is being resolved FROM: the source that
    // holds it, or the entry path when the source is a string. Same base
    // the file leg computes (resolvePathSpec in @tabnas/multisource).
    const dirOf = (p) => (0, node_path_1.dirname)((0, node_path_1.resolve)(p));
    // The module store reader: the host's filesystem when one was
    // injected, so a sandboxed evaluation stays in the filesystem the
    // host gave it.
    const modFs = (ctx) => {
        const hostfs = ctx?.meta?.fs;
        return null == hostfs ? { existsSync: node_fs_1.existsSync, readFileSync: node_fs_1.readFileSync } : {
            existsSync: (p) => {
                try {
                    hostfs.statSync(p);
                    return true;
                }
                catch {
                    return false;
                }
            },
            readFileSync: (p, enc) => hostfs.readFileSync(p, enc),
        };
    };
    const readFile = (ctx, path) => {
        try {
            return (ctx.meta.fs ?? { readFileSync: node_fs_1.readFileSync }).readFileSync(path).toString();
        }
        catch {
            return undefined;
        }
    };
    // The manifest and load sinks ride the parse meta (Lang.parse seeds
    // them, the multisource plugin's child-meta spread carries them to every
    // nested include), so the recorded closure covers the whole include tree.
    const record = (ctx, rule, path, cap, src) => {
        const manifest = ctx?.meta?.aontu?.manifest;
        if (Array.isArray(manifest)) {
            manifest.push({ path, capability: cap, src });
        }
        const loads = ctx?.meta?.aontu?.loads;
        if (Array.isArray(loads)) {
            const at = rule.parent.o0;
            loads.push({ path, load: { row: at.rI, col: at.cI, url: ctx.meta.multisource?.path ?? '' } });
        }
    };
    return function ModelResolver(spec, popts, rule, ctx) {
        // The aontu val rule's ac has already wrapped every raw string node
        // as a StringVal, but an include written as a key, `@"b.aontu": 1`,
        // hands over the pair's map, which names no path and so no site.
        if ('string' !== typeof spec?.peg) {
            const err = new Error('source not found: ');
            err.code = 'multisource_not_found';
            throw err;
        }
        let path = spec.peg;
        // An empty path, `@""`, names nothing: report it not found instead
        // of crashing in the underlying resolvers.
        if ('' === path) {
            return { found: false, path, search: [] };
        }
        if ('none' === capability || emptyRoot) {
            deny(path);
        }
        // The entry, which has no path of its own, resolves from the base.
        const msmeta = ctx?.meta?.multisource;
        const from = null != msmeta?.path ? dirOf(msmeta.path) : (0, node_path_1.resolve)(options.base ?? '.');
        if ('string' === typeof path && path.startsWith(aontumodel_1.AONTU_SCHEME)) {
            const model = aontumodel_1.AONTU_SOURCES[path];
            if (null == model) {
                modelNotFound(path);
            }
            record(ctx, rule, path, 'aontu', model);
            return { found: true, path, full: path, kind: 'aontu', src: model, search: [] };
        }
        const base = null != msmeta?.path ? folderOf(msmeta.path) : options.base;
        let res = (0, multisource_1.resolvePathSpec)(popts, ctx, path, () => base);
        const written = res.full;
        const key = [...sourceCandidates(written), ...sourceCandidates(path)]
            .find((k) => null != memFiles[k]);
        if (undefined !== key) {
            res = { ...res, found: true, full: key, kind: extKindOf(key), src: memFiles[key], search: [] };
            // THE EXTENSION DECIDES HERE TOO. A virtual file set is still a
            // file set: its keys carry extensions, and the same rule has to
            // read them, or the mem capability becomes a way to include what
            // the filesystem would refuse.
            gateExtension(ctx, res, res.full, from);
            record(ctx, rule, res.full, 'mem', res.src);
            return res;
        }
        const modref = memCapability ? undefined : (0, mod_1.parseModuleRef)(path);
        if (null != modref) {
            // A bare `config.json` routes here now the major has left the
            // name (ADR-111); the message says what was meant.
            const ext = (0, mod_1.localFileExt)(modref.path);
            if (undefined !== ext) {
                const exts = widening(ctx, from, from);
                needed(ctx, exts, ext, from);
                if (undefined !== includeFormat(ext, exts.text, exts.bytes)) {
                    (0, mod_1.refuseLocalFile)(modref.path);
                }
            }
            // The withdrawn `.aon` spelling is a file name, never a module.
            if (WITHDRAWN_EXT === ext) {
                refuseExtension(path, modref.path);
            }
            const found = (0, mod_1.resolveModule)(modref, from, modFs(ctx), {
                // The user cache lives outside any confinement root, so it is
                // consulted only when nothing confines this evaluation. A
                // rooted profile reads the projects inside the root and nothing
                // else, which is what `root` means.
                ...(null == rootDir ? { cache: modCache(options) } :
                    { root: { outside: (p) => outsideRoot(rootDir, p), deny } }),
                eval: options.mod?.eval,
                depth: options.mod?.depth,
                loaded: ctx.meta.aontu.loaded,
                unpinned: true === options.trust?.unpinned,
            });
            record(ctx, rule, found.full, 'mod', found.src);
            return {
                found: true, path, full: found.full,
                kind: 'aontu', src: found.src, search: [],
            };
        }
        if (memCapability) {
            // A miss in the declared virtual set is NOT-FOUND, not denial:
            // the allowed mechanism ran and missed. Denial is reserved for a
            // capability refusing a mechanism outright.
            return res;
        }
        // The real filesystem has native paths, and a host's own has POSIX ones.
        const P = readsDisk(ctx.meta.fs) ? { resolve: node_path_1.resolve, sep: node_path_1.sep } :
            (0, multisource_1.isDriveAbsolute)(written) ? node_path_1.win32 : node_path_1.posix;
        const search = sourceCandidates(P.resolve(written), P.sep).map((p) => P.resolve(p));
        for (const full of search) {
            const src = readFile(ctx, full);
            if (undefined === src) {
                continue;
            }
            res = { ...res, found: true, full, kind: extKindOf(full), src };
            if (null != rootDir && outsideRoot(rootDir, full)) {
                deny(path);
            }
            // After the trust check, not before: a file outside the
            // confinement root is denied whatever it is called, and answering
            // "extension" there would say the file exists.
            gateExtension(ctx, res, full, from);
            keepBytes(ctx, res);
            // The warning window for the staged default flip (G5 phase 6):
            // under 'system', the CLI supplies trustWarn and the entry root,
            // and every resolution escaping that root names the flag a future
            // default will require.
            if (null == rootDir && null != options.trustWarn &&
                null != options.trustWarnRoot &&
                outsideRoot(options.trustWarnRoot, full)) {
                options.trustWarn('escape', full);
            }
            record(ctx, rule, full, 'file', res.src);
            return res;
        }
        return { ...res, search };
    };
}
const POSITIONAL_ARG_FUNCS = {};
for (const name in sig_1.funcSig) {
    if (2 <= sig_1.funcSig[name].args.length && 'constraint' !== sig_1.funcSig[name].out) {
        POSITIONAL_ARG_FUNCS[name] = true;
    }
}
for (const name of Object.keys(CmpFuncVal_1.CMP_FUNCS)) {
    POSITIONAL_ARG_FUNCS[name] = true;
}
POSITIONAL_ARG_FUNCS['nom'] = true;
// A trial schema may itself be a list, so the count is read by position.
POSITIONAL_ARG_FUNCS['contains'] = true;
POSITIONAL_ARG_FUNCS['rest'] = true;
POSITIONAL_ARG_FUNCS['translate'] = true;
function sigArity(sig) {
    let min = 0;
    let max = 0;
    for (const a of sig.args) {
        if (true === a.rest) {
            min += true === a.opt ? 0 : undefined === a.group ? 1 : a.group.length;
            max = -1;
        }
        else {
            if (true !== a.opt) {
                min++;
            }
            if (-1 !== max) {
                max++;
            }
        }
    }
    return [min, max];
}
const funcArity = Object.create(null);
for (const name in sig_1.funcSig) {
    funcArity[name] = sigArity(sig_1.funcSig[name]);
}
function writtenArgCount(terms) {
    return writtenArgs(terms).length;
}
// The arguments as written: one comma group is the whole list.
function writtenArgs(terms) {
    const t = terms[0];
    return 1 === terms.length && true !== t?.isVal && Array.isArray(t) ? t : terms;
}
const COUNT_WORDS = ['no', 'one', 'two', 'three'];
// A built-in's permitted count, in words. Each arm words an interval the
// signature table holds, and the suite refuses a declared one it lacks.
function arityText(lo, hi) {
    if (-1 === hi) {
        return COUNT_WORDS[lo] + ' or more arguments';
    }
    if (lo === hi) {
        return 0 === lo ? 'no arguments' :
            'exactly ' + COUNT_WORDS[lo] + (1 === lo ? ' argument' : ' arguments');
    }
    if (0 === lo) {
        return 1 === hi ? 'no arguments or one' : 'at most ' + COUNT_WORDS[hi] + ' arguments';
    }
    if (2 === hi) {
        return 'one argument or two';
    }
    return 1 === lo ? 'one to three arguments' :
        COUNT_WORDS[lo] + ' or ' + COUNT_WORDS[hi] + ' arguments';
}
// What a parse-stage refusal says and where: its first line without
// the renderer's marker, and the file it happened in -- an included
// file's own text when the fault is inside one.
function parseRefusal(e, src, path, tail) {
    const first = String(e.message).split('\n')[0]
        .replace(/\x1b\[[0-9;]*m/g, '')
        .replace(/^\[[^\]]*\]:\s*/, '');
    const nested = undefined !== e.includedSrc;
    const row = 'number' === typeof e.lineNumber ? e.lineNumber : -1;
    const col = 'number' === typeof e.columnNumber ? e.columnNumber : -1;
    return {
        // The parser's own code names the kind of syntax error.
        code: e.code,
        msg: first,
        row,
        col,
        url: nested ? e.includedUrl : path,
        src: nested ? e.includedSrc : src,
        // Where the refusal stands in the document parsed.
        at: nested ? e.loadAt : { row, col },
        tail,
    };
}
function opCharHint(src) {
    let q = '';
    for (let i = 0; i < src.length; i++) {
        const c = src[i];
        if ('' !== q) {
            if (c === q && '\\' !== src[i - 1]) {
                q = '';
            }
            continue;
        }
        if ('"' === c || '\'' === c || '`' === c) {
            q = c;
        }
        else if ('<' === c || '>' === c) {
            return '\nThe > and < characters are not aontu operators: write the ' +
                'bound functions min(x), max(x), above(x), below(x) instead.';
        }
    }
    return '';
}
function rawToVal(n) {
    if (true === n?.isVal) {
        return n;
    }
    if (Array.isArray(n)) {
        const peg = n.filter((e) => !isSpreadMark(e)).map(rawToVal);
        const spread = markedSpreads(n);
        if (0 < spread.length) {
            peg[type_1.SPREAD] = { o: '&', v: spread.map(rawToVal) };
        }
        return new ListVal_1.ListVal({ peg });
    }
    if (null == n) {
        return new NullVal_1.NullVal({ peg: null });
    }
    const t = typeof n;
    if ('string' === t) {
        return new StringVal_1.StringVal({ peg: n });
    }
    if ('number' === t) {
        return (0, numkind_1.isIntegerKind)(n) ?
            new IntegerVal_1.IntegerVal({ peg: n }) : new NumberVal_1.NumberVal({ peg: n });
    }
    if ('boolean' === t) {
        return new BooleanVal_1.BooleanVal({ peg: n });
    }
    const peg = (0, BagVal_1.keyTable)();
    for (const k in n) {
        peg[k] = rawToVal(n[k]);
    }
    return new MapVal_1.MapVal({ peg });
}
function sitedAt(v, url) {
    v.site.url = url;
    const peg = v.peg;
    if (true === v.isList || true === v.isMap) {
        Object.values(peg).forEach((c) => sitedAt(c, url));
    }
    return v;
}
class Lang {
    constructor(options) {
        this.opts = Object.assign((0, type_1.DEFAULT_OPTS)(), options);
        const modelResolver = makeModelResolver(this.opts);
        this.jsonic = jsonic_1.Jsonic.make();
        if (this.opts.debug) {
            this.jsonic.use(asPlugin(debug_1.Debug), {
                trace: this.opts.trace
            });
        }
        this.jsonic
            .use(asPlugin(multisource_1.MultiSource), {
            resolver: options?.resolver || modelResolver,
            implictExt: ['aontu'],
            processor: includeProcessors(this.opts.textExt, this.opts.bytesExt)
        })
            .use(AontuJsonic);
    }
    parse(src, opts) {
        // An empty path names no file, as in Go.
        const path = (opts?.path ?? this.opts.path) || undefined;
        // JSONIC-UPDATE - check meta
        let jm = {
            fs: opts?.fs,
            fileName: path,
            multisource: {
                path,
                deps: (opts && opts.deps) || undefined
            },
            // The include-manifest sink (G5, docs/trust.md): the resolver
            // records every resolved include here, and the plugin's
            // child-meta spread carries the same array to nested includes.
            aontu: {
                manifest: opts?.manifest,
                loads: opts?.loads,
                exactNumbers: true === (opts?.exactNumbers ?? this.opts.exactNumbers),
                // Where the entry's includes resolve, and the packages, once a parse.
                // A context passed as the options carries its key path there.
                entryDir: 'string' === typeof path ? (0, node_path_1.dirname)((0, node_path_1.resolve)(path)) :
                    (0, node_path_1.resolve)(this.opts.base ?? '.'),
                packageDirs: new Map(),
                packageReads: new Map(),
                loaded: this.opts.mod?.loaded ?? (0, mod_1.nothingLoaded)(),
            },
        };
        if (null != opts?.idcount) {
            this.idcount = opts.idcount;
        }
        // Pass through Jsonic debug log value
        if (opts && null != opts.log && Number.isInteger(opts.log)) {
            jm.log = opts.log;
        }
        const format = true === this.opts.readByExtension ? operandFormat(path) : undefined;
        let val;
        try {
            val = undefined === format ? this.jsonic(src, jm) :
                sitedAt(rawToVal(DATA_READERS[format](src, path)), path);
            if (Array.isArray(val)) {
                val = bareList(val, []);
            }
            val = rootPaths(val);
        }
        catch (e) {
            const versioned = 'version_newer' === e?.code || 'version_form' === e?.code;
            const refused = versioned || 'include_denied' === e?.code ||
                'include_extension' === e?.code || 'include_operand' === e?.code ||
                'package_ext' === e?.code ||
                'multisource_not_found' === e?.code || mod_1.MODULE_REFUSAL_CODES.has(e?.code);
            if (refused || e instanceof jsonic_1.JsonicError || 'JsonicError' === e.constructor.name) {
                const why = refused ? e.code : 'syntax';
                const refusal = new NilVal_1.NilVal({ why, err: e });
                refusal.parse = parseRefusal(e, src, path, refused || undefined !== format ? '' : opCharHint(src));
                refusal.site.row = refusal.parse.row;
                refusal.site.col = refusal.parse.col;
                (0, err_1.descErr)(refusal, { fs: opts?.fs });
                val = new NilVal_1.NilVal({ why: 'parse', err: refusal });
            }
            else {
                throw e;
            }
        }
        return val;
    }
} /* node:coverage ignore next 6 */
exports.Lang = Lang;
//# sourceMappingURL=lang.js.map