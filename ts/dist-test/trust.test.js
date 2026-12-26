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
const node_child_process_1 = require("node:child_process");
const aontu_1 = require("../dist/aontu");
const hcanon_1 = require("../dist/hcanon");
const lsp_1 = require("../dist/lsp");
const unify_1 = require("../dist/unify");
const top_1 = require("../dist/val/top");
const cli_1 = require("../dist/cli");
const srcpath_1 = require("./srcpath");
const fileURI = (p) => {
    const s = (0, srcpath_1.srcPath)(p);
    return 'file://' + (s.startsWith('/') ? s : '/' + s);
};
function world() {
    const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-trust-'));
    const root = Path.join(dir, 'root');
    Fs.mkdirSync(Path.join(root, 'sub'), { recursive: true });
    Fs.writeFileSync(Path.join(root, 'in.aontu'), 'f: 11');
    Fs.writeFileSync(Path.join(root, 'nest.aontu'), '@"./in.aontu"\ng: 22');
    Fs.writeFileSync(Path.join(root, 'sub', 'deep.aontu'), 'h: 33');
    Fs.writeFileSync(Path.join(dir, 'secret.aontu'), 'secret: "outside"');
    try {
        Fs.symlinkSync(Path.join(dir, 'secret.aontu'), Path.join(root, 'link.aontu'));
    }
    catch {
        // Reported by symlinkEscape, as a skip on the one test that needs it.
    }
    return { dir, root };
}
// symlinkEscape reports whether world() got its symlink, so the test
// that turns on one can skip rather than fail where the platform
// refuses to make it. The Go twin is trustSymlink.
const symlinkEscape = (root) => Fs.existsSync(Path.join(root, 'link.aontu'));
function firstCode(fn) {
    try {
        fn();
        return undefined;
    }
    catch (e) {
        return 'function' === typeof e?.errs ? e.errs()[0]?.why : undefined;
    }
}
(0, node_test_1.describe)('trust-include', () => {
    (0, node_test_1.test)('none-denies-every-include', () => {
        const w = world();
        const a = new aontu_1.Aontu({ trust: { include: 'none' } });
        Assert.equal(firstCode(() => a.generate(`a:@"${(0, srcpath_1.srcPath)(w.root)}/in.aontu"`)), 'include_denied');
    });
    (0, node_test_1.test)('mem-is-the-whole-world', () => {
        const a = new aontu_1.Aontu({
            trust: { include: { mem: { '/virtual/x.aontu': 'm: 33' } } },
        });
        Assert.deepEqual(a.generate('a:@"/virtual/x.aontu"'), { a: { m: 33 } });
        // A miss in the declared set is NOT-FOUND, not denial: the allowed
        // mechanism ran and missed.
        const b = new aontu_1.Aontu({
            trust: { include: { mem: { '/virtual/x.aontu': 'm: 33' } } },
        });
        Assert.throws(() => b.generate('a:@"/nope.aontu"'), /not found/);
    });
    (0, node_test_1.test)('a-bundled-model-is-not-shadowed-by-mem', () => {
        const a = new aontu_1.Aontu({
            trust: { include: { mem: { 'aontu:system': 'system: {HIJACKED: 1}' } } },
        });
        const out = a.generate('@"aontu:system"\np: $.aontu.System.Port & {}');
        Assert.deepEqual(out, { p: { direction: 'in' }, aontu: { System: {} } });
    });
    (0, node_test_1.test)('root-confines-below-the-root', () => {
        const w = world();
        const opts = { trust: { include: { root: w.root } } };
        Assert.deepEqual(new aontu_1.Aontu(opts).generate(`a:@"${(0, srcpath_1.srcPath)(w.root)}/sub/deep.aontu"`), { a: { h: 33 } });
        Assert.equal(firstCode(() => new aontu_1.Aontu(opts).generate(`a:@"${(0, srcpath_1.srcPath)(w.root)}/../secret.aontu"`)), 'include_denied');
    });
    // Confinement is realpath-then-prefix-check: a symlink INSIDE the
    // root pointing outside it is an escape, not a loophole.
    (0, node_test_1.test)('root-denies-a-symlink-escape', (t) => {
        const w = world();
        if (!symlinkEscape(w.root)) {
            return t.skip('symlink not available on this platform');
        }
        Assert.equal(firstCode(() => new aontu_1.Aontu({ trust: { include: { root: w.root } } })
            .generate(`a:@"${(0, srcpath_1.srcPath)(w.root)}/link.aontu"`)), 'include_denied');
    });
    // Mirrors trustEntry in go/trust_test.go.
    const atRoot = (root, src, opts) => {
        const path = Path.join(root, 'main.aontu');
        Fs.writeFileSync(path, src);
        return new aontu_1.Aontu({ path, ...opts }).generate(src);
    };
    // Mirrors TestTrustRootReadsNoPackageFileAboveTheRoot in go/trust_test.go.
    (0, node_test_1.test)('root-reads-no-package-file-above-the-root', () => {
        const w = world();
        Fs.writeFileSync(Path.join(w.root, 'x.bin'), 'hello');
        const read = (opts) => {
            try {
                return JSON.stringify(atRoot(w.root, 'x: @"./x.bin"', opts));
            }
            catch (e) {
                return e.errs()[0].why;
            }
        };
        const confined = (root) => [
            read({ trust: { include: { root } } }),
            read({ trust: { include: { root } }, bytesExt: ['bin'] }),
        ];
        const unpackaged = confined(w.root);
        Assert.deepEqual(unpackaged, ['include_extension', '{"x":"aGVsbG8="}']);
        for (const [list, open] of [['text_ext', '"hello"'], ['bytes_ext', '"aGVsbG8="']]) {
            Fs.writeFileSync(Path.join(w.dir, 'pkg.aontu'), `pkg: ${list}: ["bin"]\n`);
            Assert.deepEqual(confined(w.root), unpackaged, list);
            Assert.equal(confined(w.dir)[0], `{"x":${open}}`, list);
            Assert.equal(read({}), `{"x":${open}}`, list);
        }
    });
    // Mirrors TestTrustRootDeniesAPackageFileLinkedOutside in go/trust_test.go.
    (0, node_test_1.test)('root-denies-a-package-file-linked-outside', (t) => {
        const w = world();
        if (!symlinkEscape(w.root)) {
            return t.skip('symlink not available on this platform');
        }
        const outside = Path.join(w.dir, 'outside.aontu');
        Fs.writeFileSync(outside, 'pkg: bytes_ext: ["bin"]\n');
        const pkg = Path.join(w.root, 'pkg.aontu');
        Fs.symlinkSync(outside, pkg);
        Fs.writeFileSync(Path.join(w.root, 'x.bin'), 'hello');
        const fail = (src) => {
            try {
                atRoot(w.root, src, { trust: { include: { root: w.root } } });
            }
            catch (e) {
                return e.errs()[0];
            }
        };
        const link = fail('x: @"./link.aontu"');
        for (const src of ['x: @"./x.bin"', 'x: @"x.bin"', 'x: @"./in.aontu"']) {
            const got = fail(src);
            Assert.equal(got.why, link.why, src);
            Assert.equal(got.msg, link.msg.replace('./link.aontu', pkg), src);
            Assert.deepEqual(got.site, link.site, src);
        }
        Assert.equal(fail('x: @"corp.example/x"').why, 'module_missing');
    });
    const put = (dir, rel, src) => {
        const file = Path.join(dir, ...rel.split('/'));
        Fs.mkdirSync(Path.dirname(file), { recursive: true });
        Fs.writeFileSync(file, src);
    };
    const answer = (root, src, opts) => {
        try {
            return JSON.stringify(atRoot(root, src, opts));
        }
        catch (e) {
            return e.errs()[0].msg.split('\n')[0];
        }
    };
    const vendorCfg = (root) => {
        put(root, 'aontu_meta/vendor/alias/cfg/pkg.aontu', 'pkg: { path: "corp.example/cfg" }\n');
        put(root, 'aontu_meta/vendor/alias/cfg/main.aontu', 'v: 1\n');
    };
    // An import of the module at path, pinned to what means means.
    const pinned = (path, means) => `x: @"${path}#${(0, hcanon_1.canonHash)(new aontu_1.Aontu().unify(means))}"`;
    const DECLARES_CFG = 'dep: { "alias:cfg": { pkg: "corp.example/cfg" } }\n';
    const LOCKS_CFG = '{"lock":{"alias:cfg":{"canon":"aon1-other","pkg":"corp.example/cfg"}}}\n';
    const MOVED_X = 'pkg: { path: "corp.example/x" }\nmoved: "corp.example/y"\n';
    // Mirrors TestTrustRootResolvesNoModuleFromAboveTheRoot in go/trust_test.go.
    (0, node_test_1.test)('root-resolves-no-module-from-above-the-root', () => {
        const w = world();
        put(w.root, 'pkg.aontu', 'pkg: { path: "corp.example/app" }\n');
        vendorCfg(w.root);
        const alias = 'x: @"alias:cfg"';
        const mod = 'x: @"corp.example/x"';
        const cfg = pinned('alias:cfg', 'v: 1');
        const confined = (src) => answer(w.root, src, { trust: { include: { root: w.root } } });
        const open = (src) => [
            answer(w.root, src, { trust: { include: { root: w.dir } } }),
            answer(w.root, src, {}),
        ];
        const undeclared = confined(cfg);
        Assert.equal(undeclared, '[aontu/module_missing]: alias not declared: alias:cfg ' +
            '(declare it under dep in pkg.aontu)');
        put(w.dir, 'pkg.aontu', DECLARES_CFG);
        Assert.equal(confined(cfg), undeclared);
        Assert.deepEqual(open(cfg), ['{"x":{"v":1}}', '{"x":{"v":1}}']);
        put(w.dir, 'aontu_meta/pkg-lock.aontu', LOCKS_CFG);
        Assert.equal(confined(alias), undeclared);
        for (const got of open(alias)) {
            Assert.match(got, /^\[aontu\/module_integrity\]: module integrity: alias:cfg expected aon1-other got /);
        }
        const missing = confined(mod);
        Assert.equal(missing, '[aontu/module_missing]: module not fetched: corp.example/x (run: aontu sync)');
        put(w.dir, 'aontu_meta/vendor/corp.example/x/pkg.aontu', MOVED_X);
        put(w.dir, 'aontu_meta/vendor/corp.example/x/main.aontu', 'w: 1\n');
        Assert.equal(confined(mod), missing);
        for (const got of open(mod)) {
            Assert.match(got, /^\[aontu\/module_moved\]: module moved: corp.example\/x /);
        }
    });
    // Mirrors TestTrustRootResolvesAModuleFromInsideTheRoot in go/trust_test.go.
    (0, node_test_1.test)('root-resolves-a-module-from-inside-the-root', () => {
        const w = world();
        const alias = 'x: @"alias:cfg"';
        const mod = pinned('corp.example/x', 'w: 1');
        const both = (src, sub = '') => [
            answer(Path.join(w.root, sub), src, { trust: { include: { root: w.root } } }),
            answer(Path.join(w.root, sub), src, {}),
        ];
        vendorCfg(w.root);
        put(w.root, 'aontu_meta/vendor/corp.example/x/pkg.aontu', 'pkg: { path: "corp.example/x" }\n');
        put(w.root, 'aontu_meta/vendor/corp.example/x/main.aontu', 'w: 1\n');
        Assert.deepEqual(both(mod), ['{"x":{"w":1}}', '{"x":{"w":1}}']);
        const below = both(mod, 'sub');
        Assert.match(below[0], /module not fetched: corp\.example\/x/);
        Assert.deepEqual(below, [below[0], below[0]]);
        put(w.root, 'pkg.aontu', 'pkg: { path: "corp.example/app" }\n' + DECLARES_CFG);
        Assert.deepEqual(both(pinned('alias:cfg', 'v: 1')), ['{"x":{"v":1}}', '{"x":{"v":1}}']);
        put(w.root, 'aontu_meta/pkg-lock.aontu', LOCKS_CFG);
        const [confined, open] = both(alias);
        Assert.match(confined, /^\[aontu\/module_integrity\]: module integrity: alias:cfg expected aon1-other got /);
        Assert.equal(open, confined);
    });
    // Mirrors TestTrustRootDeniesAModuleFileLinkedOutside in go/trust_test.go.
    (0, node_test_1.test)('root-denies-a-module-file-linked-outside', (t) => {
        const w = world();
        if (!symlinkEscape(w.root)) {
            return t.skip('symlink not available on this platform');
        }
        const linkMsg = answer(w.root, 'x: @"./link.aontu"', { trust: { include: { root: w.root } } });
        const out = Path.join(w.dir, 'out');
        const cases = [
            ['aontu_meta/pkg-lock.aontu', LOCKS_CFG, 'x: @"alias:cfg"'],
            ['pkg.aontu', DECLARES_CFG, 'x: @"alias:cfg"'],
            ['aontu_meta/vendor', '', 'x: @"corp.example/x"'],
            ['aontu_meta/vendor/corp.example/x/main.aontu', 'w: 1\n', 'x: @"corp.example/x"'],
        ];
        for (const [linked, src, imports] of cases) {
            Fs.rmSync(Path.join(w.root, 'aontu_meta'), { recursive: true, force: true });
            Fs.rmSync(Path.join(w.root, 'pkg.aontu'), { force: true });
            Fs.rmSync(out, { recursive: true, force: true });
            put(w.root, 'pkg.aontu', 'pkg: { path: "corp.example/app" }\n' + DECLARES_CFG);
            vendorCfg(w.root);
            put(w.root, 'aontu_meta/vendor/corp.example/x/pkg.aontu', 'pkg: { path: "corp.example/x" }\n');
            put(w.root, 'aontu_meta/vendor/corp.example/x/main.aontu', 'w: 1\n');
            const file = Path.join(w.root, ...linked.split('/'));
            if ('' === src) {
                Fs.renameSync(file, out);
            }
            else {
                Fs.rmSync(file, { force: true });
                put(out, 'file', src);
            }
            Fs.symlinkSync('' === src ? out : Path.join(out, 'file'), file);
            const denied = '' === src ? Path.join(file, 'corp.example', 'x', 'pkg.aontu') : file;
            Assert.equal(answer(w.root, imports, { trust: { include: { root: w.root } } }), linkMsg.replace('./link.aontu', denied), linked);
        }
    });
    // A module's own files are read under the root too. Mirrors
    // TestTrustRootReadsAModuleFileConfined in go/trust_test.go.
    (0, node_test_1.test)('root-reads-a-module-file-confined', () => {
        const w = world();
        put(w.root, 'pkg.aontu', 'pkg: { path: "corp.example/app" }\n');
        put(w.dir, 'entry.txt', 'alt.aontu');
        put(w.root, 'aontu_meta/vendor/corp.example/x/pkg.aontu', `pkg: { path: "corp.example/x", main: @"${(0, srcpath_1.srcPath)(w.dir)}/entry.txt" }\n`);
        put(w.root, 'aontu_meta/vendor/corp.example/x/main.aontu', 'w: "main"\n');
        put(w.root, 'aontu_meta/vendor/corp.example/x/alt.aontu', 'w: "alt"\n');
        const file = Path.join(w.root, 'aontu_meta/vendor/corp.example/x/pkg.aontu');
        Assert.equal(answer(w.root, pinned('corp.example/x', 'w: "main"'), { trust: { include: { root: w.root } } }), '[aontu/package_invalid]: package file does not evaluate: ' + file +
            ' (include_denied: include denied: ' + (0, srcpath_1.srcPath)(w.dir) + '/entry.txt' +
            ' (capability: root:' + w.root + '))');
        Assert.equal(answer(w.root, pinned('corp.example/x', 'w: "alt"'), {}), '{"x":{"w":"alt"}}');
    });
    // A module's own files are read under the whole profile: the root, local
    // mode and the budgets. Mirrors TestTrustModuleFilesReadUnderTheWholeProfile
    // in go/trust_test.go.
    (0, node_test_1.test)('module-files-read-under-the-whole-profile', () => {
        const w = world();
        const vendored = 'aontu_meta/vendor/corp.example/';
        const root = { root: w.root };
        const at = (src, trust) => answer(w.root, src, { trust });
        put(w.root, 'pkg.aontu', 'pkg: { path: "corp.example/app", bytes_ext: @"corp.example/exts" }\n');
        put(w.dir, 'entry.txt', 'alt.aontu');
        put(w.root, vendored + 'a/pkg.aontu', `pkg: { path: "corp.example/a", main: @"${(0, srcpath_1.srcPath)(w.dir)}/entry.txt" }\n`);
        put(w.root, vendored + 'a/main.aontu', 'b: @"corp.example/b"\n');
        put(w.root, vendored + 'a/alt.aontu', 'w: "alt"\n');
        put(w.root, vendored + 'd/pkg.aontu', 'pkg: { path: "corp.example/d" }\n');
        put(w.root, vendored + 'd/main.aontu', 'b: @"corp.example/b"\n');
        put(w.root, vendored + 'b/pkg.aontu', 'pkg: { path: "corp.example/b" }\n');
        put(w.root, vendored + 'b/main.aontu', 'c: upper("b")\n');
        put(w.root, vendored + 'exts/pkg.aontu', 'pkg: { path: "corp.example/exts" }\n');
        put(w.root, vendored + 'exts/main.aontu', '["png"]\n');
        put(w.root, 'logo.png', 'x');
        // A module's own import needs its pin, or local mode, and its package
        // file reads nothing outside the root in local mode either.
        const d = pinned('corp.example/d', 'b: c: "B"');
        Assert.match(at(d, { include: root }), /^\[aontu\/module_integrity\]: module integrity: corp.example\/d expected /);
        Assert.equal(at(d, { include: root, unpinned: true }), '{"x":{"b":{"c":"B"}}}');
        const refused = (file, cause) => '[aontu/package_invalid]: package file does not evaluate: ' +
            Path.join(w.root, file) + ' (' + cause + ')';
        Assert.equal(at('x: @"corp.example/a"', { include: root, unpinned: true }), refused(vendored + 'a/pkg.aontu', 'include_denied: include denied: ' +
            (0, srcpath_1.srcPath)(w.dir) + '/entry.txt (capability: root:' + w.root + ')'));
        Assert.equal(at('x: @"corp.example/a"', { unpinned: true }), '{"x":{"w":"alt"}}');
        // So does a package file read for its lists.
        const logo = 'x: @"./logo.png"';
        Assert.equal(at(logo, { include: root }), refused('pkg.aontu', 'module_unpinned: module not pinned: corp.example/exts (run: aontu sync)'));
        Assert.equal(at(logo, { include: root, unpinned: true }), '{"x":"eA=="}');
        // And so does the budget.
        const b = pinned('corp.example/b', 'c: "B"');
        Assert.equal(at(b, { include: root }), '{"x":{"c":"B"}}');
        Assert.equal(at(b, { include: root, budget: { depth: 1 } }), refused(vendored + 'b/pkg.aontu', 'max_depth: Cannot resolve value at path $'));
    });
    (0, node_test_1.test)('root-miss-is-not-found-not-denied', () => {
        const w = world();
        Assert.throws(() => new aontu_1.Aontu({ trust: { include: { root: w.root } } })
            .generate(`a:@"${(0, srcpath_1.srcPath)(w.root)}/nope.aontu"`), /not found/);
    });
    // A root that does not exist still confines: realpath falls back to
    // the lexical form, and everything real is outside a nonexistent
    // directory.
    (0, node_test_1.test)('nonexistent-root-still-confines', () => {
        const w = world();
        Assert.equal(firstCode(() => new aontu_1.Aontu({
            trust: { include: { root: Path.join(w.dir, 'no-such-root') } },
        }).generate(`a:@"${(0, srcpath_1.srcPath)(w.root)}/in.aontu"`)), 'include_denied');
    });
    // An EMPTY root is not a root: resolving it would confine the caller
    // below the process directory, which nothing named.
    (0, node_test_1.test)('an-empty-root-denies-every-include', () => {
        const w = world();
        const src = `a:@"${(0, srcpath_1.srcPath)(w.root)}/in.aontu"`;
        Assert.deepEqual(new aontu_1.Aontu({ trust: { include: { root: w.root } } }).generate(src), { a: { f: 11 } });
        Assert.equal(firstCode(() => new aontu_1.Aontu({ trust: { include: { root: '' } } }).generate(src)), 'include_denied');
        Assert.throws(() => new aontu_1.Aontu({ trust: { include: { root: '' } } }).generate(src), /capability: none/);
    });
    // Twin: TestTrustAnIncludeReadsOnlyTheFileItsPathNames in go/trust_test.go.
    (0, node_test_1.test)('an-include-reads-only-the-file-its-path-names', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-names-'));
        const files = {
            'node_modules/foo.aontu': 'n: 1',
            'node_modules/dep/d.aontu': 'n: 2',
            'node_modules/dep/index.aontu': 'n: 3',
            'lib/index.lib.aontu': 'n: 4',
            'sub/up.aontu': 'n: 5',
            'all': 'n: 6',
            'all.aontu': 'n: 7',
            'dir.aontu': 'n: 8',
            'dir/index.aontu': 'n: 9',
            'idx/index.aontu': 'n: 10',
            'own/in/main.aontu': 'n: 11',
        };
        for (const name in files) {
            Fs.mkdirSync(Path.dirname(Path.join(dir, name)), { recursive: true });
            Fs.writeFileSync(Path.join(dir, name), files[name]);
        }
        for (const trust of [undefined, { include: { root: dir } }]) {
            for (const [at, spec, want] of [
                // None of these is a file the path names.
                ['main.aontu', './foo.aontu', './foo.aontu'],
                ['main.aontu', 'dep/d.aontu', 'dep/d.aontu'],
                ['main.aontu', 'dep/d', 'dep/d'],
                ['main.aontu', './dep', './dep'],
                ['sub/main.aontu', './foo.aontu', './foo.aontu'],
                ['sub/main.aontu', '../up.aontu', '../up.aontu'],
                ['main.aontu', './lib', './lib'],
                // Each of these is, and the first there wins.
                ['main.aontu', './all', 'no extension'],
                ['main.aontu', './dir', 8],
                ['main.aontu', './idx', 10],
                ['main.aontu', './own/in/main', 11],
            ]) {
                let got;
                try {
                    got = new aontu_1.Aontu({ trust: trust, path: Path.join(dir, at) })
                        .generate('x: @"' + spec + '"').x.n;
                }
                catch (e) {
                    got = e.message.split('\n')[0];
                }
                Assert.equal(got, 'number' === typeof want ? want :
                    'no extension' === want ?
                        '[aontu/include_extension]: include not readable: ./all (' + want + ')' :
                        '[aontu/multisource_not_found]: source not found: ' + want);
            }
        }
    });
    // Twin: TestTrustAMemPathNamesTheSameThreeFiles in go/trust_test.go.
    (0, node_test_1.test)('a-mem-path-names-the-same-three-files', () => {
        const mem = {
            '/v/w.aontu': 'n: 1', '/v/w/index.aontu': 'n: 2', '/v/i/index.aontu': 'n: 3',
            '/v/lib/index.lib.aontu': 'n: 4', 'bare.aontu': 'n: 5', './rel.aontu': 'n: 6',
            '/v/m.aontu': '@"w"', 'k.aontu': '@"bare"', './j.aontu': '@"rel"',
            '.aontu': 'n: 7', '/index.aontu': 'n: 8',
        };
        const read = (spec) => {
            const a = new aontu_1.Aontu({ trust: { include: { mem } } });
            try {
                return a.generate('x: @"' + spec + '"').x.n;
            }
            catch (e) {
                return e.message.split('\n')[0];
            }
        };
        const missed = (spec) => '[aontu/multisource_not_found]: source not found: ' + spec;
        Assert.deepEqual(['/v/w', '/v/i', '/v/lib', 'bare', './rel', '/v/m', 'k', './j', ''].map(read), [1, 3, missed('/v/lib'), 5, 6, 1, 5, 6, missed('')]);
    });
    (0, node_test_1.test)('an-include-reads-a-hosts-own-filesystem-by-its-own-paths', () => {
        const files = {
            '/d/a.aontu': 'n: 1', 'C:\\d\\a.aontu': 'n: 2',
        };
        const fs = {
            statSync: (p) => {
                throw new Error('ENOENT: ' + p);
            },
            readFileSync: (p) => {
                if (null == files[p]) {
                    throw new Error('ENOENT: ' + p);
                }
                return files[p];
            },
        };
        const read = (path) => new aontu_1.Aontu({ fs, path }).generate('x: @"./a"', { fs, path }).x.n;
        Assert.equal(read('/d/main.aontu'), 1);
        Assert.equal(read('C:/d/main.aontu'), 2);
    });
    // Mirrors TestEntryHeadsTheIncludeChain in go/trust_test.go.
    (0, node_test_1.test)('entry-heads-the-include-chain', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-chain-'));
        const write = (name, src) => Fs.writeFileSync(Path.join(dir, name), src);
        const firstLine = (name) => {
            const path = Path.join(dir, name);
            try {
                new aontu_1.Aontu({ path }).generate(Fs.readFileSync(path, 'utf8'));
            }
            catch (e) {
                return e.message.split('\n')[0];
            }
            return '';
        };
        write('a.aontu', 'x: @"./b.aontu"');
        write('b.aontu', 'y: @"./a.aontu"');
        Assert.match(firstLine('a.aontu'), /^\[aontu\/multisource_cycle\]: source includes itself: .*[\\/]a\.aontu$/);
        for (let i = 0; i < 64; i++) {
            write('d' + i + '.aontu', 'n: @"./d' + (i + 1) + '.aontu"');
        }
        write('d64.aontu', 'n: 1');
        Assert.match(firstLine('d0.aontu'), /^\[aontu\/multisource_depth\]: source nesting is too deep: .*[\\/]d64\.aontu$/);
    });
    // Mirrors TestAnEntryNotYetSavedReadsBesideIt in go/trust_test.go.
    (0, node_test_1.test)('an-entry-not-yet-saved-reads-beside-it', () => {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-unsaved-'));
        Fs.mkdirSync(Path.join(dir, 'sub'));
        Fs.writeFileSync(Path.join(dir, 'y.aontu'), 'y: 1');
        Fs.writeFileSync(Path.join(dir, 'sub', 'y.aontu'), 'y: 2');
        const unsaved = Path.join(dir, 'none.aontu');
        const gen = (path, src, trust) => {
            const a = new aontu_1.Aontu({ path, ...(undefined === trust ? {} : { trust }) });
            return a.generate(src);
        };
        const code = (path, src, trust) => firstCode(() => gen(path, src, trust));
        Assert.deepEqual(gen(unsaved, 'x: @"./y.aontu"'), { x: { y: 1 } });
        Assert.equal(code(unsaved, 'x: @"./y.aontu"', { include: 'none' }), 'include_denied');
        Assert.deepEqual(gen(unsaved, 'x: @"./y.aontu"', { include: { root: dir } }), { x: { y: 1 } });
        // Outside the root, as an entry that exists there is.
        const sub = { include: { root: Path.join(dir, 'sub') } };
        Assert.equal(code(unsaved, 'x: @"./y.aontu"', sub), 'include_denied');
        Assert.deepEqual(gen(unsaved, 'x: @"./sub/y.aontu"', sub), { x: { y: 2 } });
        // A folder not yet made holds nothing, and reaches what it names.
        const lost = Path.join(dir, 'nodir', 'none.aontu');
        Assert.equal(code(lost, 'x: @"./y.aontu"'), 'multisource_not_found');
        Assert.deepEqual(gen(lost, 'x: @"../y.aontu"'), { x: { y: 1 } });
        Assert.deepEqual(gen(lost, `x: @"${(0, srcpath_1.srcPath)(dir)}/y.aontu"`), { x: { y: 1 } });
        Fs.rmSync(dir, { recursive: true, force: true });
    });
});
(0, node_test_1.describe)('trust-manifest', () => {
    // The include MANIFEST (docs/trust.md): the resolved closure as
    // sorted, deduplicated { path, capability } — hermeticity clause 1's
    // "file set" made observable.
    (0, node_test_1.test)('deps-lists-the-sorted-deduped-closure', () => {
        const w = world();
        const a = new aontu_1.Aontu({ trust: { include: { root: w.root } } });
        const ac = a.ctx({});
        const v = a.parse(`a:@"${(0, srcpath_1.srcPath)(w.root)}/nest.aontu" b:@"${(0, srcpath_1.srcPath)(w.root)}/in.aontu" c:@"${(0, srcpath_1.srcPath)(w.root)}/in.aontu"`, undefined, ac);
        Assert.deepEqual(v.deps, [
            { path: Path.join(w.root, 'in.aontu'), capability: 'file' },
            { path: Path.join(w.root, 'nest.aontu'), capability: 'file' },
        ]);
    });
    (0, node_test_1.test)('deps-is-empty-without-includes', () => {
        const a = new aontu_1.Aontu();
        const v = a.parse('x: 1', undefined, a.ctx({}));
        Assert.deepEqual(v.deps, []);
    });
    (0, node_test_1.test)('deps-names-the-mem-capability', () => {
        const a = new aontu_1.Aontu({
            trust: { include: { mem: { '/v/x.aontu': 'm: 1' } } },
        });
        const v = a.parse('a:@"/v/x.aontu"', undefined, a.ctx({}));
        Assert.deepEqual(v.deps, [{ path: '/v/x.aontu', capability: 'mem' }]);
    });
});
(0, node_test_1.describe)('trust-mem', () => {
    // Twin: TestTrustAMemKeyIsReadAsTheIncludeWritesIt in go/trust_test.go.
    (0, node_test_1.test)('a-mem-key-is-read-as-the-include-writes-it', () => {
        const mem = {
            'a.aontu': 'q: @"lib/b.aontu"', './z.aontu': 'q: 4', 'a.foo': 'q: 1',
            'lib/b.aontu': '@"c.aontu"', 'lib/c.aontu': 'c: 3', '/on/disk/f.aontu': 'q: 5',
        };
        for (const path of [undefined, '/on/disk/entry.aontu']) {
            const read = (spec) => {
                const a = new aontu_1.Aontu({ ...(path ? { path } : {}), trust: { include: { mem } } });
                return a.generate('x: @"' + spec + '"').x.q;
            };
            Assert.deepEqual(read('a.aontu'), { c: 3 });
            Assert.equal(read('./z.aontu'), 4);
            Assert.equal(read('/on/disk/f.aontu'), 5);
            Assert.throws(() => read('a.foo'), /extension: \.foo/);
            Assert.throws(() => read('f.foo'), /source not found: f\.foo/);
            Assert.throws(() => read('constructor'), /source not found: constructor/);
        }
    });
    // Twin: TestTrustAProblemInAMemFileIsFramedThere in go/trust_test.go.
    (0, node_test_1.test)('a-problem-in-a-mem-file-is-framed-there', () => {
        const a = new aontu_1.Aontu({
            trust: { include: { mem: { '/v/x.aontu': 'k: 1\nm: number' } } },
        });
        Assert.throws(() => a.generate('a: @"/v/x.aontu"'), (err) => err.message.includes('/v/x.aontu:2:4\n'));
    });
});
(0, node_test_1.describe)('trust-budget', () => {
    (0, node_test_1.test)('passes-budget-exhausts-loudly', () => {
        const chain = 'a1:$.a2 a2:$.a3 a3:$.a4 a4:1';
        Assert.equal(firstCode(() => new aontu_1.Aontu({ trust: { budget: { passes: 1 } } })
            .generate(chain)), 'budget_passes');
        // The same document under the default budget resolves.
        Assert.equal(new aontu_1.Aontu().generate(chain).a1, 1);
    });
    // A document nested past the budget is refused before it is evaluated;
    // an evaluation that recurses past it trips the cycle guard.
    (0, node_test_1.test)('depth-budget-trips-unify-cycle', () => {
        const code = (src) => firstCode(() => new aontu_1.Aontu({ trust: { budget: { depth: 3 } } }).generate(src));
        Assert.equal(code('a:{b:{c:{d:{e:1}}}}'), 'max_depth');
        Assert.equal(code('x: {y: $.a}\na: {b: {c: 1}}'), 'unify_cycle');
        // A call's arguments are held to the budget too, though a call nested
        // past it is refused before evaluation.
        const ctx = new aontu_1.Aontu({ trust: { budget: { depth: 3 } } }).ctx();
        ctx._depth.n = 3;
        Assert.equal((0, unify_1.driveArg)(ctx, (0, top_1.top)()).why, 'unify_cycle');
    });
    // Mirrors TestTrustADocumentThatKeepsRunningPastItsDepthEnds in go/trust_test.go.
    (0, node_test_1.test)('a-document-that-keeps-running-past-its-depth-ends', () => {
        const places = (n) => Array.from({ length: n }, (_, i) => `x${i}: {&: {c: 1}, a: *$.x${i} | {d: 2}}`).join('\n');
        const a = () => new aontu_1.Aontu({ trust: { budget: { depth: 60 } } });
        Assert.deepEqual(a().generate(places(1)), { x0: { a: { c: 1, d: 2 } } });
        Assert.throws(() => a().generate(places(40)), /\[aontu\/unify_cycle\][^]*at path \$\.x25\n/);
    });
    // Mirrors TestTrustTrialBudgetRefusesEveryTrialAtom in go/trust_test.go.
    (0, node_test_1.test)('trial-budget-refuses-every-trial-atom', () => {
        for (const [src, trials] of [
            ['a: nof(1, 1, 2, 3) & 2', 2],
            ['a: when(1, number) & 1', 1],
            ['a: [1, 2] & contains(1)', 1],
        ]) {
            Assert.equal(firstCode(() => new aontu_1.Aontu({ trust: { budget: { trials } } }).generate(src)), 'trial_budget', src);
            Assert.equal(firstCode(() => new aontu_1.Aontu().generate(src)), undefined, src);
        }
    });
    // Mirrors TestTrustRangeBudgetCountsEveryCall in go/trust_test.go.
    (0, node_test_1.test)('range-budget-counts-every-call', () => {
        for (const [src, range, code] of [
            ['x: range(3)', 2, 'range_budget'],
            ['x: range(3)', 3, undefined],
            ['a: range(2)\nb: range(2)', 3, 'range_budget'],
            ['x: each(range(2), range(2))', 6, undefined],
            ['x: each(range(2), range(2))', 5, 'range_budget'],
            ['x: range(100001)', 100001, undefined],
        ]) {
            Assert.equal(firstCode(() => new aontu_1.Aontu({ trust: { budget: { range } } }).generate(src)), code, src + ' under ' + range);
        }
        Assert.equal(firstCode(() => new aontu_1.Aontu().generate('x: range(100001)')), 'range_budget');
    });
    // Mirrors TestTrustAFilterPastTheTrialBudgetStillSelects in go/trust_test.go.
    (0, node_test_1.test)('a-filter-past-the-trial-budget-still-selects', () => {
        Assert.deepEqual(new aontu_1.Aontu({ trust: { budget: { trials: 1 } } }).generate('a: filter([1, "x", 2], integer)'), { a: [1, 2] });
    });
});
(0, node_test_1.describe)('trust-lsp', () => {
    const init = (params) => {
        const h = new lsp_1.LspHandler();
        h.handle({ jsonrpc: '2.0', id: 1, method: 'initialize', params });
        return h;
    };
    const diagsFor = (h, text) => {
        const outs = h.handle({
            jsonrpc: '2.0',
            method: 'textDocument/didOpen',
            params: { textDocument: { uri: 'file:///d.aontu', text } },
        });
        return outs[0].params.diagnostics;
    };
    (0, node_test_1.test)('workspace-root-confines-diagnostics', () => {
        const w = world();
        const h = init({ rootUri: fileURI(w.root) });
        const diags = diagsFor(h, `a:@"${(0, srcpath_1.srcPath)(w.root)}/../secret.aontu"`);
        Assert.ok(diags.some((d) => 'include_denied' === d.code), JSON.stringify(diags));
        // In-root includes still resolve under the same session.
        Assert.deepEqual(diagsFor(h, `a:@"${(0, srcpath_1.srcPath)(w.root)}/in.aontu"`), []);
    });
    (0, node_test_1.test)('workspace-folders-outrank-root-uri', () => {
        const w = world();
        const h = init({
            rootUri: 'file:///nowhere',
            workspaceFolders: [{ uri: fileURI(w.root) }],
        });
        Assert.deepEqual(diagsFor(h, `a:@"${(0, srcpath_1.srcPath)(w.root)}/in.aontu"`), []);
    });
    (0, node_test_1.test)('root-path-fallback-confines', () => {
        const w = world();
        const h = init({ rootPath: w.root });
        Assert.ok(diagsFor(h, `a:@"${(0, srcpath_1.srcPath)(w.root)}/../secret.aontu"`)
            .some((d) => 'include_denied' === d.code));
    });
    (0, node_test_1.test)('explicit-initialization-option-wins', () => {
        const w = world();
        // 'system' widens even when a workspace root exists.
        const wide = init({
            rootUri: fileURI(w.root),
            initializationOptions: { aontu: { trust: { include: 'system' } } },
        });
        Assert.deepEqual(diagsFor(wide, `a:@"${(0, srcpath_1.srcPath)(w.dir)}/secret.aontu"`), []);
        // 'none' narrows to nothing.
        const none = init({
            initializationOptions: { aontu: { trust: { include: 'none' } } },
        });
        Assert.ok(diagsFor(none, `a:@"${(0, srcpath_1.srcPath)(w.root)}/in.aontu"`)
            .some((d) => 'include_denied' === d.code));
        // { root } names its own directory.
        const rooted = init({
            initializationOptions: {
                aontu: { trust: { include: { root: w.root } } },
            },
        });
        Assert.deepEqual(diagsFor(rooted, `a:@"${(0, srcpath_1.srcPath)(w.root)}/in.aontu"`), []);
        // { mem } is honoured too.
        const mem = init({
            initializationOptions: {
                aontu: { trust: { include: { mem: { '/v/x.aontu': 'm: 1' } } } },
            },
        });
        Assert.deepEqual(diagsFor(mem, 'a:@"/v/x.aontu"'), []);
        // An unrecognised explicit value confines to NOTHING rather than
        // silently widening.
        const unknown = init({
            initializationOptions: { aontu: { trust: { include: { bogus: 1 } } } },
        });
        Assert.ok(diagsFor(unknown, `a:@"${(0, srcpath_1.srcPath)(w.root)}/in.aontu"`)
            .some((d) => 'include_denied' === d.code));
    });
    (0, node_test_1.test)('no-root-no-option-stays-unconfined', () => {
        const w = world();
        const h = init({});
        Assert.deepEqual(diagsFor(h, `a:@"${(0, srcpath_1.srcPath)(w.root)}/in.aontu"`), []);
    });
    // Twin: go/lsp/lsp_test.go TestTrustLspRelativeIncludeReadsFromTheDocument.
    (0, node_test_1.test)('relative-include-reads-from-the-document', () => {
        const w = world();
        const uri = fileURI(Path.join(w.root, 'doc.aontu'));
        const text = 'a: @"./in.aontu"\nb: $.a.f\n';
        const open = (h, at, src) => h.handle({
            jsonrpc: '2.0', method: 'textDocument/didOpen',
            params: { textDocument: { uri: at, text: src } },
        })[0].params.diagnostics;
        const coded = (ds, code) => ds.some((d) => code === d.code);
        const rooted = init({ rootUri: fileURI(w.root) });
        Assert.deepEqual(open(rooted, uri, text), []);
        const hover = rooted.handle({
            jsonrpc: '2.0', id: 2, method: 'textDocument/hover',
            params: { textDocument: { uri }, position: { line: 1, character: 4 } },
        })[0].result;
        Assert.equal(hover.contents.value, '```aontu\n11\n```\n\n*integer*');
        Assert.ok(coded(open(rooted, uri, 'a: @"../secret.aontu"\n'), 'include_denied'));
        const wide = init({});
        Assert.deepEqual(open(wide, uri, 'a: @"../secret.aontu"\n'), []);
        Assert.ok(coded(open(wide, 'file:///nowhere/doc.aontu', text), 'multisource_not_found'));
        const under = fileURI(Path.join(w.root, 'in.aontu', 'doc.aontu'));
        Assert.ok(coded(open(wide, under, 'a: @"../in.aontu"\n'), 'multisource_not_found'));
    });
    (0, node_test_1.test)('workspace-root-confines-hover', () => {
        const w = world();
        const hovers = (h, text) => {
            h.handle({
                jsonrpc: '2.0',
                method: 'textDocument/didOpen',
                params: { textDocument: { uri: 'file:///d.aontu', text } },
            });
            let all = '';
            for (let c = 0; c < text.length; c++) {
                const outs = h.handle({
                    jsonrpc: '2.0', id: 2, method: 'textDocument/hover',
                    params: {
                        textDocument: { uri: 'file:///d.aontu' },
                        position: { line: 0, character: c },
                    },
                });
                all += JSON.stringify(outs[0].result ?? null);
            }
            return all;
        };
        const confined = init({ rootUri: fileURI(w.root) });
        // In-root: the include resolves, so the value is hoverable.
        Assert.match(hovers(confined, `a:@"${(0, srcpath_1.srcPath)(w.root)}/in.aontu"`), /11/);
        // Out-of-root: nowhere on the line does the outside value appear.
        Assert.doesNotMatch(hovers(confined, `a:@"${(0, srcpath_1.srcPath)(w.dir)}/secret.aontu"`), /outside/);
        // The unconfined session is the control: it DOES resolve the same
        // escape, which is what makes the assertion above about the
        // capability rather than about hover failing everywhere.
        Assert.match(hovers(init({}), `a:@"${(0, srcpath_1.srcPath)(w.dir)}/secret.aontu"`), /outside/);
    });
    (0, node_test_1.test)('compute-diagnostics-takes-a-trust-argument', () => {
        const w = world();
        Assert.ok((0, lsp_1.computeDiagnostics)(`a:@"${(0, srcpath_1.srcPath)(w.root)}/in.aontu"`, { trust: { include: 'none' } })
            .some((d) => 'include_denied' === d.code));
    });
});
(0, node_test_1.describe)('trust-cli', () => {
    function capture(fn) {
        const so = process.stdout.write;
        const se = process.stderr.write;
        let out = '';
        let err = '';
        process.stdout.write = (s) => ((out += s), true);
        process.stderr.write = (s) => ((err += s), true);
        try {
            fn();
        }
        finally {
            process.stdout.write = so;
            process.stderr.write = se;
        }
        const code = process.exitCode ?? 0;
        process.exitCode = 0;
        return { out, err, code };
    }
    const cli = (args) => capture(() => (0, cli_1.main)(['node', 'cli', ...args]));
    const CLI_BIN = Path.join(__dirname, '..', 'bin', 'aontu.js');
    // Out of process: a server verb would exit the suite.
    function shell(args, cwd) {
        try {
            const out = (0, node_child_process_1.execFileSync)(process.execPath, [CLI_BIN, ...args], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'], cwd });
            return { out, err: '', code: 0 };
        }
        catch (e) {
            return { out: e.stdout ?? '', err: e.stderr ?? '', code: e.status ?? 1 };
        }
    }
    // Read from the source, so an unclassified new verb fails below.
    function knownVerbs() {
        const src = Fs.readFileSync(Path.join(__dirname, '..', 'src', 'cli.ts'), 'utf8');
        const list = src.match(/const KNOWN_VERBS = \[([^\]]*)\]/);
        Assert.ok(null != list, 'no KNOWN_VERBS in cli.ts');
        const verbs = Array.from(list[1].matchAll(/'([a-z]+)'/g), (m) => m[1]);
        Assert.ok(20 < verbs.length, 'no verbs read from the CLI');
        return verbs;
    }
    const SUBCOMMAND_FIRST = { model: ['get'] };
    let refusers;
    function refusingVerbs(verbs) {
        refusers ??= verbs.filter((verb) => !shell([verb, ...(SUBCOMMAND_FIRST[verb] ?? []), '--trust', 'bogus'])
            .err.includes('--trust needs'));
        return refusers;
    }
    // Verbs that take the flags and whose answer neither can change:
    // `why` and `remove` evaluate no document, and `add`, `get` and
    // `publish` refuse before a module is read. Measured, not assumed.
    const NOTHING_TO_CONFINE = ['add', 'get', 'publish', 'remove', 'why'];
    function partition(verbs, exercised) {
        Assert.deepStrictEqual([...refusingVerbs(verbs), ...NOTHING_TO_CONFINE, ...exercised].sort(), [...verbs].sort(), 'every verb is a refuser, has nothing to confine, or is exercised');
    }
    // The help's exception clause, held to the parser: a verb that takes
    // the flag reports the bad VALUE, and `lsp` refuses without naming
    // the option, which is how a name-keyed probe scored it as taking.
    // Each verb runs in its own process: a server verb would exit this.
    (0, node_test_1.test)('the-help-names-every-verb-that-refuses-the-capability', () => {
        const verbs = knownVerbs();
        const src = Fs.readFileSync(Path.join(__dirname, '..', 'src', 'cli.ts'), 'utf8');
        const entry = (src.split('  --trust <t>     ')[1] ?? '')
            .split('\n  --include-root')[0];
        Assert.ok(entry.includes('Every verb takes it'), 'the --trust entry moved: the gate reads it by that clause');
        const named = verbs.filter((verb) => new RegExp('\\b' + verb + '\\b').test(entry));
        Assert.deepStrictEqual(named.sort(), refusingVerbs(verbs).sort(), 'the --trust entry must name exactly the verbs that refuse it');
    });
    // An empty argument names no directory, as `--trust root:` does not.
    (0, node_test_1.test)('include-root-refuses-an-empty-directory', () => {
        const bare = cli(['--include-root', '', 'x.aontu']);
        Assert.equal(bare.code, 2);
        Assert.match(bare.err, /--include-root needs a directory/);
        let code = 0;
        const verb = capture(() => {
            code = (0, cli_1.runVet)(['--include-root', '', 'a.aontu', 'b.aontu']);
        });
        Assert.equal(code, 2);
        Assert.match(verb.err, /--include-root needs a directory/);
    });
    // The flags ride anywhere in a tail, model's subcommand included.
    (0, node_test_1.test)('model-takes-the-capability-before-its-subcommand', () => {
        const w = world();
        const entry = Path.join(w.root, 'main.aontu');
        Fs.writeFileSync(entry, `a:@"${(0, srcpath_1.srcPath)(w.dir)}/secret.aontu"`);
        const before = cli(['model', '--trust', 'none', 'get', '$.a', entry]);
        const after = cli(['model', 'get', '--trust', 'none', '$.a', entry]);
        Assert.equal(before.code, after.code);
        Assert.equal(before.err, after.err);
        Assert.match(before.err, /include_denied/);
        // A flag's VALUE is not the subcommand: `get` is the extension list.
        const list = cli(['model', '--text-ext', 'get', '$.a', entry]);
        Assert.equal(list.code, 2);
        Assert.match(list.err, /model needs get, why or set/);
    });
    (0, node_test_1.test)('trust-none-denies', () => {
        const w = world();
        const entry = Path.join(w.root, 'main.aontu');
        Fs.writeFileSync(entry, 'a:@"./in.aontu"');
        const r = cli(['--trust', 'none', entry]);
        Assert.equal(r.code, 1);
        Assert.match(r.err, /include denied/);
    });
    (0, node_test_1.test)('include-root-confines', () => {
        const w = world();
        const entry = Path.join(w.root, 'main.aontu');
        Fs.writeFileSync(entry, `a:@"${(0, srcpath_1.srcPath)(w.dir)}/secret.aontu"`);
        const r = cli(['--include-root', w.root, entry]);
        Assert.equal(r.code, 1);
        Assert.match(r.err, /include denied/);
        // The same escape under explicit system resolves, silently.
        const ok = cli(['--trust', 'system', entry]);
        Assert.equal(ok.code, 0);
        Assert.equal(ok.err, '');
    });
    (0, node_test_1.test)('trust-root-defaults-to-the-entry-directory', () => {
        const w = world();
        const entry = Path.join(w.root, 'main.aontu');
        Fs.writeFileSync(entry, 'a:@"./in.aontu"');
        const r = cli(['--trust', 'root', entry]);
        Assert.equal(r.code, 0);
        Fs.writeFileSync(entry, `a:@"${(0, srcpath_1.srcPath)(w.dir)}/secret.aontu"`);
        Assert.equal(cli(['--trust', 'root', entry]).code, 1);
        Assert.equal(cli(['--trust', `root:${w.dir}`, entry]).code, 0);
    });
    // The warning window of the staged default flip: the default posture
    // still resolves, but every escape names the flag a future release
    // will require — once per resolution, however many times it repeats.
    (0, node_test_1.test)('default-warns-on-escape', () => {
        const w = world();
        const entry = Path.join(w.root, 'main.aontu');
        Fs.writeFileSync(entry, `a:@"${(0, srcpath_1.srcPath)(w.dir)}/secret.aontu" b:@"${(0, srcpath_1.srcPath)(w.dir)}/secret.aontu" c:@"./in.aontu"`);
        const r = cli([entry]);
        Assert.equal(r.code, 0);
        Assert.equal((r.err.match(/warning: include resolved outside the entry root/g) ?? [])
            .length, 1);
        Assert.match(r.err, /--trust system/);
    });
    (0, node_test_1.test)('every-verb-honours-the-capability', () => {
        const w = world();
        const entry = Path.join(w.root, 'leak.aontu');
        Fs.writeFileSync(entry, `a:@"${(0, srcpath_1.srcPath)(w.dir)}/secret.aontu"`);
        const data = Path.join(w.root, 'data.json');
        Fs.writeFileSync(data, '{}');
        const overlay = Path.join(w.root, 'overlay.aontu');
        Fs.writeFileSync(overlay, '');
        const seen = new Set();
        const denied = (args) => {
            seen.add(args[0]);
            const open = cli(args);
            const verb = 'model' === args[0] ? 2 : 1;
            const shut = cli([...args.slice(0, verb), '--trust', 'none', ...args.slice(verb)]);
            Assert.notEqual(JSON.stringify([open.code, open.out, open.err]), JSON.stringify([shut.code, shut.out, shut.err]), 'the verb ignored --trust: ' + args.join(' '));
            if (!/verdict: error/.test(shut.out + shut.err)) {
                Assert.match(shut.out + shut.err, /include denied|include_denied/);
            }
        };
        denied(['vet', entry, data]);
        denied(['model', 'get', '$.a.secret', entry]);
        denied(['model', 'why', '$.a.secret', entry]);
        denied(['subsume', entry, entry]);
        denied(['breaking', '--against', entry, entry]);
        denied(['relations', entry]);
        denied(['trim', '--check', entry]);
        denied(['reaches', '$.a', '$.a', entry]);
        denied(['jsonschema', entry]);
        denied(['view', 'tree', entry]);
        denied(['view', 'doc', entry]);
        denied(['hash', entry]);
        denied(['agentsmd', entry]);
        denied(['model', 'set', '$.z=1', '--entry', entry, '--overlay', overlay]);
        // Out of process: `render` answers on a promise, and a capture
        // reading `process.exitCode` early would pass wrongly.
        const deniedOut = (args) => {
            seen.add(args[0]);
            const open = shell(args);
            const shut = shell([...args, '--trust', 'none']);
            Assert.notEqual(JSON.stringify([open.code, open.out, open.err]), JSON.stringify([shut.code, shut.out, shut.err]), 'the verb ignored --trust: ' + args.join(' '));
            if (!/verdict: error/.test(shut.out + shut.err)) {
                Assert.match(shut.out + shut.err, /include denied|include_denied/);
            }
        };
        const gen = Path.join(w.root, 'gen.aontu');
        Fs.writeFileSync(gen, `@"${(0, srcpath_1.srcPath)(w.dir)}/secret.aontu"\n` +
            'out: file({ name: "o.txt" }, ["x"])\n');
        // `fmt` and `template` evaluate the profile, not what they rewrite.
        const profile = Path.join(w.root, 'prof.aontu');
        Fs.writeFileSync(profile, `@"${(0, srcpath_1.srcPath)(w.dir)}/secret.aontu"\naontu: { Lang: {} }\n`);
        const generator = Path.join(w.root, 'gen.ts');
        Fs.writeFileSync(generator, '//- x: 1\nhello\n');
        deniedOut(['trace', entry]);
        deniedOut(['render', gen, Path.join(w.dir, 'out')]);
        deniedOut(['allow', '--role', 'dev', entry, '$.a']);
        deniedOut(['fmt', entry, '--profile', profile]);
        deniedOut(['template', generator, '--profile', profile]);
        // A MODULE's document, not the manifest: an include in `pkg.aontu`
        // is not resolved. A fresh project each run: these write a lockfile.
        const pkgProject = () => {
            const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-trust-pkg-'));
            const store = Path.join(dir, 'aontu_meta', 'vendor', 'corp.example', 'schemas', 'service');
            Fs.mkdirSync(store, { recursive: true });
            Fs.writeFileSync(Path.join(dir, 'pkg.aontu'), 'pkg: {path: "corp.example/app"}\n' +
                'dep: {"corp.example/schemas/service": {v: "1.0.0"}}\n');
            Fs.writeFileSync(Path.join(store, 'pkg.aontu'), 'pkg: {path: "corp.example/schemas/service", main: "service.aontu"}\n');
            Fs.writeFileSync(Path.join(store, 'service.aontu'), `@"${(0, srcpath_1.srcPath)(w.dir)}/secret.aontu"\nname: string\n`);
            return dir;
        };
        for (const args of [['sync'], ['pkg', 'tidy']]) {
            seen.add(args[0]);
            const open = shell([...args, pkgProject()]);
            const shut = shell([...args, pkgProject(), '--trust', 'none']);
            Assert.match(open.out, /verdict: ok/, args.join(' '));
            Assert.match(shut.out, /verdict: error/, args.join(' '));
            Assert.match(shut.out, /does not evaluate on its own/, args.join(' '));
        }
        partition(knownVerbs(), seen);
    });
    // A verb reads an include by the flag; a package reads by its own
    // pkg.aontu, which no flag reaches.
    function everyVerbReads(flag, ext, field, kind) {
        const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-ext-'));
        Fs.writeFileSync(Path.join(dir, 'doc.' + ext), '# hi\n');
        const entry = Path.join(dir, 'main.aontu');
        Fs.writeFileSync(entry, `doc: @"./doc.${ext}"\n`);
        const schema = Path.join(dir, 'schema.aontu');
        Fs.writeFileSync(schema, `doc: ${kind}\n`);
        const overlay = Path.join(dir, 'overlay.aontu');
        const REFUSED = /include_extension|include not readable/;
        const seen = new Set();
        const both = (args) => {
            seen.add(args[0]);
            const bare = cli(args);
            const wide = cli([...args, flag, ext]);
            Assert.match(bare.out + bare.err, REFUSED, 'the verb read the include with no flag: ' + args.join(' '));
            Assert.doesNotMatch(wide.out + wide.err, REFUSED, `the verb dropped ${flag}: ` + args.join(' '));
            return wide;
        };
        both(['vet', schema, entry]);
        both(['model', 'get', '$.doc', entry]);
        both(['model', 'why', '$.doc', entry]);
        both(['relations', entry]);
        both(['trim', '--check', entry]);
        both(['reaches', '$.doc', '$.doc', entry]);
        both(['jsonschema', entry]);
        both(['hash', entry]);
        both(['view', 'tree', entry]);
        both(['view', 'doc', entry]);
        both(['view', 'layer', entry]);
        both(['agentsmd', entry]);
        both(['model', 'set', '$.z=1', '--entry', entry, '--overlay', overlay]);
        for (const args of [
            ['subsume', schema, entry],
            ['breaking', '--against', entry, entry],
        ]) {
            seen.add(args[0]);
            Assert.match(cli(args).out, /verdict: error/, 'read the include with no flag: ' + args.join(' '));
            Assert.doesNotMatch(cli([...args, flag, ext]).out, /verdict: error/, `dropped ${flag}: ` + args.join(' '));
        }
        // THE STANZA'S SHAPE IS A SECOND EVALUATION and it takes the same
        // options: it listed the keys and then reported an empty shape,
        // because the read it came from refused the include the read above
        // it had honoured.
        Assert.match(cli(['agentsmd', entry, flag, ext]).out, new RegExp('- Shape: `\\{"doc":' + kind + '\\}`'));
        // `set` WRITES, so a dropped flag here is not a wrong answer but a
        // wrong file -- or, as it was, no file where the other port wrote
        // one.
        Assert.equal(Fs.readFileSync(overlay, 'utf8'), '"z": 1\n');
        const wide = (args) => {
            seen.add(args[0]);
            const bare = shell(args);
            const flagged = shell([...args, flag, ext]);
            Assert.match(bare.out + bare.err, REFUSED, 'the verb read the include with no flag: ' + args.join(' '));
            Assert.doesNotMatch(flagged.out + flagged.err, REFUSED, `the verb dropped ${flag}: ` + args.join(' '));
        };
        const gen = Path.join(dir, 'gen.aontu');
        Fs.writeFileSync(gen, `doc: @"./doc.${ext}"\nout: file({ name: "o.txt" }, ["x"])\n`);
        const profile = Path.join(dir, 'prof.aontu');
        Fs.writeFileSync(profile, `doc: @"./doc.${ext}"\naontu: { Lang: {} }\n`);
        const generator = Path.join(dir, 'gen.ts');
        Fs.writeFileSync(generator, '//- x: 1\nhello\n');
        wide(['trace', entry]);
        wide(['render', gen, Path.join(dir, 'out')]);
        wide(['fmt', entry, '--profile', profile]);
        wide(['template', generator, '--profile', profile]);
        // `allow` answers a verdict rather than the refusal text.
        seen.add('allow');
        Assert.match(shell(['allow', '--role', 'dev', entry, '$.doc']).out, /verdict: error/);
        Assert.match(shell(['allow', '--role', 'dev', entry, '$.doc', flag, ext]).out, /verdict: refused/);
        // The readable extension has to be one inside the closure.
        const pkgProject = (declares) => {
            const at = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-ext-pkg-'));
            const store = Path.join(at, 'aontu_meta', 'vendor', 'corp.example', 'schemas', 'service');
            Fs.mkdirSync(store, { recursive: true });
            Fs.writeFileSync(Path.join(at, 'pkg.aontu'), 'pkg: {path: "corp.example/app"}\n' +
                'dep: {"corp.example/schemas/service": {v: "1.0.0"}}\n');
            Fs.writeFileSync(Path.join(at, 'main.aontu'), 'svc: @"corp.example/schemas/service"\n');
            Fs.writeFileSync(Path.join(store, 'pkg.aontu'), 'pkg: {path: "corp.example/schemas/service", main: "service.aontu"' +
                declares + '}\n');
            Fs.writeFileSync(Path.join(store, 'doc.' + ext), '# hi\n');
            Fs.writeFileSync(Path.join(store, 'service.aontu'), `doc: @"./doc.${ext}"\nname: string\n`);
            return at;
        };
        const declared = `, ${field}: ["${ext}"]`;
        for (const args of [['sync'], ['pkg', 'tidy']]) {
            seen.add(args[0]);
            Assert.match(shell([...args, pkgProject(''), flag, ext]).out, /does not evaluate on its own/, args.join(' '));
            Assert.match(shell([...args, pkgProject(declared)]).out, /verdict: ok/, args.join(' '));
        }
        // An evaluation of the consumer is no different.
        const svc = (declares, flags) => cli(['model', 'get',
            '$.svc.doc', Path.join(pkgProject(declares), 'main.aontu'), '--unpinned', ...flags]);
        const flagged = svc('', [flag, ext]);
        Assert.match(flagged.out + flagged.err, REFUSED);
        Assert.equal(svc(declared, []).code, 0);
        partition(knownVerbs(), seen);
        Fs.rmSync(dir, { recursive: true, force: true });
    }
    (0, node_test_1.test)('every-verb-honours-the-text-extensions', () => everyVerbReads('--text-ext', 'md', 'text_ext', 'string'));
    (0, node_test_1.test)('every-verb-honours-the-bytes-extensions', () => everyVerbReads('--bytes-ext', 'bin', 'bytes_ext', 'bytes'));
    // --include-root confines a verb to a directory, the CLI's own
    // root: spelling, and a bare `root` means the document's directory.
    (0, node_test_1.test)('verbs-take-include-root', () => {
        const w = world();
        const entry = Path.join(w.root, 'leak.aontu');
        Fs.writeFileSync(entry, `a:@"${(0, srcpath_1.srcPath)(w.dir)}/secret.aontu"`);
        const inside = Path.join(w.root, 'fine.aontu');
        Fs.writeFileSync(inside, 'a:@"./in.aontu"');
        const confined = cli(['model', 'get', '$.a.secret', '--include-root', w.root, entry]);
        Assert.match(confined.out + confined.err, /include denied/);
        Assert.equal(cli(['model', 'get', '$.a.f', '--include-root', w.root, inside]).code, 0);
        // A bare `root` confines to the document's own directory.
        Assert.equal(cli(['model', 'get', '$.a.f', '--trust', 'root', inside]).code, 0);
        const bare = cli(['model', 'get', '$.a.secret', '--trust', 'root', entry]);
        Assert.match(bare.out + bare.err, /include denied/);
        // A bad spelling is the usage class, from a verb as from the bare
        // command.
        Assert.equal(cli(['model', 'get', '$.a', '--trust', 'bogus', inside]).code, 2);
        Assert.equal(cli(['model', 'get', '$.a', inside, '--include-root']).code, 2);
    });
    // The REPL took --trust and DROPPED it: the --jsonl session mode,
    // built to be driven by a harness, evaluated unconfined however it
    // was invoked.
    (0, node_test_1.test)('repl-honours-the-capability', () => {
        const w = world();
        const entry = Path.join(w.root, 'leak.aontu');
        Fs.writeFileSync(entry, `a:@"${(0, srcpath_1.srcPath)(w.dir)}/secret.aontu"`);
        const read = (f) => Fs.readFileSync(f, 'utf8');
        const open = (0, cli_1.replCommand)({ mode: 'json', jsonl: true }, ':load ' + entry, read);
        Assert.match(open.out, /secret\W+outside/);
        const shut = (0, cli_1.replCommand)({ mode: 'json', jsonl: true, trust: { kind: 'none', textExt: [], bytesExt: [] } }, ':load ' + entry, read);
        Assert.match(shut.out, /include denied/);
        Assert.doesNotMatch(shut.out, /secret\W+outside/);
    });
    (0, node_test_1.test)('trust-usage-errors-exit-2', () => {
        for (const args of [
            ['--trust'],
            ['--trust', 'everything'],
            ['--trust', 'root:'],
            ['--include-root'],
        ]) {
            Assert.equal(cli(args).code, 2, args.join(' '));
        }
    });
    (0, node_test_1.test)('every-verb-refuses-a-bad-spelling', () => {
        const w = world();
        const entry = Path.join(w.root, 'main.aontu');
        Fs.writeFileSync(entry, 'a:@"./in.aontu"');
        const data = Path.join(w.root, 'data.json');
        Fs.writeFileSync(data, '{}');
        const overlay = Path.join(w.root, 'overlay.aontu');
        Fs.writeFileSync(overlay, '');
        // The runners are called DIRECTLY rather than through main: `vet`
        // finishes on a microtask (its --watch mode makes the runner
        // promise-returning), and a synchronous capture would read
        // process.exitCode before that lands. Each runner's own return is
        // the exit code, which is what this asserts.
        const bad = '--trust';
        const runs = [
            ['vet', () => (0, cli_1.runVet)([bad, 'everything', entry, data])],
            ['get', () => (0, cli_1.runGet)([bad, 'everything', '$.a.f', entry])],
            ['why', () => (0, cli_1.runWhy)([bad, 'everything', '$.a.f', entry])],
            ['subsume', () => (0, cli_1.runSubsume)([bad, 'everything', entry, entry])],
            ['breaking',
                () => (0, cli_1.runBreaking)([bad, 'everything', '--against', entry, entry])],
            ['relations', () => (0, cli_1.runRelations)([bad, 'everything', entry])],
            ['trim', () => (0, cli_1.runTrim)([bad, 'everything', '--check', entry])],
            ['hash', () => (0, cli_1.runHash)([bad, 'everything', entry])],
            ['agentsmd', () => (0, cli_1.runAgentsMd)([bad, 'everything', entry])],
            ['set', () => (0, cli_1.runSet)([bad, 'everything', '$.z=1', '--entry', entry, '--overlay', overlay])],
            ['pkg', () => (0, cli_1.runPkg)([bad, 'everything', 'tidy', w.root], {})],
        ];
        for (const [name, run] of runs) {
            const r = capture(() => Assert.equal(run(), 2, name));
            Assert.match(r.err, /--trust needs/, name);
        }
        // EVERY verb, from the CLI's own list: a flag-taker exits 2 and a
        // refuser does not. No arguments, since the flags are stripped
        // before a verb parses its tail.
        const verbs = knownVerbs();
        const refuses = refusingVerbs(verbs);
        for (const verb of verbs) {
            const r = shell([verb, ...(SUBCOMMAND_FIRST[verb] ?? []), bad]);
            if (refuses.includes(verb)) {
                Assert.doesNotMatch(r.err, /--trust needs/, verb);
                continue;
            }
            Assert.equal(r.code, 2, verb);
            Assert.match(r.err, /--trust needs/, verb);
        }
    });
    // A session state carrying source but NO file name is a shape the
    // exported handler's own type allows (a library caller evaluating
    // held text that came from somewhere other than `:load`), and its
    // bare `root` spelling has to root somewhere: the working directory,
    // as the bare command does for stdin.
    (0, node_test_1.test)('nameless-repl-state-roots-at-the-working-directory', () => {
        const held = { mode: 'json', jsonl: false, src: 'a: 1' };
        Assert.match((0, cli_1.replCommand)(held, ':get $.a', () => '').out, /1/);
        Assert.match((0, cli_1.replCommand)({ ...held, trust: { kind: 'root', textExt: [], bytesExt: [] } }, ':get $.a', () => '').out, /1/);
        Assert.match((0, cli_1.replCommand)({ ...held, trust: { kind: 'root', textExt: [], bytesExt: [] } }, ':why $.a', () => '').out, /1/);
    });
});
//# sourceMappingURL=trust.test.js.map