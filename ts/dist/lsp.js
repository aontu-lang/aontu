"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.REQUEST_FAILED = exports.HIGHLIGHT_WRITE = exports.HIGHLIGHT_READ = exports.COMPLETION_KEYWORD = exports.COMPLETION_VARIABLE = exports.COMPLETION_FIELD = exports.COMPLETION_FUNCTION = exports.SEVERITY_HINT = exports.SEVERITY_INFORMATION = exports.SEVERITY_WARNING = exports.SEVERITY_ERROR = exports.BUILTIN_FUNCS = exports.LSP_VERSION = exports.LspHandler = void 0;
exports.contributionsMarkdown = contributionsMarkdown;
exports.uriToPath = uriToPath;
exports.pathToUri = pathToUri;
exports.computeDiagnostics = computeDiagnostics;
exports.computeHover = computeHover;
exports.computeDefinition = computeDefinition;
exports.computePathDefinition = computePathDefinition;
exports.computeCompletions = computeCompletions;
exports.computeFormatting = computeFormatting;
exports.computePathAt = computePathAt;
exports.computeSitesOf = computeSitesOf;
exports.computeSymbols = computeSymbols;
exports.computeReferences = computeReferences;
exports.computeHighlights = computeHighlights;
exports.computePrepareRename = computePrepareRename;
exports.computeRename = computeRename;
exports.computeCodeActions = computeCodeActions;
const aontu_1 = require("./aontu");
const err_1 = require("./err");
const walk_1 = require("./walk");
const utility_1 = require("./utility");
const query_1 = require("./query");
const format_1 = require("./format");
const escape_1 = require("./escape");
const node_path_1 = require("node:path");
const node_fs_1 = require("node:fs");
const keyorder_1 = require("./keyorder");
const cursor_1 = require("./cursor");
// LSP DiagnosticSeverity subset.
const SEVERITY_ERROR = 1;
exports.SEVERITY_ERROR = SEVERITY_ERROR;
const SEVERITY_WARNING = 2;
exports.SEVERITY_WARNING = SEVERITY_WARNING;
const SEVERITY_INFORMATION = 3;
exports.SEVERITY_INFORMATION = SEVERITY_INFORMATION;
const SEVERITY_HINT = 4;
exports.SEVERITY_HINT = SEVERITY_HINT;
const LSP_VERSION = aontu_1.VERSION;
exports.LSP_VERSION = LSP_VERSION;
// LSP DocumentHighlightKind subset.
const HIGHLIGHT_READ = 2;
exports.HIGHLIGHT_READ = HIGHLIGHT_READ;
const HIGHLIGHT_WRITE = 3;
exports.HIGHLIGHT_WRITE = HIGHLIGHT_WRITE;
// JSON-RPC RequestFailed, which LSP gives a request the server refuses.
const REQUEST_FAILED = -32803;
exports.REQUEST_FAILED = REQUEST_FAILED;
function computeDiagnostics(src, opts) {
    const aontu = new aontu_1.Aontu((0, utility_1.includeOpts)(opts ?? {}));
    let root;
    let ac;
    let inc;
    try {
        ac = aontu.ctx({ collect: true });
        if (opts?.vars) {
            Object.assign(ac.vars, opts.vars);
        }
        const parsed = aontu.parse(src, { collect: true }, ac);
        inc = includesOf(ac.loads, opts?.base);
        if (0 < ac.err.length) {
            return [refusalDiagnostic(ac.err[0], inc)];
        }
        root = aontu.unify(parsed, { collect: true }, ac);
    }
    catch (err) {
        // A throw, not a refusal: one diagnostic, where the error places it
        // if it carries a 1-based line and column, else at the start.
        return [parseErrorDiagnostic(err)];
    }
    // The walk's `seen` set is reused below to dedup context errors
    // against the nils already found in the tree.
    const seen = new Set();
    const nils = (0, walk_1.collectNils)(root, seen);
    for (const e of ac.err) {
        if (e?.isNil && '|:trial-nil' !== e.why && !seen.has(e)) {
            seen.add(e);
            nils.push(e);
        }
    }
    // A conflict copied to another path is still one conflict at one site.
    const said = new Set();
    const out = nils.map((nil) => withinSource(nilToDiagnostic(nil, inc), src)).filter((d) => {
        const key = JSON.stringify([d.range, d.code, d.message]);
        return !said.has(key) && undefined !== said.add(key);
    });
    for (const { val } of (0, utility_1.collectDeprecations)(root)) {
        const v = val;
        if (1 > (v.site?.row ?? -1) || 1 > (v.site?.col ?? -1)) {
            continue;
        }
        out.push(withinSource({
            range: {
                start: { line: v.site.row - 1, character: v.site.col - 1 },
                end: {
                    line: v.site.row - 1,
                    character: v.site.col - 1 + siteExtent(v),
                },
            },
            severity: 4,
            code: 'deprecated',
            source: 'aontu',
            message: (0, utility_1.deprecationMessage)(v.deprecation),
            tags: [2],
        }, src));
    }
    return out;
}
// A range runs no further than the source does, as the Go server reads
// an offset past its end: a value due at the end has an empty range.
function withinSource(d, src) {
    const lines = src.split('\n');
    const last = { line: lines.length - 1, character: lines[lines.length - 1].length };
    const within = (p) => p.line < last.line || (p.line === last.line && p.character <= last.character) ? p : last;
    return { ...d, range: { start: within(d.range.start), end: within(d.range.end) } };
}
function includesOf(loads, base) {
    const first = new Map();
    for (const { path, load } of loads) {
        if (!first.has(path)) {
            first.set(path, load);
        }
    }
    const name = (url) => {
        const rel = null != base && (0, node_path_1.isAbsolute)(base) && (0, node_path_1.isAbsolute)(url) ? (0, node_path_1.relative)(base, url) : '';
        if ('' === rel || (0, node_path_1.isAbsolute)(rel)) {
            return url;
        }
        const named = rel.split(node_path_1.sep).join('/');
        return named.startsWith('../') ? named : './' + named;
    };
    return {
        at: (url, load) => {
            // A file's first load is written in a file read before it, so the walk ends.
            for (let at = load ?? first.get(url); undefined !== at; at = first.get(at.url)) {
                if (!at.url) {
                    return at;
                }
            }
            return undefined;
        },
        where: (site) => name(site.url) + ':' + site.row + ':' + site.col + ': ',
    };
}
// Convert a NilVal (1-based site row/col) to an LSP diagnostic (0-based
// line/character).
function nilToDiagnostic(nil, inc) {
    const { site, len, where } = placeOf(nil, inc);
    const row = site?.row ?? -1;
    const col = site?.col ?? -1;
    let start;
    let end;
    if (row >= 1 && col >= 1) {
        start = { line: row - 1, character: col - 1 };
        end = { line: row - 1, character: col - 1 + len };
    }
    else {
        start = { line: 0, character: 0 };
        end = { line: 0, character: 1 };
    }
    return {
        range: { start, end },
        severity: SEVERITY_ERROR,
        code: nil.why,
        source: 'aontu',
        message: where + nilMessage(nil),
        ...relatedSite(where, (nil.primary ?? nil).site),
    };
}
// A point also fits a missing value at the end of the last line.
function relatedSite(where, site) {
    if ('' === where || !(0, node_path_1.isAbsolute)(site.url) || site.col < 1) {
        return {};
    }
    const start = { line: site.row - 1, character: site.col - 1 };
    const location = { uri: pathToUri(site.url), range: { start, end: start } };
    return { relatedInformation: [{ location, message: 'Problem in the included file.' }] };
}
// An included file's row and column mean nothing here: use this file's
// operand, or else the include here that loaded the value, naming its place.
function placeOf(nil, inc) {
    const elsewhere = (v) => '' !== (v?.site?.url ?? '');
    const from = nil.primary ?? nil;
    if (elsewhere(from)) {
        if (null != nil.secondary && !elsewhere(nil.secondary) && 0 < (nil.secondary.site?.row ?? -1)) {
            return { site: nil.secondary.site, len: siteExtent(nil.secondary), where: '' };
        }
        const at = inc.at(from.site.url, from.site.load);
        if (undefined !== at && 0 < from.site.row) {
            return { site: at, len: 1, where: inc.where(from.site) };
        }
    }
    return { site: nil.site, len: labelLength(nil), where: '' };
}
function labelLength(nil) {
    return null == nil.primary ? 1 : siteExtent(nil.primary);
}
function siteExtent(v) {
    const len = v?.site?.len;
    if ('number' === typeof len && len > 0) {
        return len;
    }
    let c = '';
    try {
        c = v?.canon;
    }
    catch {
        c = '';
    }
    return 'string' === typeof c && c.length > 0 ? c.length : 1;
}
// Build the human-readable message. Kept identical to the Go port's
// NilVal.Message() (go/val.go) so diagnostics match across
// implementations: "Cannot <attempt> value: X with value: Y\n<hint>".
function nilMessage(nil) {
    const attempt = nil.attempt ?? (null == nil.secondary ? 'resolve' : 'unify');
    let msg = 'Cannot ' + attempt + ' value';
    // A refusal raised with no operand stands as its own, and names no value.
    if (null != nil.primary && nil !== nil.primary) {
        msg += ': ' + nil.primary.canon;
        if (null != nil.secondary) {
            msg += ' with value: ' + nil.secondary.canon;
        }
    }
    const hint = (0, err_1.getHint)(nil.why, nil.details);
    if (hint) {
        msg += '\n' + hint;
    }
    return msg;
}
// A document refused before it evaluates: one diagnostic, at the place
// the refusal records in this document, its text the refusal's first
// line, after its place in an included file it stands in.
function refusalDiagnostic(nil, inc) {
    const own = nil.parse ?? nil.site;
    const elsewhere = '' !== (own.url ?? '');
    const at = null != nil.parse ? nil.parse.at : inc.at(own.url ?? '', nil.site.load) ?? nil.site;
    const where = elsewhere && 0 < own.row ? inc.where(own) : '';
    const start = at.row >= 1 && at.col >= 1
        ? { line: at.row - 1, character: at.col - 1 }
        : { line: 0, character: 0 };
    return {
        range: { start, end: { line: start.line, character: start.character + 1 } },
        severity: SEVERITY_ERROR,
        code: nil.why,
        source: 'aontu',
        message: where + headline(nil.msg),
        ...relatedSite(where, own),
    };
}
// The first line of an engine message, without the colour escapes.
function headline(msg) {
    return msg.split('\n')[0].replace(/\x1b\[[0-9;]*m/g, '');
}
function parseErrorDiagnostic(err) {
    // jsonic/AontuError may expose 1-based line/col.
    const row = err?.lineNumber ?? err?.row ?? err?.line ?? -1;
    const col = err?.column ?? err?.col ?? -1;
    const start = row >= 1 && col >= 1
        ? { line: row - 1, character: col - 1 }
        : { line: 0, character: 0 };
    return {
        range: { start, end: { line: start.line, character: start.character + 1 } },
        severity: SEVERITY_ERROR,
        code: 'parse',
        source: 'aontu',
        message: ('string' === typeof err?.message ? err.message : String(err)),
    };
}
// initialize result: advertise full-text document sync feeding diagnostics.
function initializeResult() {
    return {
        capabilities: {
            textDocumentSync: 1,
            hoverProvider: true,
            definitionProvider: true,
            completionProvider: { triggerCharacters: ['.'] },
            signatureHelpProvider: { triggerCharacters: ['(', ','] },
            documentFormattingProvider: true,
            documentSymbolProvider: true,
            referencesProvider: true,
            documentHighlightProvider: true,
            renameProvider: { prepareProvider: true },
            codeActionProvider: { codeActionKinds: ['quickfix'] },
        },
        serverInfo: {
            name: 'aontu-lsp',
            version: LSP_VERSION,
        },
    };
}
function computeSignatureHelp(text, pos) {
    // Position to offset, under the full-sync model: lines are exactly
    // the text's newlines.
    const lines = text.split('\n');
    const line = Math.max(0, Math.min(Number(pos.line) || 0, lines.length - 1));
    let offset = 0;
    for (let li = 0; li < line; li++) {
        offset += lines[li].length + 1;
    }
    offset += Math.max(0, Math.min(Number(pos.character) || 0, lines[line].length));
    let depth = 0;
    let commas = 0;
    let open = -1;
    for (let i = offset - 1; 0 <= i; i--) {
        const c = text[i];
        if ('"' === c || "'" === c) {
            for (i--; 0 <= i && text[i] !== c; i--) { }
            continue;
        }
        if (')' === c) {
            depth++;
        }
        else if ('(' === c) {
            if (0 === depth) {
                open = i;
                break;
            }
            depth--;
        }
        else if (',' === c && 0 === depth) {
            commas++;
        }
        else if ('\n' === c && 0 === depth) {
            break;
        }
    }
    if (0 > open) {
        return null;
    }
    let start = open;
    while (0 < start && /[a-zA-Z0-9_]/.test(text[start - 1])) {
        start--;
    }
    const name = text.slice(start, open);
    const sig = sig_1.funcSig[name];
    if (undefined === sig) {
        return null;
    }
    const last = sig.args.length - 1;
    return {
        signatures: [{
                label: (0, sig_1.renderSig)(sig),
                parameters: sig.args.map((a) => ({ label: (0, sig_1.renderSigArg)(a) })),
            }],
        activeSignature: 0,
        activeParameter: Math.min(commas, 0 <= last ? last : 0),
    };
}
function publishDiagnosticsMsg(uri, diagnostics) {
    return {
        jsonrpc: '2.0',
        method: 'textDocument/publishDiagnostics',
        params: { uri, diagnostics },
    };
}
function provenanceMarkdown(src, path, trust, base) {
    if (0 === path.length) {
        return '';
    }
    // A document with an error ELSEWHERE still hovers — the tree the
    // hover walked is there — while `why` refuses it, so the record may
    // be absent for a value the cursor is sitting on.
    const report = (0, query_1.why)(src, '$.' + path.join('.'), { trust, base });
    return contributionsMarkdown(report.record?.conjuncts ?? []);
}
function contributionsMarkdown(conjuncts) {
    if (0 === conjuncts.length) {
        return '';
    }
    return '\n\n---\n\nContributions:\n' + conjuncts.map((c) => '- `' + c.canon + '` — ' + c.role +
        (0 > c.site.row ? '' : ' (' +
            ('' === c.site.file ? '' : c.site.file + ':') +
            c.site.row + ':' + c.site.col + ')')).join('\n');
}
// The alias name the cursor sits on, with its span. A `%` inside a
// string is text (`a: "%foo"`), so quoted runs are stepped over.
function aliasAt(src, position) {
    const line = src.split('\n')[position.line];
    if (null == line) {
        return undefined;
    }
    for (let i = 0; i < line.length; i++) {
        const c = line[i];
        if ('"' === c || "'" === c) {
            for (i++; i < line.length && line[i] !== c; i++) { }
            continue;
        }
        if ('%' !== c) {
            continue;
        }
        const m = aliasname_1.ALIAS_RE.exec(line.substring(i));
        if (null == m) {
            continue;
        }
        if (i <= position.character && position.character < i + m[0].length) {
            return { name: m[0], start: i, end: i + m[0].length };
        }
        i += m[0].length - 1;
    }
    return undefined;
}
// The binding for a name the cursor is on, or nothing where the name is
// used but never bound -- which the diagnostics already report.
function aliasBindingAt(src, position) {
    const at = aliasAt(src, position);
    if (undefined === at) {
        return undefined;
    }
    for (const bind of (0, alias_1.aliasScope)(src)) {
        if (bind.name === at.name) {
            return { at, bind };
        }
    }
    return undefined;
}
function aliasMarkdown(bind) {
    return '```aontu\n' + bind.decl + '\n```\n\n*alias' +
        ('' === bind.from ? '' : ', taken from ' + bind.from) + '*';
}
// The whole document as `aontu fmt` writes it: no edit where it already
// is, and no answer where it doesn't parse, which its diagnostics say.
function computeFormatting(text) {
    const report = (0, format_1.format)(text);
    if ('formatted' !== report.verdict) {
        return null;
    }
    if (!report.changed) {
        return [];
    }
    const lines = text.split('\n');
    return [{
            range: {
                start: { line: 0, character: 0 },
                end: { line: lines.length - 1, character: lines[lines.length - 1].length },
            },
            newText: report.text,
        }];
}
// The path under a cursor, and every site that writes a path: the
// mapping the features beyond formatting stand on.
function computePathAt(text, pos, trust) {
    return (0, cursor_1.pathAt)(text, pos, { trust }) ?? null;
}
function computeSitesOf(text, path, trust) {
    return (0, cursor_1.sitesOf)(text, path, { trust }) ?? null;
}
// The outline of the keys the document writes, or nothing where it
// doesn't parse.
function computeSymbols(text, trust, base) {
    return (0, cursor_1.symbolsOf)(text, { trust, base }) ?? null;
}
// Every site that writes the path a key or a reference names, where the
// client asks for them, and every reference that reads it.
function computeReferences(src, position, uri, includeDeclaration, trust) {
    const refs = (0, cursor_1.referencesAt)(src, position, { trust, base: baseOf(uri, trust) });
    return undefined === refs ? null :
        [...(includeDeclaration ? refs.writes : []), ...refs.reads].map((p) => ({
            uri: '' === p.file ? uri : pathToUri(p.file),
            range: p.range,
        }));
}
// The same, in the document alone, a site that writes the path apart
// from a reference that reads it.
function computeHighlights(src, position, trust, base) {
    const refs = (0, cursor_1.referencesAt)(src, position, { trust, base });
    const here = (ps, kind) => ps.filter((p) => '' === p.file).map((p) => ({ range: p.range, kind }));
    return undefined === refs ? null :
        [...here(refs.writes, HIGHLIGHT_WRITE), ...here(refs.reads, HIGHLIGHT_READ)];
}
// A rename's answer under the workspace root, the open document's folder
// where there is none: refused for a document outside it.
function renamed(uri, root, ask, answer) {
    const path = uriToPath(uri);
    const top = root ?? (undefined === path ? undefined : (0, node_path_1.dirname)(path));
    const outside = undefined === path ? undefined : (0, cursor_1.fileRefusal)(path, top, true);
    if (undefined !== outside) {
        return { error: 'cannot rename: the document' + outside.slice(path.length) };
    }
    const r = ask(top);
    return undefined === r ? { result: null } :
        undefined !== r.refused ? { error: r.refused } : { result: answer(r) };
}
// The range and the name a rename at the position would replace.
function computePrepareRename(src, position, uri, root, trust, open) {
    return renamed(uri, root, (top) => (0, cursor_1.renameAt)(src, position, '', { trust, base: baseOf(uri, trust), root: top, prepare: true, open }), (r) => ({ range: r.range, placeholder: r.placeholder }));
}
// The edits of a rename, each in its own document, or why no edit of
// text keeps the document true.
function computeRename(src, position, uri, newName, root, trust, open) {
    return renamed(uri, root, (top) => (0, cursor_1.renameAt)(src, position, newName, { trust, base: baseOf(uri, trust), root: top, open }), (r) => {
        const changes = {};
        const byUri = r.edits.map((e) => ({ uri: '' === e.file ? uri : pathToUri(e.file), e }))
            .sort((a, b) => (0, keyorder_1.cmpCodePoint)(a.uri, b.uri));
        for (const { uri: at, e } of byUri) {
            (changes[at] ??= []).push({ range: e.range, newText: e.newText });
        }
        return { changes };
    });
}
// The quick fixes at a range, none where the client asks only for kinds
// a quick fix is not.
function computeCodeActions(src, range, uri, only, trust) {
    const kinds = Array.isArray(only) ? only : ['quickfix'];
    const acts = kinds.some((k) => 'quickfix' === k || '' === k) ?
        (0, cursor_1.actionsAt)(src, range, { trust, base: baseOf(uri, trust) }) : [];
    return acts?.map((a) => ({
        title: a.title, kind: 'quickfix', edit: { changes: { [uri]: a.edits } },
    })) ?? null;
}
// Go to where the name is BOUND: its declaration, or the destructure
// that brought it in, which is where this file gets the name.
function computeDefinition(src, position, uri) {
    const found = aliasBindingAt(src, position);
    if (undefined === found) {
        return null;
    }
    const line = found.bind.row - 1;
    const col = found.bind.col - 1;
    return {
        uri,
        range: {
            start: { line, character: col },
            end: { line, character: col + found.bind.name.length },
        },
    };
}
// Every site that writes the path a key or a reference names.
function computePathDefinition(src, position, uri, trust) {
    const places = (0, cursor_1.definitionAt)(src, position, { trust, base: baseOf(uri, trust) });
    return places?.map((p) => ({
        uri: '' === p.file ? uri : pathToUri(p.file),
        range: p.range,
    })) ?? null;
}
function computeHover(src, position, provenance, trust, base) {
    // A NAME IS NOT A VALUE: the tree holds what it resolves to, at the
    // declaration's site, so a use has no span for the walk below to
    // find. The unify below takes a parsed Val as well as text, and text
    // is the only thing with a name in it to read.
    const named = 'string' === typeof src ?
        aliasBindingAt(src, position) : undefined;
    if (undefined !== named) {
        return {
            contents: { kind: 'markdown', value: aliasMarkdown(named.bind) },
            range: {
                start: { line: position.line, character: named.at.start },
                end: { line: position.line, character: named.at.end },
            },
        };
    }
    // On a key or a reference, what stands at the path it names.
    const at = 'string' === typeof src ?
        (0, cursor_1.describeAt)(src, position, { trust, base }) : undefined;
    if (undefined !== at) {
        return {
            contents: {
                kind: 'markdown',
                value: hoverMarkdown(at) +
                    (true === provenance ? provenanceMarkdown(src, at.path, trust, base) : ''),
            },
            range: at.range,
        };
    }
    let root;
    try {
        root = new aontu_1.Aontu((0, utility_1.includeOpts)({ trust, base })).unify(src, { collect: true });
    }
    catch {
        return null;
    }
    const cands = [];
    collectHoverCandidates(root, cands, new Set());
    // A span measured by its canon stops at the end of its line.
    const lines = 'string' === typeof src ? src.split('\n') : [];
    let best = null;
    for (const c of cands) {
        c.end = Math.min(c.end, lines[c.line]?.length ?? c.end);
        if (c.line === position.line &&
            c.start <= position.character && position.character < c.end) {
            // Most specific (smallest) span wins.
            if (null == best || (c.end - c.start) < (best.end - best.start))
                best = c;
        }
    }
    if (null == best)
        return null;
    return {
        contents: {
            kind: 'markdown',
            value: hoverMarkdown((0, cursor_1.describeVal)(best.val)) +
                (true === provenance
                    ? provenanceMarkdown(src, best.val.path, trust, base) : ''),
        },
        range: {
            start: { line: best.line, character: best.start },
            end: { line: best.line, character: best.end },
        },
    };
}
function collectHoverCandidates(v, out, seen) {
    if (null == v || 'object' !== typeof v || true !== v.isVal)
        return;
    if (seen.has(v))
        return;
    seen.add(v);
    const row = v.site.row;
    const col = v.site.col;
    let canon = '';
    try {
        canon = v.canon;
    }
    catch {
        canon = '';
    }
    // The span to highlight: the value's own source text where it has
    // one, canon otherwise. See siteExtent.
    const span = siteExtent(v);
    const spanSrc = 'string' === typeof v.site?.src ? v.site.src : '';
    const multiline = '' === spanSrc ? canon.includes('\n') : spanSrc.includes('\n');
    // An included file's row and column mean nothing here.
    if (row >= 1 && col >= 1 && canon.length > 0 && !multiline &&
        !v.isMap && !v.isList && '' === v.site.url) {
        out.push({ val: v, line: row - 1, start: col - 1, end: col - 1 + span });
    }
    const peg = v.peg;
    if (Array.isArray(peg)) {
        for (const c of peg)
            collectHoverCandidates(c, out, seen);
    }
    else if (null != peg && 'object' === typeof peg) {
        for (const k in peg)
            collectHoverCandidates(peg[k], out, seen);
    }
    const spreadCj = v.spread?.cj;
    if (spreadCj)
        collectHoverCandidates(spreadCj, out, seen);
}
// A value's canon and kind, then its titles in bold and its
// descriptions, as the Go hover writes them.
function hoverMarkdown(val) {
    return '```aontu\n' + val.canon + '\n```\n\n' + '*' + val.kind + '*' +
        [...val.titles.map((t) => '**' + t + '**'), ...val.descriptions]
            .map((said) => '\n\n' + said).join('');
}
const sig_1 = require("./sig");
const aliasname_1 = require("./aliasname");
const alias_1 = require("./alias");
// LSP CompletionItemKind subset.
const COMPLETION_FUNCTION = 3;
exports.COMPLETION_FUNCTION = COMPLETION_FUNCTION;
const COMPLETION_FIELD = 5;
exports.COMPLETION_FIELD = COMPLETION_FIELD;
const COMPLETION_VARIABLE = 6;
exports.COMPLETION_VARIABLE = COMPLETION_VARIABLE;
const COMPLETION_KEYWORD = 14;
exports.COMPLETION_KEYWORD = COMPLETION_KEYWORD;
const BUILTIN_FUNCS = [
    'abnf', 'above', 'acyclic', 'add', 'apply', 'at', 'below', 'bytes', 'close', 'contains', 'content',
    'copy', 'copyfiles', 'date', 'datetime', 'decode', 'deprecate',
    'div', 'duration',
    'each', 'email', 'emit', 'empty', 'encode', 'esc',
    'file', 'filter', 'folder', 'format', 'fragment', 'gen', 'greatest',
    'hide', 'ident', 'index', 'inject', 'inverse', 'ipv4', 'ipv6', 'join', 'key', 'keyed', 'least', 'len', 'line',
    'listitems', 'lower',
    'match', 'max', 'maybe', 'meta', 'min', 'mod', 'move', 'mul', 'mulof', 'must', 'neq',
    'nof', 'nom', 'open', 'outer',
    'pack', 'parse', 'path', 'pick',
    'pref', 'project', 'range', 're', 'relate', 'rem', 'rep', 'rest', 'semver', 'slot', 'sort',
    'split', 'sub', 'sum',
    'super', 'time', 'translate', 'type', 'unique', 'upper', 'uri', 'usc', 'uuid', 'when',
];
exports.BUILTIN_FUNCS = BUILTIN_FUNCS;
// Scalar-kind and literal keywords.
// `number` is the numeric supertype; `integer`, `float`, `biginteger`
// and `bigdecimal` are its leaves. New leaves join this list as they land.
const KIND_KEYWORDS = [
    'string', 'number', 'integer', 'float', 'biginteger', 'bigdecimal', 'boolean',
    'map', 'list', 'constraint',
];
// `_` joins these as of G8 phase 3: it is a literal of the language
// now, not text.
const LITERAL_KEYWORDS = ['_', 'true', 'false', 'null', 'any'];
// The keys `aontu fmt` writes bare, and a list's positions.
const PLAIN_KEY = /^([A-Za-z_][A-Za-z0-9_]*|0|[1-9][0-9]*)$/;
// What a path's segment reads as a value, not as a name.
const VALUE_WORDS = ['_', 'false', 'nil', 'null', 'true'];
// A key that is not a plain name where it goes is written as the canon
// writes a string.
function memberItem(m, on) {
    const plain = PLAIN_KEY.test(m.key) && !('path' === on && VALUE_WORDS.includes(m.key));
    return {
        label: m.key,
        kind: COMPLETION_FIELD,
        detail: m.canon + (m.optional ? ' (optional)' : ''),
        ...(plain ? {} : { insertText: JSON.stringify(m.key) }),
    };
}
// The members at the position where there are any, or the path a dot
// began; else the built-ins and names, except after a dot.
function computeCompletions(src, position, opts) {
    const at = undefined === position ? undefined :
        (0, cursor_1.membersAt)(src, position, { trust: opts?.trust, base: opts?.base });
    if (undefined !== at && ('path' === at.on || 0 < at.members.length)) {
        return at.members.map((m) => memberItem(m, at.on));
    }
    if ('.' === opts?.trigger) {
        return [];
    }
    const out = [];
    for (const f of BUILTIN_FUNCS) {
        // The detail is the rendered SIGNATURE (sketch/SIGNATURES.0.md)
        // -- the same renderer the hints and the docs table use, so the
        // completion list cannot drift from the declaration.
        out.push({ label: f, kind: COMPLETION_FUNCTION, detail: (0, sig_1.renderSig)(sig_1.funcSig[f]) });
    }
    for (const k of KIND_KEYWORDS) {
        out.push({ label: k, kind: COMPLETION_KEYWORD, detail: 'scalar kind' });
    }
    for (const k of LITERAL_KEYWORDS) {
        out.push({ label: k, kind: COMPLETION_KEYWORD, detail: 'keyword' });
    }
    // A name that binds more than once is still one name to offer.
    const named = new Set();
    for (const bind of (0, alias_1.aliasScope)(src)) {
        if (named.has(bind.name)) {
            continue;
        }
        named.add(bind.name);
        out.push({
            label: bind.name, kind: COMPLETION_VARIABLE,
            detail: '' === bind.from ? 'alias' : 'alias from ' + bind.from,
        });
    }
    return out;
}
const URI_PLAIN = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz' +
    "0123456789-._~/!$&'()*+,;=:@";
function uriToPath(uri) {
    if ('string' !== typeof uri || !uri.startsWith('file://')) {
        return undefined;
    }
    const path = percentDecode(uri.slice('file://'.length));
    if ('' === path) {
        return undefined;
    }
    return driveLetterPath(path) ? path.slice(1) : path;
}
function percentDecode(text) {
    try {
        return decodeURIComponent(text);
    }
    catch {
        return text;
    }
}
// The folder an open document's relative includes resolve from: none
// under a virtual file set, whose names are under no folder, nor for a
// document whose folder is not there to read.
function baseOf(uri, trust) {
    const path = uriToPath(uri);
    const dir = undefined === path || null != trust?.include?.mem ? undefined : (0, node_path_1.dirname)(path);
    return undefined !== dir &&
        true === (0, node_fs_1.statSync)(dir, { throwIfNoEntry: false })?.isDirectory() ? dir : undefined;
}
// The inverse of uriToPath, as pathToURI is in go/lsp/handler.go.
function pathToUri(path) {
    const p = driveLetterPath('/' + path) ? '/' + path.replaceAll('\\', '/') :
        path.startsWith('\\\\') ? path.slice(2).replaceAll('\\', '/') : path;
    let out = 'file://';
    for (const ch of p) {
        out += URI_PLAIN.includes(ch) ? ch : (0, escape_1.utf8Bytes)(ch).map((b) => '%' + b.toString(16).toUpperCase().padStart(2, '0')).join('');
    }
    return out;
}
// Whether p is `/X:…` for a drive letter X — the one shape whose
// leading slash is uri syntax rather than path. Mirrors the same
// predicate in go/lsp/handler.go.
function driveLetterPath(p) {
    return 3 <= p.length && '/' === p[0] && ':' === p[2] &&
        /[A-Za-z]/.test(p[1]);
}
class LspHandler {
    constructor() {
        this.docs = new Map();
        this.shutdownOK = false;
        this.exited = false;
        this.trust = undefined;
        this.root = undefined;
        // Hover provenance (G7 phase 7): off unless an editor asks for it
        // with `initializationOptions.aontu.provenance`. It costs a second,
        // instrumented evaluation per hover, which is a cost to opt into.
        this.provenance = false;
    }
    // True once an `exit` notification has been received.
    get shouldExit() { return this.exited; }
    // Process exit code per the LSP spec: 0 if `shutdown` preceded `exit`,
    // else 1.
    get exitCode() { return this.shutdownOK ? 0 : 1; }
    // Current text of an open document, or undefined.
    doc(uri) { return this.docs.get(uri); }
    // Process one incoming message, returning zero or more to send.
    handle(msg) {
        switch (msg.method) {
            case 'initialize': {
                const params = msg.params ?? {};
                this.provenance =
                    true === params.initializationOptions?.aontu?.provenance;
                const explicit = params.initializationOptions?.aontu?.trust?.include;
                if (null != explicit) {
                    this.trust =
                        'system' === explicit ? undefined :
                            'none' === explicit ? { include: 'none' } :
                                ('string' === typeof explicit?.root && '' !== explicit.root)
                                    ? { include: { root: explicit.root } } :
                                    (null != explicit?.mem && 'object' === typeof explicit.mem)
                                        ? { include: { mem: explicit.mem } } :
                                        { include: 'none' };
                }
                this.root = uriToPath(params.workspaceFolders?.[0]?.uri)
                    ?? uriToPath(params.rootUri)
                    ?? (('string' === typeof params.rootPath && '' !== params.rootPath)
                        ? params.rootPath : undefined);
                if (null == explicit) {
                    this.trust = null != this.root ? { include: { root: this.root } } : undefined;
                }
                return [{ jsonrpc: '2.0', id: msg.id, result: initializeResult() }];
            }
            case 'initialized':
                return [];
            case 'shutdown':
                this.shutdownOK = true;
                return [{ jsonrpc: '2.0', id: msg.id, result: null }];
            case 'exit':
                this.exited = true;
                return [];
            case 'textDocument/didOpen': {
                const td = msg.params?.textDocument;
                if (null == td?.uri)
                    return [];
                this.docs.set(td.uri, td.text ?? '');
                return [this.publish(td.uri)];
            }
            case 'textDocument/didChange': {
                const uri = msg.params?.textDocument?.uri;
                const changes = msg.params?.contentChanges;
                if (null == uri || !Array.isArray(changes) || 0 === changes.length)
                    return [];
                // Full document sync: the last change holds the entire new text.
                this.docs.set(uri, changes[changes.length - 1].text ?? '');
                return [this.publish(uri)];
            }
            case 'textDocument/didClose': {
                const uri = msg.params?.textDocument?.uri;
                if (null == uri)
                    return [];
                this.docs.delete(uri);
                // Clear diagnostics for the closed document.
                return [publishDiagnosticsMsg(uri, [])];
            }
            case 'textDocument/hover': {
                const uri = msg.params?.textDocument?.uri;
                const pos = msg.params?.position;
                const text = null != uri ? this.docs.get(uri) : undefined;
                const hover = (null != text && null != pos)
                    ? computeHover(text, pos, this.provenance, this.trust, baseOf(uri, this.trust)) : null;
                return [{ jsonrpc: '2.0', id: msg.id, result: hover }];
            }
            case 'textDocument/completion': {
                const uri = msg.params?.textDocument?.uri;
                const text = null != uri ? this.docs.get(uri) : undefined;
                return [{
                        jsonrpc: '2.0', id: msg.id,
                        result: computeCompletions(text ?? '', msg.params?.position, {
                            trust: this.trust,
                            trigger: msg.params?.context?.triggerCharacter,
                            base: baseOf(uri, this.trust),
                        }),
                    }];
            }
            case 'textDocument/formatting': {
                const uri = msg.params?.textDocument?.uri;
                const text = null != uri ? this.docs.get(uri) : undefined;
                return [{
                        jsonrpc: '2.0', id: msg.id,
                        result: null == text ? null : computeFormatting(text),
                    }];
            }
            case 'textDocument/documentSymbol': {
                const uri = msg.params?.textDocument?.uri;
                const text = null != uri ? this.docs.get(uri) : undefined;
                return [{
                        jsonrpc: '2.0', id: msg.id,
                        result: null == text ? null : computeSymbols(text, this.trust, baseOf(uri, this.trust)),
                    }];
            }
            case 'textDocument/references':
            case 'textDocument/documentHighlight': {
                const uri = msg.params?.textDocument?.uri;
                const pos = msg.params?.position;
                const text = null != uri ? this.docs.get(uri) : undefined;
                return [{
                        jsonrpc: '2.0', id: msg.id,
                        result: null == text || null == pos ? null :
                            'textDocument/references' === msg.method ?
                                computeReferences(text, pos, uri, true === msg.params?.context?.includeDeclaration, this.trust) :
                                computeHighlights(text, pos, this.trust, baseOf(uri, this.trust)),
                    }];
            }
            case 'textDocument/prepareRename':
            case 'textDocument/rename': {
                const uri = msg.params?.textDocument?.uri;
                const pos = msg.params?.position;
                const text = null != uri ? this.docs.get(uri) : undefined;
                const name = msg.params?.newName;
                const open = Object.fromEntries([...this.docs].map(([u, t]) => [uriToPath(u) ?? '', t]));
                const answer = null == text || null == pos ? { result: null } :
                    'textDocument/prepareRename' === msg.method ?
                        computePrepareRename(text, pos, uri, this.root, this.trust, open) :
                        computeRename(text, pos, uri, 'string' === typeof name ? name : '', this.root, this.trust, open);
                return [{
                        jsonrpc: '2.0', id: msg.id,
                        ...('error' in answer ? { error: { code: REQUEST_FAILED, message: answer.error } } :
                            { result: answer.result }),
                    }];
            }
            case 'textDocument/codeAction': {
                const uri = msg.params?.textDocument?.uri;
                const range = msg.params?.range;
                const text = null != uri ? this.docs.get(uri) : undefined;
                return [{
                        jsonrpc: '2.0', id: msg.id,
                        result: null == text || null == range?.start || null == range?.end ? null :
                            computeCodeActions(text, range, uri, msg.params?.context?.only, this.trust),
                    }];
            }
            case 'textDocument/definition': {
                const uri = msg.params?.textDocument?.uri;
                const pos = msg.params?.position;
                const text = null != uri ? this.docs.get(uri) : undefined;
                const at = (null != text && null != pos)
                    ? computeDefinition(text, pos, uri) ??
                        computePathDefinition(text, pos, uri, this.trust) : null;
                return [{ jsonrpc: '2.0', id: msg.id, result: at }];
            }
            case 'textDocument/signatureHelp': {
                const uri = msg.params?.textDocument?.uri;
                const pos = msg.params?.position;
                const text = null != uri ? this.docs.get(uri) : undefined;
                const help = (null != text && null != pos)
                    ? computeSignatureHelp(text, pos) : null;
                return [{ jsonrpc: '2.0', id: msg.id, result: help }];
            }
            default:
                // Unknown request (has an id): reply method-not-found. Unknown
                // notification: ignore.
                if (null != msg.id) {
                    return [{
                            jsonrpc: '2.0',
                            id: msg.id,
                            error: { code: -32601, message: 'method not found: ' + msg.method },
                        }];
                }
                return [];
        }
    }
    publish(uri) {
        return publishDiagnosticsMsg(uri, computeDiagnostics(this.docs.get(uri) ?? '', { trust: this.trust, base: baseOf(uri, this.trust) }));
    }
} /* node:coverage ignore next 51 */
exports.LspHandler = LspHandler;
//# sourceMappingURL=lsp.js.map