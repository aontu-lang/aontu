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
const node_test_1 = require("node:test");
const Assert = __importStar(require("node:assert"));
const aontu_1 = require("../dist/aontu");
const cycle_1 = require("../dist/cycle");
function refused(src) {
    const aontu = new aontu_1.Aontu();
    const root = aontu.parse(src);
    const nil = (0, cycle_1.aliasCycle)(aontu.ctx({ src }), root);
    return nil?.why;
}
// A cycle that no data closes is refused only past a limit of the search (docs/trust.md); go/cycle_test.go pins the
// same limits.
(0, node_test_1.describe)('cycle-limits', () => {
    (0, node_test_1.test)('the-ways-to-what-stands-at-a-place', () => {
        const doc = (ways) => 'z: {a: 5}\nx: {k: $.x.up.a, up: $.x.k | {a: 5}' + ' | $.z'.repeat(ways) + '} | {b: 1}';
        Assert.equal(refused(doc(99)), undefined);
        Assert.equal(refused(doc(100)), 'path_cycle');
    });
    (0, node_test_1.test)('the-steps-of-one-search', () => {
        const doc = (uses) => [
            'x: {a: $.x.b, b: 1} | {a: 1, b: $.x.a}',
            'q: 1',
            '%n0 = {p: ..q}',
            ...Array.from({ length: 99 }, (_, i) => `%n${i + 1} = %n${i}`),
            'u: {q: 1' + Array.from({ length: uses }, (_, i) => `, m${i}: %n99`).join('') + '}',
        ].join('\n');
        Assert.equal(refused(doc(300)), undefined);
        Assert.equal(refused(doc(301)), 'path_cycle');
    });
    (0, node_test_1.test)('the-steps-of-a-place-far-down', () => {
        // Each path above the place reads what lies as far beneath the one it names; the last closes a cycle.
        const doc = (paths) => [
            'w: ' + '$.v & '.repeat(paths) + '$.r',
            'r: $.w' + '.a'.repeat(199),
            'v: ' + '{a: '.repeat(199) + '1' + '}'.repeat(199),
        ].join('\n');
        Assert.equal(refused(doc(499)), 'path_cycle');
        Assert.equal(refused(doc(500)), undefined);
    });
    (0, node_test_1.test)('the-uses-of-names-told-apart', () => {
        // The cycle takes one arm of `%t` at `x` and the other at `y`.
        const doc = (uses) => [
            '%c = "a" | "b"',
            '%t = {a: $.y.b, b: 1} | {a: 1, b: $.x.a}',
            'u: ' + '{a: '.repeat(99) + '{' + Array.from({ length: uses }, (_, i) => `m${i}: %c`).join(', '),
            '}'.repeat(100),
            'x: %t',
            'y: %t',
        ].join('\n');
        Assert.equal(refused(doc(490)), 'path_cycle');
        Assert.equal(refused(doc(491)), undefined);
    });
    (0, node_test_1.test)('steps-that-run-out-between-two-arms', () => {
        // The first cycle takes both arms, and the path in the second leads ever further down its own place.
        Assert.equal(refused('x: {a: $.x | (pack({}, .a.b) & .a.b), b: .a}'), 'path_cycle');
    });
    (0, node_test_1.test)('the-ways-to-a-member', () => {
        const doc = (ways) => [
            's: ' + Array.from({ length: ways }, (_, i) => `{m: {}, u: ${i}} | `).join('') + '{u: $.x.m.v}',
            'x: pack($.s, {v: $.y})',
            'y: $.s.u',
        ].join('\n');
        Assert.equal(refused(doc(100)), undefined);
        Assert.equal(refused(doc(101)), 'path_cycle');
    });
    (0, node_test_1.test)('the-arms-an-each-counts-its-members-in', () => {
        const doc = (arms) => 'x: each($.s, {v: $.x.1.v | 3})\ns: ' +
            Array.from({ length: arms }, (_, i) => `{k${i}: 1}`).join(' | ');
        Assert.equal(refused(doc(99)), undefined);
        Assert.equal(refused(doc(100)), 'path_cycle');
    });
    (0, node_test_1.test)('the-links-to-what-could-be-absent', () => {
        // Past the limit, evaluation says whether the source's member is there.
        const doc = (links) => [
            'x: pack({k: $.z0}, {a: .a})',
            'y: maybe($.none)',
            ...Array.from({ length: links }, (_, i) => `z${i}: $.z${i + 1}`),
            `z${links}: 1`,
        ].join('\n');
        Assert.equal(refused(doc(31)), 'path_cycle');
        Assert.equal(refused(doc(32)), undefined);
    });
    (0, node_test_1.test)('the-paths-to-a-spread-that-waits', () => {
        // As evaluation leaves it: past the limit, the data has to take the result before the spread closes the cycle.
        const doc = (links) => [
            'k: integer',
            'x: $.v0 & {q: {}}',
            'y: $.x.q.b',
            ...Array.from({ length: links }, (_, i) => `v${i}: $.v${i + 1}`),
            `v${links}: match($.k, 2, {&: {b: $.y}}, {})`,
        ].join('\n');
        const deep = (keys) => [
            'k: integer',
            'x: $.v & {q: {}}',
            'v: $' + '.d'.repeat(keys),
            'y: $.x.q.b',
            'd: {'.repeat(keys - 1) + 'd: match($.k, 2, {&: {b: $.y}}, {})' + '}'.repeat(keys - 1),
        ].join('\n');
        const settled = (src) => {
            const aontu = new aontu_1.Aontu();
            const ctx = aontu.ctx({ src });
            const root = aontu.parse(src);
            (0, cycle_1.resultCycle)(ctx, root);
            return ctx.err.map((err) => err.why);
        };
        Assert.deepEqual(settled(doc(998)), ['path_cycle']);
        Assert.deepEqual(settled(doc(999)), []);
        Assert.deepEqual(settled(deep(100)), ['path_cycle']);
        Assert.deepEqual(settled(deep(101)), []);
    });
    (0, node_test_1.test)('places-that-take-their-members-from-each-other', () => {
        const doc = (links, made, end) => [
            'x: {a: $.x.b, b: 1} | {a: 1, b: $.x.a}',
            ...Array.from({ length: links }, (_, i) => `a${i}: ${made.replace('NEXT', `$.a${i + 1}`)}`),
            `a${links}: ${end}`,
        ].join('\n');
        // A generator, its source, and what the source names; the last is priced by the arms on the way.
        const cases = [
            [999, 'NEXT & {&: {v: $.x.a}}', '{k: {}}'],
            [333, 'pack(NEXT, {v: $.x.a})', '{k: {}}'],
            [84, 'pack(NEXT, {v: $.x.a}) | {z: 1}', '{k: {}, l: {}, m: {}}'],
        ];
        for (const [links, made, end] of cases) {
            Assert.equal(refused(doc(links, made, end)), undefined, `${links} of ${made}`);
            Assert.equal(refused(doc(links + 1, made, end)), 'path_cycle', `${links + 1} of ${made}`);
        }
    });
});
//# sourceMappingURL=cycle.test.js.map