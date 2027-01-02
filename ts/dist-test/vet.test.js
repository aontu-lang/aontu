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
const Os = __importStar(require("node:os"));
const Path = __importStar(require("node:path"));
const vet_1 = require("../dist/vet");
const trim_1 = require("../dist/trim");
const relation_1 = require("../dist/relation");
const subsume_1 = require("../dist/subsume");
const aontu_1 = require("../dist/aontu");
const RefVal_1 = require("../dist/val/RefVal");
const engine_1 = require("../dist/engine");
const SCHEMA = 'service: { name: string, port: integer }';
(0, node_test_1.describe)('vet-site-span', () => {
    const DATA = 'port: 0x1F\n';
    const siteOfFirstDataFinding = () => {
        const report = (0, vet_1.vet)('port: integer & min(9000)', DATA);
        Assert.equal(report.verdict, 'invalid');
        const site = report.findings[0].sites.find((s) => 'data' === s.role);
        Assert.ok(site, 'no data site');
        return site;
    };
    const replaceAt = (col, len, text) => DATA.slice(0, col - 1) + text + DATA.slice(col - 1 + len);
    (0, node_test_1.test)('the-span-covers-the-whole-literal', () => {
        const site = siteOfFirstDataFinding();
        Assert.equal(site.row, 1);
        Assert.equal(site.col, 7);
        // The canon is `31`; the source is `0x1F`. That gap IS the defect.
        Assert.equal(site.value, '31');
        Assert.equal(site.src, '0x1F');
        Assert.equal(site.len, 4);
    });
    (0, node_test_1.test)('replacing-by-the-span-is-exact', () => {
        const site = siteOfFirstDataFinding();
        Assert.equal(replaceAt(site.col, site.len, '9000'), 'port: 9000\n');
    });
    (0, node_test_1.test)('replacing-by-the-canon-length-corrupts', () => {
        const site = siteOfFirstDataFinding();
        Assert.equal(replaceAt(site.col, String(site.value).length, '9000'), 'port: 90001F\n');
    });
    (0, node_test_1.test)('every-span-in-the-suite-describes-its-own-text', () => {
        const specDir = Path.join(__dirname, '..', '..', 'test', 'spec');
        const rows = ['vet.tsv', 'subsume.tsv', 'deprecate.tsv'].flatMap((f) => Fs.readFileSync(Path.join(specDir, f), 'utf8')
            .replace(/\r\n/g, '\n').split('\n'));
        const unesc = (t) => {
            let o = '';
            for (let i = 0; i < t.length; i++) {
                const c = t[i];
                if ('\\' === c && i + 1 < t.length) {
                    const n = t[++i];
                    o += 'n' === n ? '\n' : 't' === n ? '\t' : n;
                }
                else
                    o += c;
            }
            return o;
        };
        let checked = 0;
        for (const line of rows) {
            const p = line.split('\t');
            if (!line || line.startsWith('#') || 5 > p.length)
                continue;
            if ('vet' !== p[1] && 'subsume' !== p[1])
                continue;
            const schema = unesc(p[2]), data = unesc(p[3]);
            const opts = (JSON.parse(unesc(p[4])) ?? {}).opts;
            const report = 'vet' === p[1]
                ? (0, vet_1.vet)(schema, data, opts)
                : (0, subsume_1.subsume)(schema, data, opts);
            for (const f of report.findings) {
                for (const site of f.sites ?? []) {
                    if (!(site.len > 0))
                        continue;
                    const text = ('data' === site.role || 'specific' === site.role) ? data : schema;
                    const line = text.split('\n')[site.row - 1];
                    Assert.ok(null != line, `${p[0]}: row ${site.row} past end of file`);
                    Assert.equal(line.substr(site.col - 1, site.len), site.src, `${p[0]}: the document at (${site.row}, ${site.col}, ${site.len}) ` +
                        `is not the site's own src`);
                    checked++;
                }
            }
        }
        // A silent zero would pass vacuously, exactly as the documentation
        // extractor could.
        Assert.ok(40 < checked, `only ${checked} spans checked`);
    });
    (0, node_test_1.test)('the-span-is-verifiable-against-the-document', () => {
        // The reason `src` is carried and not just `len`: a consumer can
        // check that the span still describes what it is about to replace.
        const site = siteOfFirstDataFinding();
        const line = DATA.split('\n')[site.row - 1];
        Assert.equal(line.substr(site.col - 1, site.len), site.src);
    });
});
(0, node_test_1.describe)('vet-shared-engine', () => {
    (0, node_test_1.test)('one-engine-per-option-set', () => {
        Assert.strictEqual((0, engine_1.sharedEngine)({}), (0, engine_1.sharedEngine)({}));
        Assert.notStrictEqual((0, engine_1.sharedEngine)({ textExt: ['txt'] }), (0, engine_1.sharedEngine)({}));
    });
    (0, node_test_1.test)('the-oldest-engine-goes-past-the-bound', () => {
        const first = (0, engine_1.sharedEngine)({ textExt: ['e0'] });
        for (let i = 1; i <= engine_1.MAX_ENGINES; i++) {
            (0, engine_1.sharedEngine)({ textExt: ['e' + i] });
        }
        Assert.notStrictEqual((0, engine_1.sharedEngine)({ textExt: ['e0'] }), first);
    });
    (0, node_test_1.test)('a-caller-changing-its-options-changes-no-engine', () => {
        const src = 'a: $.b, b: $.c, c: 1';
        const opts = { trust: { budget: { passes: 9 } } };
        Assert.equal((0, vet_1.vet)(src, '{}', opts).verdict, 'valid');
        opts.trust.budget.passes = 1;
        Assert.equal((0, vet_1.vet)(src, '{}', { trust: { budget: { passes: 9 } } }).verdict, 'valid');
    });
    (0, node_test_1.test)('a-relative-root-reads-the-current-directory', () => {
        const was = process.cwd();
        const base = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-engine-'));
        const opts = { trust: { include: { root: '.' } } };
        try {
            for (const n of [1, 2]) {
                const dir = Path.join(base, 'd' + n);
                Fs.mkdirSync(dir);
                Fs.writeFileSync(Path.join(dir, 'x.aontu'), 'n: ' + n);
                process.chdir(dir);
                Assert.equal((0, vet_1.vet)('k: @"./x.aontu"', 'k: n: ' + n, opts).verdict, 'valid');
            }
        }
        finally {
            process.chdir(was);
        }
    });
});
(0, node_test_1.describe)('vet-verdicts', () => {
    (0, node_test_1.test)('valid-data-is-valid', () => {
        const r = (0, vet_1.vet)(SCHEMA, 'service: { name: "auth", port: 8080 }');
        Assert.equal(r.verdict, 'valid');
        Assert.equal(r.truncated, false);
        Assert.deepEqual(r.findings, []);
    });
    (0, node_test_1.test)('contradiction-is-invalid', () => {
        const r = (0, vet_1.vet)(SCHEMA, 'service: { name: "auth", port: "8080" }');
        Assert.equal(r.verdict, 'invalid');
        Assert.equal(r.findings.length, 1);
        Assert.equal(r.findings[0].code, 'no_scalar_unify');
        Assert.equal(r.findings[0].class, 'conflict');
        Assert.equal(r.findings[0].path, '$.service.port');
    });
    (0, node_test_1.test)('residue-is-incomplete-not-invalid', () => {
        const r = (0, vet_1.vet)(SCHEMA, 'service: { name: "auth" }');
        Assert.equal(r.verdict, 'incomplete');
        Assert.equal(r.findings.length, 1);
        Assert.equal(r.findings[0].class, 'incomplete');
        Assert.equal(r.findings[0].path, '$.service.port');
    });
    (0, node_test_1.test)('partial-opts-out-of-strict', () => {
        const r = (0, vet_1.vet)(SCHEMA, 'service: { name: "auth" }', { partial: true });
        Assert.equal(r.verdict, 'valid');
        // The finding is still REPORTED — `--partial` changes the verdict,
        // not what the caller is told.
        Assert.equal(r.findings.length, 1);
    });
    (0, node_test_1.test)('contradiction-outranks-residue', () => {
        const r = (0, vet_1.vet)(SCHEMA, 'service: { name: 1 }');
        Assert.equal(r.verdict, 'invalid');
    });
    (0, node_test_1.test)('broken-schema-is-never-blamed-on-data', () => {
        const r = (0, vet_1.vet)('a: 1\na: 2', 'a: 1');
        Assert.equal(r.verdict, 'error');
        Assert.equal(r.findings.length, 1);
        const f = r.findings[0];
        Assert.equal(f.code, 'scalar_value');
        Assert.equal(f.class, 'conflict');
        Assert.equal(f.path, '$.a');
        Assert.equal(f.sites.length, 2);
        for (const site of f.sites) {
            Assert.equal(site.role, 'schema');
            Assert.equal(site.file, 'schema');
        }
        // Source order, and the columns are the SCALARS'.
        Assert.equal(f.sites[0].row, 2);
        Assert.equal(f.sites[0].col, 4);
        Assert.equal(f.sites[1].row, 1);
        Assert.equal(f.sites[1].col, 4);
    });
    (0, node_test_1.test)('unparseable-data-is-invalid-not-an-error-verdict', () => {
        const r = (0, vet_1.vet)(SCHEMA, 'a: ]');
        Assert.equal(r.verdict, 'invalid');
        Assert.equal(r.findings.length, 1);
        const f = r.findings[0];
        Assert.equal(f.code, 'syntax');
        Assert.equal(f.class, 'parse');
        Assert.equal(f.path, '$');
        Assert.equal(f.sites.length, 1);
        Assert.equal(f.sites[0].role, 'data');
        Assert.equal(f.sites[0].value, 'nil');
        Assert.ok(!f.message.includes('\u001b'));
        Assert.ok(f.message.startsWith('[aontu/'));
    });
    // A merge marker is refused before the parse, and it knows WHERE.
    (0, node_test_1.test)('a-conflict-marker-in-data-is-a-located-finding', () => {
        const r = (0, vet_1.vet)(SCHEMA, 'a: 1\n<<<<<<< HEAD\nb: 2');
        Assert.equal(r.verdict, 'invalid');
        Assert.equal(r.findings[0].code, 'merge_conflict');
        Assert.equal(r.findings[0].sites[0].row, 2);
        Assert.equal(r.findings[0].sites[0].col, 1);
    });
    (0, node_test_1.test)('unparseable-schema-is-still-an-error-verdict', () => {
        const r = (0, vet_1.vet)('a: ]', 'a: 1');
        Assert.equal(r.verdict, 'error');
        Assert.equal(r.findings.length, 1);
        const f = r.findings[0];
        Assert.equal(f.code, 'syntax');
        Assert.equal(f.class, 'parse');
        Assert.equal(f.path, '$');
        Assert.equal(f.sites.length, 1);
        Assert.equal(f.sites[0].role, 'schema');
        Assert.equal(f.sites[0].file, 'schema');
    });
    // And a merge marker in the schema knows where it is, exactly as one
    // in the data does.
    (0, node_test_1.test)('a-conflict-marker-in-the-schema-is-a-located-finding', () => {
        const r = (0, vet_1.vet)('a: 1\n<<<<<<< HEAD\nb: 2', 'a: 1');
        Assert.equal(r.verdict, 'error');
        Assert.equal(r.findings[0].code, 'merge_conflict');
        Assert.equal(r.findings[0].sites[0].row, 2);
        Assert.equal(r.findings[0].sites[0].col, 1);
    });
});
(0, node_test_1.describe)('vet-findings', () => {
    (0, node_test_1.test)('sites-are-role-tagged-data-first', () => {
        const r = (0, vet_1.vet)(SCHEMA, 'service: { name: "auth", port: "8080" }', { schemaUrl: 'service.aontu', dataUrl: 'deploy.json' });
        const sites = r.findings[0].sites;
        Assert.equal(sites.length, 2);
        Assert.equal(sites[0].role, 'data');
        Assert.equal(sites[0].file, 'deploy.json');
        Assert.equal(sites[0].value, '"8080"');
        Assert.equal(sites[1].role, 'schema');
        Assert.equal(sites[1].file, 'service.aontu');
        Assert.equal(sites[1].value, 'integer');
        Assert.ok(0 < sites[0].row);
        Assert.ok(0 < sites[0].col);
    });
    (0, node_test_1.test)('closed-key-finding-carries-one-site', () => {
        const r = (0, vet_1.vet)('service: close({ name: string })', 'service: { name: "auth", prot: 8080 }');
        Assert.equal(r.verdict, 'invalid');
        const f = r.findings.find((f) => 'closed' === f.code);
        Assert.ok(null != f);
        Assert.equal(f.path, '$.service.prot');
        Assert.equal(f.sites.length, 1);
        Assert.equal(f.sites[0].role, 'data');
    });
    // G1's atoms already attach the normalised residual and the offending
    // value; vet reads them where they are rather than re-deriving them.
    (0, node_test_1.test)('constraint-finding-carries-expected-and-actual', () => {
        const r = (0, vet_1.vet)('service: { port: integer & min(1024) }', 'service: { port: 80 }');
        const f = r.findings[0];
        Assert.equal(f.code, 'constraint');
        Assert.equal(f.expected, 'integer&min(1024)');
        Assert.equal(f.actual, '80');
        Assert.equal(f.note, undefined);
    });
    (0, node_test_1.test)('must-finding-carries-the-author-message-as-note', () => {
        const r = (0, vet_1.vet)('service: { tier: must("gold"|"silver","tier must be supported") }', 'service: { tier: "lead" }');
        const f = r.findings[0];
        Assert.equal(f.code, 'must');
        Assert.equal(f.note, 'tier must be supported');
        Assert.equal(f.expected, '"gold"|"silver"');
        Assert.equal(f.actual, '"lead"');
    });
    (0, node_test_1.test)('an-operandless-nil-reports-about-itself', () => {
        const r = (0, vet_1.vet)('a: integer', 'a: 9007199254740993');
        Assert.equal(r.verdict, 'invalid');
        const f = r.findings[0];
        Assert.equal(f.code, 'lossy_integer_literal');
        Assert.equal(f.sites.length, 1);
        Assert.equal(f.sites[0].role, 'data');
        Assert.equal(f.sites[0].value, 'nil');
        Assert.ok(f.message.startsWith('[aontu/lossy_integer_literal]'));
    });
    (0, node_test_1.test)('an-incomplete-finding-carries-its-message', () => {
        const r = (0, vet_1.vet)(SCHEMA, 'service: { name: "auth" }');
        Assert.equal(r.findings[0].message, '[aontu/mapval_no_gen]: Cannot resolve value at path $.service.port');
    });
    (0, node_test_1.test)('message-is-the-headline-only', () => {
        const r = (0, vet_1.vet)(SCHEMA, 'service: { name: "auth", port: "8080" }');
        Assert.ok(r.findings[0].message.startsWith('[aontu/no_scalar_unify]'));
        Assert.ok(!r.findings[0].message.includes('\n'));
    });
    // A key may contain any character, so no punctuation is safe as a
    // path separator; the path is carried whole and never re-parsed.
    (0, node_test_1.test)('paths-are-not-delimiter-safe', () => {
        const r = (0, vet_1.vet)('"a b": integer', '"a b": "x"');
        Assert.equal(r.findings[0].path, '$.a b');
    });
    (0, node_test_1.test)('root-conflict-reports-the-root-path', () => {
        const r = (0, vet_1.vet)('1', '2');
        Assert.equal(r.verdict, 'invalid');
        Assert.equal(r.findings[0].path, '$');
    });
    (0, node_test_1.test)('conflict-inside-a-spread-template-is-found', () => {
        const r = (0, vet_1.vet)('services: &: { port: integer }', 'services: { auth: { port: "80" } }');
        Assert.equal(r.verdict, 'invalid');
        Assert.equal(r.findings[0].path, '$.services.auth.port');
        Assert.equal(r.findings[0].sites[0].role, 'data');
        Assert.equal(r.findings[0].sites[0].value, '"80"');
    });
});
(0, node_test_1.describe)('vet-ordering-and-limits', () => {
    (0, node_test_1.test)('findings-are-sorted-by-data-site-then-code', () => {
        const r = (0, vet_1.vet)('a: integer\nb: integer\nc: integer', 'c: "z"\na: "x"\nb: "y"');
        Assert.equal(r.findings.length, 3);
        const rows = r.findings.map((f) => f.sites[0].row);
        Assert.deepEqual(rows, [...rows].sort((x, y) => x - y));
    });
    (0, node_test_1.test)('findings-with-the-same-site-order-by-code', () => {
        const r = (0, vet_1.vet)('a: integer\nb: integer', 'a: "x"\nb: "y"');
        const codes = r.findings.map((f) => f.code);
        Assert.deepEqual(codes, [...codes].sort());
    });
    (0, node_test_1.test)('max-errors-caps-and-marks-truncated', () => {
        const r = (0, vet_1.vet)('a: integer\nb: integer\nc: integer', 'a: "x"\nb: "y"\nc: "z"', { maxErrors: 2 });
        Assert.equal(r.findings.length, 2);
        Assert.equal(r.truncated, true);
    });
    (0, node_test_1.test)('an-uncapped-report-is-not-truncated', () => {
        const r = (0, vet_1.vet)('a: integer\nb: integer', 'a: "x"\nb: "y"');
        Assert.equal(r.truncated, false);
    });
});
(0, node_test_1.describe)('vet-anchor', () => {
    (0, node_test_1.test)('at-selects-a-subtree', () => {
        const schema = 'services: { auth: { port: integer } }\nother: { junk: string }';
        const r = (0, vet_1.vet)(schema, 'auth: { port: 8080 }', { at: '$.services' });
        Assert.equal(r.verdict, 'valid');
    });
    (0, node_test_1.test)('at-accepts-a-bare-path', () => {
        const schema = 'services: { auth: { port: integer } }';
        const r = (0, vet_1.vet)(schema, 'auth: { port: "x" }', { at: 'services' });
        Assert.equal(r.verdict, 'invalid');
    });
    (0, node_test_1.test)('at-root-is-the-whole-schema', () => {
        const r = (0, vet_1.vet)(SCHEMA, 'service: { name: "auth", port: 8080 }', { at: '$' });
        Assert.equal(r.verdict, 'valid');
    });
    (0, node_test_1.test)('at-expands-a-recursive-schema-at-depth', () => {
        const schema = 'spec: hide({ Node: { v: integer, next?: $.spec.Node } })';
        const good = (0, vet_1.vet)(schema, '{"v":1,"next":{"v":2,"next":{"v":3}}}', { at: '$.spec.Node' });
        Assert.equal(good.verdict, 'valid');
        const bad = (0, vet_1.vet)(schema, '{"v":1,"next":{"v":"x"}}', { at: '$.spec.Node' });
        Assert.equal(bad.verdict, 'invalid');
        Assert.equal(bad.findings[0].code, 'no_scalar_unify');
        Assert.equal(bad.findings[0].path, '$.spec.Node.next.v');
    });
    (0, node_test_1.test)('an-anchor-that-does-not-exist-is-an-error-verdict', () => {
        const r = (0, vet_1.vet)(SCHEMA, 'a: 1', { at: '$.nope' });
        Assert.equal(r.verdict, 'error');
        Assert.equal(r.findings.length, 1);
        const f = r.findings[0];
        Assert.equal(f.code, 'no_path');
        Assert.equal(f.class, 'reference');
        Assert.equal(f.path, '$.nope');
        Assert.deepEqual(f.sites, []);
    });
    (0, node_test_1.test)('an-anchor-refusal-suggests-the-nearest-key', () => {
        const r = (0, vet_1.vet)(SCHEMA, 'a: 1', { at: '$.servce' });
        Assert.equal(r.findings[0].note, 'did you mean service?');
    });
    (0, node_test_1.test)('an-anchor-descends-only-through-bags', () => {
        Assert.equal((0, vet_1.vet)('a: 1|2', '1', { at: '$.a.0' }).verdict, 'error');
        Assert.equal((0, vet_1.vet)('a: min(2)', '3', { at: '$.a.0' }).verdict, 'error');
        Assert.equal((0, vet_1.vet)('a: [1,2]', '9', { at: '$.a.length' }).verdict, 'error');
        Assert.equal((0, vet_1.vet)('a: *1', '9', { at: '$.a.peg' }).verdict, 'error');
        // The two that DO descend still do.
        Assert.equal((0, vet_1.vet)('a: { b: integer }', '1', { at: '$.a.b' }).verdict, 'valid');
        Assert.equal((0, vet_1.vet)('a: [integer]', '1', { at: '$.a.0' }).verdict, 'valid');
    });
    (0, node_test_1.test)('an-anchor-through-a-scalar-is-an-error-verdict', () => {
        const r = (0, vet_1.vet)('a: 1', 'x: 1', { at: '$.a.b' });
        Assert.equal(r.verdict, 'error');
    });
    (0, node_test_1.test)('closed-closes-the-anchor-for-this-run', () => {
        const open = (0, vet_1.vet)('service: { name: string }', 'service: { name: "auth" }\nextra: 1');
        Assert.equal(open.verdict, 'valid');
        const shut = (0, vet_1.vet)('service: { name: string }', 'service: { name: "auth" }\nextra: 1', { closed: true });
        Assert.equal(shut.verdict, 'invalid');
    });
    (0, node_test_1.test)('closed-applies-to-the-selected-anchor', () => {
        const open = (0, vet_1.vet)('service: { name: string }', 'name: "auth"\nextra: 1', { at: '$.service' });
        Assert.equal(open.verdict, 'valid');
        const shut = (0, vet_1.vet)('service: { name: string }', 'name: "auth"\nextra: 1', { at: '$.service', closed: true });
        Assert.equal(shut.verdict, 'invalid');
    });
    (0, node_test_1.test)('a refusal under an anchor names one place in its path and message', () => {
        for (const [data, path] of [
            ['b: 1\nt: {x: 50%}', '$.a.t.x'], ['b: 1\nx: $.zz', '$.a.x'],
            ['b: 1\nx: {&: {z: 50%}, w: {}}', '$.a.x.z'], ['b: close({})&{c: 1}', '$.a.b.c'],
        ]) {
            const f = (0, vet_1.vet)('a: {b: any}', data, { at: '$.a' }).findings[0];
            Assert.equal(f.path, path);
            Assert.match(f.message, new RegExp(path.replace(/[$.]/g, '\\$&') + '$'));
        }
    });
    // A scalar anchor has no keys to close, so the flag is inert rather
    // than an error.
    (0, node_test_1.test)('closed-on-a-scalar-anchor-is-inert', () => {
        const r = (0, vet_1.vet)('a: integer', '1', { at: '$.a', closed: true });
        Assert.equal(r.verdict, 'valid');
    });
});
(0, node_test_1.describe)('vet-api', () => {
    // The package entry is what a consumer requires, so the re-export is
    // part of the contract rather than a convenience.
    (0, node_test_1.test)('vet-is-exported-from-the-package-entry', () => {
        Assert.equal(typeof aontu_1.vet, 'function');
        const r = (0, aontu_1.vet)('a: integer', 'a: 1');
        Assert.equal(r.verdict, 'valid');
    });
    (0, node_test_1.test)('each-document-resolves-its-own-includes', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-vet-base-'));
        Fs.writeFileSync(Path.join(dir, 'part.aontu'), 'port: integer');
        const src = '@"./part.aontu"\nname: string';
        const data = 'name: "auth"\nport: 8080';
        const schemaPath = Path.join(dir, 'schema.aontu');
        Fs.writeFileSync(schemaPath, src);
        Assert.equal((0, vet_1.vet)(src, data, { schemaPath }).verdict, 'valid');
        Assert.equal((0, vet_1.vet)(src, data).verdict, 'error');
    });
    (0, node_test_1.test)('a-closed-template-names-the-rejected-key', () => {
        const r = (0, vet_1.vet)('a: [&: close({x: number})]', 'a: [{x: 1, y: 2}]');
        Assert.equal(r.findings.length, 1);
        Assert.equal(r.findings[0].message, '[aontu/closed]: Cannot resolve value at path $.a.0.y');
    });
    (0, node_test_1.test)('a-parenthesized-include-keeps-the-loaded-site', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-vet-include-'));
        const lib = Path.join(dir, 'base.aontu');
        Fs.writeFileSync(lib, '# one\n# two\nclose({ x: 1 })\n');
        const schemaPath = Path.join(dir, 'doc.aontu');
        for (const term of ['@"./base.aontu"', '(@"./base.aontu")', '((@"./base.aontu"))']) {
            const r = (0, vet_1.vet)('w: 1\nv: ' + term, '{}', { schemaPath, noFill: true });
            Assert.equal(r.verdict, 'incomplete');
            Assert.equal(r.findings.length, 2);
            const found = r.findings.find(f => '$.v' === f.path && 'vet_filled' === f.code);
            Assert.equal(found?.sites.length, 1);
            const site = found.sites[0];
            Assert.deepEqual([site.file, site.row, site.col, site.src], ['base.aontu', 3, 1, 'close']);
        }
    });
    (0, node_test_1.test)('a-site-names-the-file-its-text-lives-in', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-vet-site-'));
        Fs.mkdirSync(Path.join(dir, 'lib'));
        const lib = Path.join(dir, 'lib', 'types.aontu');
        Fs.writeFileSync(lib, 'Port: integer & min(1024)\n');
        const schemaPath = Path.join(dir, 'schema.aontu');
        const src = '@"lib/types.aontu"\nsvc: { port: $.Port }\n';
        Fs.writeFileSync(schemaPath, src);
        const dataPath = Path.join(dir, 'data.json');
        const data = '{"svc":{"port":80}}\n';
        Fs.writeFileSync(dataPath, data);
        const r = (0, vet_1.vet)(src, data, {
            schemaPath, dataPath, schemaUrl: schemaPath, dataUrl: dataPath,
        });
        Assert.equal(r.verdict, 'invalid');
        const schemaSite = r.findings[0].sites.find((s) => 'schema' === s.role);
        Assert.ok(null != schemaSite, JSON.stringify(r.findings[0]));
        // The library, not the entry -- and the row is a row THAT FILE has.
        Assert.equal(schemaSite.file, lib);
        Assert.equal(schemaSite.row, 1);
        // The data site still reads as data, and still names the data file:
        // the role is decided by which document a url belongs to, not by a
        // name comparison against one entry.
        const dataSite = r.findings[0].sites.find((s) => 'data' === s.role);
        Assert.ok(null != dataSite, JSON.stringify(r.findings[0]));
        Assert.equal(dataSite.file, dataPath);
    });
    (0, node_test_1.test)('an-included-data-file-is-still-data', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-vet-drole-'));
        const part = Path.join(dir, 'part.aontu');
        Fs.writeFileSync(part, 'port: "80"\n');
        const dataPath = Path.join(dir, 'data.aontu');
        const data = '@"./part.aontu"\n';
        Fs.writeFileSync(dataPath, data);
        const r = (0, vet_1.vet)('port: integer', data, {
            dataPath, dataUrl: dataPath, schemaUrl: 'schema',
        });
        Assert.equal(r.verdict, 'invalid');
        const site = r.findings[0].sites.find((s) => s.file === part);
        Assert.ok(null != site, JSON.stringify(r.findings[0]));
        Assert.equal(site.role, 'data');
    });
});
(0, node_test_1.describe)('vet-containers', () => {
    // A list peg is an array, a map peg an object: the walk has to follow
    // both, and only a list conflict exercises the array arm.
    (0, node_test_1.test)('conflict-inside-a-list-is-found', () => {
        const r = (0, vet_1.vet)('a: [integer]', 'a: ["x"]');
        Assert.equal(r.verdict, 'invalid');
        Assert.equal(r.findings[0].path, '$.a.0');
    });
    (0, node_test_1.test)('nested-list-conflicts-are-all-reported', () => {
        const r = (0, vet_1.vet)('a: [integer, integer]', 'a: ["x", "y"]');
        Assert.equal(r.findings.length, 2);
    });
});
(0, node_test_1.describe)('vet-hint', () => {
    (0, node_test_1.test)('a-finding-carries-the-repair-hint', () => {
        // The clearest case in the language: the literal is refused
        // BECAUSE binary64 would round it, and the fix is a one-character
        // prefix the reader has no way to guess from the headline.
        const r = (0, vet_1.vet)('port: integer', 'port: 9007199254740993');
        Assert.equal(r.verdict, 'invalid');
        const f = r.findings[0];
        Assert.equal(f.code, 'lossy_integer_literal');
        Assert.equal(f.message.includes('\n'), false, 'headline is still one line');
        const hint = f.hint;
        Assert.ok(null != hint, 'no hint on ' + JSON.stringify(f));
        Assert.ok(hint.includes('0d'), 'hint does not name the escape:\n' + hint);
        Assert.ok(hint.includes('\n'), 'hint was truncated to one line:\n' + hint);
        Assert.equal(hint, hint.replace(/\s+$/, ''));
        Assert.ok(hint.includes('\n \n'), 'hint lost its internal spacing');
    });
    // A finding that MINTS its own code carries no hint, and an absent
    // hint is ABSENT rather than empty: a consumer testing
    // `null != finding.hint` must not have to also test for ''.
    (0, node_test_1.test)('a-minted-code-carries-no-hint', () => {
        const r = (0, vet_1.vet)('a: *5 | string\nb: string', 'b: "x"');
        const lint = r.findings.find((f) => 'pref_not_instance' === f.code);
        Assert.ok(null != lint, JSON.stringify(r.findings));
        Assert.equal('hint' in lint, false, JSON.stringify(lint));
    });
});
(0, node_test_1.describe)('vet-display-file', () => {
    (0, node_test_1.test)('an-included-file-is-named-as-the-entry-reaches-it', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-name-'));
        Fs.mkdirSync(Path.join(dir, 'lib'));
        Fs.writeFileSync(Path.join(dir, 'lib', 'types.aontu'), 'Port: integer\n');
        const schema = '@"lib/types.aontu"\nsvc: { port: $.Port }\n';
        const schemaPath = Path.join(dir, 'schema.aontu');
        Fs.writeFileSync(schemaPath, schema);
        // The caller reached the entry by a BARE name, so the include is
        // named beside it -- not by an absolute path naming a directory the
        // caller never typed.
        const bare = (0, vet_1.vet)(schema, 'svc: { port: "80" }', {
            schemaPath, schemaUrl: 'schema.aontu', dataUrl: 'data.json',
        });
        const site = bare.findings[0].sites.find((s) => 'schema' === s.role);
        Assert.equal(site?.file, Path.join('lib', 'types.aontu'));
        // Reached through a directory, the include is named through the
        // same one, so both are openable from the caller's cwd.
        const nested = (0, vet_1.vet)(schema, 'svc: { port: "80" }', {
            schemaPath, schemaUrl: Path.join('a', 'b', 'schema.aontu'),
            dataUrl: 'data.json',
        });
        Assert.equal(nested.findings[0].sites.find((s) => 'schema' === s.role)?.file, Path.join('a', 'b', 'lib', 'types.aontu'));
        // An ABSOLUTE entry keeps absolute includes: the caller asked for
        // absolute names by giving one.
        const abs = (0, vet_1.vet)(schema, 'svc: { port: "80" }', {
            schemaPath, schemaUrl: schemaPath, dataUrl: 'data.json',
        });
        Assert.equal(abs.findings[0].sites.find((s) => 'schema' === s.role)?.file, Path.join(dir, 'lib', 'types.aontu'));
        Fs.rmSync(dir, { recursive: true, force: true });
    });
    // The naming rule itself, at the arms a two-document run cannot
    // reach: a caller who passed no path, a url that is not a path, and
    // a document's own name.
    (0, node_test_1.test)('a-name-with-no-base-to-relativise-against-is-left-alone', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-name2-'));
        const abs = Path.join(dir, 'lib.aontu');
        const entry = Path.join(dir, 'entry.aontu');
        // The document's OWN url is never rewritten -- it is already the
        // name the caller used.
        Assert.equal((0, vet_1.displayFile)('entry.aontu', 'entry.aontu', 'x/entry.aontu'), 'entry.aontu');
        // Neither is the default label of a caller who named no file...
        Assert.equal((0, vet_1.displayFile)('data', 'data', undefined), 'data');
        // ... nor an absolute include with no base to measure from ...
        Assert.equal((0, vet_1.displayFile)(abs, 'entry.aontu', undefined), abs);
        // ... nor an empty url, nor one that is already relative.
        Assert.equal((0, vet_1.displayFile)('', 'entry.aontu', 'x/entry.aontu'), '');
        Assert.equal((0, vet_1.displayFile)('rel.aontu', 'entry.aontu', 'x/entry.aontu'), 'rel.aontu');
        // And the two that DO rewrite, stated here as well because the
        // Go twin states them: bare beside bare, nested through nested.
        Assert.equal((0, vet_1.displayFile)(abs, 'entry.aontu', entry), 'lib.aontu');
        Assert.equal((0, vet_1.displayFile)(abs, Path.join('a', 'b', 'entry.aontu'), entry), Path.join('a', 'b', 'lib.aontu'));
        Fs.rmSync(dir, { recursive: true, force: true });
    });
});
(0, node_test_1.describe)('verb-errors', () => {
    (0, node_test_1.test)('trim-and-relations-report-why-they-could-not-run', () => {
        // A document that PARSES and then contradicts itself: the finding
        // is the engine's own, with both operands sited.
        const t = (0, trim_1.trimCheck)('a:1 a:2');
        Assert.equal(t.verdict, 'error');
        Assert.equal(t.errors?.length, 1);
        Assert.equal(t.errors?.[0].code, 'scalar_value');
        Assert.equal(t.errors?.[0].path, '$.a');
        Assert.equal(t.errors?.[0].sites.length, 2);
        // A document that does not PARSE takes the other arm, and lands in
        // the same shape: one located parse-class finding.
        const tp = (0, trim_1.trimCheck)('a:]');
        Assert.equal(tp.verdict, 'error');
        Assert.equal(tp.errors?.[0].class, 'parse');
        // Relations, both arms. `findings` stays the GRAPH's vocabulary --
        // a document with no graph has no graph findings -- and the reason
        // rides `errors`.
        const r = (0, relation_1.relationCheck)('a:1 a:2');
        Assert.equal(r.verdict, 'error');
        Assert.deepEqual(r.findings, []);
        Assert.equal(r.errors?.[0].code, 'scalar_value');
        const rp = (0, relation_1.relationCheck)('a:]');
        Assert.equal(rp.verdict, 'error');
        Assert.deepEqual(rp.findings, []);
        Assert.equal(rp.errors?.[0].class, 'parse');
        // A run that STANDS UP carries no `errors` key at all: an absent
        // field, not an empty list, so a consumer's presence check is the
        // whole test.
        Assert.equal('errors' in (0, trim_1.trimCheck)('a:1'), false);
        Assert.equal('errors' in (0, relation_1.relationCheck)('a:1'), false);
    });
});
(0, node_test_1.describe)('vet-cover-through', () => {
    // THE ARMS THAT DECLINE TO RESOLVE: anything not ending at a bag
    // answers nothing, rather than crediting a leaf nothing reached.
    (0, node_test_1.test)('declines-what-is-not-a-shape', () => {
        const root = {
            isMap: true,
            peg: {
                Shape: { isMap: true, peg: { v: { isVal: true } } },
                Scalar: { isVal: true },
                Defs: { isList: true, peg: [{ isMap: true, peg: {} }] },
            },
        };
        Assert.equal((0, vet_1.coverThrough)(root, root), root);
        Assert.equal((0, vet_1.coverThrough)({ isVal: true }, root), undefined);
        Assert.equal((0, vet_1.coverThrough)({ isCloseFunc: true, peg: 'not-a-list' }, root), undefined);
        const shape = root.peg.Shape;
        Assert.equal((0, vet_1.coverThrough)({ isCloseFunc: true, peg: [shape] }, root), shape);
        const ref = (peg, absolute, path) => {
            const r = new RefVal_1.RefVal({ peg, absolute });
            if (null != path) {
                r.path = path;
            }
            return r;
        };
        Assert.equal((0, vet_1.coverThrough)(ref(['Shape'], true), root), shape);
        // `..Shape` written at `$.x.&` names the root's `Shape`.
        Assert.equal((0, vet_1.coverThrough)(ref(['.', 'Shape'], false, ['x', '&']), root), shape);
        // A parent step off the top of the path resolves to nothing.
        Assert.equal((0, vet_1.coverThrough)(ref(['.', 'Shape'], false, []), root), undefined);
        for (const miss of [['NoSuchName'], ['Scalar', 'deeper'], [42],
            ['Defs', '9'], ['Defs', '-1'], ['Defs', 'middle']]) {
            Assert.equal((0, vet_1.coverThrough)(ref(miss, true), root), undefined, JSON.stringify(miss));
        }
        Assert.equal((0, vet_1.coverThrough)({ isRecurse: true, target: ['Shape'] }, root), shape);
        const cyc = { isMap: true, peg: {} };
        cyc.peg.A = ref(['A'], true);
        Assert.equal((0, vet_1.coverThrough)(ref(['A'], true), cyc), undefined);
    });
    // Data deeper than the schema declares: the walk descends into a
    // declaration and then past it, so the leaf is credited to nothing.
    (0, node_test_1.test)('stops-where-nothing-is-declared', () => {
        const r = (0, vet_1.vet)('a:string', 'a:{b:1}', { coverage: true });
        Assert.equal(r.coverage?.checked, 0);
        Assert.deepEqual(r.coverage?.unchecked, ['$.a.b']);
        Assert.equal(r.coverage?.vacuous, true);
    });
});
(0, node_test_1.describe)('vet-a-call-that-waits', () => {
    const CASES = [
        ['v: contains(integer + 1)', 'v: []'],
        ['v: contains(integer + 1)', 'v: [5]'],
        ['v: contains(integer + 1, 2)', 'v: [5]'],
        ['v: rest(1, {members: integer + 1})', 'v: [5]'],
        ['v: rest(integer + 1)', 'v: [5]'],
        ['v: len(integer + 1)', 'v: "ab"'],
        ['v: len(integer + 1)', 'v: [1, 2]'],
        ['v: nof(0, *(integer + 1))', 'v: 5'],
        ['v: {&: integer + 1}', 'v: {a: 5}'],
    ];
    for (const [schema, data] of CASES) {
        (0, node_test_1.test)(schema + ' against ' + data, () => {
            Assert.equal((0, vet_1.vet)(schema, data).verdict, 'incomplete');
            Assert.equal((0, vet_1.vet)(schema, data, { partial: true }).verdict, 'valid');
        });
    }
    (0, node_test_1.test)('a-template-that-computes-meets-its-member', () => {
        Assert.equal((0, vet_1.vet)('v: {&: 1 + 1}', 'v: {a: 2}').verdict, 'valid');
        Assert.equal((0, vet_1.vet)('v: {&: 1 + 1}', 'v: {a: 3}').verdict, 'invalid');
    });
});
(0, node_test_1.describe)('vet-a-default-written-twice', () => {
    for (const schema of ['x: *1 | *1', 'x: *1 | *1 | "a"', 'd: *1, x: $.d | *1']) {
        (0, node_test_1.test)(schema, () => {
            Assert.equal((0, vet_1.vet)(schema, '{"x": 3}').verdict, 'invalid');
            Assert.equal((0, vet_1.vet)(schema, '{"x": 1}').verdict, 'valid');
        });
    }
});
(0, node_test_1.describe)('vet-a-star-over-a-call-or-a-path', () => {
    for (const schema of ['x: *pref(1) | *2', 'd: *1, x: *$.d | *2']) {
        (0, node_test_1.test)(schema, () => {
            Assert.equal((0, vet_1.vet)(schema, '{"x": 3}').verdict, 'invalid');
            Assert.equal((0, vet_1.vet)(schema, '{"x": 1}').verdict, 'valid');
        });
    }
    (0, node_test_1.test)('a-clash-at-the-rank-it-reads-as', () => {
        Assert.equal((0, vet_1.vet)('x: *pref(1) | **2', '{}').verdict, 'error');
    });
});
(0, node_test_1.describe)('subsume-a-list-arm-is-its-own-length', () => {
    const CASES = [
        ['a:[1]|[2]', 'a:[1,5]', 'does_not_subsume'],
        ['a:[1]|[2]', 'a:close([1])|close([2])', 'subsumes'],
        ['a:close([1])|close([2])', 'a:[1]|[2]', 'subsumes'],
        ['a: *[1]', 'a:[1,5]', 'does_not_subsume'],
    ];
    for (const [g, s, verdict] of CASES) {
        (0, node_test_1.test)(g + ' over ' + s, () => {
            Assert.equal((0, subsume_1.subsume)(g, s, { profile: 'values' }).verdict, verdict);
        });
    }
});
//# sourceMappingURL=vet.test.js.map