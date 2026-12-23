"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.PART_TOKEN = void 0;
exports.viewDefaultProfile = viewDefaultProfile;
exports.viewSplits = viewSplits;
exports.viewPartFile = viewPartFile;
exports.view = view;
exports.viewTree = viewTree;
exports.viewSet = viewSet;
const node_path_1 = require("node:path");
const aontu_1 = require("./aontu");
const vet_1 = require("./vet");
const graph_1 = require("./graph");
const keyorder_1 = require("./keyorder");
const genwrite_1 = require("./val/genwrite");
const provenance_1 = require("./provenance");
const query_1 = require("./query");
const subsume_1 = require("./subsume");
const utility_1 = require("./utility");
const SGR = {
    label: '', muted: '2', rule: '2', direct: '1', closure: '36',
    unmirrored: '33', upward: '31', repeat: '2', bar: '36', hole: '2',
};
const PLAIN = (_role, text) => text;
const ANSI = (role, text) => '' === SGR[role] || '' === text
    ? text : `\x1b[${SGR[role]}m${text}\x1b[0m`;
const painter = (style) => 'ansi' === style ? ANSI : PLAIN;
const styleOf = (style, as) => style ?? ('svg' === as ? 'css' : 'none');
// Each kind's profiles, the first being its default. There is no
// global default, because there is no sensible text form of a
// node-link drawing and no sensible Mermaid form of a matrix.
const PROFILES = {
    __proto__: null,
    doc: ['text', 'svg'],
    lattice: ['text', 'svg'],
    tree: ['text', 'svg'],
    matrix: ['text', 'svg'],
    graph: ['mermaid', 'dot', 'er', 'svg'],
    layer: ['text', 'mermaid', 'svg'],
    sets: ['text', 'svg'],
    layers: ['text', 'svg'],
    ladder: ['mermaid', 'dot', 'svg'],
    poset: ['mermaid', 'dot', 'svg'],
    state: ['mermaid', 'text', 'svg'],
    sequence: ['mermaid', 'text', 'svg'],
    lane: ['mermaid', 'text', 'svg'],
    treemap: ['mermaid', 'text', 'svg'],
};
// The profile a kind draws into when none is asked for. The CLI needs
// it to resolve `--style auto` BEFORE the library runs, since the
// mechanism is the profile's.
function viewDefaultProfile(kind) {
    return PROFILES[kind]?.[0];
}
// Loss codes that describe the drawing rather than a gap in it.
const INFORMATIONAL = [
    'edges_deduped', 'inverse_suppressed', 'crossings', 'edges_outside',
    'edges_internal', 'treemap_empty',
];
const DEFAULT_MAX_ROWS = 60;
// The separator inside a composite map key: a character no path holds.
const SEP = '\u0000';
// ---------------------------------------------------------------------
// Findings
function finding(code, cls, path, message, note) {
    return {
        code,
        class: cls,
        severity: 'error',
        path,
        message,
        sites: [],
        ...(undefined === note ? {} : { note }),
    };
}
function relationFinding(relation, have) {
    return finding('view_relation_unknown', 'reference', '$', `${relation} names no relation with edges in this document.`, 'relations with edges: ' + have.join(', '));
}
function rootFinding(root, relation, nodes) {
    return finding('refer_unresolved', 'reference', '$', `${root} is not a node of the ` +
        `${undefined === relation ? '' : relation + ' '}graph.`, 0 === nodes.length ? undefined : 'nodes in the graph: ' + nodes.join(', '));
}
// `--max-rows` is a REFUSAL, and the message names the narrowing
// options.
function rowsFinding(rows, max, narrow, divide = false) {
    return finding('view_rows_exceeded', 'budget', '$', `The figure has ${rows} rows, above --max-rows ${max}; ` +
        `narrow it with ${narrow}, ${divide ? 'divide it with --budget, ' : ''}` +
        'or raise the limit.', `rows: ${rows}, max: ${max}`);
}
// An inline piece may not contain a line terminator: a line is a
// line, which is what makes every renderer a total fold.
function lineBreakFinding(path) {
    return finding('view_line_break', 'parse', path, 'A label holds a line terminator, which no figure line can carry.');
}
// A prefix test on PATHS, not strings: `$.a` covers `$.a.b` and `$.a`
// itself, and not `$.ab`.
function under(path, at) {
    return undefined === at || path === at || path.startsWith(at + '.');
}
function triplesOf(graph, at, loss) {
    const edges = graph.edges;
    const hidden = [];
    const seen = new Map();
    let positions = 0;
    for (const e of edges) {
        if (true === e.hidden) {
            hidden.push(e.at);
            continue;
        }
        if (!under(e.from, at) || !under(e.to, at)) {
            continue;
        }
        positions++;
        seen.set(e.from + SEP + e.key + SEP + e.to, { from: e.from, key: e.key, to: e.to });
    }
    if (0 < hidden.length) {
        loss.push({
            code: 'hidden_contribution', count: hidden.length,
            detail: hidden.sort(keyorder_1.cmpCodePoint),
        });
    }
    const out = [...seen.values()].sort((a, b) => (0, keyorder_1.cmpCodePoint)(a.from, b.from) || (0, keyorder_1.cmpCodePoint)(a.key, b.key)
        || (0, keyorder_1.cmpCodePoint)(a.to, b.to));
    if (out.length < positions) {
        loss.push({
            code: 'edges_deduped', count: positions - out.length,
            detail: [`${positions} written positions -> ` +
                    `${out.length} distinct triples`],
        });
    }
    return out;
}
// The relations with edges, in code-point order.
function keysOf(triples) {
    return [...new Set(triples.map((e) => e.key))].sort(keyorder_1.cmpCodePoint);
}
// The node set is what the drawn edges CONNECT, in code-point order.
function nodesOf(triples) {
    const ns = new Set();
    for (const e of triples) {
        ns.add(e.from);
        ns.add(e.to);
    }
    return [...ns].sort(keyorder_1.cmpCodePoint);
}
function labelsOf(nodes) {
    const segs = new Map(nodes.map((n) => [n, n.replace(/^\$\.?/, '').split('.')]));
    const out = new Map();
    for (const n of nodes) {
        const parts = segs.get(n);
        for (let take = 1;; take++) {
            const cand = parts.slice(Math.max(0, parts.length - take)).join('.');
            const clash = nodes.some((m) => {
                const ms = segs.get(m);
                return m !== n &&
                    ms.slice(Math.max(0, ms.length - take)).join('.') === cand;
            });
            if (!clash) {
                out.set(n, cand);
                break;
            }
        }
    }
    return out;
}
// Reachability over a directed edge set: node -> the set of nodes it
// reaches in one or more steps. Iterative closure, O(n * e), which is
// nothing at the sizes a figure can hold.
function reachOf(nodes, succ) {
    const out = new Map();
    for (const n of nodes) {
        const seen = new Set();
        const stack = [...succ.get(n)];
        while (0 < stack.length) {
            const m = stack.pop();
            if (!seen.has(m)) {
                seen.add(m);
                stack.push(...succ.get(m));
            }
        }
        out.set(n, seen);
    }
    return out;
}
// ---------------------------------------------------------------------
// Text helpers, all on code points, none formatting a number
// A cell holds one character, so a string's width is its code points:
// a character past the Basic Multilingual Plane is one cell, though a
// JavaScript string spells it as a surrogate pair.
const cpLen = (s) => [...s].length;
const pad = (s, n) => s + ' '.repeat(Math.max(0, n - cpLen(s)));
const lpad = (s, n) => ' '.repeat(Math.max(0, n - cpLen(s))) + s;
const widest = (ss) => ss.reduce((w, s) => Math.max(w, cpLen(s)), 0);
// The first n characters of a string, by code point.
const cpCut = (s, n) => [...s].slice(0, n).join('');
// ---------------------------------------------------------------------
// Identifiers and escapes (VIEWS.0.md, "The renderers and the profiles")
function ident(name) {
    const letter = (c) => (65 <= c && c <= 90) || (97 <= c && c <= 122);
    const digit = (c) => 48 <= c && c <= 57;
    const cps = [...name].map((ch) => ch.codePointAt(0));
    const plain = 0 < cps.length && letter(cps[0]) &&
        cps.every((c) => letter(c) || digit(c) || 95 === c);
    if (plain) {
        return 'n_' + name;
    }
    let out = 'nq_';
    for (const c of cps) {
        out += letter(c) || digit(c)
            ? String.fromCodePoint(c) : '_' + lpad(c.toString(16), 2);
    }
    return out;
}
const MERMAID_ESC = {
    34: '#34;', 35: '#35;', 38: '#38;', 60: '#60;', 62: '#62;',
    123: '#123;', 124: '#124;', 125: '#125;',
};
const DOT_ESC = { 34: '\\"', 92: '\\\\' };
function escape(text, table) {
    let out = '';
    for (const ch of text) {
        const rep = table[ch.codePointAt(0)];
        out += undefined === rep ? ch : rep;
    }
    return out;
}
function hasLineBreak(text) {
    return /[\n\r\u2028\u2029]/.test(text);
}
const CH = 8;
const LH = 20;
const PAD = 8;
const SVG_ESC = {
    34: '&quot;', 38: '&amp;', 60: '&lt;', 62: '&gt;',
};
const SVG_STYLE = '<style>' +
    '.av{font-family:ui-monospace,Menlo,Consolas,monospace;font-size:13px}' +
    '.av-t{fill:var(--av-ink,#1f2328)}' +
    '.av-m{fill:var(--av-muted,#6e7781)}' +
    '.av-box{fill:var(--av-bg,#f6f8fa);stroke:var(--av-rule,#8c959f);stroke-width:1}' +
    '.av-cell{fill:var(--av-bg,#f6f8fa);stroke:var(--av-rule-faint,#d0d7de);stroke-width:1}' +
    '.av-direct{fill:var(--av-ink,#1f2328);stroke:var(--av-rule-faint,#d0d7de);stroke-width:1}' +
    '.av-closure{fill:var(--av-closure,#9ec5fe);stroke:var(--av-rule-faint,#d0d7de);stroke-width:1}' +
    '.av-unmirrored{fill:var(--av-warn,#e3b341);stroke:var(--av-rule-faint,#d0d7de);stroke-width:1}' +
    '.av-line{stroke:var(--av-rule,#8c959f);stroke-width:1;fill:none}' +
    '.av-up{stroke:var(--av-alert,#d1242f);stroke-width:1.5;fill:none;stroke-dasharray:4 3}' +
    '.av-dot{fill:var(--av-ink,#1f2328)}' +
    '.av-hole{fill:var(--av-bg,#f6f8fa);stroke:var(--av-rule-faint,#d0d7de);stroke-width:1}' +
    '.av-bar{fill:var(--av-bar,#57606a)}' +
    '</style>';
const svgEsc = (s) => escape(s, SVG_ESC);
// The document: a viewBox the size of the figure, the style, and the
// parts, one per line, so the bytes read as a figure and diff as one.
function svgDoc(w, h, about, parts, style) {
    return [
        `<svg xmlns="http://www.w3.org/2000/svg" class="av" viewBox="0 0 ${w} ${h}" ` +
            `width="${w}" height="${h}" role="img" aria-label="${svgEsc(about)}">`,
        ...('css' === style ? [SVG_STYLE] : []),
        ...parts,
        '</svg>',
    ].join('\n');
}
// A text run at a baseline. `anchor` is SVG's own vocabulary.
function svgText(x, y, cls, text, anchor) {
    return `<text x="${x}" y="${y}" class="${cls}"` +
        (undefined === anchor ? '' : ` text-anchor="${anchor}"`) +
        `>${svgEsc(text)}</text>`;
}
// The relation a figure is over, for its description; a document with
// no edges has none to name.
const over = (relation) => undefined === relation || '' === relation ? '' : ' over ' + relation;
function svgRect(x, y, w, h, cls) {
    return `<rect x="${x}" y="${y}" width="${w}" height="${h}" class="${cls}"/>`;
}
function svgPath(d, cls) {
    return `<path d="${d}" class="${cls}"/>`;
}
const SVG_TIPS = '<defs>' +
    '<marker id="av-arrow" viewBox="0 0 8 8" refX="8" refY="4" ' +
    'markerWidth="8" markerHeight="8" orient="auto">' +
    '<path d="M0 0L8 4L0 8Z" fill="var(--av-alert,#d1242f)"/></marker>' +
    '<marker id="av-tip" viewBox="0 0 8 8" refX="8" refY="4" ' +
    'markerWidth="8" markerHeight="8" orient="auto">' +
    '<path d="M0 0L8 4L0 8Z" fill="var(--av-rule,#8c959f)"/></marker>' +
    '</defs>';
// An edge drawn with its tip; an alerting edge is dashed in the alert
// colour.
function svgArrow(d, alert) {
    return `<path d="${d}" class="${alert ? 'av-up' : 'av-line'}" ` +
        `marker-end="url(#${alert ? 'av-arrow' : 'av-tip'})"/>`;
}
function svgCircle(x, y, r, cls) {
    return `<circle cx="${x}" cy="${y}" r="${r}" class="${cls}"/>`;
}
// THE TRACKS. Spans are placed shortest first, each on the first track
// no span it overlaps holds. A span inside another then holds a track
// nearer than the one around it, so drawn as brackets they never
// cross, and spans that interleave cross exactly once.
function tracksOf(spans) {
    const order = spans.map((_s, i) => i).sort((a, b) => (spans[a][1] - spans[a][0]) - (spans[b][1] - spans[b][0]) || a - b);
    const track = spans.map(() => 0);
    const placed = [];
    for (const i of order) {
        const [lo, hi] = spans[i];
        const held = new Set(placed
            .filter((j) => spans[j][0] <= hi && lo <= spans[j][1])
            .map((j) => track[j]));
        let t = 0;
        while (held.has(t)) {
            t++;
        }
        track[i] = t;
        placed.push(i);
    }
    return track;
}
const ROW = 32;
function arcSvg(nodes, groups, edges, head, about, style) {
    const row = [];
    const bands = [];
    let rows = 0;
    nodes.forEach((_n, i) => {
        const g = groups.find((x) => x.first === i);
        if (undefined !== g) {
            bands.push({ title: g.title, at: rows++, count: g.count });
        }
        row.push(rows++);
    });
    const marks = nodes.some((n) => true === n.initial);
    const x0 = 4 + (marks ? 24 : 0) + (0 < groups.length ? 8 : 0);
    const bw = widest([...nodes.map((n) => n.label),
        ...groups.map((g) => g.title)]) * CH + 12;
    const right = x0 + bw;
    const top = 4 + head.length * LH;
    const cy = (r) => top + r * ROW + 16;
    const tw = widest(edges.map((e) => e.label)) * CH + 16;
    const track = tracksOf(edges.map((e) => row[e.from] < row[e.to]
        ? [row[e.from], row[e.to]] : [row[e.to], row[e.from]]));
    const x = (t) => right + 16 + t * tw;
    let width = 0 === edges.length ? right + 8 : x(Math.max(...track) + 1);
    for (const h of head) {
        width = Math.max(width, 4 + cpLen(h) * CH);
    }
    const parts = head.map((h, i) => svgText(4, 4 + i * LH + 14, 'av-m', h));
    for (const b of bands) {
        parts.push(svgRect(x0 - 8, top + b.at * ROW + 2, bw + 16, (b.count + 1) * ROW - 4, 'av-cell'));
        parts.push(svgText(x0, top + b.at * ROW + 20, 'av-m', b.title));
    }
    nodes.forEach((n, i) => {
        const y = top + row[i] * ROW + 4;
        parts.push(svgRect(x0, y, bw, 24, true === n.ghost ? 'av-hole' : 'av-box'));
        if (true === n.final) {
            parts.push(svgRect(x0 + 3, y + 3, bw - 6, 18, 'av-line'));
        }
        parts.push(svgText(x0 + 6, y + 16, true === n.ghost ? 'av-m' : 'av-t', n.label));
    });
    if (0 < edges.length || marks) {
        parts.push(SVG_TIPS);
    }
    nodes.forEach((n, i) => {
        if (true === n.initial) {
            parts.push(svgCircle(x0 - 20, cy(row[i]), 3, 'av-dot'), svgArrow(`M${x0 - 17} ${cy(row[i])}H${x0}`, false));
        }
    });
    // An edge leaves and enters its boxes on the sides facing each other,
    // so edges meeting at a box share its port rather than crossing.
    edges.forEach((e, i) => {
        const a = row[e.from];
        const b = row[e.to];
        const y1 = cy(a) + (a < b ? 5 : -5);
        const y2 = cy(b) + (a < b ? -5 : 5);
        parts.push(svgArrow(`M${right} ${y1}H${x(track[i])}V${y2}H${right}`, true === e.alert));
    });
    // A label sits between rows, where no edge runs across its track.
    edges.forEach((e, i) => {
        if ('' !== e.label) {
            parts.push(svgText(x(track[i]) + 6, top + (Math.min(row[e.from], row[e.to]) + 1) * ROW + 5, 'av-m', e.label));
        }
    });
    return svgDoc(width + PAD, top + rows * ROW + PAD, about, parts, style);
}
function collapse(triples, relation) {
    const pairs = new Map();
    for (const e of triples) {
        const pair = [e.from, e.to].sort(keyorder_1.cmpCodePoint).join(SEP);
        const group = pairs.get(pair);
        if (undefined === group) {
            pairs.set(pair, [e]);
        }
        else {
            group.push(e);
        }
    }
    const out = [];
    for (const group of pairs.values()) {
        const keys = keysOf(group);
        const named = undefined !== relation && keys.includes(relation);
        const winner = named ? relation : keys[0];
        const label = named ? winner : keys.join('/');
        for (const e of group) {
            if (e.key === winner) {
                out.push({ from: e.from, to: e.to, label });
            }
        }
    }
    // One winner per pair, so (from, to) is unique and orders the set.
    return out.sort((x, y) => (0, keyorder_1.cmpCodePoint)(x.from, y.from) || (0, keyorder_1.cmpCodePoint)(x.to, y.to));
}
function drawTree(all, relation, roots, max, as, style, part) {
    const paint = painter(style);
    const kept = undefined === relation
        ? all : all.filter((e) => e.label === relation);
    if (undefined !== relation && 0 === kept.length && 0 < all.length) {
        const have = [...new Set(all.flatMap((e) => e.label.split('/')))]
            .sort(keyorder_1.cmpCodePoint);
        return { errors: [relationFinding(relation, have)] };
    }
    // The node set is what the drawn relation CONNECTS, and a part's own
    // nodes. A root naming anything else is a typo, and it is refused
    // rather than drawn.
    const nodes = [...new Set([...nodesOf(kept), ...part.members])]
        .sort(keyorder_1.cmpCodePoint);
    if (max < nodes.length) {
        return {
            errors: [rowsFinding(nodes.length, max, '--at, --relation or --root', true)],
        };
    }
    const lab = labelsOf(nodes);
    const label = (n) => undefined === part.ghosts.get(n)
        ? lab.get(n)
        : ghostLabel(lab.get(n), part.ghosts.get(n));
    const kids = new Map(nodes.map((n) => [n, []]));
    for (const e of kept) {
        kids.get(e.from).push({ to: e.to, label: e.label });
    }
    for (const list of kids.values()) {
        list.sort((x, y) => (0, keyorder_1.cmpCodePoint)(label(x.to), label(y.to)));
    }
    const many = 1 < new Set(kept.map((e) => e.label)).size;
    const byLabel = (a, b) => (0, keyorder_1.cmpCodePoint)(label(a), label(b));
    let named;
    if (0 < roots.length) {
        const missing = roots.filter((r) => !kids.has(r));
        if (0 < missing.length) {
            return { errors: missing.map((r) => rootFinding(r, relation, nodes)) };
        }
        named = [...new Set(roots)].sort(byLabel);
    }
    else {
        const depended = new Set(kept.filter((e) => e.to !== e.from).map((e) => e.to));
        named = nodes.filter((n) => !depended.has(n)).sort(byLabel);
    }
    const out = [];
    const rows = [];
    const expanded = new Set();
    const draw = (root) => {
        if (0 < out.length) {
            out.push('');
            rows.push(null);
        }
        out.push(label(root));
        rows.push({ depth: 0, text: label(root), mark: '', parent: rows.length });
        expanded.add(root);
        const chain = new Set([root]);
        const stack = [{ node: root, prefix: '', at: 0, row: rows.length - 1 }];
        while (0 < stack.length) {
            const frame = stack[stack.length - 1];
            const list = kids.get(frame.node);
            if (frame.at >= list.length) {
                chain.delete(frame.node);
                stack.pop();
                continue;
            }
            const edge = list[frame.at++];
            const last = frame.at === list.length;
            const loop = chain.has(edge.to);
            const seen = expanded.has(edge.to);
            const grown = 0 < kids.get(edge.to).length;
            const text = label(edge.to) + (many ? ' (' + edge.label + ')' : '');
            const mark = loop ? ' (cycle)' : (seen && grown ? ' (*)' : '');
            out.push(paint('rule', frame.prefix + (last ? '└── ' : '├── '))
                + text + paint('repeat', mark));
            rows.push({ depth: stack.length, text, mark, parent: frame.row });
            if (loop || seen) {
                continue;
            }
            expanded.add(edge.to);
            chain.add(edge.to);
            stack.push({
                node: edge.to,
                prefix: frame.prefix + (last ? '    ' : '│   '),
                at: 0,
                row: rows.length - 1,
            });
        }
    };
    for (const root of named) {
        draw(root);
    }
    // A part draws every node it holds, after the roots named in it.
    if (0 === roots.length || part.rest) {
        for (const n of nodes) {
            if (!expanded.has(n)) {
                draw(n);
            }
        }
    }
    return {
        text: 'svg' === as
            ? treeSvg(rows, `Dependency tree: ${nodes.length} nodes`, style)
            : out.join('\n'),
    };
}
function treeSvg(rows, about, style) {
    const U = 24;
    const parts = [];
    let width = 0;
    rows.forEach((r, i) => {
        if (null === r) {
            return;
        }
        const y = i * LH;
        const x = r.depth * U + 4;
        if (0 < r.depth) {
            const px = (r.depth - 1) * U + 8;
            parts.push(svgPath(`M${px} ${r.parent * LH + LH}V${y + 10}H${x - 2}`, 'av-line'));
        }
        parts.push('' === r.mark
            ? svgText(x, y + 14, 'av-t', r.text)
            : `<text x="${x}" y="${y + 14}"><tspan class="av-t">${svgEsc(r.text)}` +
                `</tspan><tspan class="av-m">${svgEsc(r.mark)}</tspan></text>`);
        width = Math.max(width, x + cpLen(r.text + r.mark) * CH);
    });
    return svgDoc(width + PAD, rows.length * LH + PAD, about, parts, style);
}
// ---------------------------------------------------------------------
// The document tree
const LATTICE_PARENT = [
    ['string', 'any'],
    ['path', 'any'],
    ['number', 'any'],
    ['integer', 'number'],
    ['float', 'number'],
    ['biginteger', 'number'],
    ['bigdecimal', 'number'],
    ['boolean', 'any'],
    ['null', 'any'],
    ['map', 'any'],
    ['list', 'any'],
    ['constraint', 'any'],
];
const LATTICE_COLS = ['string', 'path', 'integer', 'float', 'biginteger', 'bigdecimal',
    'boolean', 'null', 'map', 'list', 'constraint'];
