"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
const node_test_1 = require("node:test");
const node_fs_1 = require("node:fs");
const node_path_1 = require("node:path");
const node_assert_1 = require("node:assert");
const expect_1 = require("./expect");
const __1 = require("..");
(0, node_test_1.describe)('version', () => {
    (0, node_test_1.test)('the package carries one parser and all the peers its plugins need', () => {
        const dir = (0, node_path_1.join)(__dirname, '..');
        const pkg = JSON.parse((0, node_fs_1.readFileSync)((0, node_path_1.join)(dir, 'package.json'), 'utf8'));
        const stack = Object.keys(pkg.dependencies).filter(name => name.startsWith('@tabnas/'));
        node_assert_1.strict.deepEqual(pkg.bundleDependencies, stack);
        for (const name of stack) {
            const file = (0, node_path_1.join)(dir, 'node_modules', name, 'package.json');
            const plugin = JSON.parse((0, node_fs_1.readFileSync)(file, 'utf8'));
            node_assert_1.strict.equal(plugin.version, pkg.dependencies[name], name);
            for (const peer of Object.keys(plugin.peerDependencies ?? {})) {
                node_assert_1.strict.ok(stack.includes(peer), name + ' needs ' + peer);
            }
        }
    });
    (0, node_test_1.test)('matches package.json', () => {
        // At runtime __dirname is dist-test/, so one level up is ts/.
        const pkg = JSON.parse((0, node_fs_1.readFileSync)((0, node_path_1.join)(__dirname, '..', 'package.json'), 'utf8'));
        (0, expect_1.expect)(__1.VERSION).equal(pkg.version);
    });
    (0, node_test_1.test)('is a plain semver triple', () => {
        (0, expect_1.expect)(/^\d+\.\d+\.\d+$/.test(__1.VERSION)).equal(true);
    });
    // ADR-104: one number names a release, so this reads the other port's
    // literal.
    (0, node_test_1.test)('matches the Go module', () => {
        const src = (0, node_fs_1.readFileSync)((0, node_path_1.join)(__dirname, '..', '..', 'go', 'aontu.go'), 'utf8');
        const found = /^const VERSION = "([^"]*)"/m.exec(src);
        (0, expect_1.expect)(null != found).equal(true);
        (0, expect_1.expect)(__1.VERSION).equal(found?.[1]);
    });
});
//# sourceMappingURL=version.test.js.map