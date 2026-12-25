"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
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
const node_test_1 = require("node:test");
const Assert = __importStar(require("node:assert"));
const Fs = __importStar(require("node:fs"));
const Path = __importStar(require("node:path"));
const aontu_1 = require("../dist/aontu");
const vet_1 = require("../dist/vet");
const admit_1 = require("../dist/admit");
const ConjunctVal_1 = require("../dist/val/ConjunctVal");
const SPEC_DIR = Path.join(__dirname, '..', '..', 'test', 'spec');
function unescape(s) {
    let out = '';
    for (let i = 0; i < s.length; i++) {
        const c = s[i];
        if ('\\' === c && i + 1 < s.length) {
            const n = s[++i];
            out += 'n' === n ? '\n' : 't' === n ? '\t' : n;
        }
        else {
            out += c;
        }
    }
    return out;
}
function loadVetRows() {
    const rows = [];
    for (const file of Fs.readdirSync(SPEC_DIR).filter((f) => f.endsWith('.tsv')).sort()) {
        const text = Fs.readFileSync(Path.join(SPEC_DIR, file), 'utf8');
        for (const line of text.split('\n').map((l) => l.replace(/\r$/, ''))) {
            if ('' === line || line.startsWith('#')) {
                continue;
            }
            const parts = line.split('\t');
            if ('vet' !== parts[1] || parts.length < 5) {
                continue;
            }
            const expect = JSON.parse(unescape(parts[4]));
            const opts = expect.opts ?? {};
            if (null != opts.at || true === opts.closed ||
                true === opts.partial || null != opts.maxErrors) {
                continue;
            }
            // A row whose source names the shared fixtures loads files; the
            // one-document form would have to resolve them from a different
            // base, which is a difference in the TEST rather than in the
            // engines.
            const schema = unescape(parts[2]);
            const data = unescape(parts[3]);
            if (schema.includes('__FIXTURES__') || data.includes('__FIXTURES__')) {
                continue;
            }
            rows.push({ file, name: parts[0], schema, data, opts });
        }
    }
    return rows;
}
// Does the one document stand up: does it evaluate to a concrete
// value? `collect` so a failure is recorded rather than thrown, which
// is the same mode vet's own passes use.
function evalAccepts(src, trust) {
    const aontu = new aontu_1.Aontu(undefined === trust ? undefined : { trust });
    const ctx = aontu.ctx({ collect: true });
    let out;
    try {
        out = aontu.generate(src, undefined, ctx);
    }
    catch {
        return false;
    }
    return 0 === ctx.err.length && undefined !== out;
}
// Under --no-fill or --exact-numbers the data is a value read its own
// way, so the one-document form is the meet of the schema's parse and the
// data's, and --no-fill asks the admission trial.
function evalByValue(row) {
    const aontu = new aontu_1.Aontu();
    const sctx = aontu.ctx({ collect: true });
    const sval = aontu.parse(row.schema, {}, sctx);
    const dctx = aontu.ctx({ collect: true });
    const dval = aontu.parse(row.data, { exactNumbers: true === row.opts.exactNumbers }, dctx);
    if (0 < sctx.err.length || 0 < dctx.err.length) {
        return false;
    }
    if (true === row.opts.noFill) {
        return (0, admit_1.admits)(aontu, sval, dval);
    }
    const ctx = aontu.ctx({ collect: true });
    const met = aontu.unify(new ConjunctVal_1.ConjunctVal({ peg: [sval, dval] }, ctx), undefined, ctx);
    const gctx = aontu.ctx({ collect: true });
    gctx.root = met;
    const out = 0 === ctx.err.length ? met.gen(gctx) : undefined;
    return undefined !== out && 0 === gctx.err.length;
}
// A document that USES a name it does not DECLARE has no single-document
// spelling: concatenation would hand it the other document's declaration,
// and a name does not cross between documents. Checking the union would
// then be checking a different question from the one the row asks.
const ALIAS_USE_RE = /%[A-Za-z_][A-Za-z0-9_]*(?:-[A-Za-z0-9_]+)*/g;
function declaredNames(src) {
    const declared = new Set();
    for (const line of src.split('\n')) {
        const m = /^\s*(%[A-Za-z_][A-Za-z0-9_-]*)\s*=/.exec(line);
        if (null != m) {
            declared.add(m[1]);
        }
    }
    return declared;
}
function borrowsAName(src) {
    const declared = declaredNames(src);
    for (const use of src.match(ALIAS_USE_RE) ?? []) {
        if (!declared.has(use)) {
            return true;
        }
    }
    return false;
}
// A NAME DECLARED IN BOTH has no single-document spelling either:
// concatenation REdeclares it, which asks a different question.
function sharesADeclaration(schema, data) {
    const both = declaredNames(schema);
    for (const name of declaredNames(data)) {
        if (both.has(name)) {
            return true;
        }
    }
    return false;
}
function union(schema, data) {
    if (borrowsAName(schema) || borrowsAName(data) ||
        sharesADeclaration(schema, data)) {
        return undefined;
    }
    if (statementForm(schema) && statementForm(data)) {
        return schema + '\n' + data + '\n';
    }
    if (schema.includes('$.') || data.includes('$.')) {
        return undefined;
    }
    return wrap(schema) + '\n' + wrap(data) + '\n';
}
// Written as key statements at the root, rather than as one literal.
function statementForm(src) {
    const t = src.trim();
    if (t.startsWith('{') || t.startsWith('[')) {
        return false;
    }
    const aontu = new aontu_1.Aontu();
    const ctx = aontu.ctx({ collect: true });
    try {
        return true === aontu.unify(src, undefined, ctx)?.isMap;
    }
    catch {
        return false;
    }
}
function wrap(src) {
    const t = src.trim();
    if (t.startsWith('{') || t.startsWith('[')) {
        return 'veteval: ' + t;
    }
    return statementForm(src)
        ? 'veteval: {\n' + src + '\n}'
        : 'veteval: (' + t + ')';
}
(0, node_test_1.describe)('vet-equals-eval', () => {
    const rows = loadVetRows();
    (0, node_test_1.test)('the-corpus-is-not-empty', () => {
        // A filter that quietly matched nothing would make every assertion
        // below vacuous, and a vacuous differential check is worse than
        // none: it reads as coverage.
        Assert.ok(20 < rows.length, 'vet rows found: ' + rows.length);
    });
    (0, node_test_1.test)('vet-and-eval-agree-on-accept-reject', () => {
        const disagree = [];
        let skipped = 0;
        for (const row of rows) {
            const report = (0, vet_1.vet)(row.schema, row.data, { ...row.opts, schemaUrl: 'schema', dataUrl: 'data' });
            const vetAccepts = 'valid' === report.verdict;
            let evalOk;
            if (true === row.opts.noFill || true === row.opts.exactNumbers) {
                evalOk = evalByValue(row);
            }
            else {
                const one = union(row.schema, row.data);
                if (null == one) {
                    skipped++;
                    continue;
                }
                evalOk = evalAccepts(one, row.opts.trust);
            }
            if (vetAccepts !== evalOk) {
                disagree.push(`${row.file}:${row.name}` +
                    ` vet=${report.verdict}` +
                    ` eval=${evalOk ? 'generates' : 'refuses'}` +
                    ` | schema: ${JSON.stringify(row.schema)}` +
                    ` | data: ${JSON.stringify(row.data)}`);
            }
        }
        Assert.deepEqual(disagree, [], 'vet and eval disagree on ' + disagree.length + ' row(s):\n' +
            disagree.join('\n'));
        // A skip list that quietly grew to swallow the corpus would leave
        // this green over nothing, so the proportion is bounded too.
        Assert.ok(skipped * 4 < rows.length, 'too many rows have no single-document spelling: ' +
            skipped + ' of ' + rows.length);
    });
    // Twin: go/veteval_test.go TestAMarkHidesNothingFromAnAdmission.
    (0, node_test_1.test)('a-mark-hides-nothing-from-an-admission', () => {
        const cases = [
            ['type({a: integer})', '{a: 1}', true],
            ['type({a: integer})', '{a: "s"}', false],
            ['hide(integer)', '1', true],
            ['{a: type(1)}', '{a: 1}', true],
            ['{a: hide(2)}', '{a: 1}', false],
            ['{a: 1, b: type(integer)}', '{a: 1}', false],
            ['{&: type(integer)}', '{a: "s"}', false],
            ['*type({a: 1}) | string', '{a: 1}', true],
            ['close(type({a: 1}) & {})', '{a: 1}', true],
            ['[1, hide(2)]', '[1]', true],
            ['type([&: integer])', '[1, 2]', true],
            ['{a: integer}', 'hide({a: 1})', true],
            ['{a: 1, b: *2}', 'hide({a: 1})', false],
        ];
        for (const [trial, value, admitted] of cases) {
            const aontu = new aontu_1.Aontu();
            const read = (src) => aontu.parse(src, {}, aontu.ctx({ collect: true }));
            Assert.equal((0, admit_1.admits)(aontu, read(trial), read(value)), admitted, trial + ' over ' + value);
        }
    });
});
//# sourceMappingURL=veteval.test.js.map