// The rows, top to bottom. `any` and `nil` are the endpoints and are
// not kinds: no `superior()` answers either, and no entry above names
// them as a parent.
const LATTICE_ROWS = [
    ['any'],
    ['string', 'path', 'number', 'boolean', 'null', 'map', 'list',
        'constraint'],
    ['integer', 'float', 'biginteger', 'bigdecimal'],
    ['nil'],
];
const LATTICE_NODES = ['any', ...LATTICE_PARENT.map(([name]) => name), 'nil'];
// Every node at or above one, itself included.
function latticeAncestors(name) {
    const out = [name];
    for (let at = name; '' !== at;) {
        const row = LATTICE_PARENT.find(([child]) => child === at);
        at = undefined === row ? '' : row[1];
        if ('' !== at) {
            out.push(at);
        }
    }
    return out;
}
function latticeSpan(name) {
    const own = LATTICE_COLS.indexOf(name);
    if (-1 !== own) {
        return [own];
    }
    const under = LATTICE_COLS
        .map((col, i) => latticeAncestors(col).includes(name) ? i : -1)
        .filter((i) => -1 !== i);
    return 0 === under.length ? LATTICE_COLS.map((_, i) => i) : under;
}
function latticeCovers(parent, child) {
    return 'nil' === child
        ? -1 !== LATTICE_COLS.indexOf(parent)
        : LATTICE_PARENT.some(([c, p]) => c === child && p === parent);
}
function latticePoint(v) {
    const node = throughDoc(v);
    if (true === node?.isNil) {
        return 'nil';
    }
    if (true === node?.isTop) {
        return 'any';
    }
    // A field TYPED `constraint` holds a constraint. A residual such as
    // `integer & min(1)` is a region of its kind, not a point, and stays
    // unplaced.
    if (true === node?.isConstraintKind) {
        return 'constraint';
    }
    const name = true === node?.isScalarKind || true === node?.isContainerKind
        ? String(node.canon)
        : true === node?.isScalar ? String(node.superior?.().canon) : '';
    return LATTICE_NODES.includes(name) ? name : undefined;
}
// The document's own values, gathered by lattice node. Containers are
// walked but not placed: a map is not a scalar lattice citizen, and
// counting one at `any` would put every document's root there.
function latticeCensus(root, at) {
    const counts = new Map();
    const unplaced = [];
    const stack = [{ node: root, path: at }];
    while (0 < stack.length) {
        const { node, path } = stack.pop();
        const kids = docKids(node);
        if (0 < kids.length) {
            // A container is a shape, not a point: walk into it and place
            // what it holds.
            for (const key of kids) {
                stack.push({
                    node: throughDoc(throughDoc(node).peg[key]),
                    path: path + '.' + key,
                });
            }
            continue;
        }
        const point = latticePoint(node);
        if (undefined === point) {
            // AN EMPTY CONTAINER IS NEITHER A POINT NOR A SHAPE with
            // anything in it, and is no more unplaced than `{}` is a value:
            // skip it rather than report a loss a reader cannot act on.
            const inner = throughDoc(node);
            if (true !== inner?.isMap && true !== inner?.isList) {
                unplaced.push(path);
            }
            continue;
        }
        const there = counts.get(point) ?? [];
        there.push(path);
        counts.set(point, there);
    }
    for (const paths of counts.values()) {
        paths.sort(keyorder_1.cmpCodePoint);
    }
    unplaced.sort(keyorder_1.cmpCodePoint);
    return { counts, unplaced };
}
function latticeCell(counts, name) {
    const n = (counts.get(name) ?? []).length;
    return 0 === n ? name : `${name} (${n})`;
}
const LATTICE_GUTTER = 3;
function latticeCols(counts) {
    const w = LATTICE_COLS.map((col) => LATTICE_GUTTER + Math.max(...LATTICE_ROWS.flat()
        .filter((name) => {
        const span = latticeSpan(name);
        return 1 === span.length && col === LATTICE_COLS[span[0]];
    })
        .map((name) => latticeCell(counts, name).length)));
    let x = 0;
    const cx = w.map((n) => {
        const c = x + Math.floor(n / 2);
        x += n;
        return c;
    });
    return { cx, width: x };
}
// The centre of a node, from the columns it covers.
function latticeAt(name, cx) {
    const span = latticeSpan(name);
    return Math.round((cx[span[0]] + cx[span[span.length - 1]]) / 2);
}
const LATTICE_GLYPH = {
    '....': '─', '...d': '│', '..u.': '│', '..ud': '│',
    '.r..': '─', '.r.d': '┌', '.ru.': '└', '.rud': '├',
    'l...': '─', 'l..d': '┐', 'l.u.': '┘', 'l.ud': '┤',
    'lr..': '─', 'lr.d': '┬', 'lru.': '┴', 'lrud': '┼',
};
function latticeText(counts, style) {
    const paint = painter(style);
    const { cx, width } = latticeCols(counts);
    const canvas = [];
    const roles = [];
    const put = (y, x, text, role) => {
        while (canvas.length <= y) {
            canvas.push(new Array(width).fill(' '));
            roles.push(new Array(width).fill('label'));
        }
        for (let i = 0; i < text.length; i++) {
            canvas[y][x + i] = text[i];
            roles[y][x + i] = role;
        }
    };
    const cell = (y, name) => {
        const text = latticeCell(counts, name);
        const left = latticeAt(name, cx) - Math.floor(text.length / 2);
        put(y, left, name, 'label');
        put(y, left + name.length, text.slice(name.length), 'muted');
    };
    const stems = (y, at) => {
        for (const name of at) {
            put(y, latticeAt(name, cx), '│', 'rule');
        }
    };
    // The rule that joins one row to the next, plus the lines that pass
    // it by: a kind with nothing under it runs on down the OUTSIDE of the
    // fan, which the column order guarantees is clear of it.
    const rule = (y, up, down, by) => {
        const at = (names) => names.map((n) => latticeAt(n, cx));
        const [u, d] = [at(up), at(down)];
        const lo = Math.min(...u, ...d), hi = Math.max(...u, ...d);
        for (let x = lo; x <= hi; x++) {
            put(y, x, LATTICE_GLYPH[(x > lo ? 'l' : '.') + (x < hi ? 'r' : '.') +
                (u.includes(x) ? 'u' : '.') + (d.includes(x) ? 'd' : '.')], 'rule');
        }
        stems(y, by);
    };
    let open = [];
    let y = 0;
    for (let r = 0; r < LATTICE_ROWS.length; r++) {
        stems(y, open);
        for (const name of LATTICE_ROWS[r]) {
            cell(y, name);
        }
        open = [...open, ...LATTICE_ROWS[r]];
        if (LATTICE_ROWS.length - 1 === r) {
            break;
        }
        const next = LATTICE_ROWS[r + 1];
        const parents = open.filter((n) => next.some((k) => latticeCovers(n, k)));
        const by = open.filter((n) => !parents.includes(n));
        stems(y + 1, open);
        rule(y + 2, parents, next, by);
        open = by;
        y += 3;
    }
    return canvas.map((line, i) => {
        const bare = line.join('').replace(/\s+$/, '');
        let out = '', at = 0;
        while (at < bare.length) {
            let end = at;
            while (end < bare.length && roles[i][end] === roles[i][at]) {
                end++;
            }
            out += paint(roles[i][at], bare.slice(at, end));
            at = end;
        }
        return out;
    }).join('\n');
}
function latticeSvg(counts, at, style) {
    const ROWH = 3 * LH;
    const BOXH = 26;
    const { cx, width } = latticeCols(counts);
    const parts = [];
    const rowOf = new Map();
    LATTICE_ROWS.forEach((row, r) => row.forEach((name) => rowOf.set(name, r)));
    const x = (name) => PAD + latticeAt(name, cx) * CH;
    const y = (name) => PAD + BOXH / 2 + rowOf.get(name) * ROWH;
    const edges = [...LATTICE_PARENT,
        ...LATTICE_COLS.map((col) => ['nil', col])];
    for (const [child, parent] of edges) {
        const y2 = y(child) - BOXH / 2;
        parts.push(svgPath(`M${x(parent)} ${y(parent) + BOXH / 2}` +
            `V${y2 - (ROWH - BOXH) / 2}H${x(child)}V${y2}`, 'av-line'));
    }
    for (const name of LATTICE_ROWS.flat()) {
        const text = latticeCell(counts, name);
        const w = (text.length + 2) * CH;
        parts.push(svgRect(x(name) - w / 2, y(name) - BOXH / 2, w, BOXH, name === text ? 'av-cell' : 'av-box'));
        parts.push(`<text x="${x(name)}" y="${y(name) + 5}" text-anchor="middle">` +
            `<tspan class="av-t">${svgEsc(name)}</tspan>` +
            `<tspan class="av-m">${svgEsc(text.slice(name.length))}</tspan></text>`);
    }
    const placed = [...counts.values()].reduce((n, p) => n + p.length, 0);
    return svgDoc(width * CH + 2 * PAD, 2 * PAD + BOXH + (LATTICE_ROWS.length - 1) * ROWH, `Value lattice at ${at}: ${placed} value(s) placed`, parts, style);
}
const LATTICE_LINES = 3 * LATTICE_ROWS.length - 2;
function drawLattice(root, o, max, loss) {
    const at = o.at ?? '$';
    const anchor = viewAnchor(root, at);
    if (null == anchor) {
        // The same code and the same sentence `get` answers with, for the
        // same question.
        return {
            errors: [finding('no_path', 'reference', at, `The path ${at} names nothing in this document.`)],
        };
    }
    if (max < LATTICE_LINES) {
        return {
            errors: [finding('view_rows_exceeded', 'budget', '$', `The figure has ${LATTICE_LINES} rows, above --max-rows ${max}; ` +
                    'the value lattice is fixed, so raise the limit.', `rows: ${LATTICE_LINES}, max: ${max}`)],
        };
    }
    const { counts, unplaced } = latticeCensus(anchor, at);
    if (0 < unplaced.length) {
        // NOT A LOSS OF DETAIL BUT A LOSS OF PLACE: these values are real,
        // and the figure cannot say where they are because they are not
        // anywhere single. Named, not merely counted -- a reader who sees
        // `2` wants to know which two.
        loss.push({
            code: 'lattice_unplaced', count: unplaced.length, detail: unplaced,
        });
    }
    return {
        text: 'svg' === o.as
            ? latticeSvg(counts, at, o.style) : latticeText(counts, o.style),
    };
}
const DEFAULT_DOC_DEPTH = 3;
// A node's own children, as the anchor walk sees them: map keys sorted
// by code point, list indices in order, and nothing for a leaf.
function docKids(v) {
    const node = throughDoc(v);
    if (true === node?.isMap) {
        return Object.keys(node.peg)
            .filter((k) => !k.startsWith('%')).sort(keyorder_1.cmpCodePoint);
    }
    if (true === node?.isList) {
        return Object.keys(node.peg).filter((k) => /^[0-9]+$/.test(k));
    }
    return [];
}
// A preference wraps its value without being a level of its own, and
// `anchorAt` already steps through a sizing residue; this is the same
// unwrapping, for the shape walk.
function throughDoc(v) {
    // Every caller reaches this with a Val the anchor walk handed over,
    // so the node is never absent and the optional chain that would say
    // otherwise is an arm no test can take.
    const node = (0, vet_1.throughResidue)(v);
    return true === node.isPref ? throughDoc(node.peg) : node;
}
// What a leaf IS, in one short word: its canon, which for a constraint
// is the constraint and for a scalar its value. Long canons are cut,
// since the figure is the shape and not the data.
function docLeaf(v) {
    const canon = throughDoc(v).canon;
    return 32 < cpLen(canon) ? cpCut(canon, 29) + '...' : canon;
}
// A part of a divided document is anchored below `at` by its chain of
// keys, walked as keys rather than re-read as a path, and keeps `only`
// of that anchor's children.
function drawDoc(root, o, max, loss) {
    const paint = painter(o.style);
    const base = o.at ?? '$';
    let anchor = viewAnchor(root, base);
    if (null == anchor) {
        return {
            // The same code and the same sentence `get` answers with: the
            // question is identical, so a caller that already handles one
            // handles the other.
            errors: [finding('no_path', 'reference', base, `The path ${base} names nothing in this document.`)],
        };
    }
    const chain = o.chain ?? [];
    for (const key of chain) {
        anchor = throughDoc(throughDoc(anchor).peg[key]);
    }
    const at = [base, ...chain].join('.');
    const depth = o.depth || DEFAULT_DOC_DEPTH;
    const out = [];
    const rows = [];
    let elided = 0;
    out.push(at);
    rows.push({ depth: 0, text: at, mark: '', parent: 0 });
    const top = docKids(anchor)
        .filter((k) => undefined === o.only || o.only.includes(k));
    const stack = [
        { node: anchor, kids: top, at: 0, prefix: '', row: 0 },
    ];
    while (0 < stack.length) {
        const frame = stack[stack.length - 1];
        if (frame.at >= frame.kids.length) {
            stack.pop();
            continue;
        }
        const key = frame.kids[frame.at++];
        const last = frame.at === frame.kids.length;
        const child = throughDoc(throughDoc(frame.node).peg[key]);
        const kids = docKids(child);
        const under = stack.length < depth;
        const mark = 0 === kids.length ? ' ' + docLeaf(child)
            : under ? '' : ` (${kids.length})`;
        if (0 < kids.length && !under) {
            elided += kids.length;
        }
        out.push(paint('rule', frame.prefix + (last ? '└── ' : '├── ')) + key +
            paint('muted', mark));
        rows.push({ depth: stack.length, text: key, mark, parent: frame.row });
        if (max < rows.length) {
            return {
                errors: [rowsFinding(rows.length, max, '--at or --depth', true)],
            };
        }
        if (0 < kids.length && under) {
            stack.push({
                node: child, kids, at: 0,
                prefix: frame.prefix + (last ? '    ' : '│   '),
                row: rows.length - 1,
            });
        }
    }
    if (0 < elided) {
        loss.push({ code: 'depth_elided', count: elided });
    }
    return {
        text: 'svg' === o.as
            ? treeSvg(rows, `Document tree at ${at}: ${rows.length - 1} keys to depth ${depth}`, o.style)
            : out.join('\n'),
    };
}
// ---------------------------------------------------------------------
// The matrix (Ghoniem et al. 2004; Sangal et al. 2005)
function partition(nodes, succ, reach, label, loss) {
    const order = nodes.slice().sort((a, b) => (0, keyorder_1.cmpCodePoint)(label(a), label(b)));
    const placed = new Set();
    const out = [];
    const blocks = [];
    while (out.length < order.length) {
        const ready = order.filter((n) => !placed.has(n) &&
            succ.get(n).every((s) => s === n || placed.has(s)));
        if (0 < ready.length) {
            for (const n of ready) {
                placed.add(n);
                out.push(n);
            }
            continue;
        }
        const least = order.find((n) => !placed.has(n));
        const scc = order.filter((n) => !placed.has(n) && (n === least ||
            (reach.get(least).has(n) &&
                reach.get(n).has(least))));
        blocks.push(scc.map(label).join(' '));
        placed.add(least);
        out.push(least);
    }
    if (0 < blocks.length) {
        loss.push({ code: 'cycle_block', count: blocks.length, detail: blocks });
    }
    return out;
}
function pickRelation(relation, keys) {
    if (undefined !== relation) {
        return keys.includes(relation) || 0 === keys.length
            ? { relation } : { error: relationFinding(relation, keys) };
    }
    if (1 < keys.length) {
        return {
            error: finding('view_relation_ambiguous', 'reference', '$', 'The document has several relations with edges; ' +
                'name one with --relation.', 'relations with edges: ' + keys.join(', ')),
        };
    }
    // No edges at all: no relation, and the empty name says so, as it
    // does in the Go port.
    return { relation: keys[0] ?? '' };
}
function drawMatrix(triples, decls, o, max, loss) {
    const paint = painter(o.style);
    // A part is drawn over the relation its whole figure picked.
    const picked = o.picked ? { relation: o.relation }
        : pickRelation(o.relation, keysOf(triples));
    if (undefined !== picked.error) {
        return { errors: [picked.error] };
    }
    const relation = picked.relation;
    const rel = triples.filter((e) => e.key === relation);
    const nodes = [...new Set([...nodesOf(rel), ...o.members])]
        .sort(keyorder_1.cmpCodePoint);
    if (max < nodes.length) {
        return { errors: [rowsFinding(nodes.length, max, '--at or --relation', true)] };
    }
    const lab = labelsOf(nodes);
    const ghosts = o.ghosts;
    const label = (n) => undefined === ghosts.get(n)
        ? lab.get(n)
        : ghostLabel(lab.get(n), ghosts.get(n));
    const succ = new Map(nodes.map((n) => [n, []]));
    const direct = new Set();
    for (const e of rel) {
        succ.get(e.from).push(e.to);
        direct.add(e.from + SEP + e.to);
    }
    const reach = reachOf(nodes, succ);
    // The `unmirrored` mark: an edge under a predicate that declares
    // `inverse(n)` whose mirror is absent from the full edge set. The
    // matrix shows in one glyph what `aontu relations` reports as
    // `relation_inverse_missing`, and both read one edge set.
    const inverses = [...(decls.get(relation)?.inverses ?? [])];
    const mirrored = (from, to) => 0 === inverses.length || triples.some((e) => e.from === to && e.to === from && inverses.includes(e.key));
    const order = 'partition' === o.order
        ? partition(nodes, succ, reach, label, loss)
        : nodes.slice().sort((a, b) => (0, keyorder_1.cmpCodePoint)(label(a), label(b)));
    const idx = order.map((_, i) => String(i + 1));
    const iw = widest(idx);
    const w = widest(order.map(label));
    const lines = [];
    // The index header, one line per digit when the count needs more
    // than one: the digits stack, most significant line first, so every
    // column stays one character wide.
    for (let d = 0; d < iw; d++) {
        lines.push(' '.repeat(w + 1 + iw + 1) +
            paint('muted', idx.map((s) => lpad(s, iw)[d]).join(' ')));
    }
    let above = 0;
    const grid = [];
    order.forEach((r, ri) => {
        const cells = order.map((c, ci) => {
            const isDirect = direct.has(r + SEP + c);
            if (isDirect && ci > ri) {
                above++;
            }
            // A SELF-DEPENDENCY is drawn on the diagonal rather than hidden
            // by it: it is the shortest cycle a model can have, and exactly
            // the fact a dependency matrix is read for.
            return isDirect ? (mirrored(r, c) ? 'X' : '!')
                : ri === ci ? '\\'
                    : o.closure && reach.get(r).has(c) ? '+' : '.';
        });
        grid.push(cells);
        lines.push(pad(label(r), w) + ' ' + paint('muted', lpad(idx[ri], iw)) + ' ' +
            cells.map((g) => paint(CELL_ROLE[g], g)).join(' '));
    });
    const footer = `# above-diagonal direct cells: ${above}`;
    lines.push(paint('muted', footer));
    if ('svg' === o.as) {
        return {
            text: matrixSvg(order.map(label), idx, grid, footer, `Dependency matrix${over(relation)}: ${order.length} rows, ` +
                `${above} direct cells above the diagonal`, o.style),
        };
    }
    return { text: lines.join('\n') };
}
// The matrix as SVG: the same glyph grid as cells, each a square whose
// class is its state, the diagonal drawn as a line through its cell.
const CELL_CLASS = {
    X: 'av-direct', '!': 'av-unmirrored', '+': 'av-closure',
    '.': 'av-cell', '\\': 'av-cell',
};
const CELL_ROLE = {
    X: 'direct', '!': 'unmirrored', '+': 'closure',
    '.': 'muted', '\\': 'rule',
};
function matrixSvg(labels, idx, grid, footer, about, style) {
    const S = 20;
    const w = widest(labels);
    const iw = widest(idx);
    const gutter = w * CH + 8 + iw * CH + 8;
    const y0 = LH + 4;
    const parts = [];
    idx.forEach((s, c) => {
        parts.push(svgText(gutter + c * S + 10, 14, 'av-m', s, 'middle'));
    });
    labels.forEach((l, r) => {
        const y = y0 + r * S;
        parts.push(svgText(4, y + 14, 'av-t', l));
        parts.push(svgText(gutter - 8, y + 14, 'av-m', idx[r], 'end'));
        grid[r].forEach((g, c) => {
            const x = gutter + c * S;
            parts.push(svgRect(x, y, S, S, CELL_CLASS[g]));
            if ('\\' === g) {
                parts.push(svgPath(`M${x} ${y}L${x + S} ${y + S}`, 'av-line'));
            }
        });
    });
    const n = labels.length;
    parts.push(svgText(4, y0 + n * S + 16, 'av-m', footer));
    const width = Math.max(gutter + n * S, 4 + footer.length * CH) + PAD;
    return svgDoc(width, y0 + n * S + LH + PAD, about, parts, style);
}
// Each reading of a path, as generation writes it: one through a default, one for each arm where none is preferred.
function readings(node, parts) {
    node = (0, vet_1.throughResidue)(node);
    if (true === node.isPref) {
        return readings(node.peg, parts);
    }
    if (true === node.isDisjunct) {
        return (0, graph_1.picked)(node.peg).flatMap((arm) => readings(arm, parts));
    }
    if (0 === parts.length) {
        return [node];
    }
    const next = (0, vet_1.anchorParts)(node, parts.slice(0, 1));
    return undefined === next ? [undefined] : readings(next, parts.slice(1));
}
// A place an option names, through a default and through the arms that hold it alike (ruling 151).
function viewAnchor(root, at) {
    const got = heldAt(root, (0, query_1.pathParts)(at));
    return 0 < got.length && got.every((v) => v.canon === got[0].canon) ?
        got[0] : undefined;
}
// Every arm that holds the place counts, however deep its choice nests.
function heldAt(node, parts) {
    if (0 === parts.length) {
        return [node];
    }
    const n = (0, vet_1.throughResidue)(node);
    if (true === n.isPref) {
        return heldAt(n.peg, parts);
    }
    if (true === n.isDisjunct) {
        return (0, graph_1.picked)(n.peg).flatMap((arm) => heldAt(arm, parts));
    }
    const next = (0, vet_1.anchorParts)(n, parts.slice(0, 1));
    return undefined === next ? [] : heldAt(next, parts.slice(1));
}
// The value every reading of a path holds, and none where they differ.
function fieldAt(root, at) {
    const got = readings(root, (0, query_1.pathParts)(at));
    return got.every((v) => undefined !== v && v.canon === got[0].canon)
        ? got[0] : undefined;
}
// A node's field, as label text: the value of a scalar leaf at
// `path.field`, taken as its canon for anything but a string. A value
// the document leaves open is `unresolved_field` rather than an error,
// and so is an address the constraint it holds refuses.
function fieldOf(root, path, field) {
    const v = fieldAt(root, path + '.' + field);
    if (undefined === v || undefined !== v.heldBy?.refusalOf(v)) {
        return undefined;
    }
    if ('string' === typeof v.peg) {
        return v.peg;
    }
    return true === v.isScalar ? v.canon : undefined;
}
function unresolvedLoss(unresolved, loss) {
    const detail = [...new Set(unresolved)].sort(keyorder_1.cmpCodePoint);
    if (0 < detail.length) {
        loss.push({ code: 'unresolved_field', count: detail.length, detail });
    }
}
// Every code point outside `keep` is `_`, its hex and `_` again, so the
// spelling is injective: `_` itself is never kept.
function spell(name, keep) {
    let out = '';
    for (const ch of name) {
        out += keep.test(ch) ? ch : `_${ch.codePointAt(0).toString(16)}_`;
    }
    return out;
}
function ghostLabel(label, where) {
    return '' === where ? label + ' (outside)' : `${label} (in ${where})`;
}
// The drawn nodes: what the edges connect and the members asked for.
function graphPaths(edges, members) {
    return [...new Set([...nodesOf(edges), ...members])].sort(keyorder_1.cmpCodePoint);
}
function graphNodes(paths, root, o, ghosts, unresolved) {
    const lab = labelsOf(paths);
    const nodes = paths.map((p) => {
        const short = lab.get(p);
        const where = ghosts.get(p);
        const node = { path: p, label: short, id: ident(short) };
        if (undefined !== o.groupBy) {
            const g = fieldOf(root, p, o.groupBy);
            if (undefined === g) {
                unresolved.push(p + '.' + o.groupBy);
            }
            else {
                node.group = g;
            }
        }
        if (undefined !== o.label) {
            const l = fieldOf(root, p, o.label);
            if (undefined === l) {
                unresolved.push(p + '.' + o.label);
            }
            else {
                node.label = l;
            }
        }
        if (undefined !== where) {
            node.ghost = true;
            node.id = 'x' + node.id;
            node.label = ghostLabel(node.label, where);
        }
        return node;
    });
    for (const n of nodes) {
        if (hasLineBreak(n.label) || hasLineBreak(n.group ?? '')) {
            return { error: lineBreakFinding(n.path) };
        }
    }
    return { nodes };
}
// A group's title: its name, and with `counts` its member count, and
// with `countBy` its members counted by that field's value. A ghost is
// not a member.
function groupTitle(name, members, root, o, unresolved) {
    const real = members.filter((n) => true !== n.ghost);
    if (undefined !== o.countBy) {
        const by = new Map();
        for (const n of real) {
            const v = fieldOf(root, n.path, o.countBy);
            if (undefined === v) {
                unresolved.push(n.path + '.' + o.countBy);
            }
            by.set(v ?? '-', (by.get(v ?? '-') ?? 0) + 1);
        }
        const parts = [...by.keys()].sort(keyorder_1.cmpCodePoint)
            .map((k) => `${k} ${by.get(k)}`);
        return 0 === parts.length ? `${name} (0)`
            : `${name} (${real.length}: ${parts.join(', ')})`;
    }
    return true === o.counts ? `${name} (${real.length})` : name;
}
function emitGraph(as, e) {
    const out = [];
    if ('mermaid' === as) {
        const esc = (s) => escape(s, MERMAID_ESC);
        out.push('flowchart LR');
        for (const g of e.groups) {
            out.push(`  subgraph ${g.id}["${esc(g.title)}"]`);
            for (const n of g.nodes) {
                out.push(`    ${n.id}["${esc(n.label)}"]`);
            }
            out.push('  end');
        }
        for (const n of e.loose) {
            out.push(`  ${n.id}["${esc(n.label)}"]`);
        }
        for (const d of e.edges) {
            out.push(`  ${d.from} -->|"${esc(d.label)}"| ${d.to}`);
        }
    }
    else if ('dot' === as) {
        const esc = (s) => escape(s, DOT_ESC);
        out.push('digraph G {', '  rankdir=LR;', '  node [shape=box];');
        for (const g of e.groups) {
            out.push(`  subgraph cluster_${g.id} {`, `    label="${esc(g.title)}";`);
            for (const n of g.nodes) {
                out.push(`    ${n.id} [label="${esc(n.label)}"];`);
            }
            out.push('  }');
        }
        for (const n of e.loose) {
            out.push(`  ${n.id} [label="${esc(n.label)}"];`);
        }
        for (const d of e.edges) {
            out.push(`  ${d.from} -> ${d.to} [label="${esc(d.label)}"];`);
        }
        out.push('}');
    }
    else {
        const esc = (s) => escape(s, MERMAID_ESC);
        out.push('erDiagram');
        if (undefined !== e.columns) {
            const cols = e.columns;
            for (const n of [...e.groups.flatMap((g) => g.nodes), ...e.loose]) {
                const attrs = cols.get(n.id);
                if (undefined === attrs) {
                    out.push(`  ${n.id}["${esc(n.label)}"]`);
                }
                else {
                    out.push(`  ${n.id}["${esc(n.label)}"] {`, ...attrs.map((a) => '    ' + a), '  }');
                }
            }
        }
        for (const d of e.edges) {
            out.push(`  ${d.from} }o--o{ ${d.to} : "${esc(d.label)}"`);
        }
    }
    return out.join('\n');
}
const ATTR_NAME = /^[A-Za-z_][A-Za-z0-9_-]*$/;
// One ER attribute line per column, typed by the lattice: the value's
// own point, else the kind its canon starts with, else `any` and the
// column is counted as unplaced.
function erColumns(root, node, field, unplaced) {
    const at = node.path + '.' + field;
    const holder = fieldAt(root, at);
    if (true !== holder?.isMap) {
        return undefined;
    }
    const esc = (s) => escape(s, MERMAID_ESC);
    return docKids(holder).map((key) => {
        const v = throughDoc(holder.peg[key]);
        const canon = v.canon;
        const head = (/^[a-z]+/.exec(canon) ?? [''])[0];
        const fk = 'string' === typeof v.link;
        const type = true === v.isMap ? 'map'
            : true === v.isList ? 'list'
                : latticePoint(v) ?? (LATTICE_NODES.includes(head) ? head : 'any');
        if ('any' === type && true !== v.isTop) {
            unplaced.push(at + '.' + key);
        }
        const name = ATTR_NAME.test(key) && !key.startsWith('q_')
            ? key : 'q_' + spell(key, /[A-Za-z0-9]/);
        const note = name !== key ? key
            : fk || type === canon || true === v.isMap || true === v.isList
                ? '' : 32 < cpLen(canon) ? cpCut(canon, 29) + '...' : canon;
        return `${type} ${name}` + (fk ? ' FK' : '') +
            ('' === note ? '' : ` "${esc(note)}"`);
    });
}
function drawGraph(triples, decls, root, o, max, loss) {
    const keys = keysOf(triples);
    for (const r of o.relations) {
        if (!keys.includes(r)) {
            return { errors: [relationFinding(r, keys)] };
        }
    }
    const kept = 0 === o.relations.length
        ? triples : triples.filter((e) => o.relations.includes(e.key));
    // INVERSE SUPPRESSION: a hand-maintained mirror under a declared
    // `inverse(n)` is one fact drawn twice, so the mirror half is not
    // drawn and the count is reported. The declaring direction wins.
    const declared = (key, mirror) => true === decls.get(key)?.inverses.has(mirror);
    const edges = [];
    let suppressed = 0;
    for (const e of kept) {
        const mirror = kept.some((m) => m.from === e.to && m.to === e.from && declared(m.key, e.key));
        if (mirror) {
            suppressed++;
        }
        else {
            edges.push(e);
        }
    }
    if (0 < suppressed) {
        loss.push({ code: 'inverse_suppressed', count: suppressed });
    }
    const paths = graphPaths(edges, o.members);
    if (max < paths.length) {
        return { errors: [rowsFinding(paths.length, max, '--at or --relation', true)] };
    }
    // `--group-by` and `--label` read a field of each node; a node
    // without a value there is counted, and drawn ungrouped or under
    // its path.
    const unresolved = [];
    const built = graphNodes(paths, root, o, o.ghosts, unresolved);
    if (undefined !== built.error) {
        return { errors: [built.error] };
    }
    const nodes = built.nodes;
    // A ghost lives in another part, so no group of this one holds it.
    for (const n of nodes.filter((n) => true === n.ghost)) {
        delete n.group;
    }
    // Groups in label order, ids ordinal; nodes within a group, and the
    // ungrouped after them, in label order. That order is the emitted
    // order, and the crossing count is a property of it.
    const names = [...new Set(nodes.filter((n) => undefined !== n.group)
            .map((n) => n.group))].sort(keyorder_1.cmpCodePoint);
    const byLabel = (a, b) => (0, keyorder_1.cmpCodePoint)(a.label, b.label) || (0, keyorder_1.cmpCodePoint)(a.path, b.path);
    const groups = names.map((g, gi) => {
        const members = nodes.filter((n) => n.group === g).sort(byLabel);
        return {
            id: `g${gi}`,
            title: groupTitle(g, members, root, { counts: o.counts || o.collapse, countBy: o.countBy }, unresolved),
            nodes: members,
        };
    });
    const broken = groups.find((g) => hasLineBreak(g.title));
    if (undefined !== broken) {
        return { errors: [lineBreakFinding(broken.nodes[0].path)] };
    }
    const loose = nodes.filter((n) => undefined === n.group).sort(byLabel);
    const emitted = [...groups.flatMap((g) => g.nodes), ...loose];
    const byPath = new Map(nodes.map((n) => [n.path, n]));
    const node = (p) => byPath.get(p);
    if (true === o.collapse) {
        unresolvedLoss(unresolved, loss);
        return collapseGraph(groups, loose, edges, node, o.as, o.style, loss);
    }
    const at = new Map(emitted.map((n, i) => [n.path, i]));
    const drawn = edges.slice().sort((a, b) => (0, keyorder_1.cmpCodePoint)(node(a.from).label, node(b.from).label)
        || (0, keyorder_1.cmpCodePoint)(node(a.to).label, node(b.to).label)
        || (0, keyorder_1.cmpCodePoint)(a.key, b.key));
    let crossings = 0;
    const span = (e) => {
        const a = at.get(e.from);
        const b = at.get(e.to);
        return a < b ? [a, b] : [b, a];
    };
    for (let i = 0; i < drawn.length; i++) {
        for (let j = i + 1; j < drawn.length; j++) {
            const [a1, b1] = span(drawn[i]);
            const [a2, b2] = span(drawn[j]);
            if ((a1 < a2 && a2 < b1 && b1 < b2) || (a2 < a1 && a1 < b2 && b2 < b1)) {
                crossings++;
            }
        }
    }
    if (0 < crossings) {
        loss.push({ code: 'crossings', count: crossings });
    }
    let columns;
    if ('er' === o.as && undefined !== o.columns) {
        columns = new Map();
        const unplaced = [];
        for (const n of emitted.filter((n) => true !== n.ghost)) {
            const attrs = erColumns(root, n, o.columns, unplaced);
            if (undefined === attrs) {
                unresolved.push(n.path + '.' + o.columns);
            }
            else {
                columns.set(n.id, attrs);
            }
        }
        if (0 < unplaced.length) {
            loss.push({ code: 'column_unplaced', count: unplaced.length, detail: unplaced });
        }
    }
    unresolvedLoss(unresolved, loss);
    if ('svg' === o.as) {
        const bands = groups.map((g) => ({
            title: g.title, first: emitted.indexOf(g.nodes[0]), count: g.nodes.length,
        }));
        return {
            text: arcSvg(emitted.map((n) => ({ label: n.label, ghost: n.ghost })), bands, drawn.map((e) => ({
                from: at.get(e.from), to: at.get(e.to),
                label: e.key,
            })), [], `Node-link graph: ${emitted.length} nodes, ` +
                `${drawn.length} edges`, o.style),
        };
    }
    return {
        text: emitGraph(o.as, {
            groups, loose, columns,
            edges: drawn.map((e) => ({
                from: node(e.from).id, to: node(e.to).id, label: e.key,
            })),
        }),
    };
}
// THE SURFACE MAP: one node per group, titled with its count, and one
// edge per (group, relation, group) labelled with how many edges it
// stands for. An edge inside one group is not drawn, and is counted.
function collapseGraph(groups, loose, edges, node, as, style, loss) {
    const home = new Map();
    for (const g of groups) {
        for (const n of g.nodes) {
            home.set(n.path, { id: g.id, label: g.title });
        }
    }
    const of = (p) => home.get(p) ?? { id: node(p).id, label: node(p).label };
    const tally = new Map();
    let internal = 0;
    for (const e of edges) {
        const a = of(e.from);
        const b = of(e.to);
        if (a.id === b.id && home.has(e.from)) {
            internal++;
            continue;
        }
        const k = a.id + SEP + e.key + SEP + b.id;
        const t = tally.get(k);
        if (undefined === t) {
            tally.set(k, {
                from: a.id, to: b.id, key: e.key, n: 1,
                order: a.label + SEP + b.label + SEP + e.key,
            });
        }
        else {
            t.n++;
        }
    }
    if (0 < internal) {
        loss.push({ code: 'edges_internal', count: internal });
    }
    const shown = [
        ...groups.map((g) => ({ path: g.id, id: g.id, label: g.title })),
        ...loose,
    ];
    const drawn = [...tally.values()]
        .sort((x, y) => (0, keyorder_1.cmpCodePoint)(x.order, y.order))
        .map((t) => ({ from: t.from, to: t.to, label: `${t.key} (${t.n})` }));
    if ('svg' === as) {
        const at = new Map(shown.map((n, i) => [n.id, i]));
        return {
            text: arcSvg(shown.map((n) => ({ label: n.label, ghost: n.ghost })), [], drawn.map((d) => ({
                from: at.get(d.from), to: at.get(d.to),
                label: d.label,
            })), [], `Surface map: ${shown.length} nodes, ${drawn.length} edges`, style),
        };
    }
    return {
        text: emitGraph(as, {
            groups: [], loose: shown,
            columns: 'er' === as ? new Map() : undefined, edges: drawn,
        }),
    };
}
function drawLayer(triples, root, o, max, loss) {
    if (undefined === o.groupBy) {
        return {
            errors: [finding('view_group_required', 'reference', '$', 'The layer diagram needs the field that names each node\'s layer; ' +
                    'name it with --group-by.')],
        };
    }
    const picked = pickRelation(o.relation, keysOf(triples));
    if (undefined !== picked.error) {
        return { errors: [picked.error] };
    }
    const relation = picked.relation;
    const rel = triples.filter((e) => e.key === relation);
    const paths = [...new Set([...nodesOf(rel), ...o.members])]
        .sort(keyorder_1.cmpCodePoint);
    if (max < paths.length) {
        return { errors: [rowsFinding(paths.length, max, '--at or --relation', true)] };
    }
    const lab = labelsOf(paths);
    const ghosts = o.ghosts;
    // A node whose layer field is unresolved is counted and drawn in a
    // band of its own at the bottom, named `-`.
    const unresolved = [];
    const nodes = paths.map((p) => {
        const short = lab.get(p);
        const g = fieldOf(root, p, o.groupBy);
        if (undefined === g) {
            unresolved.push(p + '.' + o.groupBy);
        }
        const where = ghosts.get(p);
        return undefined === where
            ? { path: p, label: short, id: ident(short), group: g ?? '-' }
            : {
                path: p, label: ghostLabel(short, where), id: 'x' + ident(short),
                group: g ?? '-', ghost: true,
            };
    });
    for (const n of nodes) {
        if (hasLineBreak(n.group)) {
            return { errors: [lineBreakFinding(n.path)] };
        }
    }
    const byPath = new Map(nodes.map((n) => [n.path, n]));
    const node = (p) => byPath.get(p);
    // The layer-level graph, and its partition order: leaves first, so
    // the band nothing depends on is placed LAST and drawn at the top.
    const names = [...new Set(nodes.map((n) => n.group))]
        .filter((g) => '-' !== g).sort(keyorder_1.cmpCodePoint);
    const succ = new Map(names.map((g) => [g, []]));
    for (const e of rel) {
        const from = node(e.from).group;
        const to = node(e.to).group;
        if (from !== to && '-' !== from && '-' !== to
            && !o.layers.includes(from) && !o.layers.includes(to)) {
            succ.get(from).push(to);
        }
    }
    // Named bands first, in the order given; the rest derived, and the
    // unresolved band last.
    const given = o.layers.filter((g) => names.includes(g));
    const rest = names.filter((g) => !given.includes(g));
    const same = (g) => g;
    const order = given.concat(partition(rest, succ, reachOf(rest, succ), same, loss).reverse());
    if (nodes.some((n) => '-' === n.group)) {
        order.push('-');
    }
    // Labels are unique in a drawing, so they order a band on their own.
    const bands = order.map((name) => {
        const members = nodes.filter((n) => n.group === name).sort((a, b) => (0, keyorder_1.cmpCodePoint)(a.label, b.label));
        return { name: groupTitle(name, members, root, o, unresolved), nodes: members };
    });
    const broken = bands.find((b) => hasLineBreak(b.name));
    if (undefined !== broken) {
        return { errors: [lineBreakFinding(broken.nodes[0].path)] };
    }
    unresolvedLoss(unresolved, loss);
    const level = new Map(order.map((g, i) => [g, i]));
    // Every edge is downward, sideways or upward by the bands it joins.
    const drawn = rel.slice().sort((a, b) => (0, keyorder_1.cmpCodePoint)(node(a.from).label, node(b.from).label)
        || (0, keyorder_1.cmpCodePoint)(node(a.to).label, node(b.to).label));
    let down = 0;
    let side = 0;
    const classed = drawn.map((e) => {
        const fi = level.get(node(e.from).group);
        const ti = level.get(node(e.to).group);
        if (fi < ti) {
            down++;
            return { edge: e, way: 'downward' };
        }
        if (fi === ti) {
            side++;
            return { edge: e, way: 'sideways' };
        }
        return { edge: e, way: 'upward' };
    });
    const upward = classed.filter((c) => 'upward' === c.way).length;
    // WHICH EDGES ARE SHOWN. Mermaid lays edges out itself and drew every
    // one before this option existed; the fixed grids drew the upward
    // ones, which are the violations the bands cannot show on their own.
    const edges = o.edges ?? ('mermaid' === o.as ? 'all' : 'upward');
    const shown = 'all' === edges ? classed
        : 'none' === edges ? []
            : classed.filter((c) => 'upward' === c.way);
    // A document with no edges has no relation to count under; the
    // footer names the absence as the panels do.
    const footer = [`# ${'' === relation ? '-' : relation}: ${down} downward, ` +
            `${side} sideways, ${upward} upward`];
    for (const c of shown) {
        footer.push(`# ${c.way}: ${node(c.edge.from).label} -> ` +
            `${node(c.edge.to).label}`);
    }
    const out = [];
    if ('svg' === o.as) {
        const drew = 'all' === edges
            ? `${shown.length} edges drawn, ${upward} of them upward`
            : 'none' === edges
                ? `${upward} upward edges, none drawn`
                : `${upward} upward edges`;
        return {
            text: layerSvg(bands, shown, footer, `Architecture layers${over(relation)}: ${bands.length} bands, ${drew}`, o.style),
        };
    }
    if ('text' === o.as) {
        const paint = painter(o.style);
        const w = widest(bands.map((b) => b.name));
        const rows = bands.map((b) => paint('muted', pad(b.name, w)) + '  ' +
            b.nodes.map((n) => n.label).join('  '));
        const inner = widest(bands.map((b) => pad(b.name, w) + '  ' + b.nodes.map((n) => n.label).join('  ')));
        const rule = paint('rule', '+' + '-'.repeat(inner + 2) + '+');
        out.push(rule);
        rows.forEach((row, i) => {
            // The row was padded from its UNPAINTED width, which the band
            // name's escapes do not change; `pad` would count them, so the
            // padding is computed here and appended.
            const bare = pad(bands[i].name, w) + '  ' +
                bands[i].nodes.map((n) => n.label).join('  ');
            out.push(paint('rule', '|') + ' ' + row +
                ' '.repeat(inner - cpLen(bare)) + ' ' + paint('rule', '|'), rule);
        });
        // The first footer line counts; the rest name one edge each, and
        // an upward edge is the violation the bands cannot show.
        out.push(paint('muted', footer[0]));
        footer.slice(1).forEach((f, i) => {
            out.push(paint('upward' === shown[i].way ? 'upward' : 'muted', f));
        });
    }
    else {
        const esc = (s) => escape(s, MERMAID_ESC);
        out.push('flowchart TB');
        bands.forEach((b, i) => {
            out.push(`  subgraph g${i}["${esc(b.name)}"]`, '    direction LR');
            for (const n of b.nodes) {
                out.push(`    ${n.id}["${esc(n.label)}"]`);
            }
            out.push('  end');
        });
        for (const c of shown) {
            out.push('upward' === c.way
                ? `  ${node(c.edge.from).id} -.->|"upward"| ${node(c.edge.to).id}`
                : `  ${node(c.edge.from).id} --> ${node(c.edge.to).id}`);
        }
    }
    return { text: out.join('\n') };
}
function layerSvg(bands, shown, footer, about, style) {
    const BH = 44;
    const gutter = widest(bands.map((b) => b.name)) * CH + 16;
    const box = new Map();
    let width = 0;
    bands.forEach((b, i) => {
        let x = gutter;
        for (const n of b.nodes) {
            const w = cpLen(n.label) * CH + 12;
            box.set(n.path, { x, y: 4 + i * BH + 10, w });
            x += w + 10;
        }
        width = Math.max(width, x - 10);
    });
    for (const f of footer) {
        width = Math.max(width, 4 + cpLen(f) * CH);
    }
    width += PAD;
    const parts = [];
    bands.forEach((b, i) => {
        const y = 4 + i * BH;
        parts.push(svgRect(4, y, width - 8, BH, 'av-cell'));
        parts.push(svgText(12, y + 27, 'av-m', b.name));
        for (const n of b.nodes) {
            const at = box.get(n.path);
            parts.push(svgRect(at.x, at.y, at.w, 24, 'av-box'));
            parts.push(svgText(at.x + 6, at.y + 16, 'av-t', n.label));
        }
    });
    if (0 < shown.length) {
        parts.push(SVG_TIPS);
    }
    for (const c of shown) {
        const from = box.get(c.edge.from);
        const to = box.get(c.edge.to);
        const fx = from.x + Math.floor(from.w / 2);
        const tx = to.x + Math.floor(to.w / 2);
        if ('upward' === c.way) {
            parts.push(svgArrow(`M${fx} ${from.y}L${tx} ${to.y + 24}`, true));
        }
        else if ('downward' === c.way) {
            parts.push(svgArrow(`M${fx} ${from.y + 24}L${tx} ${to.y}`, false));
        }
        else {
            // Below the boxes and back up, staying inside the band.
            const y = from.y + 24;
            parts.push(svgArrow(`M${fx} ${y}V${y + 6}H${tx}V${y}`, false));
        }
    }
    const y1 = 4 + bands.length * BH + 4;
    footer.forEach((f, i) => {
        parts.push(svgText(4, y1 + i * LH + 14, 'av-m', f));
    });
    return svgDoc(width, y1 + footer.length * LH + PAD, about, parts, style);
}
// Elements grouped by their exact membership signature; columns by
// degree descending, then cardinality descending, then signature (the
// names of the sets it lies in) in code-point order. Elements within a
// column in code-point order.
function columnsOf(names, members, elements, shown) {
    const groups = new Map();
    const sorted = elements.slice().sort((a, b) => (0, keyorder_1.cmpCodePoint)(shown(a), shown(b)));
    for (const el of sorted) {
        const sig = names.map((n) => members.get(n).has(el));
        const key = sig.map((b) => b ? '1' : '0').join('');
        const col = groups.get(key);
        if (undefined === col) {
            groups.set(key, { sig, items: [shown(el)] });
        }
        else {
            col.items.push(shown(el));
        }
    }
    const degree = (c) => c.sig.filter((b) => b).length;
    const sigText = (c) => names.filter((_n, i) => c.sig[i]).join(' ');
    return [...groups.values()].sort((a, b) => degree(b) - degree(a) || b.items.length - a.items.length
        || (0, keyorder_1.cmpCodePoint)(sigText(a), sigText(b)));
}
function renderPanel(p, style) {
    const paint = painter(style);
    const w = widest(p.names);
    const out = [paint('muted', p.header), ''];
    const most = p.sizes.reduce((m, n) => Math.max(m, n), 0);
    p.names.forEach((n, i) => {
        // The bar is padded to `most` from its own length, so the pad is
        // written outside the painted run rather than counted inside it.
        const bar = '#'.repeat(p.sizes[i]);
        out.push(pad(n, w) + '  ' +
            (p.bars ? paint('bar', bar) + ' '.repeat(most - bar.length) + '  ' : '') +
            paint('muted', String(p.sizes[i])));
    });
    out.push('');
    p.names.forEach((n, i) => {
        out.push(pad(n, w) + ' ' + paint('rule', '|') + ' ' +
            p.cols.map((c) => c.sig[i] ? paint('direct', '*') : paint('hole', '.'))
                .join(' '));
    });
    out.push(pad('', w) + ' ' + paint('rule', '+' + '-'.repeat(2 * p.cols.length)));
    if (p.bars) {
        const tallest = p.cols.reduce((m, c) => Math.max(m, c.items.length), 0);
        // The bars, tallest column first; a line ends at its last bar. The
        // trailing blanks are trimmed BEFORE painting, so an escape can
        // never be what the trim leaves behind.
        for (let h = tallest; 0 < h; h--) {
            const cells = p.cols.map((c) => h <= c.items.length ? ' #' : '  ')
                .join('').replace(/ +$/, '');
            out.push(pad('', w) + ' ' + paint('rule', '|') +
                cells.replace(/#/g, () => paint('bar', '#')));
        }
    }
    out.push(pad('', w) + '   ' +
        paint('muted', p.cols.map((c) => String(c.items.length)).join(' ')));
    out.push('');
    p.cols.forEach((c, i) => {
        const shown = 4 < c.items.length && !p.bars
            ? c.items.slice(0, 3).join(' ') + ' ...' : c.items.join(' ');
        out.push(paint('muted', `  col ${(p.first ?? 0) + i + 1}${p.bars ? '' : ` (${c.items.length})`}:`) +
            ` ${shown}` + (c.sig.some((b) => b) ? '' : paint('muted', p.none)));
    });
    return out.join('\n');
}
// The panel as SVG: the set sizes as bars, the intersections as a dot
// matrix (a filled dot where the set lies in the column), the column
// cardinalities as bars under it, and the columns' elements as text.
function panelSvg(p, about, style) {
    const w = widest(p.names);
    const most = p.sizes.reduce((m, n) => Math.max(m, n), 0);
    const parts = [svgText(4, 14, 'av-m', p.header)];
    const gx = w * CH + 8;
    const yS = LH + 8;
    p.names.forEach((n, i) => {
        const y = yS + i * LH;
        parts.push(svgText(4, y + 14, 'av-t', n));
        if (p.bars) {
            parts.push(svgRect(gx, y + 3, p.sizes[i] * 10, 14, 'av-bar'));
        }
        parts.push(svgText(gx + (p.bars ? most * 10 + 8 : 0), y + 14, 'av-m', String(p.sizes[i])));
    });
    const yM = yS + p.names.length * LH + 8;
    p.names.forEach((n, i) => {
        parts.push(svgText(4, yM + i * LH + 14, 'av-t', n));
        p.cols.forEach((c, ci) => {
            parts.push(`<circle cx="${gx + ci * 20 + 10}" cy="${yM + i * LH + 10}" r="5" ` +
                `class="${c.sig[i] ? 'av-dot' : 'av-hole'}"/>`);
        });
    });
    const yB = yM + p.names.length * LH + 4;
    const tallest = p.cols.reduce((m, c) => Math.max(m, c.items.length), 0);
    parts.push(svgPath(`M${gx} ${yB}H${gx + p.cols.length * 20}`, 'av-line'));
    p.cols.forEach((c, ci) => {
        parts.push(svgRect(gx + ci * 20 + 4, yB, 12, c.items.length * 8, 'av-bar'));
        parts.push(svgText(gx + ci * 20 + 10, yB + tallest * 8 + 14, 'av-m', String(c.items.length), 'middle'));
    });
    const yI = yB + tallest * 8 + LH + 4;
    const lines = [];
    p.cols.forEach((c, i) => {
        const shown = 4 < c.items.length && !p.bars
            ? c.items.slice(0, 3).join(' ') + ' ...' : c.items.join(' ');
        lines.push(`col ${(p.first ?? 0) + i + 1}${p.bars ? '' : ` (${c.items.length})`}: ${shown}` +
            (c.sig.some((b) => b) ? '' : p.none));
    });
    lines.forEach((l, i) => {
        parts.push(svgText(4, yI + i * LH + 14, 'av-t', l));
    });
    const width = Math.max(gx + p.cols.length * 20, gx + (p.bars ? most * 10 + 8 : 0) + 3 * CH, 4 + widest(lines) * CH, 4 + cpLen(p.header) * CH) + PAD;
    return svgDoc(width, yI + lines.length * LH + PAD, about, parts, style);
}
// The panel, or with a budget its pages of at most that many columns,
// each numbering its columns as the whole panel does.
function panelFigure(panel, about, o) {
    const draw = (p) => 'svg' === o.as
        ? panelSvg(p, about(p.cols), o.style) : renderPanel(p, o.style);
    const budget = o.budget ?? 0;
    if (0 === budget) {
        return { text: draw(panel) };
    }
    const pages = 0 === panel.cols.length ? [{ name: '1', items: [] }]
        : budgeted([{ items: panel.cols }], budget);
    return joinParts(o.as, pages.map((page, i) => ({
        name: page.name, text: draw({ ...panel, cols: page.items, first: i * budget }),
    })));
}
// Elide the columns beyond `--max-cols`, counted. Zero means no limit,
// in both ports.
function elide(cols, maxCols, loss) {
    if (undefined === maxCols || 0 === maxCols || cols.length <= maxCols) {
        return cols;
    }
    loss.push({ code: 'cols_elided', count: cols.length - maxCols });
    return cols.slice(0, maxCols);
}
// The generated value at a path, walked plainly: the panel reads
// `generate()`, never the Val tree.
function genAt(gen, path) {
    let v = gen;
    for (const part of (0, query_1.pathParts)(path)) {
        if (null == v || 'object' !== typeof v) {
            return undefined;
        }
        v = v[part];
    }
    return v;
}
function shapeFinding(path, message) {
    return finding('view_sets_shape', 'reference', path, message);
}
const allStrings = (xs) => xs.every((x) => 'string' === typeof x);
function drawSets(gen, o, max, loss) {
    const family = genAt(gen, o.sets);
    if (null == family || 'object' !== typeof family || Array.isArray(family)) {
        return { errors: [shapeFinding(o.sets, 'The set family is not a map.')] };
    }
    const names = Object.keys(family).sort(keyorder_1.cmpCodePoint);
    if (max < names.length) {
        return { errors: [rowsFinding(names.length, max, '--sets')] };
    }
    const members = new Map();
    const elements = new Set();
    for (const n of names) {
        const list = family[n]?.[o.member];
        if (!Array.isArray(list) || !allStrings(list)) {
            return {
                errors: [shapeFinding(`${o.sets}.${n}.${o.member}`, 'A set\'s members must be a list of strings.')],
            };
        }
        members.set(n, new Set(list));
        for (const x of list) {
            elements.add(x);
        }
    }
    if (undefined !== o.universe) {
        // A universe MAP names its elements by ADDRESS -- `$.permissions`
        // holds `$.permissions.admin_all` -- which is what a member written
        // `path($.permissions.admin_all)` generates, so the two meet on the
        // path; a universe list names them as it lists them.
        const u = genAt(gen, o.universe);
        const all = Array.isArray(u) ? u
            : null != u && 'object' === typeof u
                ? Object.keys(u).map((k) => o.universe + '.' + k) : undefined;
        if (undefined === all || !allStrings(all)) {
            return {
                errors: [shapeFinding(o.universe, 'The universe must be a map or a list of strings.')],
            };
        }
        for (const x of all) {
            elements.add(x);
        }
    }
    // An element written as an address is shown by the shortest suffix
    // that tells it from every other address in the panel, as a node
    // is; one written as a plain string is shown as written.
    const addressed = [...elements].filter((x) => x.startsWith('$.')).sort(keyorder_1.cmpCodePoint);
    const short = labelsOf(addressed);
    const shown = (x) => short.get(x) ?? x;
    let cols = columnsOf(names, members, [...elements], shown);
    if (undefined !== o.minDegree) {
        const least = o.minDegree;
        cols = cols.filter((c) => least <= c.sig.filter((b) => b).length);
    }
    cols = elide(cols, o.maxCols, loss);
    // A set name or an element is a generated string, and a string can
    // hold a line terminator; no line of the panel can.
    const broken = [...names, ...elements].find(hasLineBreak);
    if (undefined !== broken) {
        return { errors: [lineBreakFinding(o.sets)] };
    }
    const panel = {
        header: `# upset  sets=${o.sets}(${names.length})  member=${o.member}` +
            `  elements=${elements.size}` +
            (undefined === o.universe ? '' : `  universe=${o.universe}`),
        names,
        sizes: names.map((n) => members.get(n).size),
        cols,
        bars: true,
        none: '   (in no set)',
    };
    return panelFigure(panel, (shown) => `Set panel over ${o.sets}: ` +
        `${names.length} sets, ${elements.size} elements, ` +
        `${shown.length} intersections`, o);
}
// The file a contribution names, as the panel shows it: relative to
// the entry document's directory, the entry itself by its own name.
function docName(file, entry) {
    if ('' === file || file === entry) {
        return undefined === entry ? '-' : (0, node_path_1.basename)(entry);
    }
    return (0, node_path_1.isAbsolute)(file) && undefined !== entry
        ? (0, node_path_1.relative)((0, node_path_1.dirname)((0, node_path_1.resolve)(entry)), file) : file;
}
function drawLayers(prov, root, entry, o, max, loss) {
    const members = new Map();
    const paths = [];
    const atParts = undefined === o.at ? [] : (0, query_1.pathParts)(o.at);
    for (const [key, rec] of prov.paths) {
        if (0 === rec.conjuncts.length || null == (0, vet_1.anchorAt)(root, '$.' + key)) {
            continue;
        }
        const parts = '' === key ? [] : key.split('.');
        if (atParts.some((p, i) => parts[i] !== p)) {
            continue;
        }
        const shown = 0 === parts.length ? '$' : parts.join('.');
        paths.push(shown);
        for (const c of rec.conjuncts) {
            const d = docName(c.site.file, entry);
            let set = members.get(d);
            if (undefined === set) {
                set = new Set();
                members.set(d, set);
            }
            set.add(shown);
        }
    }
    const names = [...members.keys()].sort(keyorder_1.cmpCodePoint);
    if (max < names.length) {
        return { errors: [rowsFinding(names.length, max, '--at')] };
    }
    let cols = columnsOf(names, members, paths, (p) => p);
    if (undefined !== o.minSize) {
        const least = o.minSize;
        cols = cols.filter((c) => least <= c.items.length);
    }
    cols = elide(cols, o.maxCols, loss);
    const panel = {
        header: `# layers  file=${undefined === entry ? '-' : (0, node_path_1.basename)(entry)}` +
            `  documents=${names.length}  paths=${paths.length}`,
        names,
        sizes: names.map((n) => members.get(n).size),
        cols,
        bars: false,
        none: '',
    };
    return panelFigure(panel, (shown) => `Document layers: ` +
        `${names.length} documents, ${paths.length} paths, ` +
        `${shown.length} intersections`, o);
}
// ---------------------------------------------------------------------
// The meet ladder (VIEWS-ORDER.0.md)
function drawLadder(src, options, as, max) {
    if (undefined === options.at) {
        return {
            errors: [finding('view_at_required', 'reference', '$', 'The ladder needs the path to draw; name it with --at.')],
        };
    }
    const rep = (0, query_1.why)(src, options.at, {
        path: options.path, trust: options.trust, textExt: options.textExt,
        bytesExt: options.bytesExt,
        hostVars: options.hostVars, readByExtension: options.readByExtension,
    });
    if (undefined === rep.record) {
        return { errors: rep.findings };
    }
    const rungs = rep.record.conjuncts.slice().sort((a, b) => (b.rank ?? 0) - (a.rank ?? 0)
        || (0, keyorder_1.cmpCodePoint)(a.site.file, b.site.file)
        || a.site.row - b.site.row
        || a.site.col - b.site.col);
    if (max < rungs.length) {
        return { errors: [rowsFinding(rungs.length, max, 'a narrower --at')] };
    }
    const where = (c) => `${(0, node_path_1.basename)(c.site.file)}:${c.site.row}:${c.site.col}`;
    if ('svg' === as) {
        return {
            text: ladderSvg(rungs.map((c) => [c.canon, `${c.role} | ${where(c)}`]), rep.record.value, `Meet ladder at ${options.at}: ${rungs.length} rungs`, styleOf(options.style, as)),
        };
    }
    const out = [];
    if ('mermaid' === as) {
        const esc = (s) => escape(s, MERMAID_ESC);
        out.push('graph TD', '  any(("any"))');
        rungs.forEach((c, i) => {
            out.push(`  c${i}["${esc(c.canon)}<br/>${c.role} | ${esc(where(c))}"]`);
        });
        out.push(`  val{{"${esc(rep.record.value)}"}}`);
        let prev = 'any';
        rungs.forEach((_c, i) => {
            out.push(`  ${prev} --> c${i}`);
            prev = `c${i}`;
        });
        out.push(`  ${prev} --> val`);
    }
    else {
        const esc = (s) => escape(s, DOT_ESC);
        out.push('digraph G {', '  rankdir=TB;', '  node [shape=box];', '  any [shape=circle, label="any"];');
        rungs.forEach((c, i) => {
            out.push(`  c${i} [label="${esc(c.canon)}\\n${c.role} | ${esc(where(c))}"];`);
        });
        out.push(`  val [shape=hexagon, label="${esc(rep.record.value)}"];`);
        let prev = 'any';
        rungs.forEach((_c, i) => {
            out.push(`  ${prev} -> c${i};`);
            prev = `c${i}`;
        });
        out.push(`  ${prev} -> val;`, '}');
    }
    return { text: out.join('\n') };
}
// The ladder as a column: `any` above, each rung a box of its canon and
// its role, and the value below them all.
function ladderSvg(rungs, value, about, style) {
    const w = widest(['any', value, ...rungs.flat()]) * CH + 24;
    const mid = 4 + w / 2;
    const parts = [svgCircle(mid, 20, 16, 'av-box'),
        svgText(mid, 24, 'av-t', 'any', 'middle'), SVG_TIPS];
    let y = 36;
    for (const [canon, role] of rungs) {
        parts.push(svgArrow(`M${mid} ${y}V${y + 16}`, false), svgRect(4, y + 16, w, 44, 'av-box'), svgText(10, y + 34, 'av-t', canon), svgText(10, y + 52, 'av-m', role));
        y += 60;
    }
    parts.push(svgArrow(`M${mid} ${y}V${y + 16}`, false), svgPath(`M4 ${y + 30}L16 ${y + 16}H${w - 8}L${w + 4} ${y + 30}` +
        `L${w - 8} ${y + 44}H16Z`, 'av-box'), svgText(mid, y + 34, 'av-t', value, 'middle'));
    return svgDoc(w + 4 + PAD, y + 44 + PAD, about, parts, style);
}
const compareBySubsume = (general, specific, options) => {
    const r = (0, subsume_1.subsume)(general.src, specific.src, {
        at: options.at, profile: options.profile,
        generalPath: general.path, specificPath: specific.path,
        trust: options.trust, textExt: options.textExt, bytesExt: options.bytesExt,
        hostVars: options.hostVars, readByExtension: options.readByExtension,
    });
    return { verdict: r.verdict, code: r.findings[0]?.code ?? 'undecided' };
};
function drawPoset(docs, options, as, max, loss, compare) {
    const n = docs.length;
    const verdict = docs.map(() => docs.map(() => 'subsumes'));
    const code = docs.map(() => docs.map(() => ''));
    let broken = false;
    for (let a = 0; a < n; a++) {
        for (let b = 0; b < n; b++) {
            if (a === b) {
                continue;
            }
            const r = compare(docs[a], docs[b], options);
            verdict[a][b] = r.verdict;
            code[a][b] = r.code;
            broken = broken || 'error' === r.verdict;
        }
    }
    if (broken) {
        return { errors: docs.flatMap((d) => docFailure(d, options)) };
    }
    const ge = (a, b) => 'subsumes' === verdict[a][b];
    // Quotient by mutual subsumption; class labels joined by ` = `.
    const classes = [];
    for (let i = 0; i < n; i++) {
        const found = classes.find((c) => ge(i, c.members[0]) && ge(c.members[0], i));
        if (undefined === found) {
            classes.push({ members: [i], label: '' });
        }
        else {
            found.members.push(i);
        }
    }
    for (const c of classes) {
        c.members.sort((x, y) => (0, keyorder_1.cmpCodePoint)(docs[x].label, docs[y].label));
        c.label = c.members.map((m) => docs[m].label).join(' = ');
    }
    classes.sort((x, y) => (0, keyorder_1.cmpCodePoint)(x.label, y.label));
    if (max < classes.length) {
        return { errors: [rowsFinding(classes.length, max, 'fewer documents')] };
    }
    for (const c of classes) {
        if (hasLineBreak(c.label)) {
            return { errors: [lineBreakFinding('$')] };
        }
    }
    // closure[lo][hi]: hi subsumes lo, directly or by transitivity.
    const k = classes.length;
    const rep = (ci) => classes[ci].members[0];
    const closure = classes.map((_x, lo) => classes.map((_y, hi) => lo !== hi && ge(rep(hi), rep(lo))));
    for (let m = 0; m < k; m++) {
        for (let i = 0; i < k; i++) {
            for (let j = 0; j < k; j++) {
                if (closure[i][m] && closure[m][j]) {
                    closure[i][j] = true;
                }
            }
        }
    }
    const covers = [];
    const intransitive = [];
    for (let lo = 0; lo < k; lo++) {
        for (let hi = 0; hi < k; hi++) {
            if (!closure[lo][hi]) {
                continue;
            }
            if ('does_not_subsume' === verdict[rep(hi)][rep(lo)]) {
                intransitive.push(`${classes[lo].label} < ${classes[hi].label}`);
            }
            const viaMid = classes.some((_c, mid) => mid !== lo && mid !== hi && closure[lo][mid] && closure[mid][hi]);
            if (!viaMid) {
                covers.push([lo, hi]);
            }
        }
    }
    if (0 < intransitive.length) {
        loss.push({
            code: 'order_intransitive', count: intransitive.length,
            detail: intransitive,
        });
    }
    // An undecided pair with no proven order either way is a DASHED edge
    // in the queried direction, labelled with the reason; one proven one
    // way and undecided the other keeps its solid edge and is reported,
    // since the two may be equal and the checker cannot tell.
    const dashed = [];
    const maybeEqual = [];
    for (let g = 0; g < k; g++) {
        for (let s = 0; s < k; s++) {
            if (g === s || 'undecided' !== verdict[rep(g)][rep(s)]) {
                continue;
            }
            if (closure[s][g] || closure[g][s]) {
                maybeEqual.push(`${classes[s].label} ~ ${classes[g].label}`);
            }
            else {
                dashed.push([s, g, code[rep(g)][rep(s)]]);
            }
        }
    }
    if (0 < dashed.length) {
        loss.push({
            code: 'order_undecided', count: dashed.length,
            detail: dashed.map(([s, g, c]) => `${classes[s].label} ~ ${classes[g].label} (${c})`),
        });
    }
    if (0 < maybeEqual.length) {
        loss.push({
            code: 'order_maybe_equal', count: maybeEqual.length, detail: maybeEqual,
        });
    }
    const head = 'aontu subsumption poset' +
        (undefined === options.at ? '' : `  at=${options.at}`) +
        `  profile=${options.profile ?? 'defaults'}` +
        `  documents=${n}  nodes=${k}`;
    if ('svg' === as) {
        // A class is ranked by the longest chain of covers below it, so
        // drawn in rank order every cover runs up to the general class.
        const rank = classes.map(() => 0);
        for (let pass = 0; pass < k; pass++) {
            for (const [lo, hi] of covers) {
                rank[hi] = Math.max(rank[hi], rank[lo] + 1);
            }
        }
        const order = classes.map((_c, i) => i).sort((a, b) => rank[b] - rank[a] || (0, keyorder_1.cmpCodePoint)(classes[a].label, classes[b].label));
        const at = (c) => order.indexOf(c);
        return {
            text: arcSvg(order.map((c) => ({ label: classes[c].label })), [], [
                ...covers.map(([lo, hi]) => ({ from: at(lo), to: at(hi), label: '' })),
                ...dashed.map(([sp, g, c]) => ({ from: at(sp), to: at(g), label: c, alert: true })),
            ], [head], `Subsumption poset: ${k} nodes, ${covers.length} covers`, styleOf(options.style, as)),
        };
    }
    const out = [];
    if ('mermaid' === as) {
        const esc = (s) => escape(s, MERMAID_ESC);
        out.push('%% ' + head, 'graph BT');
        classes.forEach((c, i) => {
            out.push(`  n${i}["${esc(c.label)}"]`);
        });
        for (const [lo, hi] of covers) {
            out.push(`  n${lo} --> n${hi}`);
        }
        for (const [s, g, c] of dashed) {
            out.push(`  n${s} -.->|"${esc(c)}"| n${g}`);
        }
    }
    else {
        const esc = (s) => escape(s, DOT_ESC);
        out.push('// ' + head, 'digraph G {', '  rankdir=BT;', '  node [shape=box];');
        classes.forEach((c, i) => {
            out.push(`  n${i} [label="${esc(c.label)}"];`);
        });
        for (const [lo, hi] of covers) {
            out.push(`  n${lo} -> n${hi};`);
        }
        for (const [s, g, c] of dashed) {
            out.push(`  n${s} -> n${g} [style=dashed, label="${esc(c)}"];`);
        }
        out.push('}');
    }
    return { text: out.join('\n') };
}
// Why a poset could not be drawn: the documents that do not stand up
// on their own, each with its own finding, or the anchor a document
// lacks.
// ---------------------------------------------------------------------
// The lifecycle: states and the events between them
function drawState(triples, root, o, max, loss) {
    const keys = keysOf(triples);
    for (const r of o.relations) {
        if (!keys.includes(r)) {
            return { errors: [relationFinding(r, keys)] };
        }
    }
    const edges = 0 === o.relations.length
        ? triples : triples.filter((e) => o.relations.includes(e.key));
    const paths = graphPaths(edges, o.members);
    if (max < paths.length) {
        return { errors: [rowsFinding(paths.length, max, '--at or --relation', true)] };
    }
    for (const r of o.roots) {
        if (!paths.includes(r) || o.ghosts.has(r)) {
            return { errors: [rootFinding(r, undefined, paths)] };
        }
    }
    const unresolved = [];
    const built = graphNodes(paths, root, { label: o.label }, o.ghosts, unresolved);
    if (undefined !== built.error) {
        return { errors: [built.error] };
    }
    unresolvedLoss(unresolved, loss);
    const nodes = built.nodes.slice().sort((a, b) => (0, keyorder_1.cmpCodePoint)(a.label, b.label) || (0, keyorder_1.cmpCodePoint)(a.path, b.path));
    const byPath = new Map(nodes.map((n) => [n.path, n]));
    const node = (p) => byPath.get(p);
    // An initial state is one named as a root, or else one no other
    // state enters; a final state one that leaves to no other. A ghost is
    // neither: its own edges are drawn where it lives.
    const real = nodes.filter((n) => true !== n.ghost);
    const initial = real.filter((n) => o.named
        ? o.roots.includes(n.path)
        : !edges.some((e) => e.to === n.path && e.from !== n.path));
    const final = real.filter((n) => !edges.some((e) => e.from === n.path && e.to !== n.path));
    const drawn = edges.slice().sort((a, b) => (0, keyorder_1.cmpCodePoint)(node(a.from).label, node(b.from).label)
        || (0, keyorder_1.cmpCodePoint)(a.key, b.key)
        || (0, keyorder_1.cmpCodePoint)(node(a.to).label, node(b.to).label));
    if ('svg' === o.as) {
        const at = new Map(nodes.map((n, i) => [n.path, i]));
        return {
            text: arcSvg(nodes.map((n) => ({
                label: n.label, ghost: n.ghost,
                initial: initial.includes(n), final: final.includes(n),
            })), [], drawn.map((e) => ({
                from: at.get(e.from), to: at.get(e.to),
                label: e.key,
            })), [], `State diagram: ${real.length} states, ` +
                `${drawn.length} transitions`, o.style),
        };
    }
    const out = [];
    if ('mermaid' === o.as) {
        const esc = (s) => escape(s, MERMAID_ESC);
        out.push('stateDiagram-v2');
        for (const n of nodes) {
            out.push(`  state "${esc(n.label)}" as ${n.id}`);
        }
        for (const n of initial) {
            out.push(`  [*] --> ${n.id}`);
        }
        for (const e of drawn) {
            out.push(`  ${node(e.from).id} --> ${node(e.to).id} : ${esc(e.key)}`);
        }
        for (const n of final) {
            out.push(`  ${n.id} --> [*]`);
        }
    }
    else {
        for (const n of initial) {
            out.push(`[*] --> ${n.label}`);
        }
        for (const e of drawn) {
            out.push(`${node(e.from).label} --${e.key}--> ${node(e.to).label}`);
        }
        for (const n of final) {
            out.push(`${n.label} --> [*]`);
        }
    }
    return { text: out.join('\n') };
}
// ---------------------------------------------------------------------
// The swim lanes: a flow's steps, one lane per actor
function drawLane(triples, root, o, max, loss) {
    if (undefined === o.groupBy) {
        return {
            errors: [finding('view_group_required', 'reference', '$', 'The swim lanes need the field that names each step\'s lane; ' +
                    'name it with --group-by.')],
        };
    }
    const keys = keysOf(triples);
    for (const r of o.relations) {
        if (!keys.includes(r)) {
            return { errors: [relationFinding(r, keys)] };
        }
    }
    const edges = 0 === o.relations.length
        ? triples : triples.filter((e) => o.relations.includes(e.key));
    const paths = graphPaths(edges, o.members);
    if (max < paths.length) {
        return { errors: [rowsFinding(paths.length, max, '--at or --relation', true)] };
    }
    const unresolved = [];
    const built = graphNodes(paths, root, o, o.ghosts, unresolved);
    if (undefined !== built.error) {
        return { errors: [built.error] };
    }
    const nodes = built.nodes;
    const byPath = new Map(nodes.map((n) => [n.path, n]));
    const node = (p) => byPath.get(p);
    // The steps in flow order: a step is placed once every step leading
    // to it is, least label first; a loop is entered at its least label,
    // and the edge that closes it runs back.
    const label = (p) => node(p).label;
    const byLabel = (a, b) => (0, keyorder_1.cmpCodePoint)(label(a), label(b)) || (0, keyorder_1.cmpCodePoint)(a, b);
    const steps = [];
    const placed = new Set();
    const waiting = paths.slice().sort(byLabel);
    while (steps.length < paths.length) {
        const free = waiting.find((p) => !placed.has(p) && edges.every((e) => e.to !== p || e.from === p || placed.has(e.from))) ??
            waiting.find((p) => !placed.has(p));
        placed.add(free);
        steps.push(free);
    }
    const lane = (n) => n.group ?? '-';
    const seen = [...new Set(steps.map((p) => lane(node(p))))];
    const named = o.layers.filter((g, i) => seen.includes(g) && i === o.layers.indexOf(g));
    const order = [
        ...named,
        ...seen.filter((g) => !named.includes(g) && '-' !== g),
        ...seen.filter((g) => '-' === g && !named.includes(g)),
    ];
    const lanes = order.map((g, gi) => {
        const members = steps.map(node).filter((n) => lane(n) === g);
        return {
            id: `g${gi}`, name: g,
            title: groupTitle(g, members, root, o, unresolved), nodes: members,
        };
    });
    const broken = lanes.find((l) => hasLineBreak(l.title));
    if (undefined !== broken) {
        return { errors: [lineBreakFinding(broken.nodes[0].path)] };
    }
    unresolvedLoss(unresolved, loss);
    const across = edges.filter((e) => lane(node(e.from)) !== lane(node(e.to)));
    const at = new Map(steps.map((p, i) => [p, i]));
    const drawn = edges.slice().sort((a, b) => at.get(a.from) - at.get(b.from)
        || at.get(a.to) - at.get(b.to)
        || (0, keyorder_1.cmpCodePoint)(a.key, b.key));
    if ('mermaid' === o.as) {
        const esc = (s) => escape(s, MERMAID_ESC);
        const out = ['flowchart LR'];
        for (const l of lanes) {
            out.push(`  subgraph ${l.id}["${esc(l.title)}"]`, '    direction LR');
            for (const n of l.nodes) {
                out.push(`    ${n.id}["${esc(n.label)}"]`);
            }
            out.push('  end');
        }
        for (const e of drawn) {
            out.push(`  ${node(e.from).id} -->|"${esc(e.key)}"| ${node(e.to).id}`);
        }
        return { text: out.join('\n') };
    }
    // One row per lane and one column per step, so each step is alone in
    // its column and the grid needs no placement beyond the flow order.
    const w = widest(lanes.map((l) => l.title));
    const cols = steps.map((p, i) => Math.max(cpLen(node(p).label), String(i + 1).length));
    const back = drawn.filter((e) => at.get(e.to) <= at.get(e.from));
    const footer = [`# ${drawn.length} edges, ${across.length} across lanes, ` +
            `${back.length} back`];
    for (const e of drawn.filter((d) => across.includes(d) || back.includes(d))) {
        footer.push(`# ${back.includes(e) ? 'back' : 'across'}: ` +
            `${node(e.from).label} -> ${node(e.to).label} (${e.key})`);
    }
    if ('svg' === o.as) {
        return {
            text: laneSvg(lanes.map((l) => l.title), steps.map((p) => ({
                label: node(p).label, ghost: true === node(p).ghost,
                lane: lanes.findIndex((l) => l.name === lane(node(p))),
            })), cols, drawn.map((e) => ({
                from: at.get(e.from), to: at.get(e.to),
            })), footer, `Swim lanes: ${lanes.length} lanes, ${steps.length} steps`, o.style),
        };
    }
    const cell = (s, i) => pad(s, cols[i]);
    const trim = (s) => s.replace(/ +$/, '');
    const out = [trim(pad('', w) + '  ' +
            steps.map((_p, i) => cell(String(i + 1), i)).join('  '))];
    for (const l of lanes) {
        out.push(trim(pad(l.title, w) + '  ' + steps.map((p, i) => cell(lane(node(p)) === l.name ? node(p).label : '.', i)).join('  ')));
    }
    return { text: out.concat(footer).join('\n') };
}
// The lanes as bands and the steps as boxes in the text grid's columns.
// An edge to the next step is drawn across the gap between them; any
// other runs on a track below the lanes, through cells no step holds.
function laneSvg(titles, steps, cols, edges, footer, about, style) {
    const top = 4 + LH;
    const xs = [];
    let x = 4 + widest(titles) * CH + 16;
    for (const c of cols) {
        xs.push(x);
        x += c * CH + 36;
    }
    const bw = (i) => cols[i] * CH + 12;
    const cx = (i) => xs[i] + bw(i) / 2;
    const cy = (i) => top + steps[i].lane * ROW + 16;
    const below = top + titles.length * ROW;
    const far = edges.filter((e) => e.to !== e.from + 1);
    const track = tracksOf(far.map((e) => e.from < e.to ? [e.from, e.to] : [e.to, e.from]));
    const yf = below + (0 === far.length ? 0 : 12 * Math.max(...track) + 20);
    let width = x - 24;
    for (const f of footer) {
        width = Math.max(width, 4 + cpLen(f) * CH);
    }
    const parts = cols.map((_c, i) => svgText(xs[i] + 6, 18, 'av-m', String(i + 1)));
    titles.forEach((t, li) => {
        parts.push(svgRect(4, top + li * ROW, width - 4, ROW, 'av-cell'), svgText(12, top + li * ROW + 20, 'av-m', t));
    });
    steps.forEach((st, i) => {
        const y = top + st.lane * ROW + 4;
        parts.push(svgRect(xs[i], y, bw(i), 24, st.ghost ? 'av-hole' : 'av-box'), svgText(xs[i] + 6, y + 16, st.ghost ? 'av-m' : 'av-t', st.label));
    });
    if (0 < edges.length) {
        parts.push(SVG_TIPS);
    }
    for (const e of edges.filter((d) => d.to === d.from + 1)) {
        parts.push(svgArrow(`M${xs[e.from] + bw(e.from)} ${cy(e.from)}` +
            `L${xs[e.to]} ${cy(e.to)}`, false));
    }
    far.forEach((e, i) => {
        const out = cx(e.from) + (e.from < e.to ? 5 : -5);
        const into = cx(e.to) + (e.from < e.to ? -5 : 5);
        parts.push(svgArrow(`M${out} ${cy(e.from) + 12}V${below + 12 + 12 * track[i]}` +
            `H${into}V${cy(e.to) + 12}`, e.to <= e.from));
    });
    footer.forEach((f, i) => {
        parts.push(svgText(4, yf + i * LH + 14, 'av-m', f));
    });
    return svgDoc(width + PAD, yf + footer.length * LH + PAD, about, parts, style);
}
// ---------------------------------------------------------------------
// The sequence: who sends what to whom, in the order the steps list it
function drawSequence(list, o, max, loss) {
    if (!Array.isArray(list)) {
        return {
            errors: [finding('view_steps_shape', 'reference', o.at, `${o.at} is not a list of steps.`)],
        };
    }
    const splitting = undefined !== o.splitBy || 0 < (o.budget ?? 0);
    if (!splitting && max < list.length) {
        return { errors: [rowsFinding(list.length, max, '--steps', true)] };
    }
    const unresolved = [];
    const msgs = [];
    for (let i = 0; i < list.length; i++) {
        const step = list[i];
        const at = `${o.at}.${i}`;
        const a = step?.[o.from];
        const b = step?.[o.to];
        if ('string' !== typeof a || 'string' !== typeof b) {
            return {
                errors: [finding('view_steps_shape', 'reference', at, `A step needs a string at ${o.from} and at ${o.to}.`)],
            };
        }
        let text = '';
        if (undefined !== o.label) {
            const t = step[o.label];
            if ('string' === typeof t) {
                text = t;
            }
            else {
                unresolved.push(at + '.' + o.label);
            }
        }
        let part;
        if (undefined !== o.splitBy) {
            const v = step[o.splitBy];
            if ('string' === typeof v) {
                part = v;
            }
            else {
                unresolved.push(at + '.' + o.splitBy);
            }
        }
        if (hasLineBreak(a) || hasLineBreak(b) || hasLineBreak(text) ||
            hasLineBreak(part ?? '')) {
            return { errors: [lineBreakFinding(at)] };
        }
        msgs.push({ a, b, text, part });
    }
    unresolvedLoss(unresolved, loss);
    // Participants in order of first appearance; an address is shown by
    // its shortest unique suffix, as every other figure shows a node. A
    // part draws the participants of its own steps, in the same order.
    const who = [...new Set(msgs.flatMap((m) => [m.a, m.b]))];
    const lab = labelsOf(who.filter((p) => p.startsWith('$')));
    const name = (p) => lab.get(p) ?? p;
    const ix = new Map(who.map((p, i) => [p, i]));
    const render = (steps) => {
        const mine = who.filter((p) => steps.some((m) => m.a === p || m.b === p));
        if ('mermaid' === o.as) {
            const esc = (s) => escape(s, MERMAID_ESC);
            const out = ['sequenceDiagram'];
            for (const p of mine) {
                out.push(`  participant p${ix.get(p)} as ${esc(name(p))}`);
            }
            for (const m of steps) {
                out.push(`  p${ix.get(m.a)}->>p${ix.get(m.b)}:` +
                    ('' === m.text ? '' : ' ' + esc(m.text)));
            }
            return out.join('\n');
        }
        const draw = 'svg' === o.as
            ? (n, ms) => sequenceSvg(n, ms, `Sequence: ${mine.length} participants, ${steps.length} messages`, o.style)
            : sequenceText;
        return draw(mine.map(name), steps.map((m) => ({
            a: mine.indexOf(m.a), b: mine.indexOf(m.b), text: m.text,
        })));
    };
    if (!splitting) {
        return { text: render(msgs) };
    }
    const names = [...new Set(msgs.filter((m) => undefined !== m.part)
            .map((m) => m.part))].sort(keyorder_1.cmpCodePoint);
    const base = undefined === o.splitBy ? [{ items: msgs }]
        : names.map((n) => ({ name: n, items: msgs.filter((m) => n === m.part) }));
    const parts = [];
    for (const part of budgeted(base, o.budget ?? 0)) {
        if (max < part.items.length) {
            return { errors: [rowsFinding(part.items.length, max, '--steps', true)] };
        }
        parts.push({ name: part.name, text: render(part.items) });
    }
    return joinParts(o.as, parts);
}
// THE LIFELINE GRID. Lifeline i sits at column x[i]; each gap is wide
// enough for the name above it and for every message spanning it, the
// shortfall of a span going to its last gap, so the counts alone set
// the columns.
function lifelines(names, msgs) {
    const n = names.length;
    const len = cpLen;
    const gap = names.map((s) => Math.max(len(s) + 2, 3));
    const x = () => {
        const xs = [0];
        for (let i = 1; i < n; i++) {
            xs.push(xs[i - 1] + gap[i - 1]);
        }
        return xs;
    };
    const spans = msgs.map((m) => m.a === m.b
        ? { lo: m.a, hi: m.a + 1, need: len(m.text) + 6 }
        : {
            lo: Math.min(m.a, m.b), hi: Math.max(m.a, m.b),
            need: len(m.text) + 5,
        })
        .filter((s) => s.hi < n)
        .sort((p, q) => p.hi - q.hi || p.lo - q.lo);
    for (const s of spans) {
        const xs = x();
        const short = s.need - (xs[s.hi] - xs[s.lo]);
        if (0 < short) {
            gap[s.hi - 1] += short;
        }
    }
    const xs = x();
    const width = xs[n - 1] + Math.max(len(names[n - 1]), 1 + msgs.reduce((w, m) => m.a === m.b && m.a === n - 1
        ? Math.max(w, len(m.text) + 5) : w, 0));
    return { xs, width };
}
function sequenceText(names, msgs) {
    if (0 === names.length) {
        return '';
    }
    const len = cpLen;
    const { xs, width } = lifelines(names, msgs);
    const blank = () => {
        const row = Array(width).fill(' ');
        for (const c of xs) {
            row[c] = '│';
        }
        return row;
    };
    const put = (row, at, s) => {
        [...s].forEach((ch, i) => { row[at + i] = ch; });
    };
    const line = (row) => row.join('').replace(/ +$/, '');
    const head = Array(width).fill(' ');
    names.forEach((s, i) => put(head, xs[i], s));
    const out = [line(head), line(blank())];
    for (const m of msgs) {
        const label = '' === m.text ? '' : ` ${m.text} `;
        if (m.a === m.b) {
            const top = blank();
            const back = blank();
            put(top, xs[m.a], '├─' + label + '─┐');
            put(back, xs[m.a], '│◄' + '─'.repeat(len(label) + 1) + '┘');
            out.push(line(top), line(back));
            continue;
        }
        const row = blank();
        const lo = Math.min(m.a, m.b);
        const hi = Math.max(m.a, m.b);
        const span = xs[hi] - xs[lo] - 1;
        if (m.a < m.b) {
            const body = '─' + label;
            put(row, xs[lo], '├' + body + '─'.repeat(span - len(body) - 1) + '►');
        }
        else {
            const body = '◄─' + label;
            put(row, xs[lo] + 1, body + '─'.repeat(span - len(body)));
            row[xs[hi]] = '┤';
        }
        out.push(line(row));
    }
    out.push(line(blank()));
    return out.join('\n');
}
// The lifeline grid in SVG: each message a line above its arrow, on the
// rows and columns the text figure lays out.
function sequenceSvg(names, msgs, about, style) {
    if (0 === names.length) {
        return svgDoc(PAD, PAD, about, [], style);
    }
    const { xs, width } = lifelines(names, msgs);
    const cx = (i) => 8 + xs[i] * CH;
    const rows = 3 + msgs.reduce((n, m) => n + (m.a === m.b ? 2 : 1), 0);
    const parts = names.map((s, i) => svgText(4 + xs[i] * CH, 18, 'av-t', s));
    for (const c of xs.map((_x, i) => cx(i))) {
        parts.push(svgPath(`M${c} ${4 + LH}V${4 + rows * LH}`, 'av-cell'));
    }
    if (0 < msgs.length) {
        parts.push(SVG_TIPS);
    }
    let y = 4 + 2 * LH;
    for (const m of msgs) {
        if ('' !== m.text) {
            parts.push(svgText(Math.min(cx(m.a), cx(m.b)) + 12, y + 11, 'av-t', m.text));
        }
        if (m.a === m.b) {
            const loop = cx(m.a) + (3 + ('' === m.text ? 0 : cpLen(m.text) + 2)) * CH;
            parts.push(svgArrow(`M${cx(m.a)} ${y + 15}H${loop}V${y + LH + 15}` +
                `H${cx(m.a)}`, false));
            y += 2 * LH;
        }
        else {
            parts.push(svgArrow(`M${cx(m.a)} ${y + 15}H${cx(m.b)}`, false));
            y += LH;
        }
    }
    return svgDoc(4 + width * CH + PAD, 4 + rows * LH + PAD, about, parts, style);
}
const TREEMAP_BAR = 40;
// A container weighs the scalar leaves under it, however deep.
function leafWeight(v) {
    const kids = docKids(v);
    if (0 === kids.length) {
        const node = throughDoc(v);
        return true === node.isMap || true === node.isList ? 0 : 1;
    }
    return kids.reduce((w, k) => w + leafWeight(throughDoc(throughDoc(v).peg[k])), 0);
}
// The tiles of a treemap, pruned of what weighs nothing. `only` keeps
// the items (the anchor's children, or the members) a part holds.
function treemapTop(root, o, loss) {
    const at = o.at ?? '$';
    const anchor = viewAnchor(root, at);
    if (null == anchor) {
        return {
            error: finding('no_path', 'reference', at, `The path ${at} names nothing in this document.`),
        };
    }
    const unresolved = [];
    const weigh = (path, v) => {
        if (undefined === o.size) {
            return leafWeight(v);
        }
        const n = fieldAt(root, path + '.' + o.size)?.peg;
        if (!Number.isSafeInteger(n) || 0 > n) {
            unresolved.push(path + '.' + o.size);
            return 0;
        }
        return n;
    };
    // With --size, a node holding the field is a tile weighed by it.
    const holds = (path) => undefined !== o.size &&
        readings(root, (0, query_1.pathParts)(path + '.' + o.size)).some((v) => undefined !== v);
    const kept = (path) => undefined === o.only || o.only.includes(path);
    const tile = (path, v, depth, first) => {
        const kids = docKids(v).filter((k) => !first || kept(path + '.' + k));
        const name = path.slice(path.lastIndexOf('.') + 1);
        if (0 === depth || 0 === kids.length || holds(path)) {
            return { name, weight: weigh(path, v), kids: [] };
        }
        const inner = kids.map((k) => tile(path + '.' + k, throughDoc(throughDoc(v).peg[k]), depth - 1, false));
        return {
            name, kids: inner, weight: inner.reduce((w, t) => w + t.weight, 0),
        };
    };
    // The items: the members asked for, or the anchor's children.
    const items = (o.members ??
        docKids(anchor).map((k) => at + '.' + k)).filter(kept);
    let top;
    if (undefined === o.groupBy && undefined === o.members) {
        top = tile(at, anchor, o.depth || DEFAULT_DOC_DEPTH, true);
        top.name = at;
    }
    else {
        const lab = labelsOf(items);
        const leaves = items.map((p) => ({
            name: lab.get(p), kids: [],
            weight: weigh(p, viewAnchor(root, p)),
            group: undefined === o.groupBy ? undefined : fieldOf(root, p, o.groupBy),
            path: p,
        }));
        let kids = leaves;
        if (undefined !== o.groupBy) {
            for (const l of leaves.filter((l) => undefined === l.group)) {
                unresolved.push(l.path + '.' + o.groupBy);
            }
            const names = [...new Set(leaves.map((l) => l.group ?? '-'))]
                .sort(keyorder_1.cmpCodePoint);
            kids = names.map((g) => {
                const inner = leaves.filter((l) => (l.group ?? '-') === g);
                return {
                    name: g, kids: inner, weight: inner.reduce((w, t) => w + t.weight, 0),
                };
            });
        }
        top = { name: at, kids, weight: kids.reduce((w, t) => w + t.weight, 0) };
    }
    unresolvedLoss(unresolved, loss);
    // A tile that weighs nothing has no area to draw, and is counted.
    let empty = 0;
    const prune = (t) => {
        const kids = t.kids.filter((k) => {
            if (0 === k.weight) {
                empty++;
            }
            return 0 < k.weight;
        }).map(prune);
        return { ...t, kids };
    };
    top = prune(top);
    if (0 < empty) {
        loss.push({ code: 'treemap_empty', count: empty });
    }
    return { top };
}
// A treemap drawn from its top tile. A part below the top is drawn as
// one section, so Mermaid shows where it sits.
function treemapFigure(top, at, o, max, wrap) {
    const rows = [];
    const walk = (t, prefix, kidPrefix, depth, parent) => {
        const self = rows.length;
        rows.push({ prefix, name: t.name, weight: t.weight, depth, parent });
        t.kids.forEach((k, i) => {
            const last = i === t.kids.length - 1;
            walk(k, kidPrefix + (last ? '└── ' : '├── '), kidPrefix + (last ? '    ' : '│   '), depth + 1, self);
        });
    };
    walk(top, '', '', 0, 0);
    if (max < rows.length) {
        return { errors: [rowsFinding(rows.length, max, '--at or --depth', true)] };
    }
    for (const r of rows) {
        if (hasLineBreak(r.name)) {
            return { errors: [lineBreakFinding(at)] };
        }
    }
    if ('mermaid' === o.as) {
        const esc = (s) => escape(s, MERMAID_ESC);
        const out = ['treemap-beta'];
        const emit = (t, depth) => {
            const ind = '    '.repeat(depth);
            out.push(0 === t.kids.length
                ? `${ind}"${esc(t.name)}": ${t.weight}`
                : `${ind}"${esc(t.name)}"`);
            for (const k of t.kids) {
                emit(k, depth + 1);
            }
        };
        for (const k of wrap || (0 === top.kids.length && 0 < top.weight)
            ? [top] : top.kids) {
            emit(k, 0);
        }
        return { text: out.join('\n') };
    }
    const paint = painter(o.style);
    const total = top.weight;
    const w = widest(rows.map((r) => r.prefix + r.name));
    const nw = widest(rows.map((r) => String(r.weight)));
    const barOf = (weight) => 0 === total ? 0
        : Math.max(1, Math.floor(weight * TREEMAP_BAR / total));
    if ('svg' === o.as) {
        return {
            text: treemapSvg(rows.map((r) => ({ ...r, bar: barOf(r.weight) })), `Treemap of ${at}: ${rows.length} tiles weighing ${total}`, o.style),
        };
    }
    return {
        text: rows.map((r) => {
            const bar = barOf(r.weight);
            return paint('rule', r.prefix) + r.name +
                ' '.repeat(w - cpLen(r.prefix + r.name)) + '  ' +
                lpad(String(r.weight), nw) + '  ' + paint('bar', '█'.repeat(bar));
        }).join('\n'),
    };
}
// The treemap's rows as the tree draws its own, each with its weight and
// a bar of whole cells.
function treemapSvg(rows, about, style) {
    const U = 24;
    const end = Math.max(...rows.map((r) => r.depth * U + 4 + cpLen(r.name) * CH));
    const wx = end + 16 + widest(rows.map((r) => String(r.weight))) * CH;
    const parts = [];
    rows.forEach((r, i) => {
        const y = i * LH;
        const x = r.depth * U + 4;
        if (0 < r.depth) {
            parts.push(svgPath(`M${(r.depth - 1) * U + 8} ${r.parent * LH + LH}` +
                `V${y + 10}H${x - 2}`, 'av-line'));
        }
        parts.push(svgText(x, y + 14, 'av-t', r.name), svgText(wx, y + 14, 'av-m', String(r.weight), 'end'));
        if (0 < r.bar) {
            parts.push(svgRect(wx + 8, y + 5, r.bar * CH, 10, 'av-bar'));
        }
    });
    const bars = Math.max(...rows.map((r) => r.bar));
    return svgDoc(wx + 8 + bars * CH + PAD, rows.length * LH + PAD, about, parts, style);
}
function drawTreemap(root, o, max, loss) {
    const built = treemapTop(root, o, loss);
    if (undefined !== built.error) {
        return { errors: [built.error] };
    }
    return treemapFigure(built.top, o.at ?? '$', o, max, false);
}
function hRows(n) {
    return 1 + n.kids.reduce((r, k) => r + hRows(k), 0);
}
// The document's own rows as a tree: `depth` levels of key below `v`.
function docTree(v, name, depth) {
    return {
        name,
        kids: 0 === depth ? [] : docKids(v).map((k) => docTree(throughDoc(throughDoc(v).peg[k]), k, depth - 1)),
    };
}
// The bases a row tree divides into without a field: one per child, or
// the whole.
function hBases(top, splitRoots) {
    const keys = top.kids.map((k) => k.name);
    return true === splitRoots
        ? keys.map((k) => ({ name: k, top, keys: [k] }))
        : [{ top, keys }];
}
// Each base packed into parts of at most `budget` rows below their
// anchor: whole subtrees side by side, and a subtree too big for one
// part opened, its children packed under it in turn.
function packRows(bases, budget) {
    const out = [];
    for (const b of bases) {
        if (0 === budget) {
            out.push({ ...b, name: b.name, chain: [] });
            continue;
        }
        const units = [];
        const add = (chain, node) => {
            if (hRows(node) <= budget) {
                units.push({ chain, node });
                return;
            }
            for (const k of node.kids) {
                add([...chain, node.name], k);
            }
        };
        for (const k of b.top.kids.filter((k) => b.keys.includes(k.name))) {
            add([], k);
        }
        const packs = [];
        for (const u of units) {
            const last = packs[packs.length - 1];
            const r = hRows(u.node);
            if (undefined !== last && last.used + r <= budget &&
                last.chain.join(SEP) === u.chain.join(SEP)) {
                last.keys.push(u.node.name);
                last.used += r;
            }
            else {
                packs.push({ chain: u.chain, keys: [u.node.name], used: r });
            }
        }
        packs.forEach((p, i) => out.push({
            name: undefined === b.name ? String(i + 1)
                : 1 === packs.length ? b.name : `${b.name}.${i + 1}`,
            top: b.top, keys: p.keys, chain: p.chain,
        }));
    }
    return out;
}
function drawDocParts(root, o, max, loss) {
    const whole = drawDoc(root, o, Infinity, loss);
    if (undefined !== whole.errors) {
        return whole;
    }
    const at = o.at ?? '$';
    const depth = o.depth || DEFAULT_DOC_DEPTH;
    const top = docTree(viewAnchor(root, at), at, depth);
    const bases = undefined === o.splitBy ? hBases(top, o.splitRoots)
        : groupedBy(top.kids.map((k) => k.name), (k) => at + '.' + k, o.splitBy, root, loss).map(([name, keys]) => ({ name, top, keys }));
    const cut = packRows(bases, o.budget ?? 0);
    const parts = [];
    for (const part of cut) {
        if (hasLineBreak(part.name)) {
            return { errors: [lineBreakFinding(at + '.' + part.keys[0])] };
        }
        const fig = drawDoc(root, {
            ...o, chain: part.chain, depth: depth - part.chain.length, only: part.keys,
        }, max, []);
        if (undefined !== fig.errors) {
            return fig;
        }
        parts.push({ name: part.name, text: fig.text });
    }
    return joinParts(o.as, parts);
}
function drawTreemapParts(root, o, max, loss) {
    const whole = drawTreemap(root, o, Infinity, loss);
    if (undefined !== whole.errors) {
        return whole;
    }
    const at = o.at ?? '$';
    const top = treemapTop(root, o, []).top;
    // A part by a field is the treemap of the items holding its value,
    // grouped and weighed afresh.
    const bases = undefined === o.splitBy ? hBases(top, o.splitRoots)
        : groupedBy(o.members ?? docKids(viewAnchor(root, at)).map((k) => at + '.' + k), (p) => p, o.splitBy, root, loss).map(([name, items]) => {
            const mine = treemapTop(root, { ...o, only: items }, []).top;
            return { name, top: mine, keys: mine.kids.map((k) => k.name) };
        });
    const parts = [];
    for (const part of packRows(bases, o.budget ?? 0)) {
        if (hasLineBreak(part.name)) {
            return { errors: [lineBreakFinding(at)] };
        }
        let node = part.top;
        for (const name of part.chain) {
            node = node.kids.find((k) => k.name === name);
        }
        const kids = node.kids.filter((k) => part.keys.includes(k.name));
        const fig = treemapFigure({
            name: [part.top.name, ...part.chain].join('.'), kids,
            weight: kids.reduce((w, t) => w + t.weight, 0),
        }, at, o, max, 0 < part.chain.length);
        if (undefined !== fig.errors) {
            return fig;
        }
        parts.push({ name: part.name, text: fig.text });
    }
    return joinParts(o.as, parts);
}
// ---------------------------------------------------------------------
// Selection by membership, and the split into parts
// Each part cut into runs of at most `budget` items: a part with no
// name (the whole figure, divided by budget alone) numbers its runs, and
// a named one, even one named by an empty value, keeps its name while
// it fits.
function budgeted(parts, budget) {
    if (0 === budget) {
        return parts;
    }
    const out = [];
    for (const part of parts) {
        const n = Math.ceil(part.items.length / budget);
        for (let i = 0; i < n; i++) {
            out.push({
                name: undefined === part.name ? String(i + 1)
                    : 1 === n ? part.name : `${part.name}.${i + 1}`,
                items: part.items.slice(i * budget, (i + 1) * budget),
            });
        }
    }
    return out;
}
// Items grouped by the value of a field each holds, the values in
// code-point order; an item without it is counted, and in no group.
function groupedBy(items, path, field, root, loss) {
    const unresolved = [];
    const of = new Map();
    for (const item of items) {
        const v = fieldOf(root, path(item), field);
        if (undefined === v) {
            unresolved.push(path(item) + '.' + field);
            continue;
        }
        of.set(v, [...(of.get(v) ?? []), item]);
    }
    addUnresolved(loss, unresolved);
    return [...of].sort(([a], [b]) => (0, keyorder_1.cmpCodePoint)(a, b));
}
// The paths a split field leaves unresolved join the row the figure
// already wrote, so one code is one row.
function addUnresolved(loss, paths) {
    const row = loss.find((l) => 'unresolved_field' === l.code);
    if (undefined === row) {
        unresolvedLoss(paths, loss);
        return;
    }
    row.detail = [...new Set([...row.detail, ...paths])]
        .sort(keyorder_1.cmpCodePoint);
    row.count = row.detail.length;
}
function selectMembers(triples, of, member, ghosts, loss) {
    // The members of a node are what it, or any node under it, links
    // to: a map of groups selects every group's members.
    const out = triples.filter((e) => under(e.from, of));
    const links = undefined === member ? out : out.filter((e) => e.key === member);
    if (0 === links.length) {
        const have = keysOf(out);
        return {
            error: finding('view_members_none', 'reference', of, undefined === member
                ? `${of} links to nothing, so it has no members to draw.`
                : `${of} has no links under ${member}.`, 0 === have.length ? undefined : 'its links: ' + have.join(', ')),
        };
    }
    const members = [...new Set(links.map((e) => e.to))].sort(keyorder_1.cmpCodePoint);
    const inside = new Set(members);
    const kept = [];
    const away = new Map();
    let outside = 0;
    for (const e of triples) {
        if (under(e.from, of)) {
            continue;
        }
        const a = inside.has(e.from);
        const b = inside.has(e.to);
        if (a && b) {
            kept.push(e);
        }
        else if (a || b) {
            outside++;
            if (ghosts) {
                kept.push(e);
                away.set(a ? e.to : e.from, '');
            }
        }
    }
    if (0 < outside && !ghosts) {
        loss.push({ code: 'edges_outside', count: outside });
    }
    return { selection: { triples: kept, members, ghosts: away } };
}
// How each kind divides. A kind missing here does not divide at all.
const SPLIT_MODES = [
    ['graph', ['by', 'roots', 'budget']],
    ['state', ['by', 'roots', 'budget']],
    ['lane', ['by', 'roots', 'budget']],
    ['tree', ['by', 'roots', 'budget']],
    ['matrix', ['by', 'roots', 'budget']],
    ['layer', ['by', 'roots', 'budget']],
    ['doc', ['by', 'roots', 'budget']],
    ['treemap', ['by', 'roots', 'budget']],
    ['sequence', ['by', 'budget']],
    ['sets', ['budget']],
    ['layers', ['budget']],
];
const SPLIT_FLAG = {
    by: '--split-by', roots: '--split-roots', budget: '--budget',
};
// The kinds whose figures are drawn from the links, and so divide by
// node, drawing a ghost for what lives elsewhere.
const EDGE_KINDS = ['graph', 'state', 'lane', 'tree', 'matrix', 'layer'];
function splitRefusal(kind, o) {
    const modes = SPLIT_MODES.find(([k]) => k === kind)?.[1] ?? [];
    const asked = [
        ['by', '' !== (o.splitBy ?? ''), 'by a field'],
        ['roots', true === o.splitRoots, 'by root'],
        ['budget', 0 < (o.budget ?? 0), 'by a budget'],
    ];
    const bad = asked.find(([mode, on]) => on && !modes.includes(mode));
    if (undefined === bad) {
        return undefined;
    }
    return 0 === modes.length
        ? finding('view_split_kind', 'reference', '$', `The ${kind} figure cannot be split into parts.`, 'kinds that split: ' + SPLIT_MODES.map(([k]) => k).join(', '))
        : finding('view_split_kind', 'reference', '$', `The ${kind} figure cannot be split ${bad[2]}.`, `the ${kind} figure splits with: ` +
            modes.map((m) => SPLIT_FLAG[m]).join(', '));
}
function splitParts(sel, root, o, loss) {
    const all = graphPaths(sel.triples, sel.members ?? [])
        .filter((p) => !sel.ghosts.has(p));
    const inner = new Set(all);
    const lab = labelsOf(all);
    const byLabel = (a, b) => (0, keyorder_1.cmpCodePoint)(lab.get(a), lab.get(b));
    const sorted = all.slice().sort(byLabel);
    let parts;
    if (undefined !== o.splitBy) {
        parts = groupedBy(sorted, (p) => p, o.splitBy, root, loss)
            .map(([name, nodes]) => ({ name, nodes }));
    }
    else {
        // Each root takes what it reaches that no earlier root took, in
        // breadth-first order; what no root reaches (a cycle with no way
        // in) is taken from its least label in the same way.
        const succ = new Map(sorted.map((p) => [p, []]));
        const entered = new Set();
        for (const e of sel.triples) {
            if (inner.has(e.from) && inner.has(e.to) && e.from !== e.to) {
                succ.get(e.from).push(e.to);
                entered.add(e.to);
            }
        }
        for (const list of succ.values()) {
            list.sort(byLabel);
        }
        const taken = new Set();
        parts = [];
        const claim = (start) => {
            const nodes = [];
            const queue = [start];
            taken.add(start);
            while (0 < queue.length) {
                const p = queue.shift();
                nodes.push(p);
                for (const q of succ.get(p)) {
                    if (!taken.has(q)) {
                        taken.add(q);
                        queue.push(q);
                    }
                }
            }
            parts.push({ name: lab.get(start), nodes });
        };
        for (const p of sorted.filter((p) => !entered.has(p))) {
            claim(p);
        }
        for (const p of sorted) {
            if (!taken.has(p)) {
                claim(p);
            }
        }
        // A budget alone cuts the walk itself, so a part holds nodes that
        // reach each other wherever the budget allows.
        if (true !== o.splitRoots) {
            parts = [{ nodes: parts.flatMap((p) => p.nodes) }];
        }
    }
    return budgeted(parts.map((p) => ({ name: p.name, items: p.nodes })), o.budget ?? 0).map((p) => ({ name: p.name, nodes: p.items }));
}
// One part's own selection: its nodes, every edge touching one of
// them, and the far end of an edge that leaves the part drawn as a
// ghost naming the part it lives in.
function partSelection(sel, parts, part) {
    const home = new Map();
    for (const p of parts) {
        for (const n of p.nodes) {
            home.set(n, p.name);
        }
    }
    const mine = new Set(part.nodes);
    const ghosts = new Map();
    const triples = sel.triples.filter((e) => mine.has(e.from) || mine.has(e.to));
    for (const e of triples) {
        for (const end of [e.from, e.to]) {
            if (!mine.has(end)) {
                ghosts.set(end, home.get(end) ?? '');
            }
        }
    }
    return { triples, members: part.nodes, ghosts };
}
// The token a split figure's file name carries, replaced by each
// part's name made safe for a file system.
exports.PART_TOKEN = '{part}';
function viewSplits(o) {
    return '' !== (o.splitBy ?? '') || true === o.splitRoots || 0 < (o.budget ?? 0);
}
// Letters, digits, `.` and `-` stand, and a name of dots alone is
// spelled in full, so distinct part names never share a file.
function viewPartFile(out, name) {
    const safe = /^\.*$/.test(name)
        ? spell(name, /[^.]/) : spell(name, /[A-Za-z0-9.-]/);
    return out.split(exports.PART_TOKEN).join(safe);
}
// The comment a part opens with when every part is printed together.
function partHead(as, name) {
    return 'svg' === as ? `<!-- part: ${name} -->`
        : `${'dot' === as ? '//' : 'text' === as ? '#' : '%%'} part: ${name}`;
}
// Parts sharing a name would be written to one file, so the split is
// refused: a run of a part divided by --budget is named `name.n`, which
// another part's value may already be.
function joinParts(as, parts) {
    const names = parts.map((p) => p.name);
    const twice = names.find((n, i) => i !== names.indexOf(n));
    if (undefined !== twice) {
        return {
            errors: [finding('view_part_names', 'reference', '$', `Two parts of the figure are both named ${twice}.`, 'parts: ' + names.join(', '))],
        };
    }
    return {
        parts,
        text: parts.map((p) => `${partHead(as, p.name)}\n${p.text}`).join('\n\n'),
    };
}
function docFailure(d, options) {
    const loaded = load(d.src, d.path, options, undefined);
    if (undefined !== loaded.errors) {
        return loaded.errors;
    }
    if (undefined !== options.at && null == viewAnchor(loaded.root, options.at)) {
        return [finding('no_path', 'reference', options.at, `${d.label} has no value at ${options.at}.`)];
    }
    return [];
}
// One evaluation, parsed and unified separately so the provenance
// recorder can stamp the parsed tree before the fixpoint runs (`why`'s
// precedent).
function load(src, path, include, prov) {
    const aontu = new aontu_1.Aontu((0, utility_1.includeOpts)(include));
    const ctx = aontu.ctx({ collect: true, prov });
    const parseOpts = null == path ? undefined : { path };
    const parsed = aontu.parse(src, parseOpts, ctx);
    if (0 < ctx.err.length || null == parsed) {
        return { errors: [(0, vet_1.failureFinding)(ctx, path, parsed)] };
    }
    if (undefined !== prov) {
        prov.writtenFrom(parsed);
    }
    const root = aontu.unify(parsed, parseOpts, ctx);
    // A document that does not stand up has no figure: the errors it
    // already has are the answer.
    if (0 < ctx.err.length || true === root?.isNil) {
        return { errors: [(0, vet_1.failureFinding)(ctx, path, root)] };
    }
    return { root, ctx };
}
// A figure of one document (or, for the poset, of a set of them).
function view(src, opts, hooks) {
    const options = opts ?? {};
    const compare = hooks?.compare ?? compareBySubsume;
    const kind = options.kind ?? 'tree';
    const loss = [];
    const done = (fig) => {
        if (undefined !== fig.errors) {
            return { verdict: 'error', kind, loss: [], errors: fig.errors };
        }
        loss.sort((a, b) => (0, keyorder_1.cmpCodePoint)(a.code, b.code));
        const lossy = loss.some((l) => !INFORMATIONAL.includes(l.code));
        return {
            verdict: lossy ? 'lossy' : 'rendered', kind, text: fig.text, loss,
            ...(0 === (fig.parts ?? []).length ? {} : { parts: fig.parts }),
        };
    };
    const profiles = PROFILES[kind];
    if (undefined === profiles) {
        return done({
            errors: [finding('view_kind_unknown', 'reference', '$', `${kind} is not a figure kind.`, 'kinds: ' + Object.keys(PROFILES).join(', '))],
        });
    }
    const as = options.as ?? profiles[0];
    if (!profiles.includes(as)) {
        return done({
            errors: [finding('view_profile_unknown', 'reference', '$', `The ${kind} figure does not render as ${as}.`, `profiles: ${profiles.join(', ')}`)],
        });
    }
    const refused = styleRefusal(options.style, as) ?? splitRefusal(kind, options);
    if (undefined !== refused) {
        return done({ errors: [refused] });
    }
    // Zero means the default, in both ports.
    const max = options.maxRows || DEFAULT_MAX_ROWS;
    if ('poset' === kind) {
        const docs = [{ src, path: options.path }, ...(options.docs ?? [])]
            .map((d, i) => ({
            src: d.src, path: d.path,
            label: d.name ?? (undefined === d.path
                ? `doc${i + 1}` : (0, node_path_1.basename)(d.path).replace(/\.aontu$/, '')),
        }));
        return done(drawPoset(docs, options, as, max, loss, compare));
    }
    if ('ladder' === kind) {
        return done(drawLadder(src, options, as, max));
    }
    const prov = 'layers' === kind
        ? (hooks?.provenance ?? (() => new provenance_1.Provenance()))() : undefined;
    const loaded = load(src, options.path, options, prov);
    if (undefined !== loaded.errors) {
        return done({ errors: loaded.errors });
    }
    return done(drawLoaded(loaded.root, loaded.ctx, prov, kind, as, options, max, loss));
}
// Each style is one profile's mechanism, and `none` is every profile's.
function styleRefusal(given, as) {
    const style = styleOf(given, as);
    const carrier = { ansi: 'text', css: 'svg' };
    if (undefined !== carrier[style] && carrier[style] !== as) {
        return finding('view_style_profile', 'reference', '$', `The ${as} profile cannot carry --style ${style}.`, `${style} is the ${carrier[style]} profile's mechanism`);
    }
    if (undefined === carrier[style] && 'none' !== style) {
        return finding('view_style_unknown', 'reference', '$', `${style} is not a style.`, 'styles: auto, none, ansi, css');
    }
    return undefined;
}
// The options naming a field or a path. An empty name is no name, as
// the Go port's zero value is.
const NAMES = [
    'groupBy', 'label', 'member', 'of', 'columns', 'countBy', 'splitBy',
    'steps', 'from', 'to', 'size',
];
function drawLoaded(root, ctx, prov, kind, as, given, max, loss) {
    const options = { ...given };
    for (const k of NAMES) {
        if ('' === options[k]) {
            delete options[k];
        }
    }
    const style = styleOf(options.style, as);
    const splitting = viewSplits(options);
    if ('doc' === kind) {
        return splitting
            ? drawDocParts(root, { ...options, as, style }, max, loss)
            : drawDoc(root, { ...options, as, style }, max, loss);
    }
    if ('lattice' === kind) {
        return drawLattice(root, { ...options, as, style }, max, loss);
    }
    if ('layers' === kind) {
        return drawLayers(prov, root, options.path, { ...options, as, style }, max, loss);
    }
    if ('sets' === kind || 'sequence' === kind) {
        const missing = 'sets' === kind
            ? undefined === options.sets || undefined === options.member
            : undefined === options.steps || undefined === options.from ||
                undefined === options.to;
        if (missing) {
            return {
                errors: 'sets' === kind
                    ? [finding('view_sets_required', 'reference', '$', 'The set panel needs --sets and --member.')]
                    : [finding('view_steps_required', 'reference', '$', 'The sequence needs --steps, --from and --to.')],
            };
        }
        if ('sequence' === kind) {
            // The steps are generated alone: a model whose schema half is
            // not concrete can still list its sequences.
            const steps = viewAnchor(root, options.steps);
            if (null == steps) {
                return {
                    errors: [finding('no_path', 'reference', options.steps, `The path ${options.steps} names nothing in this document.`)],
                };
            }
            const before = ctx.err.length;
            const listed = (0, genwrite_1.genPlain)(steps, ctx);
            if (before < ctx.err.length) {
                return { errors: [(0, vet_1.engineFinding)(ctx.err[before], ctx, '$')] };
            }
            return drawSequence(listed, {
                from: options.from, to: options.to,
                label: options.label, at: options.steps, as, style,
                splitBy: options.splitBy, budget: options.budget,
            }, max, loss);
        }
        // GENERATION CAN FAIL WHERE UNIFICATION DID NOT: the panel reads
        // generated values, so a document that is not concrete is an
        // error here, exactly as `aontu file.aontu` on it is.
        const before = ctx.err.length;
        const value = (0, genwrite_1.genPlain)(root, ctx);
        if (before < ctx.err.length) {
            return {
                errors: [(0, vet_1.engineFinding)(ctx.err[before], ctx, '$')],
            };
        }
        return drawSets(value, {
            sets: options.sets, member: options.member,
            universe: options.universe, minDegree: options.minDegree,
            maxCols: options.maxCols, as, style, budget: options.budget,
        }, max, loss);
    }
    let sel = {
        triples: triplesOf((0, graph_1.graphOf)(root), options.at, loss), ghosts: new Map(),
    };
    if (undefined !== options.columns) {
        // A link written as a column is the entity's own relationship,
        // named by the column.
        const tail = '.' + options.columns;
        sel.triples = sel.triples.map((e) => e.from.endsWith(tail)
            ? { ...e, from: e.from.slice(0, -tail.length) } : e);
    }
    if (undefined !== options.of) {
        const picked = selectMembers(sel.triples, options.of, options.member, true === options.ghosts && EDGE_KINDS.includes(kind), 'treemap' === kind ? [] : loss);
        if (undefined !== picked.error) {
            return { errors: [picked.error] };
        }
        sel = picked.selection;
    }
    if ('treemap' === kind) {
        const o = {
            at: options.at, depth: options.depth, groupBy: options.groupBy,
            size: options.size, members: sel.members, as, style,
            splitBy: options.splitBy, splitRoots: options.splitRoots,
            budget: options.budget,
        };
        return splitting
            ? drawTreemapParts(root, o, max, loss) : drawTreemap(root, o, max, loss);
    }
    const decls = (0, graph_1.declsOf)(root);
    // An empty relation name is no relation, so both ports read it as
    // "every relation" rather than one that names nothing.
    const relation = options.relation || undefined;
    const relations = options.relations ?? [];
    const roots = options.roots ?? [];
    // The relation a matrix or a layer figure is drawn over, as the whole
    // figure picks it; a part is drawn over the same one.
    const picked = pickRelation(relation, keysOf(sel.triples)).relation;
    const draw = (s, rows, into, inPart, partRoots) => {
        const members = s.members ?? [];
        const rels = inPart ? [] : relations;
        if ('graph' === kind) {
            return drawGraph(s.triples, decls, root, {
                relations: rels, groupBy: options.groupBy, label: options.label, as,
                style, members, ghosts: s.ghosts, columns: options.columns,
                counts: options.counts, countBy: options.countBy,
                collapse: options.collapse,
            }, rows, into);
        }
        if ('state' === kind) {
            return drawState(s.triples, root, {
                relations: rels, label: options.label, as, style, members,
                ghosts: s.ghosts, roots: partRoots, named: 0 < roots.length,
            }, rows, into);
        }
        if ('lane' === kind) {
            return drawLane(s.triples, root, {
                relations: rels, groupBy: options.groupBy, label: options.label,
                layers: options.layers ?? [], as, style, members, ghosts: s.ghosts,
                counts: options.counts, countBy: options.countBy,
            }, rows, into);
        }
        if ('matrix' === kind) {
            return drawMatrix(s.triples, decls, {
                relation: inPart ? picked : relation, order: options.order ?? 'canon',
                closure: true === options.closure, as, style, ghosts: s.ghosts,
                members, picked: inPart,
            }, rows, into);
        }
        if ('layer' === kind) {
            return drawLayer(s.triples, root, {
                relation, groupBy: options.groupBy, layers: options.layers ?? [],
                edges: options.edges, as, style, counts: options.counts,
                countBy: options.countBy, ghosts: s.ghosts, members,
            }, rows, into);
        }
        return drawTree(collapse(s.triples, relation), relation, partRoots, rows, as, style, { ghosts: s.ghosts, members, rest: inPart });
    };
    if (!splitting) {
        return draw(sel, max, loss, false, roots);
    }
    // THE WHOLE FIGURE IS DRAWN FIRST, for its refusals and its loss
    // report; each part is then drawn on its own, under the row cap the
    // whole figure was spared.
    const whole = draw(sel, Infinity, loss, false, roots);
    if (undefined !== whole.errors) {
        return whole;
    }
    // The parts divide the edges the figure draws: its relations, and for
    // a tree with named roots only what those roots reach.
    const keys = ['graph', 'state', 'lane'].includes(kind) ? relations
        : 'tree' === kind ? (undefined === relation ? [] : [relation])
            : [picked];
    let scoped = 0 === keys.length ? sel : {
        ...sel, triples: sel.triples.filter((e) => keys.includes(e.key)),
    };
    if ('tree' === kind && 0 < roots.length) {
        const reached = new Set(roots);
        const drawn = collapse(scoped.triples, relation);
        for (let grew = true; grew;) {
            grew = false;
            for (const e of drawn) {
                if (reached.has(e.from) && !reached.has(e.to)) {
                    reached.add(e.to);
                    grew = true;
                }
            }
        }
        scoped = {
            ...scoped,
            triples: scoped.triples.filter((e) => reached.has(e.from) && reached.has(e.to)),
            members: (scoped.members ?? []).filter((m) => reached.has(m)),
        };
    }
    const cut = splitParts(scoped, root, options, loss);
    const broken = cut.find((p) => hasLineBreak(p.name));
    if (undefined !== broken) {
        return { errors: [lineBreakFinding(broken.nodes[0])] };
    }
    const parts = [];
    for (const part of cut) {
        // A matrix part keeps every edge touching it, so a mirror under a
        // declared inverse is still seen.
        const fig = draw(partSelection('matrix' === kind ? sel : scoped, cut, part), max, [], true, roots.filter((r) => part.nodes.includes(r)));
        if (undefined !== fig.errors) {
            return fig;
        }
        parts.push({ name: part.name, text: fig.text });
    }
    return joinParts(as, parts);
}
// The tree view of one document: `view` with the kind fixed.
function viewTree(src, opts) {
    return view(src, { ...(opts ?? {}), kind: 'tree' });
}
const DECL_TEXT = [
    'kind', 'as', 'out', 'at', 'relation', 'order', 'groupBy', 'label',
    'sets', 'member', 'universe', 'edges', 'of', 'columns', 'countBy',
    'splitBy', 'steps', 'from', 'to', 'size',
];
// The options whose values are a closed set. A view document is the
// artifact CI reads, so a typo here is a refusal rather than a silent
// fall back to the default.
const DECL_ENUM = {
    order: ['canon', 'partition'],
    edges: ['upward', 'all', 'none'],
};
const DECL_COUNT = [
    'maxRows', 'maxCols', 'minDegree', 'minSize', 'depth', 'budget',
];
const DECL_FLAG = ['closure', 'ghosts', 'counts', 'collapse', 'splitRoots'];
const DECL_LIST = ['roots', 'relations', 'layers'];
const DECL_KEYS = [...DECL_TEXT, ...DECL_COUNT, ...DECL_FLAG, ...DECL_LIST]
    .sort(keyorder_1.cmpCodePoint);
function documentFinding(path, message, note) {
    return finding('view_document_shape', 'reference', path, message, note);
}
function planOf(name, decl, at) {
    const where = `${at}.${name}`;
    const errors = [];
    if (null == decl || 'object' !== typeof decl || Array.isArray(decl)) {
        return { errors: [documentFinding(where, 'A view declaration is not a map.')] };
    }
    const opts = {};
    for (const key of Object.keys(decl).sort(keyorder_1.cmpCodePoint)) {
        const value = decl[key];
        if (DECL_TEXT.includes(key)) {
            if ('string' !== typeof value) {
                errors.push(documentFinding(`${where}.${key}`, `${key} must be a string.`));
                continue;
            }
            opts[key] = value;
        }
        else if (DECL_COUNT.includes(key)) {
            if ('number' !== typeof value || !Number.isInteger(value) || 0 > value) {
                errors.push(documentFinding(`${where}.${key}`, `${key} must be a whole number, zero or more.`));
                continue;
            }
            opts[key] = value;
        }
        else if (DECL_FLAG.includes(key)) {
            if ('boolean' !== typeof value) {
                errors.push(documentFinding(`${where}.${key}`, `${key} must be true or false.`));
                continue;
            }
            opts[key] = value;
        }
        else if (DECL_LIST.includes(key)) {
            if (!Array.isArray(value) || !allStrings(value)) {
                errors.push(documentFinding(`${where}.${key}`, `${key} must be a list of strings.`));
                continue;
            }
            opts[key] = value;
        }
        else {
            errors.push(documentFinding(`${where}.${key}`, `${key} is not a view option.`, 'options: ' + DECL_KEYS.join(', ')));
        }
    }
    for (const key of Object.keys(DECL_ENUM)) {
        const value = opts[key];
        if (undefined !== value && !DECL_ENUM[key].includes(value)) {
            errors.push(documentFinding(`${where}.${key}`, `${value} is not a ${key}.`, `${key}: ${DECL_ENUM[key].join(', ')}`));
        }
    }
    const kind = opts.kind;
    if (undefined === kind) {
        errors.push(documentFinding(where, 'A view declaration must name its kind.', 'kinds: ' + Object.keys(PROFILES).join(', ')));
    }
    else if (undefined === PROFILES[kind]) {
        errors.push(documentFinding(`${where}.kind`, `${kind} is not a figure kind.`, 'kinds: ' + Object.keys(PROFILES).join(', ')));
    }
    else if ('poset' === kind) {
        errors.push(documentFinding(`${where}.kind`, 'A view document draws figures of one document; ' +
            'the poset compares several.'));
    }
    const profiles = undefined === kind ? undefined : PROFILES[kind];
    const as = opts.as ?? profiles?.[0];
    if (undefined !== profiles && undefined !== as && !profiles.includes(as)) {
        errors.push(documentFinding(`${where}.as`, `The ${kind} figure does not render as ${as}.`, `profiles: ${profiles.join(', ')}`));
    }
    const out = opts.out;
    if (undefined === out || '' === out) {
        errors.push(documentFinding(where, 'A view declaration must name the file it draws into, as out.'));
    }
    else if (hasLineBreak(out)) {
        errors.push(documentFinding(`${where}.out`, 'A file name cannot hold a line terminator.'));
    }
    else if (viewSplits(opts) !== out.includes(exports.PART_TOKEN)) {
        errors.push(documentFinding(`${where}.out`, viewSplits(opts)
            ? `A split figure writes one file per part, so out must hold ${exports.PART_TOKEN}.`
            : `Only a split figure's out holds ${exports.PART_TOKEN}.`));
    }
    if (0 < errors.length) {
        return { errors };
    }
    return {
        plan: {
            name, kind: kind, as: as, out: out,
            max: opts.maxRows || DEFAULT_MAX_ROWS, opts,
        },
        errors: [],
    };
}
function viewSet(src, opts, hooks) {
    const options = opts ?? {};
    const at = options.views;
    if (undefined === at || '' === at) {
        return {
            verdict: 'error', views: [],
            errors: [documentFinding('$', 'The view document needs the path of ' +
                    'the map that declares the figures; name it with --views.')],
        };
    }
    const prov = (hooks?.provenance ?? (() => new provenance_1.Provenance()))();
    const loaded = load(src, options.path, options, prov);
    if (undefined !== loaded.errors) {
        return { verdict: 'error', views: [], errors: loaded.errors };
    }
    const root = loaded.root;
    const ctx = loaded.ctx;
    // THE DECLARATIONS GENERATE ALONE: a model whose schema half is not
    // concrete still has figures, and a figure that reads generated
    // values generates what it reads.
    const node = (0, vet_1.anchorAt)(root, at);
    let declared = undefined;
    if (null != node) {
        const before = ctx.err.length;
        declared = (0, genwrite_1.genPlain)(node, ctx);
        if (before < ctx.err.length) {
            return {
                verdict: 'error', views: [],
                errors: [(0, vet_1.engineFinding)(ctx.err[before], ctx, at)],
            };
        }
    }
    if (null == declared || 'object' !== typeof declared || Array.isArray(declared)) {
        return {
            verdict: 'error', views: [],
            errors: [documentFinding(at, 'The view declarations are not a map.')],
        };
    }
    const plans = [];
    const errors = [];
    for (const name of Object.keys(declared).sort(keyorder_1.cmpCodePoint)) {
        const planned = planOf(name, declared[name], at);
        errors.push(...planned.errors);
        if (undefined !== planned.plan) {
            plans.push(planned.plan);
        }
    }
    if (0 < errors.length) {
        return { verdict: 'error', views: [], errors };
    }
    const views = plans.map((plan) => {
        const loss = [];
        // The style is the set's, since a declaration cannot name one.
        const each = {
            ...plan.opts, path: options.path, trust: options.trust,
            textExt: options.textExt, bytesExt: options.bytesExt, hostVars: options.hostVars,
            style: options.style, readByExtension: options.readByExtension,
        };
        // A Val tree generates once: the declarations were generated from
        // this one, so a figure that generates draws from a fresh
        // evaluation of the same source, which stands up as this one did.
        const own = 'sets' === plan.kind || 'sequence' === plan.kind
            ? load(src, options.path, options, undefined) : loaded;
        const refused = styleRefusal(options.style, plan.as) ??
            splitRefusal(plan.kind, each);
        const fig = undefined !== refused ? { errors: [refused] }
            : 'ladder' === plan.kind
                ? drawLadder(src, each, plan.as, plan.max)
                : drawLoaded(own.root, own.ctx, prov, plan.kind, plan.as, each, plan.max, loss);
        if (undefined !== fig.errors) {
            return {
                name: plan.name, kind: plan.kind, out: plan.out,
                verdict: 'error', loss: [], errors: fig.errors,
            };
        }
        loss.sort((a, b) => (0, keyorder_1.cmpCodePoint)(a.code, b.code));
        const lossy = loss.some((l) => !INFORMATIONAL.includes(l.code));
        return {
            name: plan.name, kind: plan.kind, out: plan.out,
            verdict: (lossy ? 'lossy' : 'rendered'),
            text: fig.text, loss,
            ...(0 === (fig.parts ?? []).length ? {} : { parts: fig.parts }),
        };
    });
    const verdict = views.some((v) => 'error' === v.verdict)
        ? 'error' : views.some((v) => 'lossy' === v.verdict) ? 'lossy' : 'rendered';
    return { verdict, views };
}
//# sourceMappingURL=view.js.map