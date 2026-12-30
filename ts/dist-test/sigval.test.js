"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
const Fs = __importStar(require("node:fs"));
const Path = __importStar(require("node:path"));
const node_test_1 = require("node:test");
const expect_1 = require("./expect");
require("../dist/aontu");
const ctx_1 = require("../dist/ctx");
const unify_1 = require("../dist/unify");
const site_1 = require("../dist/site");
const sig_1 = require("../dist/sig");
const sigval_1 = require("../dist/sigval");
const FILES = Path.join(__dirname, '..', '..', 'test', 'spec', 'files');
function fixture(name) {
    const lines = Fs.readFileSync(Path.join(FILES, name), 'utf8').split(/\r?\n/)
        .filter((line) => '' !== line && !line.startsWith('#'));
    (0, expect_1.expect)(0 < lines.length).equal(true);
    return lines.map((line) => line.split('\t'));
}
function member(src) {
    const ctx = new ctx_1.AontuContext({ err: [], collect: true });
    return { ctx, val: new unify_1.Unify('x: ' + src, undefined, ctx).res.peg.x };
}
function settled(src) {
    const { ctx, val } = member(src);
    if (0 < ctx.err.length || true !== val.done) {
        throw new Error('not a value: ' + src);
    }
    return { ctx, val };
}
function tableValues() {
    const texts = new Set();
    for (const name of Object.keys(sig_1.funcSig)) {
        for (const a of sig_1.funcSig[name].args) {
            for (const g of a.group ?? [a]) {
                texts.add(g.type);
            }
        }
    }
    return [...texts];
}
// The bare words of a value the language reads as strings, as it does a
// misspelt kind. A call's name and a key are no words here.
function strayWords(text) {
    const bare = text.replace(/"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'/g, '""');
    return (bare.match(/[A-Za-z_]\w*\b(?!\s*\(|\??:)/g) ?? [])
        .filter((word) => true === sigval_1.sigHooks.parse(word).isString);
}
function refusal(text) {
    try {
        (0, sigval_1.sigValue)(text);
    }
    catch (err) {
        return String(err.message);
    }
    return '';
}
(0, node_test_1.describe)('sigval', () => {
    (0, node_test_1.test)('every-declared-value-is-the-one-the-fixture-holds', () => {
        const canons = new Map(fixture('signature-values.txt'));
        const texts = tableValues();
        (0, expect_1.expect)(0 < texts.length).equal(true);
        (0, expect_1.expect)([...canons.keys()].sort()).equal([...texts].sort());
        for (const text of texts) {
            const decl = (0, sigval_1.sigValue)(text);
            (0, expect_1.expect)(text + '\t' + decl.val.canon).equal(text + '\t' + canons.get(text));
            (0, expect_1.expect)(decl.text).equal(text);
            (0, expect_1.expect)(strayWords(text)).equal([]);
        }
    });
    (0, node_test_1.test)('a-misspelt-kind-is-seen', () => {
        (0, expect_1.expect)(strayWords('integer | strnig')).equal(['strnig']);
        (0, expect_1.expect)(strayWords('string & len(intger)')).equal(['intger']);
        (0, expect_1.expect)(strayWords('"asc" | \'desc\' | re("a") | null | true')).equal([]);
    });
    (0, node_test_1.test)('every-verdict-is-the-one-the-fixture-holds', () => {
        const args = new Map();
        const wrong = [];
        for (const [text, src, want] of fixture('signature-trials.txt')) {
            const arg = args.get(src) ?? member(src).val;
            args.set(src, arg);
            const got = (0, sigval_1.declFits)((0, sigval_1.sigValue)(text), arg) ? 'fits' : 'refused';
            if (got !== want) {
                wrong.push([text, src, got].join('\t'));
            }
        }
        (0, expect_1.expect)(wrong).equal([]);
    });
    (0, node_test_1.test)('the-comparison-answers-as-the-unification-does', () => {
        const args = [...new Set(fixture('signature-trials.txt').map((row) => row[1]))]
            .map((src) => ({ src, val: member(src).val })).filter(({ val }) => true === val.isScalar);
        const wrong = [];
        const verdicts = new Set();
        for (const text of tableValues()) {
            const decl = (0, sigval_1.sigValue)(text);
            for (const arm of decl.arms.filter((a) => 'scalar' === a.kind)) {
                for (const { src, val } of args) {
                    const got = (0, sigval_1.declFits)({ ...decl, arms: [arm], top: false }, val);
                    verdicts.add(got);
                    if (got !== (0, sigval_1.sigTrial)(arm.val, val)) {
                        wrong.push(arm.val.canon + ' against ' + src);
                    }
                }
            }
        }
        (0, expect_1.expect)(verdicts.size).equal(2);
        (0, expect_1.expect)(wrong).equal([]);
    });
    (0, node_test_1.test)('a-declared-value-is-split-by-its-choices', () => {
        const cases = [
            ['any', ['top'], true, false],
            ['any|string', ['top', 'scalar'], true, false],
            ['string & empty()', ['scalar'], false, true],
            ['path', ['scalar'], false, true],
            ['number|semver', ['scalar', 'scalar'], false, true],
            ['map|list', ['map', 'list'], false, false],
            ['string|map', ['scalar', 'map'], false, false],
            ['number|constraint', ['scalar', 'constraint'], false, false],
            ['integer & min(0)', ['other'], false, true],
            ['(integer|biginteger) & min(0)', ['other', 'other'], false, true],
            ['"asc" | "desc"', ['other', 'other'], false, true],
            ['empty()', ['other'], false, true],
            ['constraint', ['constraint'], false, false],
            ['string & len(2)', ['other'], false, true],
            ['boolean & must(true, "m")', ['other'], false, true],
            ['1 | null | (map | "a")', ['other', 'other', 'map', 'other'], false, false],
        ];
        for (const [text, kinds, top, scalarOnly] of cases) {
            const decl = (0, sigval_1.sigValue)(text);
            (0, expect_1.expect)([text, decl.arms.map((a) => a.kind), decl.top, decl.scalarOnly])
                .equal([text, kinds, top, scalarOnly]);
            (0, expect_1.expect)((0, sigval_1.sigValue)(text) === decl).equal(true);
        }
    });
    (0, node_test_1.test)('a-declared-value-has-no-site', () => {
        const sites = (root) => {
            const out = [];
            const seen = new Set();
            const visit = (v) => {
                if (null == v || 'object' !== typeof v || seen.has(v)) {
                    return;
                }
                seen.add(v);
                if (v instanceof site_1.Site) {
                    out.push(v);
                }
                ;
                [...(v instanceof Map ? [...v.entries()].flat() : []), ...Object.values(v)].forEach(visit);
            };
            visit(root);
            return out;
        };
        for (const text of ['integer & min(0)', '"asc" | "desc"', 'string & len(integer & max(3))',
            'boolean & must({a: true}, "m")', 'number & neq(1) & neq(2)']) {
            const found = sites((0, sigval_1.sigValue)(text).val);
            (0, expect_1.expect)(0 < found.length).equal(true);
            for (const s of found) {
                (0, expect_1.expect)([s.row, s.col, s.len, s.src, s.url]).equal([-1, -1, -1, '', '']);
            }
        }
    });
    (0, node_test_1.test)('only-a-value-fits', () => {
        const open = ['string', 'any', 'min(1)', '1 | 2', '*1 | integer', 'constraint', 'map']
            .map((src) => settled(src).val);
        for (const arg of [undefined, null, sigval_1.sigHooks.parse('nil'), ...open]) {
            for (const text of ['number|constraint', 'map|list', 'integer & min(0)']) {
                (0, expect_1.expect)([arg?.canon, text, (0, sigval_1.declFits)((0, sigval_1.sigValue)(text), arg)]).equal([arg?.canon, text, false]);
            }
            (0, expect_1.expect)((0, sigval_1.declFits)((0, sigval_1.sigValue)('any'), arg)).equal(true);
        }
        (0, expect_1.expect)((0, sigval_1.declFits)((0, sigval_1.sigValue)('map'), settled('{a: string}').val)).equal(true);
        (0, expect_1.expect)((0, sigval_1.declFits)((0, sigval_1.sigValue)('list'), settled('[&: number]').val)).equal(true);
    });
    // A trial of these would read a path from a root it has not got.
    (0, node_test_1.test)('a-bag-is-never-tried', () => {
        for (const src of ['{a: 1, &: $.b}', '[1, &: $.b]', '{}', '[]']) {
            const arg = sigval_1.sigHooks.parse(src);
            for (const text of ['integer & min(0)', '"asc" | 1', 'empty()', 'boolean & must(true, "m")',
                'constraint']) {
                (0, expect_1.expect)([src, text, (0, sigval_1.declFits)((0, sigval_1.sigValue)(text), arg)]).equal([src, text, false]);
            }
        }
    });
    (0, node_test_1.test)('a-trial-is-judged-by-generation', () => {
        const cases = [
            ['path & re("^z")', 'path($.a)', false],
            ['path & re("a$")', 'path($.a)', true],
            ['integer & must(min(3), "m")', '2', false],
            ['integer & must(min(3), "m")', '4', true],
            ['boolean & must(true, "m")', 'false', false],
            ['boolean & must(true, "m")', 'true', true],
            ['null | false', 'null', true],
            ['integer & min(0)', '1 & gen({as: "string"})', true],
            ['string & empty() & max("m")', '"" & string & empty() & gen({empty: "omit"})', true],
            ['integer & min(0)', 'hide(1)', true],
            ['format("date") | re("a")', 'path($.a)', false],
            ['format("date") | neq("a")', 'path($.a)', false],
            ['path | neq(1) | format("date")', 'path($.a)', false],
        ];
        for (const [text, src, want] of cases) {
            (0, expect_1.expect)([text, src, (0, sigval_1.declFits)((0, sigval_1.sigValue)(text), settled(src).val)]).equal([text, src, want]);
        }
    });
    (0, node_test_1.test)('a-slot-has-the-value-its-signature-declares', () => {
        const text = (fn, i) => (0, sigval_1.sigDecl)(fn, i)?.text;
        const { lower, neq, match, nof } = sig_1.funcSig;
        (0, expect_1.expect)([0, 1, 2, 3].map((i) => text('lower', i)))
            .equal([...lower.args.map((a) => a.type), undefined]);
        (0, expect_1.expect)([0, 1, 7].map((i) => text('neq', i))).equal(Array(3).fill(neq.args[0].type));
        const pair = match.args[1].group.map((g) => g.type);
        (0, expect_1.expect)([0, 1, 2, 3, 4].map((i) => text('match', i)))
            .equal([match.args[0].type, ...pair, ...pair]);
        (0, expect_1.expect)(text('nof', 0)).equal(nof.args[0].type);
        (0, expect_1.expect)(text('nof', 5)).equal(nof.args[1].group[0].type);
        (0, expect_1.expect)(text('empty', 0)).equal(undefined);
        (0, expect_1.expect)(text('nosuch', 0)).equal(undefined);
        (0, expect_1.expect)((0, sigval_1.sigFits)('range', 0, settled('3').val)).equal(true);
        (0, expect_1.expect)((0, sigval_1.sigFits)('range', 0, settled('"3"').val)).equal(false);
        (0, expect_1.expect)((0, sigval_1.sigFits)('at', 4, settled('"k"').val)).equal(true);
        (0, expect_1.expect)((0, sigval_1.sigFits)('at', 4, settled('1.5').val)).equal(false);
        (0, expect_1.expect)((0, sigval_1.sigFits)('empty', 0, settled('1').val)).equal(false);
    });
    (0, node_test_1.test)('a-trial-touches-neither-the-document-nor-the-argument', () => {
        const texts = ['integer & min(9)', 'string & re("a") | map', 'path & re("a")',
            'boolean & must(true, "m") | list', 'string'];
        for (const src of ['{a: 1}', 'close({a: 1, c: 2})', '{&: number, a: 1}', '[1, 2]', '""', '3',
            '{a: 1} & gen({})', 'meta("a", {doc: "x"})']) {
            const { ctx, val } = settled(src);
            const state = () => JSON.stringify([
                ctx.err.length, ctx._depth.n, ctx._depth.spent, ctx._depth.cycles, ctx.seen, [...ctx._keyed],
                [...ctx._undecided], ctx._read.length, ctx._trials.n, ctx._trialMode, ctx.explain,
                undefined === ctx.prov, val.canon, val.inspect(), Object.keys(val.peg ?? {}),
                val.spread?.cj?.inspect(), val.meta?.doc?.length, val.genopts,
            ]);
            const before = state();
            for (const text of texts) {
                const canon = (0, sigval_1.sigValue)(text).val.canon;
                (0, sigval_1.declFits)((0, sigval_1.sigValue)(text), val);
                (0, expect_1.expect)((0, sigval_1.sigValue)(text).val.canon).equal(canon);
            }
            (0, expect_1.expect)(state()).equal(before);
        }
    });
    (0, node_test_1.test)('a-text-that-declares-no-value-is-refused', () => {
        const refused = {
            'does not parse': ['', ' ', 'min(', '"a', '& 1', '@"x"', '@"aontu:gen"', '#x'],
            'holds what a declaration can\'t': ['nil', 'minn(0)', 'min()', 'min(0, 1)', 'integer & minn(0)',
                '$.a', '.a', '{a: .b}', 'min($.a)', 'integer & min($.a)', 'integer & must($.a, "m")',
                'integer & must(maybe($.a), "m")', '%a', '{%a: 1, b: 1}', '$x', '_', '*1 | integer', 'len(*3)',
                'upper("a")', 'semver("1.2.3")', 'path($.a)', '1 + 1', 'type(1)', 'close({a: 1})', 'acyclic()',
                'relate()', 'min(string)', 'format("nosuch")', '{&: $.a}', '[any, nil]', 'string string',
                '{a: integer}', '{}', '[integer]', '[&: integer]', 'string | {a: integer}', 'any | [1]',
                'list & len(min(2))', '(map|list) & unique()', 'len(1)', 'unique()', 'must(1, "m")',
                'constraint & min(1)', 'constraint & min($.a)'],
            'does not settle': ['1 & 2', 'integer & "a"', 'integer & max(1) & min(2)', 'semver & min("1.0.0")',
                'integer & unique()'],
        };
        for (const why of Object.keys(refused)) {
            for (const text of refused[why]) {
                const want = 'signature: a declared value ' + why + ': ' + text;
                (0, expect_1.expect)(refusal(text)).equal(want);
                (0, expect_1.expect)(refusal(text)).equal(want);
            }
        }
    });
    (0, node_test_1.test)('a-declared-value-that-asks-for-itself-is-refused', () => {
        const lines = [
            'selfone(n: integer & selfone(0)) : any',
            'selftwo(s: string, ...n: (trial any, selfthree("a"))) : any',
            'selfthree(n: map | selftwo(1)) : any',
        ];
        const sigs = lines.map(sig_1.parseSigLine);
        try {
            sigs.forEach((sig) => sig_1.funcSig[sig.name] = sig);
            for (const text of ['integer & selfone(0)', 'selfthree("a")', 'map | selftwo(1)']) {
                (0, expect_1.expect)(refusal(text)).equal('signature: a declared value asks for itself: ' + text);
            }
            (0, expect_1.expect)(refusal('selfone(0)'))
                .equal('signature: a declared value holds what a declaration can\'t: selfone(0)');
            (0, expect_1.expect)(refusal('"integer & selfone(0)"')).equal('');
        }
        finally {
            sigs.forEach((sig) => delete sig_1.funcSig[sig.name]);
        }
    });
});
//# sourceMappingURL=sigval.test.js.map