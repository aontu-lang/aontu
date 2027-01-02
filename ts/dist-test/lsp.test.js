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
const lsp_1 = require("../dist/lsp");
const srcpath_1 = require("./srcpath");
const IntegerVal_1 = require("../dist/val/IntegerVal");
const cursor_1 = require("../dist/cursor");
const trim_1 = require("../dist/trim");
const alias_1 = require("../dist/alias");
const langversion_1 = require("../dist/langversion");
const lsp_server_1 = require("../dist/lsp-server");
(0, node_test_1.describe)('lsp-diagnostics', () => {
    (0, node_test_1.test)('valid-documents-have-no-diagnostics', () => {
        for (const src of [
            'a:1 b:2',
            'a:string', // non-concrete schema is valid
            'a:{b:string, c:1}', // nested schema
            'a:1\nb:$.a', // resolving reference
            'x:{a:1} & {b:2}', // map merge
        ]) {
            Assert.equal((0, lsp_1.computeDiagnostics)(src).length, 0, src);
        }
    });
    (0, node_test_1.test)('conflict-position', () => {
        const d = (0, lsp_1.computeDiagnostics)('a:1\na:2');
        Assert.equal(d.length, 1);
        Assert.equal(d[0].severity, lsp_1.SEVERITY_ERROR);
        Assert.equal(d[0].code, 'scalar_value');
        Assert.equal(d[0].source, 'aontu');
        Assert.deepEqual(d[0].range.start, { line: 1, character: 2 });
        Assert.match(d[0].message, /Cannot unify value/);
    });
    // The same text as Go's server: the detail line and the hint, plain,
    // with no colour escapes and no source frame.
    (0, node_test_1.test)('message-is-plain-text', () => {
        const d = (0, lsp_1.computeDiagnostics)('a: 1\nmode: "a" & "b"');
        Assert.equal(d.length, 1);
        Assert.equal(d[0].message, 'Cannot unify value: "b" with value: "a"\n'
            + 'Literal scalar values of the same kind can only unify if they are\n'
            + 'exactly equal.\n \nExamples:\n'
            + '  1 & 1   -> 1    # Does unify (equal Integers);\n'
            + '  a & a   -> a    # Does unify (equal Strings);\n'
            + '  1 & 2   -> nil  # Does not unify (unequal Integers);\n'
            + '  1 & 1.0 -> nil  # Does not unify (kinds: Integer & Float).');
    });
    // Twin: go/lsp/lsp_test.go TestDiagnosticsNameTheAttempt. The detail
    // line names what was attempted, as the CLI's does.
    (0, node_test_1.test)('message-names-the-attempt', () => {
        for (const [src, first] of [
            ['a: {}\nb: relate() & path($.nope)', 'Cannot relate value: relate()&path($.nope)'],
            ['x: 1.0 + 0d2', 'Cannot add value: 1.0+0d2'],
            ['x: path($.a) & gen({form: _})', 'Cannot parse value: _'],
        ]) {
            Assert.deepEqual((0, lsp_1.computeDiagnostics)(src).map((d) => d.message.split('\n')[0]), [first], src);
        }
    });
    // Twin: go/lsp/lsp_test.go TestDiagnosticsElisionNamesNoValue. An
    // elision raised where a declaration writes it says what one found in
    // the tree says: it has no value to name.
    (0, node_test_1.test)('elision-names-no-value', () => {
        for (const src of ['%t =, k: 1', 'x:, k: 1']) {
            Assert.deepEqual((0, lsp_1.computeDiagnostics)(src).map((d) => [d.code, d.message.split('\n')[0]]), [['elided_value', 'Cannot resolve value']], src);
        }
    });
    // Twin: go/lsp/lsp_test.go TestDiagnosticsAliasBudget. The editor
    // unifies on each keystroke, so a ladder too big to expand is turned
    // away here too; evaluating it instead takes tens of seconds.
    (0, node_test_1.test)('alias-budget-is-a-diagnostic', () => {
        const ladder = ['%a0 = 1'];
        for (let i = 1; i <= 20; i++) {
            ladder.push('%a' + i + ' = [%a' + (i - 1) + ', %a' + (i - 1) + ']');
        }
        ladder.push('out: %a20');
        const started = Date.now();
        const d = (0, lsp_1.computeDiagnostics)(ladder.join('\n'));
        Assert.equal(d.length, 1);
        Assert.equal(d[0].code, 'alias_budget');
        Assert.equal(d[0].severity, lsp_1.SEVERITY_ERROR);
        Assert.ok(Date.now() - started < 5000);
    });
    // Twin: go/lsp/lsp_test.go TestDiagnosticsApplyTheTrustBudgets.
    (0, node_test_1.test)('diagnostics-apply-the-trust-budgets', () => {
        for (const [src, budget, want] of [
            ["a1:$.a2 a2:$.a3 a3:$.a4 a4:1", { passes: 1 },
                "[{\"range\":{\"start\":{\"line\":0,\"character\":0},\"end\":{\"line\":0,\"character\":1}},\"severity\":1,\"code\":\"budget_passes\",\"source\":\"aontu\",\"message\":\"Cannot resolve value\\nThe evaluation budget of 1 fixpoint passes was spent before\\nthe model converged; still refining: $.a1 $.a2.\\nThis is the evaluator giving up, not a contradiction in the model:\\nraising the budget helps only a model that is still converging --\\na genuine cycle never converges at any budget.\"}]"],
            ["a: nof(1, 1, 2, 3) & 2", { trials: 2 },
                "[{\"range\":{\"start\":{\"line\":0,\"character\":21},\"end\":{\"line\":0,\"character\":22}},\"severity\":1,\"code\":\"trial_budget\",\"source\":\"aontu\",\"message\":\"Cannot unify value: 2 with value: nof(1,1,2,3)\\nThe admission trials of this evaluation reached their budget of\\n2. Each nof(), when() and contains() tries its trial schemas\\nagainst a settled value, once for each position, schema and value,\\nand a document that needs more trials is refused rather than\\nevaluated without bound. Restructure the trial schemas, or raise\\ntrust.budget.trials (docs/trust.md).\"}]"],
            ["a:{b:{c:{d:{e:1}}}}", { depth: 3 },
                "[{\"range\":{\"start\":{\"line\":0,\"character\":11},\"end\":{\"line\":0,\"character\":12}},\"severity\":1,\"code\":\"max_depth\",\"source\":\"aontu\",\"message\":\"[aontu/max_depth]: Cannot resolve value at path $\"}]"],
            ["x: {y: $.a}\na: {b: {c: 1}}", { depth: 3 },
                "[{\"range\":{\"start\":{\"line\":1,\"character\":3},\"end\":{\"line\":1,\"character\":4}},\"severity\":1,\"code\":\"unify_cycle\",\"source\":\"aontu\",\"message\":\"Cannot unify value: {\\\"b\\\":{\\\"c\\\":1}} with value: any\\nCircular reference detected during unification.\"}]"],
        ]) {
            Assert.equal(JSON.stringify((0, lsp_1.computeDiagnostics)(src, { trust: { budget } })), want, src);
            Assert.deepEqual((0, lsp_1.computeDiagnostics)(src), [], src);
        }
    });
    (0, node_test_1.test)('unknown-function-position', () => {
        const d = (0, lsp_1.computeDiagnostics)('x:foo(1)');
        Assert.equal(d.length, 1);
        Assert.equal(d[0].code, 'unknown_function');
        Assert.deepEqual(d[0].range.start, { line: 0, character: 2 });
    });
    (0, node_test_1.test)('no-path-position', () => {
        const d = (0, lsp_1.computeDiagnostics)('a:$.missing');
        Assert.equal(d.length, 1);
        Assert.equal(d[0].code, 'no_path');
        Assert.deepEqual(d[0].range.start, { line: 0, character: 2 });
    });
    (0, node_test_1.test)('multibyte-column-utf16', () => {
        const d = (0, lsp_1.computeDiagnostics)('a:"é"\nb:1 b:2');
        Assert.equal(d.length, 1);
        Assert.deepEqual(d[0].range.start, { line: 1, character: 6 });
    });
    (0, node_test_1.test)('language-version-codes', () => {
        Assert.deepEqual((0, lsp_1.computeDiagnostics)('%aontu = { version: "0.76" }\na: 1'), []);
        for (const [version, code] of [['99.0', 'version_newer'], ['0.77.3', 'version_form']]) {
            const d = (0, lsp_1.computeDiagnostics)('%aontu = { version: "' + version + '" }\na: 1');
            Assert.deepEqual(d.map((x) => x.code), [code], version);
        }
    });
    // Twin: go/lsp/lsp_test.go TestDiagnosticsRefusalIsOneAtItsSite. A
    // document refused before it evaluates has one diagnostic, at the
    // place the refusal stands in it, and the message is the headline.
    (0, node_test_1.test)('refusal-is-one-diagnostic-at-its-site', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-refusal-'));
        try {
            for (const [name, text] of [
                ['bad.aontu', 'x: 6*2\n'],
                ['mid.aontu', 'y: @"./bad.aontu"\n'],
                ['newer.aontu', '%aontu = { version: "99.0" }\nx: 1\n'],
                ['broken.toml', 'port = 8080\nbroken [\n'],
                ['bad.json', '{"x": }'],
                ['deep.aontu', 'b:{c:{d:{e:1}}}\n'],
            ]) {
                Fs.writeFileSync(Path.join(dir, name), text);
            }
            const related = (file, line, character) => {
                const start = { line, character };
                return [{
                        location: { uri: (0, lsp_1.pathToUri)(Path.join(dir, file)), range: { start, end: start } },
                        message: 'Problem in the included file.',
                    }];
            };
            const unexpected = '[aontu/unexpected]: unexpected character(s): ';
            const newer = '[aontu/version_newer]: this file is written in language'
                + ' version 99.0, newer than this engine\'s ' + (0, langversion_1.engineVersion)();
            const none = { include: 'none' };
            const shallow = { budget: { depth: 3 } };
            const deep = '[aontu/max_depth]: Cannot resolve value at path $';
            for (const [src, trust, line, character, code, message] of [
                ['a: 1\nb: 6*2', undefined, 1, 4, 'syntax', unexpected + '*'],
                ['a: "é😀", b: 6*2', undefined, 0, 14, 'syntax', unexpected + '*'],
                ['a: 1\nb: f(\n', undefined, 2, 0, 'syntax', unexpected],
                ['a: 1\nb: "abc\n', undefined, 1, 7, 'syntax',
                    '[aontu/unprintable]: unprintable character: '],
                ['%aontu = { version: "99.0" }\na: 1', undefined, 0, 20, 'version_newer', newer],
                ['%aontu = { version: "0.77.3" }\na: 1', undefined, 0, 20, 'version_form',
                    '[aontu/version_form]: the version names a full release: write its minor release, "0.77"'],
                ['%aontu = { version: 0.76 }\na: 1', undefined, 0, 20, 'version_form',
                    '[aontu/version_form]: the version must be written as a string, "x.y"'],
                ['a: 1\n<<<<<<< HEAD\nb: 2', undefined, 1, 0, 'merge_conflict',
                    '[aontu/merge_conflict]: Cannot resolve value at path $'],
                ['a: 1\nb:@3', undefined, 1, 3, 'include_operand',
                    '[aontu/include_operand]: @ takes the string right after it as the path to load'],
                ['a: 1\nb: @"./nope.aontu"', undefined, 1, 3, 'multisource_not_found',
                    '[aontu/multisource_not_found]: source not found: ./nope.aontu'],
                ['a: "é😀", b: @"./nope.aontu"', undefined, 0, 13, 'multisource_not_found',
                    '[aontu/multisource_not_found]: source not found: ./nope.aontu'],
                ['a: 1\nb: @"./bad.aontu"', undefined, 1, 3, 'syntax',
                    './bad.aontu:1:5: ' + unexpected + '*'],
                ['a: 1\nb: @"./mid.aontu"', undefined, 1, 3, 'syntax',
                    './bad.aontu:1:5: ' + unexpected + '*'],
                ['a: 1\nb: @"./newer.aontu"', undefined, 1, 3, 'version_newer',
                    './newer.aontu:1:21: ' + newer],
                ['x:@"./broken.toml"', undefined, 0, 2, 'syntax',
                    './broken.toml:2:1: ' + unexpected + 'broken'],
                ['a: 1\nb: @"./bad.json"', undefined, 1, 3, 'syntax',
                    './bad.json:1:7: ' + unexpected + '}'],
                ['a: 1\nx: @"old.aon"', undefined, 0, 0, 'include_extension',
                    '[aontu/include_extension]: include not readable: old.aon (extension: .aon)'],
                ['a: 1\nb: @"./bad.aontu"', none, 0, 0, 'include_denied',
                    '[aontu/include_denied]: include denied: ./bad.aontu (capability: none)'],
                ['a:{b:{c:{d:{e:1}}}}', shallow, 0, 11, 'max_depth', deep],
                ['a: 1\nb: @"./deep.aontu"', shallow, 1, 3, 'max_depth', './deep.aontu:1:9: ' + deep],
            ]) {
                const site = /^\.\/([^:]+):(\d+):(\d+): /.exec(message);
                Assert.deepEqual((0, lsp_1.computeDiagnostics)(src, { trust, base: dir }), [{
                        ...(site ? { relatedInformation: related(site[1], +site[2] - 1, +site[3] - 1) } : {}),
                        range: { start: { line, character }, end: { line, character: character + 1 } },
                        severity: lsp_1.SEVERITY_ERROR, code, source: 'aontu', message,
                    }], src);
            }
            // The server publishes the same one diagnostic.
            const outs = new lsp_1.LspHandler().handle({
                jsonrpc: '2.0',
                method: 'textDocument/didOpen',
                params: {
                    textDocument: {
                        uri: (0, lsp_1.pathToUri)(Path.join(dir, 'doc.aontu')), text: 'a: 1\nb: @"./mid.aontu"',
                    },
                },
            });
            Assert.deepEqual(outs[0].params.diagnostics, [{
                    range: { start: { line: 1, character: 3 }, end: { line: 1, character: 4 } },
                    severity: lsp_1.SEVERITY_ERROR, code: 'syntax', source: 'aontu',
                    message: './bad.aontu:1:5: ' + unexpected + '*',
                    relatedInformation: related('bad.aontu', 0, 4),
                }]);
        }
        finally {
            Fs.rmSync(dir, { recursive: true, force: true });
        }
    });
    // Twin: go/lsp/lsp_test.go TestDiagnosticsRefusalInAnIncludeStandsAtTheInclude.
    // A refusal inside a file the document loads stands at the include here
    // that loaded it, and its message names its place in that file.
    (0, node_test_1.test)('refusal-in-an-include-stands-at-the-include', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-included-'));
        try {
            Fs.mkdirSync(Path.join(dir, 'sub'));
            for (const [name, text] of [
                ['conf.aontu', 'c: 3\nq: 1 & 2\n'],
                ['elided.aontu', 'c: 3\na:\n'],
                ['punct.aontu', 'c: 3\nq: x=y\n'],
                ['key.aontu', 'c: 3\nx=y: 1\n'],
                ['reserved.aontu', 'c: 3\n"\\u0000aontu_x": 1\n'],
                ['unknown.aontu', 'c: 3\nq: $x\n'],
                ['var.aontu', 'c: 3\nK: $ba.r\n'],
                ['hole.aontu', 'c: 3\nq: contains(move(_))\n'],
                ['exp.aontu', '%u = 1\nexport({ u })\n'],
                ['alias.aontu', 'c: 3\nz: { %m = 1 }\n'],
                ['one.aontu', 'c: 3\nq: 1\n'],
                ['data.json', '{"q": 2}'],
                ['two.aontu', '2\n'],
                ['three.aontu', '3\n'],
                ['deep.aontu', 'b:{c:{d:{e:1}}}\n'],
                ['wide.aontu', 'x: 1\nq: ["é😀", 1 & 2]\n'],
                ['widesyn.aontu', 'x: 1\nq: "é😀" ]\n'],
                [Path.join('sub', 'b.aontu'), 'k: @"./c.aontu"\n'],
                [Path.join('sub', 'c.aontu'), 'c: 3\nq: 1 & 2\n'],
                [Path.join('sub', 'den.aontu'), 'c: 3\nq: @"../conf.aontu"\n'],
            ]) {
                Fs.writeFileSync(Path.join(dir, name), text);
            }
            for (const [file, sub, ch] of [['sub/b.aontu', 'sub/c.aontu', 7], ['wide.aontu', 'wide.aontu', 15]]) {
                const [d] = (0, lsp_1.computeDiagnostics)('b: 1\n@"./' + file + '"', { base: dir });
                const start = { line: 1, character: ch };
                Assert.deepEqual(d.relatedInformation, [{
                        location: { uri: (0, lsp_1.pathToUri)(Path.join(dir, sub)), range: { start, end: start } },
                        message: 'Problem in the included file.',
                    }]);
            }
            const conflict = 'Cannot unify value: 2 with value: 1';
            const shallow = { budget: { depth: 3 } };
            const deep = '[aontu/max_depth]: Cannot resolve value at path $';
            const at = (src, base, trust) => (0, lsp_1.computeDiagnostics)(src, { trust, base }).map((d) => [d.code, d.range.start.line, d.range.start.character,
                d.range.end.character - d.range.start.character, d.message.split('\n')[0]]);
            for (const [src, line, character, code, message] of [
                ['@"./conf.aontu"\nb: 1', 0, 0, 'scalar_value', './conf.aontu:2:8: ' + conflict],
                ['b: 1\n@"./conf.aontu"', 1, 0, 'scalar_value', './conf.aontu:2:8: ' + conflict],
                ['b: 1\n@"./elided.aontu"', 1, 0, 'elided_value',
                    './elided.aontu:3:1: Cannot resolve value'],
                ['b: 1\n@"./punct.aontu"', 1, 0, 'bare_punct', './punct.aontu:2:5: Cannot resolve value'],
                ['b: 1\n@"./key.aontu"', 1, 0, 'bare_punct', './key.aontu:2:2: Cannot resolve value'],
                ['b: 1\n@"./reserved.aontu"', 1, 0, 'reserved_key',
                    './reserved.aontu:2:1: Cannot resolve value'],
                // Two deep: the innermost file, at the include here.
                ['v: @"./sub/b.aontu"', 0, 3, 'scalar_value', './sub/c.aontu:2:8: ' + conflict],
                ['b: 1\n@"./sub/b.aontu"', 1, 0, 'scalar_value', './sub/c.aontu:2:8: ' + conflict],
                // A file loaded twice: its first load, unless the value is the one
                // an include loaded.
                ['x: @"./conf.aontu"\ny: @"./conf.aontu"', 0, 3, 'scalar_value',
                    './conf.aontu:2:8: ' + conflict],
                ['x: @"./sub/c.aontu"\ny: @"./sub/b.aontu"', 0, 3, 'scalar_value',
                    './sub/c.aontu:2:8: ' + conflict],
                ['x: @"./two.aontu"\nv: @"./two.aontu"\nv: @"./three.aontu"', 1, 3, 'scalar_value',
                    './two.aontu:1:1: Cannot unify value: 2 with value: 3'],
                // An operand with no place here is no place to stand.
                ['b: 1\n@"./unknown.aontu"', 1, 0, 'unknown_var',
                    './unknown.aontu:2:4: Cannot unify value: $"x" with value: any'],
                ['b: 1\n@"./one.aontu"\n@"./data.json"', 1, 0, 'scalar_value',
                    './one.aontu:2:4: Cannot unify value: 1 with value: 2'],
                // A data file's value has its file and no place in it: a conflict
                // with the document's own value stands at the document's operand.
                ['@"./data.json"\nq: 1', 1, 3, 'scalar_value', 'Cannot unify value: 2 with value: 1'],
                ['q: 1\nv: 0\n@"./data.json"', 0, 3, 'scalar_value', 'Cannot unify value: 1 with value: 2'],
                // What evaluation finds in the file names the file too.
                ['b: 1\n@"./var.aontu"', 1, 0, 'unknown_var',
                    './var.aontu:2:4: Cannot unify value: $"ba" with value: any'],
                ['v: @"./var.aontu"', 0, 3, 'unknown_var',
                    './var.aontu:2:4: Cannot unify value: $"ba" with value: any'],
                ['b: 1\n@"./hole.aontu"', 1, 0, 'hole_unbound', './hole.aontu:2:18: Cannot parse value: _'],
                ['v: @"./hole.aontu"', 0, 3, 'hole_unbound', './hole.aontu:2:18: Cannot parse value: _'],
                ['b: 1\n@"./exp.aontu"', 1, 0, 'export_arg', './exp.aontu:2:1: Cannot resolve value'],
                ['v: @"./exp.aontu"', 0, 3, 'export_arg', './exp.aontu:2:1: Cannot resolve value'],
                ['b: 1\n@"./alias.aontu"', 1, 0, 'alias_not_toplevel', './alias.aontu:2:4: Cannot resolve value'],
                ['v: @"./alias.aontu"', 0, 3, 'alias_not_toplevel', './alias.aontu:2:4: Cannot resolve value'],
                // The column counts a wide character as LSP does.
                ['b: 1\n@"./wide.aontu"', 1, 0, 'scalar_value', './wide.aontu:2:16: ' + conflict],
                ['b: 1\n@"./widesyn.aontu"', 1, 0, 'syntax',
                    './widesyn.aontu:2:10: [aontu/unexpected]: unexpected character(s): ]'],
            ]) {
                Assert.deepEqual(at(src, dir), [[code, line, character, 1, message]], src);
            }
            // A max_depth refusal stays at the include that loaded its value,
            // and stands at a merging include too.
            Assert.deepEqual(at('a: 1\nb: @"./deep.aontu"', dir, shallow), [['max_depth', 1, 3, 1, './deep.aontu:1:9: ' + deep]]);
            Assert.deepEqual(at('b: 1\n@"./deep.aontu"', dir, shallow), [['max_depth', 1, 0, 1, './deep.aontu:1:9: ' + deep]]);
            // A denied include has no place in its file to name.
            const denied = at('b: 1\n@"./sub/den.aontu"', dir, { include: { root: Path.join(dir, 'sub') } });
            Assert.deepEqual(denied.map((d) => [...d.slice(0, 4), d[4].split(' (capability:')[0]]), [['include_denied', 1, 0, 1, '[aontu/include_denied]: include denied: ../conf.aontu']]);
            // Out of the document's folder, the file is named as an include
            // here would write it; with no folder, by its full path.
            Assert.deepEqual(at('@"../conf.aontu"', Path.join(dir, 'sub')), [['scalar_value', 0, 0, 1, '../conf.aontu:2:8: ' + conflict]]);
            const [[, , , , full]] = at('@"' + (0, srcpath_1.srcPath)(dir) + '/conf.aontu"\nb: 1', undefined);
            const named = 'conf.aontu:2:8: ' + conflict;
            Assert.ok(full.endsWith(named) && Path.isAbsolute(full.slice(0, -named.length)), full);
        }
        finally {
            Fs.rmSync(dir, { recursive: true, force: true });
        }
    });
    // Twin: go/lsp/lsp_test.go TestDiagnosticsRefusedArgumentRefusesTheCall.
    // A call over a refused argument is refused as written, where it is
    // written, and in the file that writes it.
    (0, node_test_1.test)('refused-argument-refuses-the-call', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-refused-arg-'));
        try {
            Fs.writeFileSync(Path.join(dir, 'up.aontu'), 'c: 3\nK: upper($x)\n');
            const at = (src) => (0, lsp_1.computeDiagnostics)(src, { base: dir }).map((d) => [d.code, d.range.start.line, d.range.start.character,
                d.range.end.character - d.range.start.character, d.message.split('\n')[0]]);
            Assert.deepEqual(at('K: upper($x)'), [
                ['func_arg', 0, 3, 3, 'Cannot unify value: nil with value: upper($"x")'],
                ['unknown_var', 0, 9, 1, 'Cannot unify value: $"x" with value: any'],
            ]);
            Assert.deepEqual(at('b: 1\n@"./up.aontu"'), [
                ['func_arg', 1, 0, 1, './up.aontu:2:10: Cannot unify value: nil with value: upper($"x")'],
                ['unknown_var', 1, 0, 1, './up.aontu:2:10: Cannot unify value: $"x" with value: any'],
            ]);
        }
        finally {
            Fs.rmSync(dir, { recursive: true, force: true });
        }
    });
    // Twin: go/lsp/lsp_test.go TestDiagnosticsRefusedValueKeepsItsFile.
    (0, node_test_1.test)('refused-value-keeps-its-file', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-refused-file-'));
        try {
            Fs.writeFileSync(Path.join(dir, 'up.aontu'), 'c: 3\nK: at({a: 1}, $x)\n');
            const got = (0, lsp_1.computeDiagnostics)('b: 1\n@"./up.aontu"', { base: dir }).map((d) => [d.code, d.range.start.line, d.range.start.character,
                d.range.end.character - d.range.start.character, d.message.split('\n')[0]]);
            Assert.deepEqual(got, [
                ['func_arg', 1, 0, 1, './up.aontu:2:15: Cannot unify value: nil with value: at({"a":1},nil)'],
                ['unknown_var', 1, 0, 1, './up.aontu:2:15: Cannot unify value: $"x" with value: any'],
            ]);
        }
        finally {
            Fs.rmSync(dir, { recursive: true, force: true });
        }
    });
    // Twin: go/lsp/lsp_test.go TestDiagnosticsRefusedLiteralNamesNoValue.
    (0, node_test_1.test)('refused-literal-names-no-value', () => {
        for (const [src, line, character, code] of [
            ['x: 9007199254740993', 0, 3, 'lossy_integer_literal'],
            ['a: 1\nx: [0x7fffffffffffffff]', 1, 4, 'lossy_integer_literal'],
            ['x: 1.5e400', 0, 3, 'not_number'],
        ]) {
            Assert.deepEqual((0, lsp_1.computeDiagnostics)(src).map((d) => [d.range, d.code, d.message.split('\n')[0]]), [[
                    { start: { line, character }, end: { line, character: character + 1 } },
                    code, 'Cannot resolve value',
                ]], src);
        }
    });
    // Twin: go/lsp/lsp_test.go TestDiagnosticsOperatorRefusalOnce.
    (0, node_test_1.test)('operator-refusal-once', () => {
        for (const [src, code, character] of [
            ['x: $nosuch + 1', 'unknown_var', 3],
            ['x: (1 + $.zz) & 2', 'no_path', 8],
            ['x: {&: {a: 1 + $.zz}, b: {}, c: {}}', 'no_path', 15],
            ['x: 1 + 50%', 'bare_punct', 9],
            ['x: 1 & gen({custom: _ + 50%})', 'bare_punct', 26],
            ['x: 1 & nof(0, 50%)', 'invalid-arg', 7],
        ]) {
            Assert.deepEqual((0, lsp_1.computeDiagnostics)(src).map((d) => [d.code, d.range.start]), [[code, { line: 0, character }]], src);
        }
    });
    // Mirrors TestDiagnosticsElidedValueWhereDue in go/lsp/lsp_test.go.
    (0, node_test_1.test)('elided-value-where-due', () => {
        for (const [src, line, character, width] of [
            ['x: }', 0, 3, 1],
            ['a: {b: 1, c:, d: 2}', 0, 12, 1],
            ['x: {&:}', 0, 6, 1],
            ['a: 1\nb:', 1, 2, 0],
        ]) {
            Assert.deepEqual((0, lsp_1.computeDiagnostics)(src).map((d) => [d.range, d.code]), [[
                    { start: { line, character }, end: { line, character: character + width } },
                    'elided_value',
                ]], src);
        }
    });
});
(0, node_test_1.describe)('lsp-hover', () => {
    (0, node_test_1.test)('hover-scalar-shows-value-and-kind', () => {
        const h = (0, lsp_1.computeHover)('port: 8080', { line: 0, character: 7 });
        Assert.ok(h);
        Assert.match(h.contents.value, /8080/);
        Assert.match(h.contents.value, /integer/);
        Assert.deepEqual(h.range.start, { line: 0, character: 6 });
        Assert.deepEqual(h.range.end, { line: 0, character: 10 });
    });
    (0, node_test_1.test)('hover-over-a-literal-whose-canon-is-shorter', () => {
        const src = 'port: 0x1F';
        for (const character of [6, 7, 8, 9]) {
            const h = (0, lsp_1.computeHover)(src, { line: 0, character });
            Assert.ok(h, `no hover at column ${character}`);
            Assert.deepEqual([h.range.start.character, h.range.end.character], [6, 10], `column ${character}`);
        }
    });
    (0, node_test_1.test)('hover-exact-leaves-show-their-own-kind', () => {
        // The `0d` leaves are their own kinds, not `integer`/`float`, and
        // the hover canon is the normalised one-rendering-per-value form.
        const bi = (0, lsp_1.computeHover)('n: 0d5', { line: 0, character: 4 });
        Assert.ok(bi);
        Assert.match(bi.contents.value, /0d5/);
        Assert.match(bi.contents.value, /biginteger/);
        const bd = (0, lsp_1.computeHover)('n: 0d1e3', { line: 0, character: 4 });
        Assert.ok(bd);
        Assert.match(bd.contents.value, /0d1000\.0/);
        Assert.match(bd.contents.value, /bigdecimal/);
    });
    (0, node_test_1.test)('hover-type', () => {
        const h = (0, lsp_1.computeHover)('a:{x:string}', { line: 0, character: 5 });
        Assert.ok(h);
        Assert.match(h.contents.value, /string/);
        Assert.match(h.contents.value, /type/);
    });
    (0, node_test_1.test)('hover-resolved-reference', () => {
        // b resolves to 1; hovering the definition shows the resolved value.
        const h = (0, lsp_1.computeHover)('a:1\nb:$.a', { line: 0, character: 2 });
        Assert.ok(h);
        Assert.match(h.contents.value, /1/);
    });
    (0, node_test_1.test)('hover-constraint', () => {
        // A constraint residual hovers as its canon with the shared kind
        // label "constraint" — never a constructor-name fallback (the Go
        // twin is TestHoverConstraint; identical hover-text contract).
        const h = (0, lsp_1.computeHover)('a:min(0)&max(10)', { line: 0, character: 3 });
        Assert.ok(h);
        Assert.match(h.contents.value, /min\(0\)&max\(10\)/);
        Assert.match(h.contents.value, /\*constraint\*/);
    });
    // G12 phase 8: a value's meta() titles and descriptions close its
    // hover, byte-identical to go/lsp/hover_test.go (TestHoverAnnotations).
    (0, node_test_1.test)('hover-shows-titles-and-descriptions', () => {
        const one = (0, lsp_1.computeHover)('port: meta(8080, {title: "Port", description: "The listen port"})', { line: 0, character: 11 });
        Assert.equal(one.contents.value, '```aontu\n8080\n```\n\n*integer*\n\n**Port**\n\nThe listen port');
        const two = (0, lsp_1.computeHover)('port: meta(8080, {title: "A"}) & meta(8080, {title: "B"})', { line: 0, character: 11 });
        Assert.equal(two.contents.value, '```aontu\n8080\n```\n\n*integer*\n\n**A**\n\n**B**');
    });
    (0, node_test_1.test)('hover-miss-returns-null', () => {
        Assert.equal((0, lsp_1.computeHover)('port: 8080', { line: 5, character: 0 }), null);
    });
});
// Twin: go/lsp/lsp_test.go TestAliasHoverAndDefinition.
(0, node_test_1.describe)('lsp-alias', () => {
    (0, node_test_1.test)('alias-key-declarations-at-every-depth', () => {
        const src = '%port: integer\ntypes: type({%row: {n:string}})\na: %row\nb: %port';
        Assert.deepEqual((0, lsp_1.computeCompletions)(src).filter(c => c.label.startsWith('%')).map(c => c.label), ['%port', '%row']);
        Assert.deepEqual((0, lsp_1.computeDefinition)(src, { line: 2, character: 4 }, 'file:///m'), {
            uri: 'file:///m', range: { start: { line: 1, character: 13 }, end: { line: 1, character: 17 } },
        });
        Assert.equal((0, lsp_1.computeHover)(src, { line: 2, character: 4 })?.contents.value, '```aontu\ntypes: type({%row: {n:string}})\n```\n\n*alias*');
    });
    const SRC = '%port = integer\n{ %uint8 } = @"./t.aontu"\n\nl: %port\nv: %uint8';
    // A hover marks the USE the cursor is on, not the declaration.
    (0, node_test_1.test)('hover-names-the-declaration', () => {
        const h = (0, lsp_1.computeHover)(SRC, { line: 3, character: 4 });
        Assert.equal(h.contents.value, '```aontu\n%port = integer\n```\n\n*alias*');
        Assert.deepEqual(h.range, { start: { line: 3, character: 3 }, end: { line: 3, character: 8 } });
    });
    (0, node_test_1.test)('hover-names-the-file-a-name-was-taken-from', () => {
        const h = (0, lsp_1.computeHover)(SRC, { line: 4, character: 4 });
        Assert.equal(h.contents.value, '```aontu\n{ %uint8 } = @"./t.aontu"\n```\n\n*alias, taken from ./t.aontu*');
    });
    (0, node_test_1.test)('definition-goes-to-where-the-name-is-bound', () => {
        // A local name goes to its own line, a taken one to the pattern.
        Assert.deepEqual((0, lsp_1.computeDefinition)(SRC, { line: 3, character: 4 }, 'file:///m'), {
            uri: 'file:///m',
            range: {
                start: { line: 0, character: 0 }, end: { line: 0, character: 5 }
            },
        });
        Assert.deepEqual((0, lsp_1.computeDefinition)(SRC, { line: 4, character: 4 }, 'file:///m'), {
            uri: 'file:///m',
            range: {
                start: { line: 1, character: 2 }, end: { line: 1, character: 8 }
            },
        });
    });
    (0, node_test_1.test)('a-name-is-not-a-string-and-need-not-be-bound', () => {
        // `%` inside a string is text, so neither answers there.
        const inStr = 'a: "%port"\n%port = integer';
        Assert.equal((0, lsp_1.computeHover)(inStr, { line: 0, character: 5 })?.contents.value
            .includes('*alias*'), false);
        Assert.equal((0, lsp_1.computeDefinition)(inStr, { line: 0, character: 5 }, 'file:///m'), null);
        Assert.equal((0, lsp_1.computeDefinition)('a: %nope', { line: 0, character: 4 }, 'file:///m'), null);
        Assert.equal((0, lsp_1.computeDefinition)(SRC, { line: 99, character: 0 }, 'file:///m'), null);
        Assert.equal((0, lsp_1.computeDefinition)(SRC, { line: 0, character: 8 }, 'file:///m'), null);
    });
});
// Twin: go/lsp/lsp_test.go TestAliasScopeIsLexical.
(0, node_test_1.describe)('lsp-alias-lexical', () => {
    (0, node_test_1.test)('declarations-ignore-strings-and-comments', () => {
        const src = '# %comment: 1\na: "%quoted: 1"\nb: \'%single: 1\'\n/*\n%block: 1\n*/\nc: `%tick: 1`\n// %slash: 1\nx: {%real: 1 %other: 2}\nv: %prefix = 3';
        Assert.deepEqual((0, alias_1.aliasScope)(src).map(b => b.name), ['%real', '%other', '%prefix']);
    });
    (0, node_test_1.test)('what-the-text-binds-and-what-it-does-not', () => {
        // A head that is not a set, the wildcard (whose names are the other
        // file's to say), and an `=` that does not declare.
        Assert.deepEqual((0, alias_1.aliasScope)('{ a } = @"./f.aontu"'), []);
        Assert.deepEqual((0, alias_1.aliasScope)('{%} = @"./f.aontu"'), []);
        Assert.deepEqual((0, alias_1.aliasScope)('%a == 1'), []);
        Assert.deepEqual((0, alias_1.aliasScope)('  %a = 1'), [{ name: '%a', row: 1, col: 3, decl: '%a = 1', from: '' }]);
    });
    (0, node_test_1.test)('a-percent-is-not-always-a-name', () => {
        // `50%` is text and a quoted run is stepped over whichever quote
        // opened it: the sigil starts a name or nothing.
        Assert.equal((0, lsp_1.computeDefinition)('%a = 1\nb: 50%', { line: 1, character: 5 }, 'u'), null);
        Assert.equal((0, lsp_1.computeDefinition)("%a = 1\nb: '%a'", { line: 1, character: 4 }, 'u'), null);
        const two = '%a = 1\n%bb = 2\nc: { %a %bb }';
        const d = (0, lsp_1.computeDefinition)(two, { line: 2, character: 9 }, 'u');
        Assert.equal(d.range.start.line, 1);
    });
    (0, node_test_1.test)('definition-through-the-handler', () => {
        const h = new lsp_1.LspHandler();
        h.handle({
            method: 'textDocument/didOpen',
            params: {
                textDocument: { uri: 'file:///a.aontu', text: '%a = 1\nb: %a' }
            },
        });
        const d = h.handle({
            id: 7, method: 'textDocument/definition',
            params: {
                textDocument: { uri: 'file:///a.aontu' },
                position: { line: 1, character: 4 },
            },
        });
        Assert.equal(d[0].result.uri, 'file:///a.aontu');
        Assert.equal(d[0].result.range.start.line, 0);
        const c = h.handle({
            id: 8, method: 'textDocument/completion',
            params: { textDocument: { uri: 'file:///a.aontu' } },
        });
        Assert.ok(c[0].result.some((i) => '%a' === i.label));
        // No such document: null rather than a guess.
        Assert.equal(h.handle({
            id: 9, method: 'textDocument/definition', params: {},
        })[0].result, null);
    });
});
(0, node_test_1.describe)('lsp-formatting', () => {
    // Twin: go/lsp/lsp_test.go TestFormatting, case for case.
    const CASES = [
        ["a:1 b: {c:2}", [{ "range": { "start": { "line": 0, "character": 0 }, "end": { "line": 0, "character": 12 } }, "newText": "a: 1\nb: c: 2\n" }]],
        ["a: 1\n", []],
        ["a: ]", null],
        ["a: 1\nb: \"😀\"", [{ "range": { "start": { "line": 0, "character": 0 }, "end": { "line": 1, "character": 7 } }, "newText": "a: 1\nb: \"😀\"\n" }]],
        ["x: {\n  y: 1\n}\n", [{ "range": { "start": { "line": 0, "character": 0 }, "end": { "line": 3, "character": 0 } }, "newText": "x: y: 1\n" }]]
    ];
    (0, node_test_1.test)('formatting-is-what-fmt-writes', () => {
        for (const [text, want] of CASES) {
            Assert.deepEqual((0, lsp_1.computeFormatting)(text), want, JSON.stringify(text));
        }
    });
    (0, node_test_1.test)('formatting-through-the-handler', () => {
        const h = new lsp_1.LspHandler();
        Assert.equal(h.handle({ id: 1, method: 'initialize', params: {} })[0]
            .result.capabilities.documentFormattingProvider, true);
        h.handle({
            method: 'textDocument/didOpen',
            params: { textDocument: { uri: 'file:///f.aontu', text: 'a:1' } },
        });
        const r = h.handle({
            id: 2, method: 'textDocument/formatting',
            params: { textDocument: { uri: 'file:///f.aontu' } },
        });
        Assert.equal(r[0].result[0].newText, 'a: 1\n');
        Assert.equal(h.handle({
            id: 3, method: 'textDocument/formatting', params: {},
        })[0].result, null);
    });
});
(0, node_test_1.describe)('lsp-completion', () => {
    (0, node_test_1.test)('completion-list', () => {
        const c = (0, lsp_1.computeCompletions)('');
        Assert.equal(c.length, 105);
        const byLabel = new Map(c.map(i => [i.label, i]));
        Assert.equal(byLabel.get('upper')?.kind, lsp_1.COMPLETION_FUNCTION);
        Assert.equal(byLabel.get('string')?.kind, lsp_1.COMPLETION_KEYWORD);
        Assert.equal(byLabel.get('biginteger')?.kind, lsp_1.COMPLETION_KEYWORD);
        for (const want of ['close', 'upper', 'path', 'string', 'integer', 'float',
            'biginteger', 'bigdecimal', 'true', 'null', 'any', 'map', 'list',
            'constraint']) {
            Assert.ok(byLabel.has(want), 'missing ' + want);
        }
    });
    (0, node_test_1.test)('completion-detail-is-the-signature', () => {
        // The detail column renders from the registry
        // (sketch/SIGNATURES.0.md): the declaration, not a label.
        const c = (0, lsp_1.computeCompletions)('');
        const byLabel = new Map(c.map(i => [i.label, i]));
        Assert.equal(byLabel.get('upper')?.detail, 'upper(s: string & empty() | number, start?: integer|biginteger, len?: integer|biginteger) : string');
        Assert.equal(byLabel.get('pack')?.detail, 'pack(d: map|list, template t: any, template k?: string & empty()) : map');
        Assert.equal(byLabel.get('path')?.detail, 'path(capture p?: path | string & empty()) : path');
    });
    // Twin: go/lsp/lsp_test.go TestCompletionOffersTheNamesInScope.
    (0, node_test_1.test)('completion-offers-the-names-in-scope', () => {
        const src = '%port = integer\n{ %uint8, %b: %remote } = @"./types.aontu"\n';
        const named = (0, lsp_1.computeCompletions)(src).filter(i => i.label.startsWith('%'));
        // A rename binds the LOCAL name: `%b`, not the `%remote` it takes.
        Assert.deepEqual(named, [
            { label: '%port', kind: lsp_1.COMPLETION_VARIABLE, detail: 'alias' },
            {
                label: '%uint8', kind: lsp_1.COMPLETION_VARIABLE,
                detail: 'alias from ./types.aontu'
            },
            {
                label: '%b', kind: lsp_1.COMPLETION_VARIABLE,
                detail: 'alias from ./types.aontu'
            },
        ]);
        // A name that binds more than once is offered once.
        Assert.equal((0, lsp_1.computeCompletions)('%n = 1\n%n = integer\n')
            .filter(i => i.label.startsWith('%')).length, 1);
        // The set is what the file binds, so a use alone offers nothing.
        Assert.equal((0, lsp_1.computeCompletions)('a: %undeclared\n')
            .filter(i => i.label.startsWith('%')).length, 0);
    });
    // Twin: go/lsp/lsp_test.go TestCompletionOffersTheKeysAndMembersAtTheCursor.
    (0, node_test_1.test)('completion-offers-the-keys-and-members-at-the-cursor', () => {
        const S = 'S: type({ port: integer, "a b": string, tier?: string })\n';
        Assert.deepStrictEqual((0, lsp_1.computeCompletions)(S + 'api: $.S & { port: 1,  }\n', { line: 1, character: 22 }), [
            { label: 'a b', kind: lsp_1.COMPLETION_FIELD, detail: 'string', insertText: '"a b"' },
            { label: 'tier', kind: lsp_1.COMPLETION_FIELD, detail: 'string (optional)' },
        ]);
        Assert.deepStrictEqual((0, lsp_1.computeCompletions)('xs: [10]\ny: $.xs.\n', { line: 1, character: 8 }, { trigger: '.' }), [{ label: '0', kind: lsp_1.COMPLETION_FIELD, detail: '10' }]);
        // A path that holds nothing offers nothing, not the general list.
        Assert.deepStrictEqual((0, lsp_1.computeCompletions)('y: $.zz.\n', { line: 0, character: 8 }), []);
        // Where nothing is declared, the general list stands.
        const plain = 'a: { b: 1,  }\n';
        Assert.deepStrictEqual((0, lsp_1.computeCompletions)(plain, { line: 0, character: 11 }), (0, lsp_1.computeCompletions)(plain));
        // A dot that begins no path offers nothing.
        Assert.deepStrictEqual((0, lsp_1.computeCompletions)('x: 1.\n', { line: 0, character: 5 }, { trigger: '.' }), []);
    });
    (0, node_test_1.test)('completion-writes-a-key-as-it-reads-where-it-goes', () => {
        const inserts = (src, at) => Object.fromEntries((0, lsp_1.computeCompletions)(src, at).map((i) => [i.label, i.insertText]));
        const keys = 'a: { "true": 1, _: 2, nil: 3, ok: 4, "x\\ny": 5, "q\\"r": 6 }\n';
        // After a dot, a segment the lexer reads as a value takes quotes too.
        Assert.deepStrictEqual(inserts(keys + 'x: $.a.\n', { line: 1, character: 7 }), {
            _: '"_"', nil: '"nil"', ok: undefined, 'q"r': '"q\\"r"', true: '"true"', 'x\ny': '"x\\ny"',
        });
        const T = 'T: type({ true: integer, _: string, "x\\ny": string })\n';
        Assert.deepStrictEqual(inserts(T + 'v: $.T & {  }\n', { line: 1, character: 11 }), {
            _: undefined, true: undefined, 'x\ny': '"x\\ny"',
        });
    });
    (0, node_test_1.test)('completion-through-the-handler', () => {
        const h = new lsp_1.LspHandler();
        const init = h.handle({ id: 1, method: 'initialize', params: {} });
        Assert.deepStrictEqual(init[0].result.capabilities.completionProvider, { triggerCharacters: ['.'] });
        h.handle({
            method: 'textDocument/didOpen',
            params: { textDocument: { uri: 'file:///c.aontu', text: 'a: { b: 1 }\nx: $.a.\n' } },
        });
        const ask = (params) => h.handle({
            id: 2, method: 'textDocument/completion',
            params: { textDocument: { uri: 'file:///c.aontu' }, ...params },
        })[0].result;
        Assert.deepStrictEqual(ask({
            position: { line: 1, character: 7 }, context: { triggerKind: 2, triggerCharacter: '.' },
        }).map((i) => i.label), ['b']);
        Assert.equal(ask({}).length, (0, lsp_1.computeCompletions)('').length);
        Assert.deepStrictEqual(ask({ context: { triggerKind: 2, triggerCharacter: '.' } }), []);
    });
    (0, node_test_1.test)('signature-help', () => {
        const h = new lsp_1.LspHandler();
        h.handle({ id: 1, method: 'initialize', params: {} });
        const open = (text) => h.handle({
            method: 'textDocument/didOpen',
            params: { textDocument: { uri: 'file:///s.aontu', text } },
        });
        const help = (line, character) => h.handle({
            id: 9, method: 'textDocument/signatureHelp',
            params: {
                textDocument: { uri: 'file:///s.aontu' },
                position: { line, character },
            },
        })[0].result;
        // Inside the call: the declared signature, first parameter active.
        open('x: pack($.names, {a:1})');
        let r = help(0, 8);
        Assert.equal(r.signatures[0].label, 'pack(d: map|list, template t: any, template k?: string & empty()) : map');
        Assert.equal(r.parameters?.length ?? r.signatures[0].parameters.length, 3);
        Assert.equal(r.activeParameter, 0);
        // After the comma: the second parameter is active.
        r = help(0, 18);
        Assert.equal(r.activeParameter, 1);
        // After the second comma: the key template is active.
        open('x: pack($.names, {a:1}, key(0))');
        r = help(0, 26);
        Assert.equal(r.activeParameter, 2);
        // A comma or paren inside a string does not miscount.
        open('x: join(["a,b"], ",")');
        r = help(0, 20);
        Assert.equal(r.signatures[0].label, 'join(d: map|list, sep?: string & empty()) : string');
        Assert.equal(r.activeParameter, 1);
        // Excess arguments cap at the last slot (a rest tail stays live).
        open('y: add(1, 2, 3)');
        r = help(0, 14);
        Assert.equal(r.activeParameter, 1);
        // Not a builtin call, or no call at all: no help.
        open('x: notafunc(1)');
        Assert.equal(help(0, 13), null);
        open('x: constructor(1)');
        Assert.equal(help(0, 16), null);
        open('x: 1');
        Assert.equal(help(0, 4), null);
        // A zero-argument builtin still answers, with no active slot.
        open('x: acyclic()');
        r = help(0, 11);
        Assert.equal(r.signatures[0].label, 'acyclic() : constraint');
        Assert.equal(r.activeParameter, 0);
        Assert.equal(r.signatures[0].parameters.length, 0);
        // Positions clamp: a line beyond the document and a character
        // beyond the line both land at the nearest real place, and a
        // multi-line document counts earlier lines into the offset.
        open('a: 1\nb: each($.a,\nc: 2');
        r = help(1, 99);
        Assert.equal(r.signatures[0].label, 'each(d: map|list, template t: any) : list');
        Assert.equal(r.activeParameter, 1);
        Assert.equal(help(99, 0), null);
        r = help(-1, -5);
        Assert.equal(r, null);
        open('x: each(range(3), _)');
        r = help(0, 14);
        Assert.equal(r.signatures[0].label, 'range(n: (integer|biginteger) & min(0)) : list');
        Assert.equal(r.activeParameter, 0);
        open('x: [index(0)]');
        r = help(0, 10);
        Assert.equal(r.signatures[0].label, 'index(up?: integer|biginteger) : integer');
        Assert.equal(r.activeParameter, 0);
        // Nested calls close over: the ')' of an inner call is depth, not
        // the enclosing open.
        open('y: add(lower(2), 3)');
        r = help(0, 18);
        Assert.equal(r.signatures[0].label, 'add(a: number, b: number) : number');
        Assert.equal(r.activeParameter, 1);
        open('a: add(1, 2)\nb: 3');
        Assert.equal(help(1, 4), null);
        open('x: each($.a, each($.b, outer(1)))');
        r = help(0, 29);
        Assert.equal(r.signatures[0].label, 'outer(up?: integer|biginteger) : any');
        Assert.equal(r.activeParameter, 0);
    });
    (0, node_test_1.test)('builtin-funcs-match-engine', () => {
        // Drift guard: every BUILTIN_FUNCS name must be recognised by the
        // parser, and a bogus name must not be.
        Assert.equal(lsp_1.BUILTIN_FUNCS.length, 90);
        for (const name of lsp_1.BUILTIN_FUNCS) {
            const errs = (0, lsp_1.computeDiagnostics)('x:' + name + '(1)')
                .filter(d => d.code === 'unknown_function');
            Assert.equal(errs.length, 0, name + ' should be a known function');
        }
        const bogus = (0, lsp_1.computeDiagnostics)('x:notafunc(1)')
            .filter(d => d.code === 'unknown_function');
        Assert.equal(bogus.length, 1, 'bogus function should be unknown');
    });
});
(0, node_test_1.describe)('lsp-uri-to-path', () => {
    (0, node_test_1.test)('lsp-uri-to-path-handles-drive-letters', () => {
        const cases = [
            ['file:///tmp/proj', '/tmp/proj'],
            ['file:///C:/Users/me/proj', 'C:/Users/me/proj'],
            ['file:///c%3A/Users/me/proj', 'c:/Users/me/proj'],
            ['file://C:/Users/me/proj', 'C:/Users/me/proj'],
            ['file:///', '/'],
            // NOT a drive letter: the slash stays, because a single-letter
            // directory is an ordinary POSIX path.
            ['file:///C/Users', '/C/Users'],
            ['file:///1:/x', '/1:/x'],
            ['http://example.com/x', undefined],
            ['', undefined],
            // `file://` alone is no path at all, and must not become a
            // confinement root of '' — see uriToPath's own note. The Go twin
            // answers "" and its caller tests for it; here the caller chains
            // with `??`, which '' would survive.
            ['file://', undefined],
            ['file:///%ZZ/x', '/%ZZ/x'],
            ['file:///C:/%ZZ', 'C:/%ZZ'],
            ['file:///tmp/%FF', '/tmp/%FF'],
            ['file:///tmp/%e9', '/tmp/%e9'],
            // A well-formed escape that IS text still decodes.
            ['file:///tmp/%C3%A9', '/tmp/\u00e9'],
            ['file:///C%3A/x', 'C:/x'],
        ];
        for (const [uri, want] of cases) {
            Assert.equal((0, lsp_1.uriToPath)(uri), want, uri);
        }
        // Not a string at all: the handler passes whatever the client sent.
        Assert.equal((0, lsp_1.uriToPath)(undefined), undefined);
        Assert.equal((0, lsp_1.uriToPath)(42), undefined);
    });
});
(0, node_test_1.describe)('lsp-handler', () => {
    (0, node_test_1.test)('initialize-advertises-hover-and-completion', () => {
        const h = new lsp_1.LspHandler();
        const outs = h.handle({ jsonrpc: '2.0', id: 1, method: 'initialize', params: {} });
        Assert.equal(outs[0].result.capabilities.hoverProvider, true);
        Assert.ok(outs[0].result.capabilities.completionProvider);
    });
    (0, node_test_1.test)('handler-hover-and-completion', () => {
        const h = new lsp_1.LspHandler();
        h.handle({
            method: 'textDocument/didOpen',
            params: { textDocument: { uri: 'file:///t.aontu', text: 'port: 8080' } },
        });
        const hov = h.handle({
            id: 5, method: 'textDocument/hover',
            params: { textDocument: { uri: 'file:///t.aontu' }, position: { line: 0, character: 7 } },
        });
        Assert.match(hov[0].result.contents.value, /8080/);
        const comp = h.handle({ id: 6, method: 'textDocument/completion', params: {} });
        Assert.equal(comp[0].result.length, 105);
    });
    (0, node_test_1.test)('initialize-advertises-capabilities', () => {
        const h = new lsp_1.LspHandler();
        const outs = h.handle({ jsonrpc: '2.0', id: 1, method: 'initialize', params: {} });
        Assert.equal(outs.length, 1);
        Assert.equal(outs[0].id, 1);
        Assert.equal(outs[0].result.capabilities.textDocumentSync, 1);
        Assert.equal(outs[0].result.serverInfo.name, 'aontu-lsp');
    });
    (0, node_test_1.test)('didOpen-publishes-diagnostics', () => {
        const h = new lsp_1.LspHandler();
        const outs = h.handle({
            jsonrpc: '2.0',
            method: 'textDocument/didOpen',
            params: { textDocument: { uri: 'file:///t.aontu', text: 'a:1 a:2' } },
        });
        Assert.equal(outs.length, 1);
        Assert.equal(outs[0].method, 'textDocument/publishDiagnostics');
        Assert.equal(outs[0].params.uri, 'file:///t.aontu');
        Assert.equal(outs[0].params.diagnostics.length, 1);
        Assert.equal(h.doc('file:///t.aontu'), 'a:1 a:2');
    });
    (0, node_test_1.test)('didChange-then-didClose', () => {
        const h = new lsp_1.LspHandler();
        h.handle({
            method: 'textDocument/didOpen',
            params: { textDocument: { uri: 'file:///t.aontu', text: 'a:1 a:2' } },
        });
        // Fix the conflict -> diagnostics clear.
        const changed = h.handle({
            method: 'textDocument/didChange',
            params: {
                textDocument: { uri: 'file:///t.aontu' },
                contentChanges: [{ text: 'a:1 b:2' }],
            },
        });
        Assert.equal(changed[0].params.diagnostics.length, 0);
        // Close -> empty diagnostics and untracked.
        const closed = h.handle({
            method: 'textDocument/didClose',
            params: { textDocument: { uri: 'file:///t.aontu' } },
        });
        Assert.equal(closed[0].method, 'textDocument/publishDiagnostics');
        Assert.equal(closed[0].params.diagnostics.length, 0);
        Assert.equal(h.doc('file:///t.aontu'), undefined);
    });
    (0, node_test_1.test)('shutdown-then-exit-code-0', () => {
        const h = new lsp_1.LspHandler();
        Assert.equal(h.shouldExit, false);
        h.handle({ id: 9, method: 'shutdown' });
        const outs = h.handle({ method: 'exit' });
        Assert.equal(outs.length, 0);
        Assert.equal(h.shouldExit, true);
        Assert.equal(h.exitCode, 0);
    });
    (0, node_test_1.test)('exit-without-shutdown-code-1', () => {
        const h = new lsp_1.LspHandler();
        h.handle({ method: 'exit' });
        Assert.equal(h.exitCode, 1);
    });
    (0, node_test_1.test)('unknown-request-is-method-not-found', () => {
        const h = new lsp_1.LspHandler();
        const outs = h.handle({ id: 3, method: 'textDocument/codeLens' });
        Assert.equal(outs.length, 1);
        Assert.equal(outs[0].error?.code, -32601);
        // Unknown notification (no id) is ignored.
        Assert.equal(h.handle({ method: '$/setTrace' }).length, 0);
    });
});
(0, node_test_1.describe)('lsp-server-framing', () => {
    function frame(payload) {
        const body = Buffer.from(payload, 'utf8');
        return Buffer.concat([
            Buffer.from('Content-Length: ' + body.length + '\r\n\r\n', 'ascii'),
            body,
        ]);
    }
    function parseFrames(buf) {
        const out = [];
        let rest = buf;
        for (;;) {
            const headerEnd = rest.indexOf('\r\n\r\n');
            if (headerEnd < 0)
                break;
            const header = rest.subarray(0, headerEnd).toString('ascii');
            const m = /Content-Length:\s*(\d+)/i.exec(header);
            if (null == m)
                break;
            const len = parseInt(m[1], 10);
            const start = headerEnd + 4;
            const body = rest.subarray(start, start + len).toString('utf8');
            out.push(JSON.parse(body));
            rest = rest.subarray(start + len);
        }
        return out;
    }
    (0, node_test_1.test)('round-trip-over-frame-codec', () => {
        const h = new lsp_1.LspHandler();
        const written = [];
        let exitCode = -1;
        const codec = new lsp_server_1.FrameCodec(h, (c) => written.push(c), (code) => { exitCode = code; });
        codec.push(frame('{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}'));
        codec.push(frame('{"jsonrpc":"2.0","method":"initialized","params":{}}'));
        codec.push(frame('{"jsonrpc":"2.0","method":"textDocument/didOpen","params":{"textDocument":{"uri":"file:///x.aontu","text":"a:1 a:2"}}}'));
        codec.push(frame('{"jsonrpc":"2.0","id":2,"method":"shutdown"}'));
        codec.push(frame('{"jsonrpc":"2.0","method":"exit"}'));
        const msgs = parseFrames(Buffer.concat(written));
        Assert.equal(msgs.length, 3);
        Assert.equal(msgs[0].id, 1);
        Assert.equal(msgs[0].result.serverInfo.name, 'aontu-lsp');
        Assert.equal(msgs[1].method, 'textDocument/publishDiagnostics');
        Assert.equal(msgs[1].params.diagnostics.length, 1);
        Assert.equal(msgs[2].id, 2);
        Assert.equal(msgs[2].result, null);
        Assert.equal(exitCode, 0);
    });
    (0, node_test_1.test)('split-frame-across-chunks', () => {
        const h = new lsp_1.LspHandler();
        const written = [];
        const codec = new lsp_server_1.FrameCodec(h, (c) => written.push(c), () => { });
        const f = frame('{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}');
        // Deliver the frame one byte at a time.
        for (const byte of f) {
            codec.push(Buffer.from([byte]));
        }
        const msgs = parseFrames(Buffer.concat(written));
        Assert.equal(msgs.length, 1);
        Assert.equal(msgs[0].id, 1);
    });
});
(0, node_test_1.describe)('lsp-diagnostics-ctx-errors', () => {
    (0, node_test_1.test)('budget-passes-surfaces', () => {
        const chain = 'a:$.b b:$.c c:$.d d:$.e e:$.f f:$.g g:$.h h:$.i i:$.j j:$.k k:1';
        const ds = (0, lsp_1.computeDiagnostics)(chain);
        Assert.ok(ds.some((d) => 'budget_passes' === d.code), 'expected a budget_passes diagnostic, got: ' +
            JSON.stringify(ds.map((d) => d.code)));
    });
    (0, node_test_1.test)('stable-residue-stays-quiet', () => {
        // A stuck operator is incompleteness, not exhaustion: no
        // budget_passes diagnostic (generation-time residue reporting is
        // unchanged).
        const ds = (0, lsp_1.computeDiagnostics)('x:1+true');
        Assert.ok(!ds.some((d) => 'budget_passes' === d.code), 'stable residue must not report budget_passes');
    });
});
// G3 phase 4: the deprecation mark's LSP surface — the native
// Deprecated tag (2) at Hint severity, on the declaration and on every
// use resolving through the value. The Go twin is in
// go/lsp/lsp_test.go (TestDiagnosticsDeprecated).
(0, node_test_1.describe)('lsp-deprecated', () => {
    (0, node_test_1.test)('deprecated-values-carry-the-tag', () => {
        const d = (0, lsp_1.computeDiagnostics)('p:deprecate(8080,{msg:"renamed",use:"$.listen",since:"2.0.0"})\nq:$.p');
        const tagged = d.filter((x) => 'deprecated' === x.code);
        Assert.equal(tagged.length, 2);
        for (const t of tagged) {
            Assert.equal(t.severity, 4);
            Assert.deepEqual(t.tags, [2]);
            Assert.match(t.message, /renamed/);
            Assert.match(t.message, /use \$\.listen/);
            Assert.match(t.message, /since 2\.0\.0/);
        }
    });
    (0, node_test_1.test)('met-records-read-as-one-message', () => {
        const d = (0, lsp_1.computeDiagnostics)('p: deprecate(integer, {msg: "a"}) & ' +
            'deprecate(1, {msg: "b", use: "$.q"})\nq: 1');
        Assert.deepEqual(d.filter((x) => 'deprecated' === x.code)
            .map((x) => x.message), ['deprecated: a; b (use $.q)']);
    });
    (0, node_test_1.test)('undeprecated-documents-carry-no-tag', () => {
        const d = (0, lsp_1.computeDiagnostics)('a:1');
        Assert.equal(d.filter((x) => 'deprecated' === x.code).length, 0);
    });
});
(0, node_test_1.describe)('lsp-hover-provenance', () => {
    // HOVER PROVENANCE (G7 phase 7) is config-gated and off by default:
    // the contributions that met at the hovered path, appended to the
    // value's own hover. The markdown is byte-identical to the Go
    // port's, which was diffed before this was written.
    (0, node_test_1.test)('hover-provenance-is-off-until-asked-for', () => {
        const src = 'services: {\n  &: { replicas: *1 | integer }\n' +
            '  auth: { replicas: 3 }\n}';
        const pos = { line: 2, character: 20 };
        const off = (0, lsp_1.computeHover)(src, pos);
        Assert.doesNotMatch(off.contents.value, /Contributions/);
        const on = (0, lsp_1.computeHover)(src, pos, true);
        Assert.match(on.contents.value, /Contributions:/);
        Assert.match(on.contents.value, /`\*1\|integer` — spread \(2:18\)/);
        Assert.match(on.contents.value, /`3` — literal \(3:21\)/);
        // A value with NO path — the whole document — has no
        // contributions to name, and the hover is unchanged rather than
        // decorated with an empty section.
        const bare = (0, lsp_1.computeHover)('42', { line: 0, character: 1 }, true);
        Assert.doesNotMatch(bare.contents.value, /Contributions/);
        // A document with an error ELSEWHERE still hovers, while `why`
        // refuses it: the hover keeps its value and gains no section.
        const broken = (0, lsp_1.computeHover)('a: 1\nb: 2 & "x"', { line: 0, character: 3 }, true);
        Assert.match(broken.contents.value, /1/);
        Assert.doesNotMatch(broken.contents.value, /Contributions/);
    });
    (0, node_test_1.test)('contributions-markdown-renders-every-site-shape', () => {
        Assert.equal((0, lsp_1.contributionsMarkdown)([]), '');
        Assert.equal((0, lsp_1.contributionsMarkdown)([
            { canon: '1', role: 'literal', site: { col: -1, file: '', row: -1 } },
            { canon: 'integer', role: 'spread', site: { col: 3, file: 'x.aontu', row: 2 } },
        ]), '\n\n---\n\nContributions:\n' +
            '- `1` — literal\n- `integer` — spread (x.aontu:2:3)');
    });
    (0, node_test_1.test)('the-handler-reads-the-opt-in', () => {
        const on = new lsp_1.LspHandler();
        on.handle({
            jsonrpc: '2.0', id: 1, method: 'initialize',
            params: { initializationOptions: { aontu: { provenance: true } } },
        });
        on.handle({
            jsonrpc: '2.0', method: 'textDocument/didOpen',
            params: {
                textDocument: {
                    uri: 'file:///p.aontu', text: 'a: 1\na: integer', version: 1,
                },
            },
        });
        const hover = on.handle({
            jsonrpc: '2.0', id: 2, method: 'textDocument/hover',
            params: {
                textDocument: { uri: 'file:///p.aontu' },
                position: { line: 0, character: 3 },
            },
        })[0];
        Assert.match(hover.result.contents.value, /Contributions:/);
        const off = new lsp_1.LspHandler();
        off.handle({ jsonrpc: '2.0', id: 1, method: 'initialize', params: {} });
        off.handle({
            jsonrpc: '2.0', method: 'textDocument/didOpen',
            params: {
                textDocument: {
                    uri: 'file:///p.aontu', text: 'a: 1\na: integer', version: 1,
                },
            },
        });
        const plain = off.handle({
            jsonrpc: '2.0', id: 2, method: 'textDocument/hover',
            params: {
                textDocument: { uri: 'file:///p.aontu' },
                position: { line: 0, character: 3 },
            },
        })[0];
        Assert.doesNotMatch(plain.result.contents.value, /Contributions/);
    });
});
(0, node_test_1.describe)('lsp-cursor', () => {
    (0, node_test_1.test)('a-colon-at-the-start-has-no-key-before-it', () => {
        Assert.strictEqual((0, cursor_1.keySpan)(': 1', 2, 'a'), undefined);
    });
    (0, node_test_1.test)('the-walk-visits-a-shared-value-once-and-steps-over-nothing', () => {
        const one = { isVal: true, site: { row: 1, col: 1, src: '1', url: '' } };
        const both = {
            isVal: true, isConjunct: true, peg: [one, one, null],
            site: { row: 1, col: 1, src: '1', url: '' },
        };
        const { values } = (0, cursor_1.hitsOf)('1', both);
        Assert.deepStrictEqual(values.map((h) => [h.on, h.start, h.end]), [['value', 0, 1]]);
    });
    (0, node_test_1.test)('the-outline-visits-a-shared-value-once-and-steps-over-nothing', () => {
        const one = { isVal: true, site: { row: 1, col: 1, src: '1', url: '' } };
        const both = { isVal: true, isConjunct: true, peg: [one, one, null], site: one.site };
        Assert.deepStrictEqual((0, cursor_1.symbolTree)('1', both), []);
    });
    (0, node_test_1.test)('the-map-search-visits-a-shared-value-once-and-finds-nothing-else', () => {
        const one = { isVal: true, site: { row: 1, col: 1, src: '1', url: '' } };
        const both = { isVal: true, isConjunct: true, peg: [one, one, null], site: one.site };
        Assert.strictEqual((0, cursor_1.mapAt)('1', both, 0), undefined);
    });
    (0, node_test_1.test)('the-rename-walk-visits-a-shared-value-once-and-steps-over-nothing', () => {
        const one = { isVal: true, site: { row: 1, col: 1, src: '1', url: '' } };
        const both = { isVal: true, isConjunct: true, peg: [one, one, null], site: one.site };
        Assert.deepStrictEqual((0, cursor_1.renameEntries)(both).map((e) => e.v), [both, one]);
    });
    (0, node_test_1.test)('a-file-a-rename-cannot-edit-is-named-with-why', () => {
        for (const [file, root, readable, why] of [
            ['/w/aontu_meta/vendor/p/main.aontu', '/w', true, '/w/aontu_meta/vendor/p/main.aontu is in a package'],
            ['/w/a.aontu', '/w', false, 'the text of /w/a.aontu cannot be read'],
            ['/w/a.aontu', '/w', true, undefined],
            ['/v/a.aontu', '/w', true, '/v/a.aontu is outside the workspace root'],
            ['/w/a.aontu', '', true, '/w/a.aontu is outside the workspace root'],
        ]) {
            Assert.strictEqual((0, cursor_1.fileRefusal)(file, root, readable), why, file);
        }
    });
    (0, node_test_1.test)('a-file-is-read-as-the-parse-read-it', () => {
        const texts = (0, cursor_1.parsedTexts)('a: 1\n', [
            { path: '/w/x.aontu', capability: 'file', src: 'b: 2\n' },
            { path: 'aontu:lang/text', capability: 'aontu', src: 'c: 3\n' },
            { path: 'm.aontu', capability: 'mem', src: 'd: 4\n' },
            { path: '/w/z.aontu', capability: 'file' },
        ]);
        Assert.deepStrictEqual([...texts.keys()], ['', '/w/x.aontu']);
    });
    (0, node_test_1.test)('the-rename-refuses-a-file-open-with-other-text', () => {
        const dir = (0, srcpath_1.srcPath)(Path.resolve(__dirname, '..', '..', 'test', 'spec', 'files'));
        const file = dir + '/cursor_base.aontu';
        const text = Fs.readFileSync(file, 'utf8');
        const src = `b: @"${file}"\nx: $.b.port\n`;
        for (const [open, want] of [
            [text, undefined],
            ['tls: 1\n' + text, 'cannot rename b.port: ' + file + ' is open with changes the rename has not read'],
        ]) {
            const got = (0, cursor_1.renameAt)(src, { line: 1, character: 7 }, 'p', { root: dir, open: { [file]: open } });
            Assert.ok(undefined !== got);
            Assert.strictEqual(got.refused, want, open);
        }
    });
    (0, node_test_1.test)('the-rename-knows-an-open-file-by-another-spelling-of-its-path', () => {
        const dir = (0, srcpath_1.srcPath)(Path.resolve(__dirname, '..', '..', 'test', 'spec', 'files'));
        const text = Fs.readFileSync(dir + '/cursor_base.aontu', 'utf8');
        const src = `b: @"${dir}/cursor_base.aontu"\nx: $.b.port\n`;
        const beside = dir + '/cursor_base.aontu.bak';
        const spelled = dir + '/x/../cursor_base.aontu';
        for (const [open, want] of [
            [text, undefined],
            ['tls: 1\n' + text, 'cannot rename b.port: ' + spelled + ' is open with changes the rename has not read'],
        ]) {
            const got = (0, cursor_1.renameAt)(src, { line: 1, character: 7 }, 'p', { root: dir, open: { [beside]: 'tls: 1\n', [spelled]: open } });
            Assert.ok(undefined !== got);
            Assert.strictEqual(got.refused, want, open);
            const twice = (0, cursor_1.renameAt)(src, { line: 1, character: 7 }, 'p', { root: dir, open: { [dir + '/cursor_base.aontu']: text, [spelled]: open } });
            Assert.strictEqual(twice.refused, want, open);
        }
    });
    (0, node_test_1.test)('the-server-layer-answers-as-the-library', () => {
        const src = 'a: { b: 1 }\nc: $.a.b\n';
        const at = (0, lsp_1.computePathAt)(src, { line: 1, character: 5 });
        Assert.deepStrictEqual([at.on, at.path, at.reads], ['ref', ['c'], ['a', 'b']]);
        Assert.deepStrictEqual((0, lsp_1.computeSitesOf)(src, ['c'])?.map((s) => [s.role, s.canon]), [['literal', '1'], ['ref', '$.a.b']]);
        Assert.strictEqual((0, lsp_1.computePathAt)(src, { line: 0, character: 2 }), null);
        Assert.strictEqual((0, lsp_1.computeSitesOf)(src, ['nope']), null);
    });
});
// Twin: go/lsp/hover_test.go, the tests from TestHoverOnAKey on.
(0, node_test_1.describe)('lsp-key-and-path', () => {
    const SRC = 'base: { port: 8080 }\ndb: { port: $.base.port }\n';
    const range = (l0, c0, l1, c1) => ({ start: { line: l0, character: c0 }, end: { line: l1, character: c1 } });
    (0, node_test_1.test)('hover-on-a-key-shows-what-unified-under-it', () => {
        Assert.deepStrictEqual((0, lsp_1.computeHover)(SRC, { line: 0, character: 1 }), {
            contents: { kind: 'markdown', value: '```aontu\n{"port":8080}\n```\n\n*map*' },
            range: range(0, 0, 0, 4),
        });
    });
    (0, node_test_1.test)('hover-on-a-reference-shows-the-path-it-reads', () => {
        const h = (0, lsp_1.computeHover)(SRC, { line: 1, character: 15 }, true);
        Assert.strictEqual(h.contents.value, '```aontu\n8080\n```\n\n*integer*' +
            '\n\n---\n\nContributions:\n- `8080` — literal (1:15)');
        Assert.deepStrictEqual(h.range, range(1, 12, 1, 23));
    });
    (0, node_test_1.test)('definition-goes-to-every-site-of-the-path', () => {
        const at = (line, character) => (0, lsp_1.computePathDefinition)(SRC, { line, character }, 'file:///d.aontu');
        Assert.deepStrictEqual(at(1, 15), [{ uri: 'file:///d.aontu', range: range(0, 14, 0, 18) }]);
        Assert.deepStrictEqual(at(1, 7)?.map((l) => l.range.start), [{ line: 0, character: 14 }, { line: 1, character: 12 }]);
        Assert.strictEqual(at(0, 14), null);
        for (const src of ['a: }', 'a: ]']) {
            Assert.strictEqual((0, lsp_1.computePathDefinition)(src, { line: 0, character: 0 }, 'file:///d.aontu'), null, src);
        }
    });
    (0, node_test_1.test)('across-an-include', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-lsp-'));
        try {
            Fs.writeFileSync(Path.join(dir, 'base.aontu'), 'port: 8080\n');
            Fs.writeFileSync(Path.join(dir, 'far.aontu'), '   5\n');
            Fs.writeFileSync(Path.join(dir, 'two.aontu'), '2\n');
            Fs.writeFileSync(Path.join(dir, 'ref.aontu'), '\n\n\n$$.missing\n');
            Fs.writeFileSync(Path.join(dir, 'call.aontu'), '\n\nfoo(1)\n');
            Fs.writeFileSync(Path.join(dir, 'deep.aontu'), '  a: $.nope\n');
            const trust = { include: { root: dir } };
            const src = `base: @"${(0, srcpath_1.srcPath)(dir)}/base.aontu"\nx: $.base.port\n`;
            const [loc, ...more] = (0, lsp_1.computePathDefinition)(src, { line: 1, character: 5 }, 'file:///d.aontu', trust) ?? [];
            Assert.deepStrictEqual(more, []);
            Assert.ok(loc.uri.startsWith('file:///') && loc.uri.endsWith('/base.aontu'), loc.uri);
            Assert.deepStrictEqual(loc.range, range(0, 6, 0, 10));
            // The key that holds the include answers with what the file wrote.
            Assert.match((0, lsp_1.computeHover)(src, { line: 0, character: 1 }, false, trust)
                .contents.value, /\{"port":8080\}/);
            // The loaded 5 is at 1:4 of its own file, which is the `@` here.
            const far = `n: @"${(0, srcpath_1.srcPath)(dir)}/far.aontu"\n`;
            Assert.strictEqual((0, lsp_1.computeHover)(far, { line: 0, character: 3 }, false, trust), null);
            Assert.match((0, lsp_1.computeHover)(far, { line: 0, character: 0 }, false, trust)
                .contents.value, /\n5\n/);
            // A conflict with a loaded value is placed at the operand written here.
            const ds = (0, lsp_1.computeDiagnostics)(`y: @"${(0, srcpath_1.srcPath)(dir)}/two.aontu"\ny: 3\n`, { trust });
            Assert.deepStrictEqual(ds.map((d) => [d.code, d.range]), [['scalar_value', range(1, 3, 1, 4)]]);
            // An error in what an include loads, with no operand here, is placed
            // at the `@` that loaded it, however deep in the file it stands.
            for (const [file, code] of [['ref', 'no_path'], ['call', 'unknown_function'],
                ['deep', 'no_path']]) {
                const at = (0, lsp_1.computeDiagnostics)(`v: @"${(0, srcpath_1.srcPath)(dir)}/${file}.aontu"\n`, { trust });
                Assert.deepStrictEqual(at.map((d) => [d.code, d.range]), [[code, range(0, 3, 0, 4)]]);
            }
        }
        finally {
            Fs.rmSync(dir, { recursive: true, force: true });
        }
    });
    // A parsed value has no text to read a line's end from.
    (0, node_test_1.test)('a-parsed-value-hovers-at-its-own-site', () => {
        const v = new IntegerVal_1.IntegerVal({ peg: 7 });
        v.site = { row: 1, col: 1, url: '' };
        Assert.deepStrictEqual((0, lsp_1.computeHover)(v, { line: 0, character: 0 }), {
            contents: { kind: 'markdown', value: '```aontu\n7\n```\n\n*integer*' },
            range: range(0, 0, 0, 1),
        });
    });
    (0, node_test_1.test)('a-path-becomes-a-file-uri', () => {
        Assert.deepStrictEqual(['/a/b c.aontu', 'C:\\a\\b.aontu', '/é/#?%.aontu', '\\\\host\\share\\b.aontu']
            .map(lsp_1.pathToUri), ['file:///a/b%20c.aontu', 'file:///C:/a/b.aontu', 'file:///%C3%A9/%23%3F%25.aontu',
            'file://host/share/b.aontu']);
    });
    (0, node_test_1.test)('the-handler-goes-to-an-alias-then-to-a-path', () => {
        const h = new lsp_1.LspHandler();
        h.handle({
            method: 'textDocument/didOpen',
            params: { textDocument: { uri: 'file:///d.aontu', text: '%p = 1\n' + SRC } },
        });
        const def = (line, character) => h.handle({
            id: 1, method: 'textDocument/definition',
            params: { textDocument: { uri: 'file:///d.aontu' }, position: { line, character } },
        })[0].result;
        Assert.deepStrictEqual(def(0, 1).range, range(0, 0, 0, 2));
        Assert.deepStrictEqual(def(2, 15), [{ uri: 'file:///d.aontu', range: range(1, 14, 1, 18) }]);
        Assert.strictEqual(def(1, 14), null);
    });
});
(0, node_test_1.describe)('lsp-diagnostics-once', () => {
    (0, node_test_1.test)('a-conflict-copied-to-another-path-is-reported-once', () => {
        const ds = (0, lsp_1.computeDiagnostics)('a:{b:1&"s"} c:$.a d:$.a');
        Assert.deepStrictEqual(ds.map((d) => [d.range.start.character, d.code]), [[7, 'scalar_kind']]);
    });
});
// Twin: go/lsp/lsp_test.go, the tests from TestSymbolsOutlineWhatTheDocumentWrites on.
(0, node_test_1.describe)('lsp-symbols', () => {
    const range = (l0, c0, l1, c1) => ({ start: { line: l0, character: c0 }, end: { line: l1, character: c1 } });
    (0, node_test_1.test)('symbols-outline-what-the-document-writes', () => {
        Assert.deepStrictEqual((0, lsp_1.computeSymbols)('a: { b: 1 }\nl: [$.a]\n'), [
            {
                name: 'a', kind: 19, range: range(0, 0, 0, 11), selectionRange: range(0, 0, 0, 1),
                children: [{
                        name: 'b', kind: 16, range: range(0, 5, 0, 9), selectionRange: range(0, 5, 0, 6),
                        children: [],
                    }],
            },
            {
                name: 'l', kind: 18, range: range(1, 0, 1, 8), selectionRange: range(1, 0, 1, 1),
                children: [{
                        name: '0', kind: 13, range: range(1, 4, 1, 7), selectionRange: range(1, 4, 1, 7),
                        children: [],
                    }],
            },
        ]);
        Assert.deepStrictEqual((0, lsp_1.computeSymbols)('1\n'), []);
        Assert.strictEqual((0, lsp_1.computeSymbols)('a: )\n'), null);
    });
    (0, node_test_1.test)('symbols-outline-a-large-list', () => {
        const got = (0, lsp_1.computeSymbols)('items: [' + '0,'.repeat(130000) + ']\n');
        Assert.strictEqual(got.length, 1);
        Assert.strictEqual(got[0].name, 'items');
        Assert.strictEqual(got[0].kind, 18);
        Assert.deepStrictEqual(got[0].range, range(0, 0, 0, 260009));
        Assert.strictEqual(got[0].children.length, 130000);
        Assert.deepStrictEqual(got[0].children[0].range, range(0, 8, 0, 9));
        Assert.strictEqual(got[0].children[129999].name, '129999');
    });
    (0, node_test_1.test)('symbols-through-the-handler', () => {
        const h = new lsp_1.LspHandler();
        const init = h.handle({ id: 1, method: 'initialize', params: {} });
        Assert.strictEqual(init[0].result.capabilities.documentSymbolProvider, true);
        h.handle({
            method: 'textDocument/didOpen',
            params: { textDocument: { uri: 'file:///s.aontu', text: 'a: b: 1\na: 2\n' } },
        });
        const ask = (uri) => h.handle({
            id: 2, method: 'textDocument/documentSymbol', params: { textDocument: { uri } },
        })[0].result;
        Assert.deepStrictEqual(ask('file:///s.aontu').map((s) => [s.name, s.range, s.children.map((c) => c.name)]), [['a', range(0, 0, 0, 7), ['b']], ['a', range(1, 0, 1, 4), []]]);
        Assert.strictEqual(ask('file:///none.aontu'), null);
        Assert.strictEqual(h.handle({ id: 3, method: 'textDocument/documentSymbol', params: {} })[0]
            .result, null);
    });
});
// Twin: go/lsp/lsp_test.go, the tests from TestReferencesListTheSitesAndTheReads on.
(0, node_test_1.describe)('lsp-references', () => {
    const SRC = 'base: { port: 8080 }\ndb: { port: $.base.port }\nx: $.base.port\n';
    const range = (l0, c0, l1, c1) => ({ start: { line: l0, character: c0 }, end: { line: l1, character: c1 } });
    const U = 'file:///r.aontu';
    (0, node_test_1.test)('references-list-the-sites-and-the-reads', () => {
        Assert.deepStrictEqual((0, lsp_1.computeReferences)(SRC, { line: 0, character: 9 }, U, true), [
            { uri: U, range: range(0, 14, 0, 18) },
            { uri: U, range: range(1, 12, 1, 23) },
            { uri: U, range: range(2, 3, 2, 14) },
        ]);
        Assert.deepStrictEqual((0, lsp_1.computeReferences)(SRC, { line: 2, character: 5 }, U, false), [
            { uri: U, range: range(1, 12, 1, 23) },
            { uri: U, range: range(2, 3, 2, 14) },
        ]);
        Assert.strictEqual((0, lsp_1.computeReferences)(SRC, { line: 0, character: 15 }, U, true), null);
        Assert.strictEqual((0, lsp_1.computeReferences)('a: )\n', { line: 0, character: 0 }, U, true), null);
    });
    (0, node_test_1.test)('highlights-tell-a-write-from-a-read', () => {
        Assert.deepStrictEqual((0, lsp_1.computeHighlights)(SRC, { line: 1, character: 20 }), [
            { range: range(0, 14, 0, 18), kind: lsp_1.HIGHLIGHT_WRITE },
            { range: range(1, 12, 1, 23), kind: lsp_1.HIGHLIGHT_READ },
            { range: range(2, 3, 2, 14), kind: lsp_1.HIGHLIGHT_READ },
        ]);
        Assert.deepStrictEqual((0, lsp_1.computeHighlights)('x: $.nope\n', { line: 0, character: 5 }), [{ range: range(0, 3, 0, 9), kind: lsp_1.HIGHLIGHT_READ }]);
        Assert.strictEqual((0, lsp_1.computeHighlights)(SRC, { line: 0, character: 15 }), null);
    });
    (0, node_test_1.test)('references-across-an-include', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-lsp-'));
        try {
            Fs.writeFileSync(Path.join(dir, 'base.aontu'), 'port: 8080\nr: ( $$.top )\ns: $$."top"\n');
            const trust = { include: { root: dir } };
            const src = `top: 1\nbase: @"${(0, srcpath_1.srcPath)(dir)}/base.aontu"\n`;
            const [own, there, quoted, ...more] = (0, lsp_1.computeReferences)(src, { line: 0, character: 1 }, U, true, trust) ?? [];
            Assert.deepStrictEqual(more, []);
            Assert.deepStrictEqual(own, { uri: U, range: range(0, 5, 0, 6) });
            Assert.ok(there.uri.startsWith('file:///') && there.uri.endsWith('/base.aontu'), there.uri);
            // A reference there is ranged by its span as written there.
            Assert.deepStrictEqual([there.range, quoted.range], [range(1, 5, 1, 11), range(2, 3, 2, 11)]);
            // A highlight is in the open document alone.
            Assert.deepStrictEqual((0, lsp_1.computeHighlights)(src, { line: 0, character: 1 }, trust), [{ range: range(0, 5, 0, 6), kind: lsp_1.HIGHLIGHT_WRITE }]);
        }
        finally {
            Fs.rmSync(dir, { recursive: true, force: true });
        }
    });
    (0, node_test_1.test)('references-and-highlights-through-the-handler', () => {
        const h = new lsp_1.LspHandler();
        const caps = h.handle({ id: 1, method: 'initialize', params: {} })[0].result.capabilities;
        Assert.deepStrictEqual([caps.referencesProvider, caps.documentHighlightProvider], [true, true]);
        h.handle({ method: 'textDocument/didOpen', params: { textDocument: { uri: U, text: SRC } } });
        const ask = (method, params) => h.handle({
            id: 2, method, params: { textDocument: { uri: U }, ...params },
        })[0].result;
        const at = { position: { line: 0, character: 9 } };
        Assert.strictEqual(ask('textDocument/references', { ...at, context: { includeDeclaration: true } }).length, 3);
        Assert.strictEqual(ask('textDocument/references', at).length, 2);
        Assert.deepStrictEqual(ask('textDocument/documentHighlight', at)
            .map((x) => x.kind), [lsp_1.HIGHLIGHT_WRITE, lsp_1.HIGHLIGHT_READ, lsp_1.HIGHLIGHT_READ]);
        Assert.strictEqual(ask('textDocument/references', {}), null);
        Assert.strictEqual(h.handle({ id: 4, method: 'textDocument/references', params: {} })[0].result, null);
        Assert.strictEqual(h.handle({
            id: 3, method: 'textDocument/documentHighlight',
            params: { textDocument: { uri: 'file:///none.aontu' }, ...at },
        })[0].result, null);
    });
});
(0, node_test_1.describe)('lsp-rename', () => {
    const SRC = 'base: { port: 8080 }\ndb: { port: $.base.port }\nx: $.base.port\n';
    const range = (l0, c0, l1, c1) => ({ start: { line: l0, character: c0 }, end: { line: l1, character: c1 } });
    const U = 'file:///w/r.aontu';
    (0, node_test_1.test)('rename-edits-the-key-and-every-reference', () => {
        Assert.deepStrictEqual((0, lsp_1.computePrepareRename)(SRC, { line: 1, character: 20 }, U), {
            result: { range: range(1, 19, 1, 23), placeholder: 'port' },
        });
        Assert.deepStrictEqual((0, lsp_1.computeRename)(SRC, { line: 0, character: 9 }, U, 'listen'), {
            result: {
                changes: {
                    [U]: [
                        { range: range(0, 8, 0, 12), newText: 'listen' },
                        { range: range(1, 19, 1, 23), newText: 'listen' },
                        { range: range(2, 10, 2, 14), newText: 'listen' },
                    ],
                },
            },
        });
        Assert.deepStrictEqual((0, lsp_1.computeRename)(SRC, { line: 0, character: 9 }, U, 'a"b'), { error: 'cannot rename base.port to a"b: the name needs an escape' });
        Assert.deepStrictEqual((0, lsp_1.computePrepareRename)(SRC, { line: 0, character: 15 }, U), { result: null });
        Assert.deepStrictEqual((0, lsp_1.computeRename)(SRC, { line: 0, character: 15 }, U, 'q'), { result: null });
    });
    (0, node_test_1.test)('rename-keeps-to-the-workspace-root', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-lsp-'));
        try {
            const root = Path.join(dir, 'root');
            Fs.mkdirSync(root);
            Fs.writeFileSync(Path.join(root, 'base.aontu'), 'port: 8080\nr: $$.top.k\n');
            Fs.writeFileSync(Path.join(dir, 'away.aontu'), 'port: 1\n');
            const doc = (0, lsp_1.pathToUri)((0, srcpath_1.srcPath)(Path.join(root, 'doc.aontu')));
            const there = (0, lsp_1.pathToUri)((0, srcpath_1.srcPath)(Path.join(root, 'base.aontu')));
            const src = `top: { k: 1 }\nbase: @"${(0, srcpath_1.srcPath)(root)}/base.aontu"\naway: @"${(0, srcpath_1.srcPath)(dir)}/away.aontu"\n`;
            const trust = { include: { root: dir } };
            Assert.deepStrictEqual((0, lsp_1.computeRename)(src, { line: 0, character: 7 }, doc, 'j', undefined, trust), {
                result: {
                    changes: {
                        [doc]: [{ range: range(0, 7, 0, 8), newText: 'j' }],
                        [there]: [{ range: range(1, 10, 1, 11), newText: 'j' }],
                    },
                },
            });
            Assert.deepStrictEqual(Object.keys((0, lsp_1.computeRename)(src, { line: 1, character: 1 }, doc, 'b', (0, srcpath_1.srcPath)(root), trust)
                .result.changes), [doc]);
            const away = (0, lsp_1.computeRename)(src + 'y: $.away.port\n', { line: 3, character: 11 }, doc, 'p', (0, srcpath_1.srcPath)(root), trust);
            Assert.match(away.error, /^cannot rename away\.port: .*away\.aontu is outside the workspace root$/);
            Assert.deepStrictEqual((0, lsp_1.computeRename)('a: 1\n', { line: 0, character: 0 }, doc, 'b', (0, srcpath_1.srcPath)(dir)), { result: { changes: { [doc]: [{ range: range(0, 0, 0, 1), newText: 'b' }] } } });
            Assert.deepStrictEqual((0, lsp_1.computeRename)('a: 1\n', { line: 0, character: 0 }, doc, 'b', (0, srcpath_1.srcPath)(Path.join(dir, 'x'))), { error: 'cannot rename: the document is outside the workspace root' });
            Assert.deepStrictEqual((0, lsp_1.computePrepareRename)('a: 1\n', { line: 0, character: 0 }, (0, lsp_1.pathToUri)((0, srcpath_1.srcPath)(Path.join(root, 'aontu_meta', 'vendor', 'p', 'main.aontu')))), { error: 'cannot rename: the document is in a package' });
            const untitled = (0, lsp_1.computeRename)(src + 'y: $.base.port\n', { line: 3, character: 11 }, 'untitled:1', 'q', undefined, trust);
            Assert.match(untitled.error, /^cannot rename base\.port: .*base\.aontu is outside the workspace root$/);
        }
        finally {
            Fs.rmSync(dir, { recursive: true, force: true });
        }
    });
    (0, node_test_1.test)('rename-names-a-file-whose-text-it-cannot-read', () => {
        const trust = { include: { mem: { 'm.aontu': 'k: { n: key() }\n' } } };
        const src = 'a: @"m.aontu"\ny: $.a.k\n';
        Assert.deepStrictEqual((0, lsp_1.computeRename)(src, { line: 1, character: 7 }, U, 'j', '/', trust), { error: 'cannot rename a.k: key() reads the key at m.aontu' });
        Assert.deepStrictEqual((0, lsp_1.computeRename)('a: @"n.aontu"\ny: $.a.k\n', { line: 1, character: 7 }, U, 'j', '/', { include: { mem: { 'n.aontu': 'k: 1\nr: $.a.k\n' } } }), { error: 'cannot rename a.k: the text of n.aontu cannot be read' });
    });
    (0, node_test_1.test)('rename-refuses-an-included-file-open-with-other-text', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-lsp-'));
        try {
            Fs.writeFileSync(Path.join(dir, 'base.aontu'), 'port: 80\n');
            const doc = (0, lsp_1.pathToUri)((0, srcpath_1.srcPath)(Path.join(dir, 'doc.aontu')));
            const base = (0, lsp_1.pathToUri)((0, srcpath_1.srcPath)(Path.join(dir, 'base.aontu')));
            const h = new lsp_1.LspHandler();
            h.handle({ id: 1, method: 'initialize', params: { rootUri: (0, lsp_1.pathToUri)((0, srcpath_1.srcPath)(dir)) } });
            const open = (uri, text) => h.handle({ method: 'textDocument/didOpen', params: { textDocument: { uri, text } } });
            open(doc, `a: @"${(0, srcpath_1.srcPath)(dir)}/base.aontu"\nx: $.a.port\n`);
            const ask = () => h.handle({
                id: 2, method: 'textDocument/rename',
                params: { textDocument: { uri: doc }, position: { line: 1, character: 7 }, newName: 'p' },
            })[0];
            open(base, 'port: 80\n');
            Assert.deepStrictEqual(Object.keys(ask().result.changes).sort(), [base, doc].sort());
            open(base, 'host: "h"\nport: 80\n');
            const error = ask().error;
            Assert.strictEqual(error.code, lsp_1.REQUEST_FAILED);
            Assert.match(error.message, /^cannot rename a\.port: .*base\.aontu is open with changes the rename has not read$/);
        }
        finally {
            Fs.rmSync(dir, { recursive: true, force: true });
        }
    });
    (0, node_test_1.test)('rename-through-the-handler', () => {
        const h = new lsp_1.LspHandler();
        const caps = h.handle({ id: 1, method: 'initialize', params: { rootUri: 'file:///w' } })[0]
            .result.capabilities;
        Assert.deepStrictEqual(caps.renameProvider, { prepareProvider: true });
        h.handle({ method: 'textDocument/didOpen', params: { textDocument: { uri: 'untitled:1', text: 'a: 1\n' } } });
        h.handle({ method: 'textDocument/didOpen', params: { textDocument: { uri: U, text: SRC } } });
        const ask = (method, params) => h.handle({
            id: 2, method, params: { textDocument: { uri: U }, ...params },
        })[0];
        const at = { position: { line: 0, character: 9 } };
        Assert.deepStrictEqual(ask('textDocument/prepareRename', at).result.placeholder, 'port');
        Assert.strictEqual(ask('textDocument/rename', { ...at, newName: 'p' }).result.changes[U].length, 3);
        Assert.deepStrictEqual(ask('textDocument/rename', { ...at, newName: 7 }).error, {
            code: lsp_1.REQUEST_FAILED, message: 'cannot rename base.port: the new name is empty',
        });
        Assert.strictEqual(ask('textDocument/rename', {}).result, null);
        Assert.strictEqual(h.handle({ id: 3, method: 'textDocument/prepareRename', params: {} })[0].result, null);
    });
});
(0, node_test_1.describe)('lsp-code-actions', () => {
    const SRC = 'cfg: {\n  &: { port: 80, tls: false }\n  a: { port: 80, tls: false }\n  b: { x: 1 }\n}\n';
    const range = (l0, c0, l1, c1) => ({ start: { line: l0, character: c0 }, end: { line: l1, character: c1 } });
    const U = 'file:///w/c.aontu';
    (0, node_test_1.test)('an-action-removes-what-trim-reports', () => {
        Assert.deepStrictEqual((0, lsp_1.computeCodeActions)(SRC, range(2, 7, 2, 7), U), [{
                title: 'Remove $.cfg.a.port, which changes nothing',
                kind: 'quickfix',
                edit: { changes: { [U]: [{ range: range(2, 7, 2, 17), newText: '' }] } },
            }]);
        Assert.deepStrictEqual((0, lsp_1.computeCodeActions)(SRC, range(3, 0, 3, 3), U), []);
        Assert.deepStrictEqual((0, lsp_1.computeCodeActions)(SRC, range(2, 7, 2, 7), U, ['refactor']), []);
        Assert.strictEqual((0, lsp_1.computeCodeActions)(SRC, range(2, 7, 2, 7), U, ['quickfix'])?.length, 1);
        Assert.strictEqual((0, lsp_1.computeCodeActions)('a: ]\n', range(0, 0, 0, 0), U), null);
    });
    (0, node_test_1.test)('the-text-without-the-entry-is-what-trim-no-longer-reports', () => {
        for (const src of [
            SRC,
            'm: { &: { k: 1 }, a: { k: 1, k: 1 } }\n',
            'm: {\n  &: { k: 1 }\n  a: {\n    k: 1 # same\n    j: 2\n  }\n}\n',
            'm: { &: { k: 1 }, a: { j: 2 k: 1 } }\n',
            'ys: [&: { k: 1 }, { k: 1 }]\n',
        ]) {
            const lines = src.split('\n');
            const acts = (0, cursor_1.actionsAt)(src, range(0, 0, lines.length - 1, 0)) ?? [];
            Assert.ok(0 < acts.length, src);
            for (const act of acts) {
                const off = (p) => lines.slice(0, p.line).join('\n').length + (0 < p.line ? 1 : 0) + p.character;
                const text = [...act.edits].reverse().reduce((t, e) => t.slice(0, off(e.range.start)) + e.newText + t.slice(off(e.range.end)), src);
                const report = (0, trim_1.trimCheck)(text);
                Assert.notStrictEqual(report.verdict, 'error', text);
                Assert.ok(!report.redundant.includes('$.' + act.path.join('.')), text);
            }
        }
    });
    (0, node_test_1.test)('the-name-in-quotes-is-no-longer-refused', () => {
        for (const src of [
            'x: esc("a b", uri)\n',
            'x: format(uuid) & "6ba7b810-9dad-11d1-80b4-00c04fd430c8"\n',
            'x: sort([{date: 2}, {date: 1}], date)\n',
            'm: { email: "j@x.org" }\nx: at($.m, email)\n',
            'o: emit([{ t: "a b" }], { match: {}, esc: uri, replace: { T: .t }, body: ["T"] })\n',
        ]) {
            const lines = src.split('\n');
            const acts = (0, cursor_1.actionsAt)(src, range(0, 0, lines.length - 1, 0)) ?? [];
            Assert.strictEqual(acts.length, 1, src);
            const off = (p) => lines.slice(0, p.line).join('\n').length + (0 < p.line ? 1 : 0) + p.character;
            const e = acts[0].edits[0];
            const text = src.slice(0, off(e.range.start)) + e.newText + src.slice(off(e.range.end));
            Assert.strictEqual((0, trim_1.trimCheck)(src).verdict, 'error', src);
            Assert.notStrictEqual((0, trim_1.trimCheck)(text).verdict, 'error', text);
        }
    });
    (0, node_test_1.test)('code-actions-through-the-handler', () => {
        const h = new lsp_1.LspHandler();
        const caps = h.handle({ id: 1, method: 'initialize', params: {} })[0].result.capabilities;
        Assert.deepStrictEqual(caps.codeActionProvider, { codeActionKinds: ['quickfix'] });
        h.handle({ method: 'textDocument/didOpen', params: { textDocument: { uri: U, text: SRC } } });
        const ask = (params) => h.handle({
            id: 2, method: 'textDocument/codeAction', params: { textDocument: { uri: U }, ...params },
        })[0].result;
        Assert.strictEqual(ask({ range: range(1, 0, 3, 0), context: { diagnostics: [] } }).length, 2);
        Assert.deepStrictEqual(ask({ range: range(1, 0, 3, 0), context: { only: ['source'] } }), []);
        Assert.strictEqual(ask({ range: range(1, 0, 3, 0), context: { only: 'x' } }).length, 2);
        Assert.strictEqual(ask({}), null);
        Assert.strictEqual(ask({ range: { start: range(0, 0, 0, 0).start } }), null);
        Assert.strictEqual(h.handle({ id: 3, method: 'textDocument/codeAction', params: {} })[0].result, null);
    });
});
//# sourceMappingURL=lsp.test.js.map