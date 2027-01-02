"use strict";
/* Copyright (c) 2021-2026 Richard Rodger, MIT License */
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
const redeclare_1 = require("./redeclare");
const sig_1 = require("../dist/sig");
const sigdecl_1 = require("../dist/sigdecl");
const lsp_1 = require("../dist/lsp");
const aontu_1 = require("../dist/aontu");
const SHARED = Path.join(__dirname, '..', '..', 'test', 'spec', 'signature.tsv');
(0, node_test_1.describe)('sig', () => {
    (0, node_test_1.test)('sigdecl-is-the-shared-declaration', () => {
        const norm = (s) => s.replace(/\r\n/g, '\n');
        const shared = Fs.readFileSync(SHARED, 'utf8');
        (0, expect_1.expect)(norm(sigdecl_1.SIGDECL)).equal(norm(shared));
    });
    (0, node_test_1.test)('every-declaration-line-round-trips', () => {
        for (const rawline of sigdecl_1.SIGDECL.split('\n')) {
            const line = rawline.trim();
            if ('' === line || line.startsWith('#')) {
                continue;
            }
            const sig = (0, sig_1.parseSigLine)(line);
            (0, expect_1.expect)((0, sig_1.renderSig)(sig)).equal(line);
        }
    });
    (0, node_test_1.test)('a-declared-value-is-kept-as-written', () => {
        const values = (line) => (0, sig_1.parseSigLine)(line).args.map((a) => undefined === a.group ? a.type : a.group.map((g) => g.mode + ' ' + g.type));
        const cases = [
            ['f(n: integer & min(0)) : constraint', ['integer & min(0)']],
            ['f(n: (integer|biginteger) & min(0)) : list', ['(integer|biginteger) & min(0)']],
            ['f(n: nof(1, min(0), max(9)), s?: string) : any', ['nof(1, min(0), max(9))', 'string']],
            ['f(s: ")" | "a,b: c" | "\\"(" | \'\\\'#`\') : any',
                ['")" | "a,b: c" | "\\"(" | \'\\\'#`\'']],
            ['f(trial o: {a: number, b?: [1, "]"]}, text p?: string) : map|list',
                ['{a: number, b?: [1, "]"]}', 'string']],
            ['f(...k: (string & empty()) | number) : any', ['(string & empty()) | number']],
            ['f(...k?: string & empty()) : any', ['string & empty()']],
            ['f(...pr: (trial string & empty(), {a: 1, &: any}), d?: any) : any',
                [['trial string & empty()', 'value {a: 1, &: any}'], 'any']],
            ['f(p: (trial & any)) : any', ['(trial & any)']],
        ];
        for (const [line, want] of cases) {
            (0, expect_1.expect)((0, sig_1.renderSig)((0, sig_1.parseSigLine)(line))).equal(line);
            (0, expect_1.expect)(values(line)).equal(want);
        }
        (0, expect_1.expect)((0, sig_1.parseSigLine)('f(text p?: any, ...r: (trial map)) : any').args).equal([
            { name: 'p', mode: 'text', type: 'any', opt: true },
            { name: 'r', mode: 'value', type: '', rest: true, group: [{ mode: 'trial', type: 'map' }] },
        ]);
    });
    // A declared interval with no wording of its own fails here.
    (0, node_test_1.test)('every-declared-interval-is-worded', () => {
        const wording = {
            '0,0': 'no arguments',
            '0,1': 'no arguments or one',
            '0,2': 'at most two arguments',
            '1,1': 'exactly one argument',
            '1,2': 'one argument or two',
            '1,3': 'one to three arguments',
            '1,-1': 'one or more arguments',
            '2,2': 'exactly two arguments',
            '2,3': 'two or three arguments',
            '2,-1': 'two or more arguments',
            '3,3': 'exactly three arguments',
            '3,-1': 'three or more arguments',
        };
        const reg = (0, sig_1.parseSigText)(sigdecl_1.SIGDECL);
        for (const name of Object.keys(reg)) {
            let lo = 0;
            let hi = 0;
            for (const a of reg[name].args) {
                lo += true === a.opt ? 0 : true === a.rest && undefined !== a.group ? a.group.length : 1;
                hi = true === a.rest || -1 === hi ? -1 : hi + 1;
            }
            const want = wording[lo + ',' + hi];
            if (undefined === want) {
                throw new Error(name + ' has an interval with no wording: ' + lo + ',' + hi);
            }
            const given = 0 < lo ? lo - 1 : hi + 1;
            const src = 'x:' + name + '(' + Array(given).fill('1').join(',') + ')';
            let msg = '';
            try {
                new aontu_1.Aontu().generate(src);
            }
            catch (err) {
                msg = String(err.message);
            }
            (0, expect_1.expect)(msg).include(name + ' takes ' + want + ', but was given ' + given);
        }
    });
    (0, node_test_1.test)('declared-names-are-the-builtin-names', () => {
        const reg = (0, sig_1.parseSigText)(sigdecl_1.SIGDECL);
        const declared = Object.keys(reg).sort();
        const builtin = [...lsp_1.BUILTIN_FUNCS].sort();
        (0, expect_1.expect)(declared).equal(builtin);
    });
    (0, node_test_1.test)('canon-calls-are-declared-builtins', () => {
        const declared = (0, sig_1.parseSigText)(sigdecl_1.SIGDECL);
        const dir = Path.dirname(SHARED);
        const undeclared = [];
        let rows = 0;
        for (const file of Fs.readdirSync(dir).filter((f) => f.endsWith('.tsv')).sort()) {
            for (const line of Fs.readFileSync(Path.join(dir, file), 'utf8').split('\n')) {
                const cols = line.split('\t');
                if (line.startsWith('#') || ('canon' !== cols[1] && 'hcanon' !== cols[1])) {
                    continue;
                }
                rows++;
                const text = cols[3].replace(/"(?:[^"\\]|\\.)*"/g, '""');
                for (const m of text.matchAll(/([A-Za-z_][A-Za-z0-9_]*)\(/g)) {
                    if (!(m[1] in declared)) {
                        undeclared.push(file + ':' + cols[0] + ' writes ' + m[1] + '(');
                    }
                }
            }
        }
        (0, expect_1.expect)(0 < rows).equal(true);
        (0, expect_1.expect)(undeclared).equal([]);
    });
    // Canon writes a call the document wrote, never another in
    // its place. What it may write beside one is listed: the range a count
    // is read as, the value super() answers, and move()'s default.
    (0, node_test_1.test)('canon-writes-no-call-the-source-lacks', () => {
        const declared = (0, sig_1.parseSigText)(sigdecl_1.SIGDECL);
        const beside = {
            min: ['len', 'contains', 'nof'], max: ['len', 'contains', 'nof'], empty: ['super'], pref: ['move'],
        };
        const calls = (text) => new Set(Array.from(text.replace(/"(?:[^"\\]|\\.)*"/g, '""').matchAll(/([A-Za-z_][A-Za-z0-9_]*)\(/g), (m) => m[1]));
        const dir = Path.dirname(SHARED);
        const strays = [];
        let rows = 0;
        for (const file of Fs.readdirSync(dir).filter((f) => f.endsWith('.tsv')).sort()) {
            for (const line of Fs.readFileSync(Path.join(dir, file), 'utf8').split('\n')) {
                const cols = line.split('\t');
                // An included model's text is not in the row.
                if (line.startsWith('#') || ('canon' !== cols[1] && 'hcanon' !== cols[1]) ||
                    cols[2].includes('@"')) {
                    continue;
                }
                rows++;
                const written = calls(cols[2]);
                for (const name of calls(cols[3])) {
                    if (name in declared && !written.has(name) &&
                        !(beside[name] ?? []).some((b) => written.has(b))) {
                        strays.push(file + ':' + cols[0] + ' writes ' + name + '(');
                    }
                }
            }
        }
        (0, expect_1.expect)(0 < rows).equal(true);
        (0, expect_1.expect)(strays).equal([]);
    });
    (0, node_test_1.test)('malformed-declarations-are-errors', () => {
        const bad = [
            ['upper(s: "' + 'a'.repeat(400) + '") : string', 'too long'],
            ['', 'incomplete declaration'],
            ['upper', 'incomplete declaration'],
            ['Upper(s: string) : string', 'incomplete declaration'],
            ['upper(s: string)', 'incomplete declaration'],
            ['upper(s: string):string', 'incomplete declaration'],
            ['upper(s: string) : string trailing', 'incomplete declaration'],
            ['upper(s: string) : string|', 'incomplete declaration'],
            ['upper(s: string) : string # note', 'incomplete declaration'],
            ['upper(s: string)) : string', 'incomplete declaration'],
            ['upper(s:\tstring) : string', 'not plain text'],
            ['upper(s: "a\nb") : string', 'not plain text'],
            ['upper(s: "\u00e9") : string', 'not plain text'],
            ['upper(s: string) : string\r', 'not plain text'],
            ['upper(s: string) : string\n', 'not plain text'],
            ['upper(s: "\x7f") : string', 'not plain text'],
            ['upper(s:  string) : string', 'not as rendered'],
            ['upper(s:  {a: 1}) : string', 'not as rendered'],
            ['upper(s: string ) : string', 'not as rendered'],
            ['upper(s: string,n: any) : string', 'not as rendered'],
            ['upper(s: string,  n: any) : string', 'not as rendered'],
            ['upper(...s: (trial  any)) : string', 'not as rendered'],
            ['upper(...s: (trial  {a: 1})) : string', 'not as rendered'],
            ['upper(...s:  (trial any)) : string', 'not as rendered'],
            ['upper(...s: ( any)) : string', 'not as rendered'],
            ['upper(s: string', 'incomplete declaration'],
            ['upper(bogus s: string) : string', 'unknown mode'],
            ['upper(value s: string) : string', 'unknown mode'],
            ['upper(...s: (bogus any)) : string', 'no choice of words'],
            ['upper(s: trial any) : string', 'no choice of words'],
            ['upper(...trial s: string) : string', 'incomplete argument'],
            ['upper(trial ...s: string) : string', 'incomplete argument'],
            ['upper(s) : string', 'incomplete argument'],
            ['upper(s: ) : string', 'incomplete argument'],
            ['upper(s:string) : string', 'incomplete argument'],
            ['upper( ) : string', 'incomplete argument'],
            ['upper(, s: string) : string', 'incomplete argument'],
            ['upper(s: string,) : string', 'incomplete argument'],
            ['upper(...s: ()) : string', 'incomplete group member'],
            ['upper(...s: (any, )) : string', 'incomplete group member'],
            ['upper(s: string|) : string', 'no choice of words'],
            ['upper(s: string||number) : string', 'no choice of words'],
            ['upper(s2: string) : string', 'incomplete argument'],
            ['upper(s: a: number) : string', 'a colon outside a bracket'],
            ['upper(...s: (trial a: 1)) : string', 'a colon outside a bracket'],
            ['upper(s: (integer & min(0)) : string', 'incomplete declaration'],
            ['upper(s: (integer', 'unbalanced bracket'],
            ['upper(s: {a: [1}) : string', 'unbalanced bracket'],
            ['upper(s: any]) : string', 'unbalanced bracket'],
            ['upper(s: "a) : string', 'unterminated string'],
            ['upper(s: "a\\") : string', 'unterminated string'],
            ['upper(s: "a\\', 'unterminated string'],
            ['upper(s: \'a") : string', 'unterminated string'],
            ['upper(s: `a`) : string', 'a ` outside a string'],
            ['upper(s: string # note) : string', 'a # outside a string'],
        ];
        for (const [line, why] of bad) {
            let msg = '';
            try {
                (0, sig_1.parseSigLine)(line);
            }
            catch (err) {
                msg = String(err.message);
            }
            (0, expect_1.expect)(msg.startsWith('signature: ' + why + ': ')).equal(true);
        }
        const only = (text) => Object.keys((0, sig_1.parseSigText)(text));
        (0, expect_1.expect)(only('\r\n # note\n \tupper(s: string) : string\t\r\n')).equal(['upper']);
        (0, expect_1.expect)(() => only('\u00a0upper(s: string) : string')).throw(/not plain text/);
        (0, expect_1.expect)(() => only('\u00a0')).throw(/not plain text/);
        (0, expect_1.expect)(() => (0, sig_1.parseSigText)('upper(s: string) : string\nupper(s: string) : string\n')).throw(/duplicate declaration/);
    });
    // The table has the last word over a function's own reader.
    (0, node_test_1.test)('a-narrower-declaration-narrows-the-function', () => {
        const value = (src) => new aontu_1.Aontu().generate('x: ' + src).x;
        const refusal = (src) => {
            const err = [];
            new aontu_1.Aontu().generate('x: ' + src, { err, collect: true });
            const { func, arg, argn, got } = err[0].details;
            return [err.length, err[0].why, func, arg, argn, got];
        };
        const cases = [
            ['sum(d: list) : number', 'sum({a: 1})', 1,
                [1, 'func_arg', 'sum', 'd', '1', '{"a":1}']],
            ['nom(name: string & empty(), style?: list, acronyms?: list) : string|map',
                'nom("userId", "pascal")', 'UserId',
                [1, 'func_arg', 'nom', 'style', '2', '"pascal"']],
        ];
        for (const [line, src, want, refused] of cases) {
            (0, expect_1.expect)(value(src)).equal(want);
            (0, expect_1.expect)((0, redeclare_1.redeclare)(line, () => refusal(src))).equal(refused);
            (0, expect_1.expect)(value(src)).equal(want);
        }
        // A slot the narrower line still admits, and a call that refuses or waits itself.
        (0, redeclare_1.redeclare)('sum(d: list) : number', () => {
            (0, expect_1.expect)(value('sum([1, 2])')).equal(3);
            (0, expect_1.expect)(() => value('sum(["a"])')).throws(/invalid-arg/);
        });
    });
    (0, node_test_1.test)('an-argument-is-asked-before-the-call', () => {
        const codes = (src) => {
            const err = [];
            new aontu_1.Aontu().generate(src, { err, collect: true });
            return err.map((e) => e.why);
        };
        (0, expect_1.expect)(codes('x: sum("a")')).equal(['func_arg']);
        (0, expect_1.expect)(codes('x: file(5)')).equal(['func_arg']);
        (0, expect_1.expect)(codes('x: nom("a", 5)')).equal(['func_arg']);
        (0, expect_1.expect)(codes('x: split("a,b", min(1))')).equal(['split_sep']);
        (0, expect_1.expect)(codes('x: move(nil)')).equal(['literal_nil']);
        const waits = 's: {a: {kind: sqs}}\nx: emit($.s, [{match: kind: sqs, body: [$.w]}])\n' +
            'w: each($.q, _)\nq: list';
        (0, expect_1.expect)(codes(waits)).equal(['func_arg']);
        (0, redeclare_1.redeclare)('emit(s: list, template t: map|list) : list', () => {
            (0, expect_1.expect)(codes(waits)).equal(['func_arg', 'func_arg']);
        });
    });
    (0, node_test_1.test)('a-preference-is-asked-by-its-value', () => {
        const G = (src) => new aontu_1.Aontu().generate('x: ' + src).x;
        (0, expect_1.expect)(G('range(*2)')).equal([0, 1]);
        for (const src of ['range(-1)', 'range(*-1)', 'range(min(3))']) {
            (0, expect_1.expect)(() => G(src)).throws(/func_arg/);
        }
    });
});
//# sourceMappingURL=sig.test.js.map