"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
const node_test_1 = require("node:test");
const node_assert_1 = __importDefault(require("node:assert"));
const node_fs_1 = __importDefault(require("node:fs"));
const node_path_1 = __importDefault(require("node:path"));
const aontu_1 = require("../dist/aontu");
const jsonschema_1 = require("../dist/jsonschema");
const redeclare_1 = require("./redeclare");
const ATOMS = node_fs_1.default
    .readFileSync(node_path_1.default.join(__dirname, '..', '..', 'test', 'spec', 'files', 'constraint-atoms.txt'), 'utf8')
    .split('\n')
    .map((line) => line.trim())
    .filter((line) => '' !== line && !line.startsWith('#'));
// Associativity is cubic, so it runs over a representative prefix.
const TRIPLE_ATOMS = ATOMS.slice(0, 8);
function obs(src) {
    try {
        return new aontu_1.Aontu().unify(src).canon;
    }
    catch (e) {
        const errs = 'function' === typeof e?.errs ? e.errs() : [];
        return 'ERR:' + (errs[0]?.why ?? 'unknown');
    }
}
// Why a call refuses its own arguments, if it does.
function why(src) {
    try {
        return new aontu_1.Aontu().unify('x: ' + src).peg.x.invalid;
    }
    catch (e) {
        return e.errs()[0].why;
    }
}
(0, node_test_1.describe)('constraint-laws', () => {
    // a & b == b & a
    (0, node_test_1.test)('commutativity', () => {
        for (const a of ATOMS) {
            for (const b of ATOMS) {
                node_assert_1.default.strictEqual(obs(`x: ${a} & ${b}`), obs(`x: ${b} & ${a}`), `commutativity: ${a} & ${b}`);
            }
        }
    });
    // a & a == a
    (0, node_test_1.test)('idempotence', () => {
        for (const a of ATOMS) {
            node_assert_1.default.strictEqual(obs(`x: ${a} & ${a}`), obs(`x: ${a}`), `idempotence: ${a}`);
        }
    });
    // (a & b) & c == a & (b & c)
    (0, node_test_1.test)('associativity', () => {
        for (const a of TRIPLE_ATOMS) {
            for (const b of TRIPLE_ATOMS) {
                for (const c of TRIPLE_ATOMS) {
                    node_assert_1.default.strictEqual(obs(`x: (${a} & ${b}) & ${c}`), obs(`x: ${a} & (${b} & ${c})`), `associativity: (${a} & ${b}) & ${c}`);
                }
            }
        }
    });
    // Normalisation converges: re-canonning a residual is a fixpoint, so
    // a constraint's canonical text is stable under round-trip (the
    // property test/spec runners assert for every canon row).
    (0, node_test_1.test)('normalisation-convergence', () => {
        for (const a of ATOMS) {
            for (const b of ATOMS) {
                const c1 = obs(`x: ${a} & ${b}`);
                if (c1.startsWith('ERR:')) {
                    continue;
                }
                node_assert_1.default.strictEqual(obs(c1), c1, `convergence: ${a} & ${b}`);
            }
        }
    });
    // Each value slot of an atom takes what its declaration takes.
    (0, node_test_1.test)('an-atom-reads-its-slot-by-declaration', () => {
        const cases = [
            ['unique(projector k?: string & re("z")) : constraint', 'unique("a")', 'unique("z")'],
            ['must(trial c: any, text msg: string & re("z")) : constraint', 'must(1, "a")', 'must(1, "z")'],
            ['re(text p: string & neq("a")) : constraint', 're("a")', 're("z")'],
            ['format(text g: string & re("time")) : constraint', 'format("date")', 'format("time")'],
            ['min(n: integer) : constraint', 'min("a")', 'min(1)'],
            ['max(n: integer) : constraint', 'max(1.5)', 'max(1)'],
            ['above(n: integer) : constraint', 'above(1.5)', 'above(1)'],
            ['below(n: integer) : constraint', 'below(1.5)', 'below(1)'],
            ['neq(...vals: integer) : constraint', 'neq(1, 1.5)', 'neq(1, 2)'],
            ['mulof(n: number & above(2)) : constraint', 'mulof(2)', 'mulof(3)'],
        ];
        for (const [line, off, on] of cases) {
            node_assert_1.default.strictEqual(why(off), undefined, off);
            (0, redeclare_1.redeclare)(line, () => {
                node_assert_1.default.strictEqual(why(off), 'func_arg', off);
                node_assert_1.default.strictEqual(why(on), undefined, on);
            });
        }
        for (const src of ['mulof(0)', 'mulof(-1)', 'mulof("a")', 'neq(1, true)', 'neq([[1]])',
            'min(true)', 'max(nil)', 're(1)', 'must(1, 2)', 'unique(1)', 'format(1)', 'rest(1, 2)']) {
            node_assert_1.default.strictEqual(why(src), 'func_arg', src);
        }
        node_assert_1.default.strictEqual(why('neq(1, "a")'), 'invalid-arg');
        for (const src of ['unique(string)', 'format(date)']) {
            node_assert_1.default.strictEqual(why(src), 'name_kind', src);
        }
    });
    // A count is the meet of its argument and what its slot declares.
    (0, node_test_1.test)('a-count-starts-from-its-declaration', () => {
        const G = (src) => new aontu_1.Aontu().generate('x: ' + src).x;
        const counts = [
            ['len(n: integer & min(1)) : constraint', 'len(0) & ""', 'len(min(2)) & "abc"', 'abc'],
            ['nof(n: integer & min(1), ...c: (trial any)) : constraint',
                'nof(0, integer) & "a"', 'nof(1, integer) & 2', 2],
            ['contains(trial c: any, n?: integer & min(1)) : constraint',
                'contains(1, 0) & [2]', 'contains(1) & [1, 2]', [1, 2]],
        ];
        for (const [line, off, on, want] of counts) {
            node_assert_1.default.doesNotThrow(() => G(off), off);
            node_assert_1.default.deepStrictEqual(G(on), want);
            (0, redeclare_1.redeclare)(line, () => {
                node_assert_1.default.throws(() => G(off), /aontu\/(func_arg|constraint)\]/, off);
                node_assert_1.default.deepStrictEqual(G(on), want);
            });
        }
        // A count that waits on its branches is read where a schema is exported.
        const waits = '%d_r = { n?: number }\na?: [&: nof(max(1), string, %d_r)]';
        const items = () => Object.keys((0, jsonschema_1.jsonSchema)(waits).schema.properties.a.items);
        node_assert_1.default.deepStrictEqual(items(), []);
        (0, redeclare_1.redeclare)(counts[1][0], () => node_assert_1.default.deepStrictEqual(items(), ['oneOf']));
        node_assert_1.default.strictEqual(G('len(0) & ""'), '');
        for (const two of ['2', '*2', 'min(2)', 'number', 'min(2.0) & max(2.0)']) {
            node_assert_1.default.strictEqual(G('len(' + two + ') & "ab"'), 'ab');
        }
        for (const arg of ['-1', '2.5', '2.0', '0d2', '"a"', 'nil', 'any', '1|2', 'string', 'float',
            'max(-1)', 'len(2)', 'min(1) & must(2, "m")', 'min(5) & max(3)']) {
            for (const src of ['len(' + arg + ')', 'nof(' + arg + ', 1)', 'contains(1, ' + arg + ')']) {
                node_assert_1.default.match(why(src), /^(func_arg|constraint|literal_nil)$/, src);
            }
        }
        for (const src of ['len(-1)', 'nof(2.0, 1)', 'contains(1, "a")', 'len(any)']) {
            node_assert_1.default.strictEqual(why(src), 'func_arg', src);
        }
    });
    // A refused check reads as its call as written, and re-reads as it.
    (0, node_test_1.test)('a-refused-check-prints-its-call', () => {
        const C = (src) => new aontu_1.Aontu().unify('x: {&: ' + src + '}').canon;
        for (const src of ['len(-1)', 'nof(2.0,1,2)', 'neq(1,true)', 'neq([[1]])', 'neq(*[1,true])',
            'rest(1,2)', 'nof(min(2.0)&max(2.0),1,2)']) {
            const canon = C(src);
            node_assert_1.default.strictEqual(new aontu_1.Aontu().unify(canon).canon, canon, src);
            node_assert_1.default.doesNotMatch(canon, /constraint\(\)/);
        }
        node_assert_1.default.strictEqual(C('len(-1)'), '{"x":{&:len(-1)}}');
        node_assert_1.default.strictEqual(obs('x: nof(min(2.0)&max(2.0),1,2)'), '{"x":nof(min(2.0)&max(2.0),1,2)}');
        node_assert_1.default.strictEqual(obs('x: nof(min(3)&max(3)&mulof(2),1,1,1)'), '{"x":nof(min(3)&max(3)&mulof(2),1,1,1)}');
    });
    // A waiting nof whose count is no count admits nothing in an export.
    (0, node_test_1.test)('a-waiting-count-that-fits-nothing-exports-false', () => {
        const x = (n) => (0, jsonschema_1.jsonSchema)('x: {&: {n: integer, x: nof(' + n + ', .n)}}')
            .schema.properties.x.additionalProperties.properties.x;
        node_assert_1.default.deepStrictEqual(x('-1'), { allOf: [false] });
        node_assert_1.default.deepStrictEqual(x('"a"'), { allOf: [false] });
        node_assert_1.default.deepStrictEqual(x('string'), {});
    });
    // A reference written before a refused check waits for it, as for a call.
    (0, node_test_1.test)('a-refused-check-is-reported-where-it-is-written', () => {
        for (const read of ['$.a', 'move($.a)', 'copy($.a)', '$.a & 5', '$.a|1']) {
            for (const call of ['len(-1)', 'nof(-1, 1)', 'parse(5)', 'range(-2)']) {
                const src = 'x: ' + read + '\na: ' + call;
                try {
                    new aontu_1.Aontu().generate(src);
                    node_assert_1.default.fail(src);
                }
                catch (e) {
                    node_assert_1.default.deepStrictEqual(e.errs().map((n) => [n.why, n.path.join('.')]), [['func_arg', 'a']], src);
                }
            }
        }
    });
    // An absent argument is asked for before its slot is, and a check that is
    // no value of its own refuses whatever it meets.
    (0, node_test_1.test)('a-check-refused-by-a-narrower-rule', () => {
        for (const src of ['{} & len(maybe($.zz))', '1 & min(maybe($.zz))', '{} & rest(any, maybe($.zz))',
            'min(1) & neq(1, "a")']) {
            node_assert_1.default.match(obs('x: ' + src), /^ERR:invalid-arg/, src);
        }
    });
    // A kind waits for data; a value beside it that is no argument does not.
    (0, node_test_1.test)('a-check-waits-over-a-kind-and-not-over-a-value', () => {
        for (const [src, canon] of [['min($.a)', 'min($.a)'], ['neq($.a, 1)', 'neq($.a,1)']]) {
            node_assert_1.default.strictEqual(obs('a: integer, x: ' + src), '{"a":integer,"x":' + canon + '}');
        }
        for (const src of ['neq($.a, true)', 'neq($.a, nil)', 'integer & min($.a)', 're($.a)']) {
            node_assert_1.default.match(obs('a: integer, x: ' + src), /^ERR:/, src);
        }
        node_assert_1.default.strictEqual(obs('g: string, x: parse($.g)'), '{"g":string,"x":parse(string)}');
        node_assert_1.default.match(obs('x: parse(string)'), /^ERR:func_arg$/);
        node_assert_1.default.match(obs('g: 5, x: parse($.g)'), /^ERR:func_arg$/);
    });
});
//# sourceMappingURL=constraint-laws.test.js.map