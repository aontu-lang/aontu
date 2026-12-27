"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.VET_MAX_ERRORS = void 0;
exports.displayFile = displayFile;
exports.engineFinding = engineFinding;
exports.failureFinding = failureFinding;
exports.anchorAt = anchorAt;
exports.anchorParts = anchorParts;
exports.throughResidue = throughResidue;
exports.coverThrough = coverThrough;
exports.vetCoverage = vetCoverage;
exports.vet = vet;
const engine_1 = require("./engine");
const unify_1 = require("./unify");
const node_path_1 = require("node:path");
const err_1 = require("./err");
const hints_1 = require("./hints");
const aliasname_1 = require("./aliasname");
const ConstraintVal_1 = require("./val/ConstraintVal");
const ConjunctVal_1 = require("./val/ConjunctVal");
const CloseFuncVal_1 = require("./val/CloseFuncVal");
const OpenFuncVal_1 = require("./val/OpenFuncVal");
const Val_1 = require("./val/Val");
const SealVal_1 = require("./val/SealVal");
const walk_1 = require("./walk");
const BagVal_1 = require("./val/BagVal");
const MapVal_1 = require("./val/MapVal");
const utility_1 = require("./utility");
const subsume_1 = require("./subsume");
const query_1 = require("./query");
const admit_1 = require("./admit");
const admission_1 = require("./val/admission");
const genwrite_1 = require("./val/genwrite");
const relation_1 = require("./relation");
const alias_1 = require("./alias");
const keyorder_1 = require("./keyorder");
const sourcemap_1 = require("./sourcemap");
const lang_1 = require("./lang");
// The default cap, exported because the CLI applies it to the WHOLE
// report across several data files and must not carry a second copy of
// the number (ts/src/cli.ts).
exports.VET_MAX_ERRORS = 20;
const DEFAULT_SCHEMA_URL = 'schema';
const DEFAULT_DATA_URL = 'data';
function stampUrl(v, url, seen) {
    const urls = seen ?? new Set();
    urls.add(url);
    const seenVals = new Set();
    const stamp = (n) => {
        if (null == n.site.url || '' === n.site.url) {
            n.site.url = url;
        }
        urls.add(n.site.url);
        // The refused value of a custom expression, which the walk passes by.
        undefined !== n.refusal && (0, walk_1.walkVals)(n.refusal[0], stamp, seenVals);
        return true;
    };
    (0, walk_1.walkVals)(v, stamp, seenVals);
    return urls;
}
function displayFile(url, label, path) {
    if (url === label || null == path || '' === url || !(0, node_path_1.isAbsolute)(url)) {
        return url;
    }
    const rel = (0, node_path_1.relative)((0, node_path_1.dirname)((0, node_path_1.resolve)(path)), url);
    const dir = (0, node_path_1.dirname)(label);
    return '.' === dir ? rel : (0, node_path_1.join)(dir, rel);
}
function displayOf(file, role, prov) {
    return 'data' === role
        ? displayFile(file, prov.dataUrl ?? file, prov.dataPath)
        : displayFile(file, prov.schemaUrl ?? file, prov.schemaPath);
}
function roleOf(file, prov) {
    return prov.data.has(file) ? 'data' : 'schema';
}
function pathText(path) {
    return '$' + (null != path && 0 < path.length ? '.' + path.map((p) => 'string' === typeof p ? (0, aliasname_1.aliasPathSegment)(p) : p).join('.') : '');
}
function atPath(at) {
    return at.replace(/^\$\.?/, '').split('.').filter((s) => '' !== s);
}
function pointed(f, path) {
    return { ...f, pointer: (0, sourcemap_1.pointerOf)(path.map((p) => (0, aliasname_1.aliasPathSegment)(String(p)))) };
}
// The lint of ruling 34: each `$` path of a file included below the top, which reads from where the file landed.
function filedFindings(docs, prov) {
    return docs.flatMap((doc) => (0, lang_1.filedPaths)(doc).map(({ ref, at }) => pointed({
        code: 'file_root_path',
        class: (0, hints_1.codeClass)('file_root_path'),
        severity: 'warning',
        path: pathText(at),
        message: ref.canon + ' reads from ' + pathText(ref.froot) +
            ', where its file is included; $$ reads the global root',
        sites: [siteOf(ref, prov)],
    }, at)));
}
// Where to read a meet that was made, not written: at a check in it, or at its first written term.
function writtenIn(v) {
    if (true !== v.isConjunct || 0 <= v.site.row) {
        return v;
    }
    let out = v;
    for (const term of v.peg) {
        const t = writtenIn(term);
        if (true === t.isConstraint && 0 <= t.site.row) {
            return t;
        }
        if (0 > out.site.row) {
            out = t;
        }
    }
    return out;
}
// The first check, as the schema writes them, that holds one of these paths, and where. A template's stand elsewhere, so
// a cycle that only those close is the first one met.
function firstLoop(schema, loops) {
    let first;
    const passed = new Set();
    const each = (v, visit, seen = new Set()) => (0, walk_1.walkVals)(v, (t) => (visit(t), undefined === first), seen);
    each(schema, (v) => {
        each(v.spread?.cj, () => undefined, passed);
        each(true === v.isConstraint ? v : undefined, (t) => {
            first ??= loops.filter(({ ref }) => true === t.isRef && t.site.row === ref.site.row &&
                t.site.col === ref.site.col && t.site.url === ref.site.url).map(({ ref }) => ({ ref, path: v.path }))[0];
        });
    }, passed);
    return first ?? loops[0];
}
const waits = (v) => null != v.pending;
// The schema's first written check among the arms of a choice that it was met into and emptied.
function checkIn(v, prov) {
    if (true === v?.isConstraint) {
        return 0 <= v.site.row && 'schema' === roleOf(v.site.url, prov) ? v : undefined;
    }
    const arms = true === v?.isConjunct || true === v?.isDisjunct ? v.peg : true === v?.isPref ? [v.peg] : [];
    return arms.map((arm) => checkIn(arm, prov)).filter((c) => undefined !== c)
        .sort((a, b) => a.site.row - b.site.row || a.site.col - b.site.col)[0];
}
function siteOf(made, prov) {
    if (null == made) {
        return undefined;
    }
    const v = writtenIn(made);
    const file = v.site.url;
    const role = roleOf(file, prov);
    return {
        file: displayOf(file, role, prov),
        row: v.site.row,
        col: v.site.col,
        len: v.site.len,
        role,
        src: v.site.src,
        value: (0, err_1.framed)(made),
    };
}
// The data site first — it is the thing to fix — then the schema site.
// The underlying NilVal fields are untouched: this is a report-layer
// projection, so the existing error.tsv assertions do not move.
function sitesOf(nil, prov) {
    const sites = [siteOf(nil.primary ?? nil, prov)];
    const emptied = true === nil.primary?.isDisjunct && true === nil.secondary?.isTop;
    const secondary = siteOf((emptied && checkIn(nil.primary, prov)) || nil.secondary, prov);
    if (null != secondary) {
        sites.push(secondary);
    }
    // A sum of literals is made as it is read, at no place: beside no value of the data's the finding names it as written.
    const sum = siteOf(prov.sums?.get(nil.path.join('\u0000')), prov);
    const minted = sites.findIndex((s) => s.row < 0);
    if (undefined !== sum && 0 <= minted && !sites.some((s) => 'data' === s.role)) {
        sites[minted] = { ...sum, len: -1, src: '' };
    }
    return [
        ...sites.filter((s) => 'data' === s.role),
        ...sites.filter((s) => 'schema' === s.role),
    ];
}
// The value at a generated path, for the site a filled member is blamed on.
function valAt(root, path) {
    let v = root;
    for (const seg of path) {
        const next = Array.isArray(v?.peg) ? v.peg[Number(seg)] : v?.peg?.[seg];
        if (null == next) {
            return v;
        }
        v = next;
    }
    return v;
}
function writtenKey(v, path) {
    return [v.site.url, v.site.row, v.site.col, ...path].join('\u0000');
}
function moveTo(nil, path) {
    nil.path = path;
    // The message names the path.
    nil.msg = '';
}
// A reference still reads by the path it was written at, so only what the data has refused moves here,
// and a refusal at one of the other places moves as it's reported.
function anchorRefusals(data, anchored, ctx) {
    const written = new Set();
    const refused = new Map();
    (0, walk_1.walkVals)(data, (v) => {
        if (true === v.isNil || (0 < v.path.length &&
            undefined !== (v.aliasDeclarationsAreRooted?.(ctx) ?? (0, BagVal_1.templateDeclares)(v, ctx)))) {
            v.path = [...anchored, ...v.path];
            refused.set(writtenKey(v, [v.why]), v.path);
        }
        else {
            written.add(writtenKey(v, v.path));
        }
        return true;
    }, new Set());
    return { written, refused };
}
function materialise(nil, ctx) {
    if (null == nil.msg || '' === nil.msg) {
        (0, err_1.descErr)(nil, ctx);
    }
}
const UNSHAPED = 'unify_failed';
// The terminal colour escapes the parser puts in its message text. A
// RegExp built from a string, not a literal: the escape is a control
// character, and spelling it `\u001b` keeps the source readable.
const ANSI_RE = new RegExp('\u001b\\[[0-9;]*m', 'g');
function stripAnsi(s) {
    return s.replace(ANSI_RE, '');
}
// The registry's hint and a code's own `details` fields: the same set
// on every finding reporting an ENGINE code.
function fromRegistry(finding, nil) {
    const details = nil.details ?? {};
    const hint = (0, err_1.getHint)(nil.why, nil.details);
    if (null != hint && '' !== hint) {
        finding.hint = stripAnsi(hint).replace(/\s+$/, '');
    }
    if ('string' === typeof details.expected) {
        finding.expected = details.expected;
    }
    if ('string' === typeof details.actual) {
        finding.actual = details.actual;
    }
    if ('string' === typeof details.message) {
        finding.note = details.message;
    }
    return finding;
}
function findingOf(nil, prov) {
    return fromRegistry({
        code: nil.why,
        class: nil.class,
        severity: 'error',
        path: pathText(nil.path),
        message: stripAnsi(nil.msg.split('\n')[0]),
        sites: sitesOf(nil, prov),
    }, nil);
}
const ORDER_PAD = 9;
function pad(n) {
    return String(n).padStart(ORDER_PAD, '0');
}
function orderKey(f, index) {
    const site = f.sites[0];
    return [
        site.file,
        pad(site.row),
        pad(site.col),
        f.code,
        f.path,
        pad(index),
    ].join('\u0000');
}
// An ENGINE code at a path the caller names: class from the registry
// through NilVal.class, message materialised first (a `gen` nil has none).
function engineFinding(nil, ctx, path) {
    if (null == nil) {
        return fromRegistry({
            code: UNSHAPED,
            class: (0, hints_1.codeClass)(UNSHAPED),
            severity: 'error',
            path,
            message: 'The document does not evaluate.',
            sites: [],
        }, { why: UNSHAPED });
    }
    materialise(nil, ctx);
    return fromRegistry({
        code: nil.why,
        class: nil.class,
        severity: 'error',
        path,
        message: stripAnsi(nil.msg.split('\n')[0]),
        sites: [],
    }, nil);
}
function failureFinding(ctx, url, failed) {
    const nil = ctx.err[0] ?? failed;
    materialise(nil, ctx);
    const at = url ?? '';
    const urls = new Set([at]);
    for (const v of [nil, nil.primary, nil.secondary]) {
        if (null == v || null == v.site) {
            continue;
        }
        if (null == v.site.url || '' === v.site.url) {
            v.site.url = at;
        }
        urls.add(v.site.url);
    }
    return findingOf(nil, { data: urls });
}
// Walk the evaluated schema to the anchor path: `$`, `$.a.b`, or the
// bare `a.b` a shell is likely to hand over unquoted.
function anchorAt(root, at) {
    const trimmed = at.startsWith('$') ? at.slice(1) : at;
    return anchorParts(root, trimmed.split('.').filter((p) => '' !== p));
}
function anchorParts(root, parts) {
    let node = root;
    for (const part of parts) {
        node = throughResidue(node);
        if (true === node?.isMap) {
            const peg = node.peg;
            if (null == peg || !Object.prototype.hasOwnProperty.call(peg, part)) {
                return undefined;
            }
            node = peg[part];
        }
        else if (true === node?.isList) {
            // CANONICAL DECIMAL, the spelling a reference uses for a list
            // index (`0`, or a non-zero digit run) -- so `$.a.01` names
            // nothing here exactly as it names nothing there.
            const peg = node.peg;
            const index = Number(part);
            if (!/^(0|[1-9][0-9]*)$/.test(part) ||
                !Array.isArray(peg) || peg.length <= index) {
                return undefined;
            }
            node = peg[index];
        }
        else {
            return undefined;
        }
    }
    return node;
}
function throughResidue(v) {
    return (0, BagVal_1.sizingResidue)(v)?.bag ?? v;
}
const COVER_TEMPLATE = '&';
function coverKids(v) {
    const out = [];
    if (true === v.isMap && null != v.peg) {
        for (const k of Object.keys(v.peg).sort(keyorder_1.cmpCodePoint)) {
            out.push({ key: k, val: v.peg[k] });
        }
    }
    else if (true === v.isList && Array.isArray(v.peg)) {
        v.peg.forEach((m, i) => out.push({ key: String(i), val: m }));
    }
    return out;
}
function coverTemplate(v) {
    const cj = v?.spread?.cj;
    return null != cj && true === cj.isVal && true !== cj.isTop ? cj : undefined;
}
function coverDeclare(v, path, out) {
    const tpl = coverTemplate(v);
    if (null != tpl) {
        const at = [...path, COVER_TEMPLATE];
        out.set(pathText(at), tpl);
        coverDeclare(tpl, at, out);
    }
    for (const { key, val } of coverKids(v)) {
        const at = [...path, key];
        out.set(pathText(at), val);
        coverDeclare(val, at, out);
    }
}
// Every path in the data, and whether it is a LEAF -- a node with no
// children, which is where a value lives.
function coverDataPaths(v, path, out) {
    const kids = coverKids(v);
    if (0 < path.length) {
        out.push({ path: pathText(path), leaf: 0 === kids.length });
    }
    for (const { key, val } of kids) {
        coverDataPaths(val, [...path, key], out);
    }
}
// A spread or a key can carry a shape-preserving call or a reference,
// and coverage wants the bag under it; the seen set settles a cycle.
function coverThrough(v, root) {
    let at = v;
    const seen = new Set();
    while (null != at && !seen.has(at)) {
        if (true === at.isMap || true === at.isList) {
            return at;
        }
        seen.add(at);
        if ((true === at.isCloseFunc || true === at.isTypeFunc) &&
            Array.isArray(at.peg)) {
            at = at.peg[0];
            continue;
        }
        // A relative reference reads from where it was WRITTEN, not where
        // the template lands, so the engine's own resolution is the rule.
        if (true === at.isRef) {
            at = coverRefTarget(root, at.plainRefPath());
            continue;
        }
        if (true === at.isRecurse) {
            at = coverRefTarget(root, at.target);
            continue;
        }
        return undefined;
    }
    return undefined;
}
// A reference descends a list by the segment AS WRITTEN: `$.Defs.0`.
function coverRefTarget(root, segs) {
    if (null == segs) {
        return undefined;
    }
    let at = root;
    for (const seg of segs) {
        at = true === at?.isMap || true === at?.isList ? at.peg?.[seg] : undefined;
    }
    return at;
}
// Walk one data path down the schema, naming the declaration that
// constrains it -- the exact key where the schema has one, else the
// covering template. Undefined when the schema declares nothing there.
function coverMatch(anchor, segs, root) {
    let at = anchor;
    let decl = '';
    for (const seg of segs) {
        at = coverThrough(at, root);
        if (null == at) {
            return undefined;
        }
        const named = true === at.isMap && null != at.peg ? at.peg[seg]
            : true === at.isList && Array.isArray(at.peg) ? at.peg[Number(seg)]
                : undefined;
        if (null != named && true === named.isVal) {
            decl = '' === decl ? seg : decl + '.' + seg;
            at = named;
            continue;
        }
        const tpl = coverTemplate(at);
        if (null == tpl) {
            return undefined;
        }
        decl = '' === decl ? COVER_TEMPLATE : decl + '.' + COVER_TEMPLATE;
        at = tpl;
    }
    return '$.' + decl;
}
// The SHALLOWEST members of a set of paths: one whose parent is also in
// the set is covered by naming the parent, and naming both is noise.
// `render --coverage`'s `dead` is built on the same rule.
function coverShallowest(paths) {
    const held = new Set(paths);
    return paths.filter((p) => {
        for (let at = p; -1 !== at.lastIndexOf('.');) {
            at = at.slice(0, at.lastIndexOf('.'));
            if (held.has(at)) {
                return false;
            }
        }
        return true;
    }).sort(keyorder_1.cmpCodePoint);
}
// The accounting itself: what the schema declared, what the data holds,
// and which of each the other met.
function vetCoverage(anchor, dataVal, coverageAt, root) {
    const declarations = new Map();
    coverDeclare(anchor, [], declarations);
    const dataPaths = [];
    coverDataPaths(dataVal, [], dataPaths);
    // `--coverage-at` narrows the DATA side, which is the side a caller
    // gating one subtree is asking about. The schema side follows from
    // it: a declaration is unused only among the data actually measured.
    const under = null == coverageAt ? undefined
        : coverageAt.replace(/^\$\.?/, '');
    const inScope = (p) => {
        if (null == under || '' === under) {
            return true;
        }
        const want = '$.' + under;
        return p === want || p.startsWith(want + '.');
    };
    const used = new Set();
    const unchecked = [];
    let checked = 0;
    let leaves = 0;
    for (const { path, leaf } of dataPaths) {
        if (!inScope(path)) {
            continue;
        }
        const segs = path.replace(/^\$\.?/, '').split('.').filter((x) => '' !== x);
        const decl = coverMatch(anchor, segs, root);
        if (leaf) {
            leaves++;
        }
        if (null == decl) {
            unchecked.push(path);
            continue;
        }
        used.add(decl);
        if (leaf) {
            checked++;
        }
    }
    // A declaration is met when it constrained a data path, or when a
    // declaration BENEATH it was: `$.a` is used by `$.a.b` meeting
    // `$.a.b`, and reporting the parent as unused would be false.
    const unused = [];
    for (const decl of declarations.keys()) {
        const covered = used.has(decl) ||
            [...used].some((u) => u.startsWith(decl + '.'));
        if (!covered) {
            unused.push(decl);
        }
    }
    return {
        checked,
        declared: declarations.size,
        leaves,
        unchecked: coverShallowest(unchecked),
        unused: coverShallowest(unused),
        vacuous: 0 === checked && 0 < leaves,
    };
}
// The maps and lists whose template holds a bare directive at its own level, beside a term.
function directedTemplates(v) {
    const found = [];
    (0, walk_1.walkVals)(v, (t) => {
        const terms = null == t.spread?.cj ? [] : (0, ConjunctVal_1.placeTerms)(t.spread.cj);
        if (terms.some(ConjunctVal_1.bareDirective) && !terms.every(ConjunctVal_1.bareDirective)) {
            found.push(t);
        }
        return true;
    }, new Set());
    return found;
}
// A member only the data adds holds the template's terms alone: `close() & {x: 1}` reads there as
// `close({x: 1})`, keeping its identity, so a member the schema declares doesn't meet it again.
function argumentForm(cj, ctx) {
    const all = (0, ConjunctVal_1.placeTerms)(cj);
    const dirs = all.filter(ConjunctVal_1.bareDirective);
    // An open() holds each term open before the terms meet.
    const terms = all.filter((t) => !(0, ConjunctVal_1.bareDirective)(t)).map((t) => dirs.some((d) => true === d.isOpenFunc) ?
        new OpenFuncVal_1.OpenFuncVal({ peg: [(0, ConjunctVal_1.unmarkedTemplate)(t, ctx)] }, ctx) : (0, ConjunctVal_1.unmarkedTemplate)(t, ctx));
    let out = 1 === terms.length ? terms[0] : new ConjunctVal_1.ConjunctVal({ peg: terms }, ctx);
    if (dirs.some((t) => true === t.isCloseFunc)) {
        out = new CloseFuncVal_1.CloseFuncVal({ peg: [out] }, ctx);
    }
    out.site = cj.site;
    out.path = cj.path;
    out._sid = (0, Val_1.spreadId)(cj);
    return out;
}
function vet(schemaSrc, dataSrc, opts) {
    const options = opts ?? {};
    const at = '' === options.at ? undefined : options.at;
    const schemaUrl = options.schemaUrl ?? DEFAULT_SCHEMA_URL;
    const dataUrl = options.dataUrl ?? DEFAULT_DATA_URL;
    const maxErrors = options.maxErrors ?? exports.VET_MAX_ERRORS;
    const aontu = (0, engine_1.sharedEngine)((0, utility_1.includeOpts)(options));
    const schemaOpts = null == options.schemaPath ?
        undefined : { path: options.schemaPath };
    const dataOpts = {
        ...(null == options.dataPath ? {} : { path: options.dataPath }),
        ...(true === options.exactNumbers ? { exactNumbers: true } : {}),
    };
    // 1. The schema alone. If it does not stand up on its own, the data
    //    is never blamed for it.
    const schemaCtx = aontu.ctx({ collect: true });
    schemaCtx.judged = true;
    schemaCtx.awaits = true;
    schemaCtx._loops = [];
    const schemaVal = aontu.unify(schemaSrc, schemaOpts, schemaCtx);
    schemaCtx.root = schemaVal;
    const loops = schemaCtx._loops.map((v) => ({ ref: (0, ConstraintVal_1.ownRead)(v, v.path, schemaCtx), path: v.path }))
        .filter(({ ref }) => undefined !== ref);
    if (0 < loops.length) {
        schemaCtx.err = [];
        const { ref, path } = firstLoop(aontu.parse(schemaSrc, schemaOpts, aontu.ctx({ collect: true })), loops);
        (0, err_1.makeNilErr)(schemaCtx, 'path_cycle', ref).path = path;
    }
    let held = (0, walk_1.nilWithin)(schemaVal);
    // As generation does (ruling 146), a name no declaration makes is refused
    // wherever it's written, and before a refused value nothing reaches.
    if (0 === schemaCtx.err.length && undefined === held) {
        (0, alias_1.aliasErrors)(schemaCtx, schemaVal);
        held = 0 < schemaCtx.err.length ? undefined : (0, walk_1.unreached)(schemaVal, schemaCtx._refused);
    }
    if (0 < schemaCtx.err.length || true === schemaVal?.isNil || undefined !== held) {
        const failure = 0 < schemaCtx.err.length ? schemaCtx.err[0] :
            true === schemaVal?.isNil ? schemaVal : held;
        stampUrl(schemaVal, schemaUrl);
        stampUrl(failure, schemaUrl);
        materialise(failure, schemaCtx);
        return {
            verdict: 'error',
            truncated: false,
            // A schema that does not stand up: nothing here is data, so the
            // data-url set is empty and every site reads `schema`.
            findings: [pointed(findingOf(failure, { data: new Set() }), failure.path)],
        };
    }
    // 2. The anchor: the whole schema, or the value at `--at`.
    let anchor = schemaVal;
    if (null != at) {
        anchor = anchorAt(schemaVal, at);
        if (null == anchor) {
            return {
                verdict: 'error',
                truncated: false,
                findings: [pointed((0, query_1.noPathFinding)(schemaVal, at), atPath(at))],
            };
        }
    }
    // 3. Both documents are stamped BEFORE they meet, so every site knows its own.
    const dataCtx = aontu.ctx({ collect: true });
    const dataVal = aontu.parse(dataSrc, dataOpts, dataCtx);
    if (0 < dataCtx.err.length || null == dataVal) {
        const failure = dataCtx.err[0];
        if (null == failure) {
            return { verdict: 'error', truncated: false, findings: [] };
        }
        failure.site.url = dataUrl;
        materialise(failure, dataCtx);
        return {
            verdict: 'invalid',
            truncated: false,
            findings: [pointed(findingOf(failure, { data: new Set([dataUrl]) }), failure.path)],
        };
    }
    stampUrl(schemaVal, schemaUrl);
    const dataUrls = stampUrl(dataVal, dataUrl);
    (0, walk_1.walkVals)(dataVal, (v) => {
        v.isData = true === v.isMap || true === v.isList;
        return true;
    }, new Set());
    // The projection every site in this report goes through: roles by
    // url-set membership, names by how the caller reached each document.
    const prov = {
        data: dataUrls,
        schemaUrl, schemaPath: options.schemaPath,
        dataUrl, dataPath: options.dataPath,
        sums: new Map(),
    };
    const anchored = null == at ? [] : atPath(at);
    (0, utility_1.walkBagVals)(dataVal, (v, path) => {
        if (true === v.isOp) {
            prov.sums.set([...anchored, ...path].join('\u0000'), v);
        }
    });
    const { written, refused } = null == at ? { written: new Set(), refused: new Map() } :
        anchorRefusals(dataVal, anchored, dataCtx);
    const refusalOf = (nil, from) => {
        if (written.has(writtenKey(nil.primary ?? nil, nil.path)) ||
            anchored.some((seg, i) => seg !== String(nil.path[i]))) {
            moveTo(nil, [...anchored, ...nil.path]);
        }
        materialise(nil, from);
        return pointed(findingOf(nil, prov), nil.path);
    };
    const rootLint = filedFindings([aontu.parse(schemaSrc, schemaOpts, aontu.ctx({ collect: true })), dataVal], prov);
    let coverage;
    if (true === options.coverage) {
        const coverCtx = aontu.ctx({ collect: true });
        const settledData = aontu.unify(dataSrc, dataOpts, coverCtx);
        // A data document that does not stand alone is already reported by
        // the meet below; here it falls back to what was parsed, which is
        // the same paths minus whatever an include would have added.
        const measured = 0 === coverCtx.err.length && true !== settledData?.isNil
            ? settledData : dataVal;
        coverage = vetCoverage(anchor, measured, options.coverageAt, schemaVal);
    }
    const lintFindings = [];
    (0, utility_1.walkBagVals)(anchor, (v, path) => {
        if (true === v.isDisjunct && Array.isArray(v.peg)) {
            const d = (0, subsume_1.effectiveDefault)(v);
            if (null != d && 'indeterminate' !== d) {
                const rest = v.peg.filter((m) => true !== m?.isPref);
                const state = {
                    profile: 'values', findings: [],
                    generalUrl: schemaUrl, specificUrl: schemaUrl,
                    groot: schemaVal, sroot: schemaVal, pairs: (0, subsume_1.newPairs)(),
                };
                // An alternative that waits for the data may yet admit a default it doesn't refuse.
                const admitted = rest.some((m) => {
                    const r = (0, subsume_1.subsumeNode)(state, path, m, d);
                    return 'yes' === r || ('no' !== r && ((0, unify_1.overOpen)(m) || (0, unify_1.holds)(m, waits)));
                });
                if (!admitted && 0 < rest.length) {
                    const { site } = writtenIn(d);
                    lintFindings.push(pointed({
                        code: 'pref_not_instance',
                        class: 'compat',
                        severity: 'warning',
                        path: pathText(path),
                        message: 'the default ' + d.canon +
                            ' is not an instance of any remaining alternative of ' +
                            v.canon,
                        sites: [{
                                file: schemaUrl,
                                row: site.row,
                                col: site.col,
                                len: site.len,
                                role: 'schema',
                                src: site.src,
                                value: d.canon,
                            }],
                    }, path));
                }
            }
        }
    });
    const shut = (v) => {
        const bag = (0, SealVal_1.bagOf)(v);
        if (true === options.closed && (true === bag.isMap || true === bag.isList)) {
            bag.closed = true;
        }
    };
    shut(anchor);
    const ctx = aontu.ctx({ collect: true });
    ctx.awaits = ctx.judged = true;
    let meetAnchor = anchor;
    if (null == at) {
        const meetCtx = aontu.ctx({ collect: true });
        const freshSchema = aontu.parse(schemaSrc, schemaOpts, meetCtx);
        if (0 === meetCtx.err.length && null != freshSchema) {
            meetAnchor = freshSchema;
            shut(meetAnchor);
            stampUrl(meetAnchor, schemaUrl);
            // A root meet or a template holding a bare directive settles before the data meets it, as a
            // key's does; beside a reference, which reads the data, the root's terms meet first as it's read.
            meetAnchor.own = (0, ConjunctVal_1.placeTerms)(meetAnchor).some(ConjunctVal_1.bareDirective);
            if ((meetAnchor.own || 0 < directedTemplates(meetAnchor).length) && !(0, ConjunctVal_1.holdsRef)(meetAnchor)) {
                const ownCtx = aontu.ctx({ collect: true });
                ownCtx.awaits = true;
                meetAnchor = aontu.unify(meetAnchor, undefined, ownCtx);
            }
        }
    }
    else {
        // The data meet the schema read again, where what a check tries stays as written while a field it reads has no value.
        const keptCtx = aontu.ctx({ collect: true });
        keptCtx.judged = keptCtx.awaits = keptCtx.keeps = true;
        const kept = aontu.unify(schemaSrc, schemaOpts, keptCtx);
        const keptAnchor = anchorAt(kept, at);
        meetAnchor = keptAnchor ?? anchor;
        ctx._fixroot = undefined === keptAnchor ? schemaVal : kept;
        shut(meetAnchor);
        stampUrl(kept, schemaUrl);
    }
    const directed = directedTemplates(meetAnchor);
    if (0 < directed.length && !(0, ConjunctVal_1.holdsRef)(meetAnchor)) {
        for (const bag of directed) {
            bag.spread.cj = argumentForm(bag.spread.cj, ctx);
        }
    }
    ;
    ctx._ownroot = schemaVal;
    // The meet stands at its own address, so a path that leads into it finds it.
    const pair = anchored.reduceRight((v, key) => new MapVal_1.MapVal({ peg: { [key]: v } }, ctx), new ConjunctVal_1.ConjunctVal({ peg: [meetAnchor, dataVal] }, ctx));
    const unreachedRefusal = (0, walk_1.refusedIn)(dataVal);
    const unified = valAt(aontu.unify(pair, undefined, ctx), anchored);
    const seen = new Set();
    // A copy a reference took of an elision evaluation raised is that refusal again.
    const elisionAt = (n) => n.declaredAt + '\u0000' + n.site.row + '\u0000' + n.site.col;
    const raisedAt = new Set(ctx.err.map(elisionAt));
    const again = (n) => 'elided_value' === n.why && undefined !== n.declaredAt &&
        !ctx.err.includes(n) && raisedAt.has(elisionAt(n));
    const nils = (0, walk_1.collectNils)(unified, seen).filter((n) => !again(n));
    for (const err of ctx.err) {
        if (true === err?.isNil && '|:trial-nil' !== err.why && !seen.has(err)) {
            seen.add(err);
            nils.push(err);
        }
    }
    const findings = nils.map((n) => refusalOf(n, ctx));
    const genCtx = aontu.ctx({ collect: true });
    genCtx.root = unified;
    genCtx.probe = null != at;
    const generated = (0, genwrite_1.genPlain)(unified, genCtx);
    for (const err of genCtx.err.filter((e) => !again(e))) {
        // A member's copy of its template has moved what the template refused.
        const from = refused.get(writtenKey(err.primary ?? err, [err.why]));
        if (undefined !== from && from[from.length - 1] === err.path[err.path.length - 1]) {
            moveTo(err, from);
        }
        findings.push(refusalOf(err, genCtx));
    }
    if (true === options.noFill && undefined !== generated) {
        const ownCtx = aontu.ctx({ collect: true });
        ownCtx.awaits = true;
        const ownVal = aontu.parse(dataSrc, dataOpts, ownCtx);
        stampUrl(ownVal, dataUrl);
        const own = aontu.unify(ownVal, undefined, ownCtx);
        const genOwn = aontu.ctx({ collect: true });
        genOwn.root = own;
        // Data that does not stand on its own: what stops it is the finding.
        for (const err of ownCtx.err) {
            moveTo(err, [...anchored, ...err.path]);
            materialise(err, ownCtx);
            findings.push(pointed(findingOf(err, prov), err.path));
        }
        const ownGen = 0 === ownCtx.err.length ? (0, genwrite_1.genPlain)(own, genOwn) : undefined;
        // Under --at the paths are the anchor's, as every other finding's are.
        const towardCtx = genCtx.clone({ err: [], collect: true });
        const toward = undefined === ownGen ? undefined : (0, admission_1.genToward)(unified, towardCtx, ownGen);
        // Data the schema must complete at its root is filled there.
        const filled = 0 === ownCtx.err.length && undefined === ownGen ? [[]] :
            (0, admit_1.fillDiff)(0 === towardCtx.err.length && undefined !== toward ? toward : generated, ownGen, unified);
        for (const path of filled) {
            findings.push(pointed(fromRegistry({
                code: 'vet_filled',
                class: (0, hints_1.codeClass)('vet_filled'),
                severity: 'error',
                path: pathText([...anchored, ...path]),
                message: 'The schema supplies this member, and the data does not carry it.',
                sites: [siteOf(valAt(unified, path), prov)],
            }, { why: 'vet_filled' }), [...anchored, ...path]));
        }
    }
    findings.push(...lintFindings, ...rootLint);
    for (const { val, path } of (0, utility_1.collectDeprecations)(unified)) {
        const v = val;
        // The same file/role projection sitesOf makes: the url as stamped
        // (empty when the value belongs to neither document), the role by
        // comparing it to the data document's.
        const { site } = writtenIn(v);
        const file = site.url;
        findings.push(pointed({
            code: 'deprecated',
            class: 'compat',
            severity: 'warning',
            path: pathText(path),
            message: (0, utility_1.deprecationMessage)(v.deprecation),
            sites: [{
                    file: displayOf(file, roleOf(file, prov), prov),
                    row: site.row,
                    col: site.col,
                    len: site.len,
                    role: roleOf(file, prov),
                    src: site.src,
                    value: v.canon,
                }],
        }, path));
    }
    // A graph atom judges the document generation writes, so one that refuses or waits isn't judged.
    if (undefined !== generated && null == at && !findings.some((f) => 'error' === f.severity)) {
        const relCtx = aontu.ctx({ collect: true });
        (0, relation_1.relationErrors)(relCtx, unified);
        for (const err of relCtx.err) {
            findings.push(refusalOf(err, relCtx));
        }
    }
    // A refused value the data writes where nothing generated reaches it.
    if (undefined !== unreachedRefusal && !findings.some((f) => 'error' === f.severity)) {
        const nil = unreachedRefusal[0];
        nil.path = [...anchored, ...unreachedRefusal[1]];
        materialise(nil, ctx);
        findings.push(pointed(findingOf(nil, prov), nil.path));
    }
    const keyed = findings.map((f, i) => ({ key: orderKey(f, i), finding: f }));
    keyed.sort((a, b) => a.key < b.key ? -1 : 1);
    let ordered = keyed.map((k) => k.finding);
    const causeKey = (f) => f.code + '\u0000' + f.sites.map((s) => [s.file, s.row, s.col, s.role, s.value].join('\u0000')).join('\u0000');
    const depth = (f) => f.path.split('.').length;
    const deepest = new Map();
    for (const f of ordered) {
        const cause = causeKey(f);
        const held = deepest.get(cause);
        if (null == held || depth(held) < depth(f)) {
            deepest.set(cause, f);
        }
    }
    const causes = new Set();
    ordered = ordered.filter((f) => {
        const cause = causeKey(f);
        if (causes.has(cause) || deepest.get(cause) !== f) {
            return false;
        }
        causes.add(cause);
        return true;
    });
    const truncated = maxErrors < ordered.length;
    const kept = truncated ? ordered.slice(0, maxErrors) : ordered;
    let verdict = 'valid';
    const errors = ordered.filter((f) => 'error' === f.severity);
    const unmet = errors.filter((f) => 'incomplete' === f.class).length;
    if (unmet < errors.length) {
        verdict = 'invalid';
    }
    else if (0 < unmet && true !== options.partial) {
        verdict = 'incomplete';
    }
    return {
        verdict, truncated, findings: kept,
        ...(null == coverage ? {} : { coverage }),
    };
}
//# sourceMappingURL=vet.js.map