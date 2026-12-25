"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.upgrade = exports.unifiedDiff = exports.format = exports.markerFor = exports.resugarTemplate = exports.desugarTemplate = exports.loadProfile = exports.viewTree = exports.viewSet = exports.view = exports.readSourceMap = exports.vetOutput = exports.importJsonSchema = exports.jsonSchema = exports.reachCheck = exports.relationCheck = exports.graphOf = exports.allow = exports.agentsMd = exports.diff = exports.patch = exports.why = exports.get = exports.canonRiders = exports.canonHash = exports.hcanon = exports.trimCheck = exports.subsume = exports.sarifReport = exports.vet = exports.Decimal = exports.exactJSON = exports.formatExplain = exports.util = exports.Lang = exports.colorActive = exports.setColor = exports.AontuError = exports.AontuContext = exports.Aontu = exports.VERSION = void 0;
exports.runparse = runparse;
const lang_1 = require("./lang");
Object.defineProperty(exports, "Lang", { enumerable: true, get: function () { return lang_1.Lang; } });
const unify_1 = require("./unify");
const ctx_1 = require("./ctx");
Object.defineProperty(exports, "AontuContext", { enumerable: true, get: function () { return ctx_1.AontuContext; } });
const MapVal_1 = require("./val/MapVal");
const StringVal_1 = require("./val/StringVal");
const Decimal_1 = require("./val/Decimal");
Object.defineProperty(exports, "Decimal", { enumerable: true, get: function () { return Decimal_1.Decimal; } });
const exactjson_1 = require("./exactjson");
Object.defineProperty(exports, "exactJSON", { enumerable: true, get: function () { return exactjson_1.exactJSON; } });
const utility_1 = require("./utility");
Object.defineProperty(exports, "canonRiders", { enumerable: true, get: function () { return utility_1.canonRiders; } });
Object.defineProperty(exports, "formatExplain", { enumerable: true, get: function () { return utility_1.formatExplain; } });
const err_1 = require("./err");
Object.defineProperty(exports, "AontuError", { enumerable: true, get: function () { return err_1.AontuError; } });
Object.defineProperty(exports, "setColor", { enumerable: true, get: function () { return err_1.setColor; } });
Object.defineProperty(exports, "colorActive", { enumerable: true, get: function () { return err_1.colorActive; } });
const vet_1 = require("./vet");
Object.defineProperty(exports, "vet", { enumerable: true, get: function () { return vet_1.vet; } });
const report_sarif_1 = require("./report-sarif");
Object.defineProperty(exports, "sarifReport", { enumerable: true, get: function () { return report_sarif_1.sarifReport; } });
const subsume_1 = require("./subsume");
Object.defineProperty(exports, "subsume", { enumerable: true, get: function () { return subsume_1.subsume; } });
const trim_1 = require("./trim");
Object.defineProperty(exports, "trimCheck", { enumerable: true, get: function () { return trim_1.trimCheck; } });
const hcanon_1 = require("./hcanon");
Object.defineProperty(exports, "hcanon", { enumerable: true, get: function () { return hcanon_1.hcanon; } });
Object.defineProperty(exports, "canonHash", { enumerable: true, get: function () { return hcanon_1.canonHash; } });
const query_1 = require("./query");
Object.defineProperty(exports, "get", { enumerable: true, get: function () { return query_1.get; } });
Object.defineProperty(exports, "why", { enumerable: true, get: function () { return query_1.why; } });
const patch_1 = require("./patch");
Object.defineProperty(exports, "patch", { enumerable: true, get: function () { return patch_1.patch; } });
const diff_1 = require("./diff");
Object.defineProperty(exports, "diff", { enumerable: true, get: function () { return diff_1.diff; } });
const agentsmd_1 = require("./agentsmd");
Object.defineProperty(exports, "agentsMd", { enumerable: true, get: function () { return agentsmd_1.agentsMd; } });
const allow_1 = require("./allow");
Object.defineProperty(exports, "allow", { enumerable: true, get: function () { return allow_1.allow; } });
const graph_1 = require("./graph");
Object.defineProperty(exports, "graphOf", { enumerable: true, get: function () { return graph_1.graphOf; } });
const relation_1 = require("./relation");
Object.defineProperty(exports, "relationCheck", { enumerable: true, get: function () { return relation_1.relationCheck; } });
const reach_1 = require("./reach");
Object.defineProperty(exports, "reachCheck", { enumerable: true, get: function () { return reach_1.reachCheck; } });
const jsonschema_1 = require("./jsonschema");
Object.defineProperty(exports, "jsonSchema", { enumerable: true, get: function () { return jsonschema_1.jsonSchema; } });
const jsonschema_import_1 = require("./jsonschema-import");
Object.defineProperty(exports, "importJsonSchema", { enumerable: true, get: function () { return jsonschema_import_1.importJsonSchema; } });
const sourcemap_1 = require("./sourcemap");
Object.defineProperty(exports, "readSourceMap", { enumerable: true, get: function () { return sourcemap_1.readSourceMap; } });
Object.defineProperty(exports, "vetOutput", { enumerable: true, get: function () { return sourcemap_1.vetOutput; } });
const alias_1 = require("./alias");
const PlaceVal_1 = require("./val/PlaceVal");
const cycle_1 = require("./cycle");
const view_1 = require("./view");
Object.defineProperty(exports, "view", { enumerable: true, get: function () { return view_1.view; } });
Object.defineProperty(exports, "viewSet", { enumerable: true, get: function () { return view_1.viewSet; } });
Object.defineProperty(exports, "viewTree", { enumerable: true, get: function () { return view_1.viewTree; } });
const profile_1 = require("./profile");
Object.defineProperty(exports, "loadProfile", { enumerable: true, get: function () { return profile_1.loadProfile; } });
const template_1 = require("./template");
Object.defineProperty(exports, "desugarTemplate", { enumerable: true, get: function () { return template_1.desugarTemplate; } });
Object.defineProperty(exports, "resugarTemplate", { enumerable: true, get: function () { return template_1.resugarTemplate; } });
Object.defineProperty(exports, "markerFor", { enumerable: true, get: function () { return template_1.markerFor; } });
const format_1 = require("./format");
Object.defineProperty(exports, "format", { enumerable: true, get: function () { return format_1.format; } });
Object.defineProperty(exports, "unifiedDiff", { enumerable: true, get: function () { return format_1.unifiedDiff; } });
const site_1 = require("./site");
const keyorder_1 = require("./keyorder");
const walk_1 = require("./walk");
const upgrade_1 = require("./upgrade");
Object.defineProperty(exports, "upgrade", { enumerable: true, get: function () { return upgrade_1.upgrade; } });
const VERSION = '0.77.1';
exports.VERSION = VERSION;
class Aontu {
    constructor(popts) {
        this.opts = popts ?? {};
        this.opts.mod = {
            ...(this.opts.mod ?? {}),
            eval: this.opts.mod?.eval ?? ((src, path, packageFile, verified) => {
                const inner = new Aontu({
                    ...this.opts,
                    exactNumbers: undefined,
                    textExt: undefined,
                    bytesExt: undefined,
                    packageFile: 'lists' === packageFile,
                    mod: {
                        // Never absent: the assignment this closure is part of has
                        // already run by the time it is called.
                        ...this.opts.mod,
                        eval: undefined,
                        verified,
                        depth: (this.opts.mod?.depth ?? 0) + 1,
                    },
                    hostVars: undefined,
                });
                const ctx = inner.ctx({ collect: true });
                if (undefined !== packageFile) {
                    const gen = inner.generate(src, { path }, ctx);
                    return { gen, failed: (0, err_1.failureText)(ctx, path) };
                }
                return { hash: (0, hcanon_1.canonHash)(inner.unify(src, { path }, ctx)) };
            }),
        };
        this.lang = new lang_1.Lang(this.opts);
    }
    // Create a new context.
    ctx(cfg) {
        cfg = cfg ?? {};
        cfg.fs = cfg.fs ?? this.opts.fs;
        cfg.errfs = cfg.errfs ?? this.opts.errfs;
        // The trust profile rides the instance (its resolver is built once,
        // in the Lang constructor); the context needs it too, for the
        // budgets (G5, docs/trust.md).
        cfg.opts = cfg.opts ?? {};
        cfg.opts.trust = cfg.opts.trust ?? this.opts.trust;
        if (undefined === cfg.vars && undefined !== this.opts.hostVars) {
            const host = hostValues(this.opts.hostVars);
            cfg.vars = host.vars;
            cfg.texts = host.texts;
        }
        const ac = new ctx_1.AontuContext(cfg);
        return ac;
    }
    parse(src, opts, ac) {
        let out;
        let errs = [];
        if (null == src) {
            src = '';
        }
        ac = ac ?? this.ctx();
        ac.addopts({ ...(opts ?? {}), src });
        if ('string' !== typeof src) {
            out = (0, err_1.makeNilErr)(ac, 'parse_bad_src');
            errs.push(out);
        }
        else {
            const marker = findConflictMarker(src);
            const url = ac.opts.path ?? this.opts.path;
            const data = this.opts.readByExtension && undefined !== (0, lang_1.operandFormat)(url);
            const deep = findDeepNesting(src, 2 * ac.budget.depth, !data);
            if (-1 !== marker.offset || -1 !== deep) {
                const nil = (0, err_1.makeNilErr)(ac, -1 !== marker.offset ? 'merge_conflict' : 'max_depth');
                const before = src.slice(0, deep);
                nil.site.row = -1 !== marker.offset ? marker.row : before.split('\n').length;
                nil.site.col = -1 !== marker.offset ? marker.col : deep - before.lastIndexOf('\n');
                nil.site.url = url;
                out = nil;
                errs.push(nil);
            }
        }
        if (0 === errs.length) {
            out = runparse(src, this.lang, ac);
            const past = pastDepth(out, ac.budget.depth);
            if (undefined !== past) {
                out = (0, err_1.makeNilErr)(ac, 'max_depth');
                const { row, col, url, src } = past.val.site;
                out.site = new site_1.Site({ row, col, url, src });
                out.site.load = past.load;
                errs.push(out);
            }
            out.deps = manifestOf(ac.manifest);
            ac.texts = includedTexts(ac);
            ac.root = out;
        }
        handleErrors(errs, out, ac);
        return out;
    }
    // Unify source or Val, returning a fully unified Val.
    unify(src, opts, ac) {
        let out;
        let errs = [];
        ac = ac ?? this.ctx();
        ac.addopts({ ...(opts ?? {}), src });
        let pval;
        if (null == src) {
            src = '';
        }
        if ('string' === typeof src) {
            pval = this.parse(src, undefined, ac);
        }
        else if (src && src.isVal) {
            pval = src;
        }
        else {
            out = (0, err_1.makeNilErr)(ac, 'unify_no_src');
            errs.push(out);
        }
        if (null != pval && 0 === errs.length) {
            // T-1: EXPANDED SIZE IS CHARGED BEFORE EVALUATION, here rather
            // than in generate, because an editor unifies on each keystroke
            // and a document too big to evaluate must be turned away there
            // too.
            const over = (0, alias_1.aliasBudget)(ac, pval) ?? (0, PlaceVal_1.unboundHole)(ac, pval) ??
                (0, cycle_1.aliasCycle)(ac, pval) ?? (0, PlaceVal_1.unknownCall)(pval);
            if (undefined !== over) {
                out = over;
                errs = [over];
            }
            else {
                ac._tableNames = (0, PlaceVal_1.tableNames)(pval);
                ac._elided = (0, walk_1.elidedIn)(pval);
                let uni = new unify_1.Unify(pval, this.lang, ac, src);
                errs = uni.err;
                // Never nullish: Unify.res starts as the root Val, unite() returns a
                // Val on every arm, and its catch-all turns a throwing node into an
                // 'internal' NilVal.
                out = uni.res;
                out.graph = (0, graph_1.graphOf)(out);
            }
            out.deps = pval.deps;
            out.err = errs;
            ac.root = out;
        }
        handleErrors(errs, out, ac);
        return out;
    }
    generate(src, opts, ac) {
        try {
            let out = undefined;
            ac = ac ?? this.ctx();
            ac.addopts({ ...(opts ?? {}), src });
            let pval = this.parse(src, undefined, ac);
            if (undefined !== pval && 0 === pval.err.length) {
                let uval = this.unify(pval, undefined, ac);
                if (undefined !== uval && 0 === uval.err.length) {
                    // An unfilled ROOT (`any`, `_`) has no bag to refuse it.
                    if (true === uval.isTop || true === uval.isPlace) {
                        ac.adderr((0, err_1.descErr)((0, err_1.makeNilErr)(ac, 'no_gen', uval), ac));
                    }
                    // A root left out of the output generates nothing, whatever its kind.
                    const marked = true === uval.mark?.hide || true === uval.mark?.type;
                    out = uval.isNil ? (ac.adderr(uval), undefined)
                        : 0 < ac.err.length || marked ? undefined
                            : uval.gen(ac);
                    if (!uval.isNil && 0 === ac.err.length) {
                        (0, alias_1.aliasErrors)(ac, uval);
                        (0, relation_1.relationErrors)(ac, uval);
                        const held = 0 < ac.err.length ? undefined : (0, walk_1.unreached)(uval, ac._elided);
                        if (undefined !== held) {
                            ac.adderr(held);
                        }
                        if (0 < ac.err.length) {
                            out = undefined;
                        }
                    }
                    if (0 < ac.err.length) {
                        if (!ac.collect) {
                            throw new err_1.AontuError(ac.errmsg(), ac.err);
                        }
                        out = undefined;
                    }
                }
            }
            return out;
        }
        catch (err) {
            if (err instanceof err_1.AontuError || true === err.aontu) {
                throw err;
            }
            const unex = new err_1.AontuError('aontu: unexpected error: ' + err.message);
            Object.assign(unex, err);
            unex.stack = err.stack;
            throw unex;
        }
    }
}
exports.Aontu = Aontu;
// Either throw an exception or add collected errors to result.
function handleErrors(errs, out, ac) {
    errs.map((err) => ac.adderr(err));
    if (out) {
        out.err.map((err) => ac.adderr(err));
    }
    if (0 < ac.err.length) {
        // Error message formatting is deferred by adderr (many NilVals are
        // transient). Materialize msgs here before the caller sees them.
        for (const err of ac.err) {
            if (null == err?.msg || '' === err.msg) {
                (0, err_1.descErr)(err, ac);
            }
        }
        if (ac.collect) {
            if (out) {
                out.err = ac.err;
            }
        }
        else {
            throw new err_1.AontuError(ac.errmsg(), ac.err);
        }
    }
}
// The first value nested more than `bound` levels below the root,
// members read in key order, with where the document loaded it when an
// include wrote it, or undefined. Read without recursion, so nothing
// recurses into a tree too deep to evaluate. Mirrors pastDepth in
// go/lang.go.
function pastDepth(root, bound) {
    const stack = [[root, 0, undefined]];
    while (0 < stack.length) {
        const [val, d, held] = stack.pop();
        const load = held ?? val.site.load;
        if (bound < d) {
            return { val, load };
        }
        const kids = treeKids(val);
        for (let i = kids.length - 1; 0 <= i; i--) {
            stack.push([kids[i], d + 1, load]);
        }
    }
    return undefined;
}
function treeKids(v) {
    if (true === v.isMap || true === v.isList) {
        const members = true === v.isMap ?
            Object.keys(v.peg).sort(keyorder_1.cmpCodePoint).map((k) => v.peg[k]) : v.peg;
        return null == v.spread?.cj ? members : [...members, v.spread.cj];
    }
    if (true === v.isConjunct || true === v.isDisjunct) {
        return sameOpTerms(v);
    }
    if (true === v.isPlusOp || true === v.isFunc) {
        return v.peg;
    }
    return true === v.isPref ? [v.peg] : [];
}
// A chain of one operator is one level, as a meet or a choice reads it.
function sameOpTerms(v) {
    const kind = true === v.isConjunct ? 'isConjunct' : 'isDisjunct';
    const terms = [];
    const stack = [...v.peg].reverse();
    while (0 < stack.length) {
        const t = stack.pop();
        if (true === t[kind]) {
            stack.push(...[...t.peg].reverse());
        }
        else {
            terms.push(t);
        }
    }
    return terms;
}
const PARTS_TOKENS = ' \t\r\n?';
const ENDS_TOKEN = PARTS_TOKENS + '#"\'`[]{}(),:';
// The first opener, or chained key, that nests past `bound`, or -1. A
// string or a comment holds no structure. A key is chained where one
// token parts its colon from the last: `a: b: 1`, and not `a: 1 b: 1`.
function findDeepNesting(src, bound, chains) {
    const held = [];
    let [depth, chain, tokens, at] = [0, 0, 1, 0];
    for (let i = 0; i < src.length; i++) {
        const c = src[i];
        if ('#' === c) {
            while (i < src.length && '\n' !== src[i]) {
                i++;
            }
        }
        else if ('"' === c || "'" === c || '`' === c) {
            [tokens, at] = [tokens + 1, i];
            for (i++; i < src.length && c !== src[i] && ('`' === c || '\n' !== src[i]); i++) {
                i += '\\' === src[i] ? 1 : 0;
            }
        }
        else if ('[' === c || '{' === c || '(' === c) {
            held.push(chain);
            if (bound < ++depth) {
                return i;
            }
            [chain, tokens] = [0, 1];
        }
        else if (']' === c || '}' === c || ')' === c) {
            if (0 < held.length) {
                depth -= chain + 1;
                chain = held.pop();
            }
            tokens = 1;
        }
        else if (',' === c || (':' === c && (1 !== tokens || !chains))) {
            depth -= chain;
            [chain, tokens] = [0, ',' === c ? 1 : 0];
        }
        else if (':' === c) {
            [chain, tokens] = [chain + 1, 0];
            if (bound < ++depth) {
                return at;
            }
        }
        else if (!PARTS_TOKENS.includes(c)) {
            [tokens, at] = [tokens + 1, i];
            while (i + 1 < src.length && !ENDS_TOKEN.includes(src[i + 1])) {
                i++;
            }
        }
    }
    return -1;
}
function findConflictMarker(src) {
    const miss = { offset: -1, row: -1, col: -1 };
    let offset = 0;
    let row = 1;
    for (const rawline of src.split('\n')) {
        // A CRLF source leaves the \r on the line; it is not part of the run.
        const line = rawline.endsWith('\r') ? rawline.slice(0, -1) : rawline;
        const c = line[0];
        if ('<' === c || '=' === c || '>' === c) {
            let run = 0;
            while (run < line.length && line[run] === c) {
                run++;
            }
            if (7 === run && (7 === line.length || ' ' === line[7])) {
                return { offset, row, col: 1 };
            }
        }
        offset += rawline.length + 1;
        row++;
    }
    return miss;
}
function includedTexts(ac) {
    const read = ac.manifest.map((m) => [m.path, m.src]);
    return Object.assign(Object.create(null), Object.fromEntries(read), ac.texts);
}
// Sort and deduplicate the raw manifest sink into the deterministic
// include closure: by path then capability, code-point order, one entry
// per (path, capability) pair.
function manifestOf(sink) {
    const seen = new Set();
    const out = [];
    for (const dep of sink) {
        const key = dep.path + ' ' + dep.capability;
        if (!seen.has(key)) {
            seen.add(key);
            out.push({ path: dep.path, capability: dep.capability });
        }
    }
    // No equal case: entries were deduplicated on exactly this key.
    out.sort((a, b) => {
        const ka = a.path + ' ' + a.capability;
        const kb = b.path + ' ' + b.capability;
        return ka < kb ? -1 : 1;
    });
    return out;
}
// Perform parse of source code (minor customizations over Lang.parse).
function runparse(src, lang, ctx) {
    const popts = {
        deps: ctx.deps,
        fs: ctx.fs,
        path: ctx.opts.path,
        manifest: ctx.manifest,
        loads: ctx.loads,
        exactNumbers: ctx.opts.exactNumbers,
    };
    let val;
    const tsrc = src.replace(/^[ \t\r\n]+|[ \t\r\n]+$/g, '');
    if ('string' === typeof src && '' !== tsrc) {
        val = lang.parse(src, popts);
    }
    if (undefined === val) {
        val = new MapVal_1.MapVal({ peg: {} });
    }
    return val;
}
// A context makes its own values of the host bindings, as a Val tree is
// single-use. A binding's source loads nothing, and its site is the
// option that bound it, with its text kept for an error to quote.
let BINDER;
function hostValues(hostVars) {
    const vars = Object.create(null);
    const texts = Object.create(null);
    for (const [name, b] of Object.entries(hostVars)) {
        const url = (b.from ?? (true === b.text ? '--var-text' : '--var')) + ' ' + name;
        texts[url] = true === b.text ? new StringVal_1.StringVal({ peg: b.value }).canon : b.value;
        vars[name] = (BINDER = BINDER ?? new Aontu({ trust: { include: 'none' } }))
            .unify(texts[url], { path: url, collect: true });
    }
    return { vars, texts };
}
const util = {
    runparse,
};
exports.util = util;
exports.default = Aontu;
//# sourceMappingURL=aontu.js.map