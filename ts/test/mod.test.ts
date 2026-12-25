/* Copyright (c) 2025 Richard Rodger, MIT License */


import { describe, test } from 'node:test'
import * as Assert from 'node:assert'
import * as Fs from 'node:fs'
import * as Os from 'node:os'
import * as Path from 'node:path'

import { Aontu, canonHash } from '../dist/aontu'
import {
  modCacheDirFor, validateModulePath, parseModuleRef, moduleDir,
  cacheStoreDir, extName,
} from '../dist/mod'

import { srcPath } from './srcpath'


const MODULE = 'name: string\nport: *8080 | integer\n'


// A consumer with one dependency, held in the vendor tree or in the
// content-addressed cache under (canon-hash, package path).
function world(store: 'vendor' | 'cache'): {
  dir: string, main: string, hash: string, cache: string
} {
  const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-mod-'))
  const cache = Path.join(dir, 'cache')

  const hash = canonHash(new Aontu().unify(MODULE))

  const moddir = 'vendor' === store
    ? Path.join(dir, 'aontu_meta', 'vendor', 'corp.example', 'schemas', 'service')
    : cacheStoreDir(cache, hash, 'corp.example/schemas/service')
  Fs.mkdirSync(moddir, { recursive: true })
  Fs.writeFileSync(Path.join(moddir, 'pkg.aontu'),
    'pkg: {path: "corp.example/schemas/service", main: "service.aontu"}\n')
  Fs.writeFileSync(Path.join(moddir, 'service.aontu'), MODULE)

  Fs.writeFileSync(Path.join(dir, 'pkg.aontu'), 'pkg: {path: "corp.example/app"}\n')
  const main = Path.join(dir, 'main.aontu')
  Fs.writeFileSync(main,
    'svc: @"corp.example/schemas/service#' + hash + '"\nsvc: name: "auth"\n')

  return { dir, main, hash, cache }
}


describe('mod', () => {

  test('an-empty-path-element-is-refused', () => {
    Assert.equal(validateModulePath('corp.example//x'), 'an element is empty')
    Assert.equal(validateModulePath(''), 'an element is empty')

    // And the rules the shared rows DO drive, asserted here as the
    // function contract rather than as engine behaviour.
    Assert.equal(validateModulePath('corp.example/x'), undefined)
    Assert.equal(
      validateModulePath('corp.example/../x'),
      'an element begins or ends with "."')
    Assert.equal(
      validateModulePath('corp.example/nul'),
      'an element is a reserved device name')
  })


  // Twin: go/mod_test.go TestExtNameIsASCII.
  test('an-extension-name-is-ascii', () => {
    for (const [raw, ext] of [
      ['md', 'md'], ['.MD', 'md'], ['\v\f\t .Png \r\n', 'png'], ['mp4', 'mp4'],
      ['', undefined], ['.', undefined], ['..md', undefined], ['tar.gz', undefined],
      ['a b', undefined], ['md\uFEFF', undefined], ['md\u0085', undefined],
      ['b\u0130n', undefined], ['\u00A0md\u00A0', undefined], ['\u212Amd', undefined],
      ['x' + ' '.repeat(1 << 20) + 'x', undefined],
    ]) {
      Assert.equal(extName(raw as string), ext, JSON.stringify(raw))
    }
  })


  test('a-reference-self-describes', () => {
    // A package path, pinned or not; an alias; and nothing else routes.
    Assert.deepEqual(parseModuleRef('corp.example/schemas/service'),
      { path: 'corp.example/schemas/service' })
    Assert.deepEqual(parseModuleRef('corp.example/schemas/service#aon1-abc'),
      { path: 'corp.example/schemas/service', hash: 'aon1-abc' })
    Assert.deepEqual(parseModuleRef('alias:legacy'), { path: 'alias:legacy' })
    Assert.deepEqual(parseModuleRef('alias:legacy#aon1-abc'),
      { path: 'alias:legacy', hash: 'aon1-abc' })
    for (const local of ['./f.aontu', '../g.json', '/abs/h.aontu', 'local',
      'corp.example/x@1', 'Corp.Example/x', 'alias:', 'alias:a b']) {
      Assert.equal(parseModuleRef(local), undefined, local)
    }
  })


  test('the-store-directory-escapes-uppercase-and-files-an-alias', () => {
    Assert.equal(moduleDir('/s', 'corp.example/Widgets'),
      Path.join('/s', 'corp.example', '!widgets'))
    Assert.equal(moduleDir('/s', 'alias:legacy'), Path.join('/s', 'alias', 'legacy'))
    Assert.equal(cacheStoreDir('/c', 'aon1-x', 'corp.example/w'),
      Path.join('/c', 'store', 'aon1-x', 'corp.example', 'w'))
  })


  test('an-unpinned-import-loads-only-in-local-mode', () => {
    const files = Path.join(__dirname, '..', '..', 'test', 'spec', 'files')
    const unpinned = 'x: @"' + srcPath(Path.join(files, 'modunpinned', 'main.aontu')) + '"'
    Assert.throws(() => new Aontu().generate(unpinned),
      (err: any) => String(err.message).includes('module not pinned: corp.example/schemas/service'))
    const local = new Aontu({ trust: { unpinned: true } } as any)
    Assert.deepEqual(local.generate(unpinned), { x: { svc: { name: 'auth', port: 8080 } } })
    // A module that imports itself has no meaning to pin. In local mode
    // its own import is found, and refused as its own ancestor.
    const self = 'x: @"' + srcPath(Path.join(files, 'modself', 'main.aontu')) + '"'
    Assert.throws(() => new Aontu({ trust: { unpinned: true } } as any).generate(self),
      (err: any) => 'syntax' === err.errs()[0].why)
  })


  test('a-package-list-from-an-unpinned-import-needs-local-mode', () => {
    const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-mod-'))
    const exts = Path.join(dir, 'aontu_meta', 'vendor', 'corp.example', 'exts')
    Fs.mkdirSync(exts, { recursive: true })
    Fs.writeFileSync(Path.join(exts, 'pkg.aontu'), 'pkg: {path: "corp.example/exts"}\n')
    Fs.writeFileSync(Path.join(exts, 'main.aontu'), '["png"]\n')
    Fs.writeFileSync(Path.join(dir, 'pkg.aontu'),
      'pkg: {path: "corp.example/app", bytes_ext: @"corp.example/exts"}\n')
    Fs.writeFileSync(Path.join(dir, 'logo.png'), 'x')
    const main = Path.join(dir, 'main.aontu')
    Fs.writeFileSync(main, 'logo: @"./logo.png"\n')
    const src = 'x: @"' + srcPath(main) + '"'
    Assert.throws(() => new Aontu().generate(src),
      (err: any) => 'package_invalid' === err.errs()[0].why &&
        err.message.includes('(module_unpinned: module not pinned: corp.example/exts '))
    const local = new Aontu({ trust: { unpinned: true } } as any)
    Assert.deepEqual(local.generate(src), { x: { logo: 'eA==' } })
  })


  // Twin: go/mod_test.go TestTheImportingProjectsLockfileAnswers.
  test('the-importing-projects-lockfile-answers', () => {
    const dir = Fs.realpathSync(Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-mod-')))
    const cache = Path.join(dir, 'cache')
    const hash = (src: string): string => canonHash(new Aontu().unify(src))
    const [c1, c2, p1, p2] = ['v: 1', 'v: 2', 'c: v: 1', 'c: v: 2'].map(hash)
    const put = (file: string, src: string): void => {
      Fs.mkdirSync(Path.dirname(file), { recursive: true })
      Fs.writeFileSync(file, src)
    }
    const lock = (at: string, pins: Record<string, string>): void =>
      put(Path.join(at, 'aontu_meta', 'pkg-lock.aontu'), JSON.stringify({
        lock: Object.fromEntries(Object.keys(pins).map(
          (k) => ['corp.example/' + k, { v: '1.0.0', canon: pins[k] }])),
      }))
    const pkg = (at: string, name: string, main: string): void => {
      put(Path.join(at, 'pkg.aontu'), 'pkg: {path: "corp.example/' + name + '"}\n')
      put(Path.join(at, 'main.aontu'), main + '\n')
    }
    const store = (canon: string, name: string): string => cacheStoreDir(cache, canon, 'corp.example/' + name)
    const read = (file: string, trust?: any): string => {
      try {
        return JSON.stringify(new Aontu({ mod: { cache }, trust } as any)
          .generate(Fs.readFileSync(file, 'utf8'), { path: file }))
      }
      catch (err: any) {
        return String(err.message).split('\n')[0]
      }
    }

    // Each store tree of p has a lock that pins c 1, as acquired.
    pkg(store(c1, 'c'), 'c', 'v: 1')
    pkg(store(c2, 'c'), 'c', 'v: 2')
    for (const canon of [p1, p2]) {
      pkg(store(canon, 'p'), 'p', 'c: @"corp.example/c"')
      lock(store(canon, 'p'), { c: c1 })
    }
    const [app, other] = [Path.join(dir, 'app'), Path.join(dir, 'other')]
    pkg(app, 'app', 'p: @"corp.example/p"')
    lock(app, { c: c2, p: p2 })
    pkg(other, 'other', 'p: @"corp.example/p"')
    lock(other, { c: c1, p: p1 })
    const main = Path.join(app, 'main.aontu')
    Assert.equal(read(main), '{"p":{"c":{"v":2}}}')

    // A document in no project reads each project's file by its lock, and
    // a package's own document is read by the package's.
    const outside = Path.join(dir, 'both.aontu')
    put(outside, 'a: @"./app/main.aontu"\nb: @"./other/main.aontu"\n')
    Assert.equal(read(outside), '{"a":{"p":{"c":{"v":2}}},"b":{"p":{"c":{"v":1}}}}')
    Assert.equal(read(Path.join(store(p2, 'p'), 'main.aontu')), '{"c":{"v":1}}')

    // With no entry there, the package's own lock is not asked.
    lock(app, { p: p2 })
    Assert.ok(read(main).startsWith(
      '[aontu/module_integrity]: module integrity: corp.example/p expected ' + p2))

    // Nor is one left in a vendored tree, whatever document is read.
    const vendored = Path.join(app, 'aontu_meta', 'vendor', 'corp.example', 'p')
    pkg(vendored, 'p', 'c: @"corp.example/c"')
    lock(vendored, { c: c1 })
    const missing = '[aontu/module_missing]: module not fetched: corp.example/c (run: aontu sync)'
    lock(app, {})
    Assert.equal(read(main, { unpinned: true }), missing)
    Assert.equal(read(Path.join(vendored, 'main.aontu')), missing)
    pkg(Path.join(app, 'aontu_meta', 'vendor', 'corp.example', 'c'), 'c', 'v: 2')
    Assert.equal(read(Path.join(vendored, 'main.aontu')),
      '[aontu/module_unpinned]: module not pinned: corp.example/c (run: aontu sync)')
    lock(app, { c: c2, p: p2 })
    Assert.equal(read(main), '{"p":{"c":{"v":2}}}')
    Assert.equal(read(Path.join(vendored, 'main.aontu')), '{"c":{"v":2}}')
  })


  // Twin: go/mod_test.go TestAPackageFileThatDoesNotEvaluateRefusesTheImport.
  test('a-package-file-that-does-not-evaluate-refuses-the-import', () => {
    const dir = Fs.realpathSync(Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-mod-')))
    const put = (file: string, src: string): void => {
      Fs.mkdirSync(Path.dirname(Path.join(dir, file)), { recursive: true })
      Fs.writeFileSync(Path.join(dir, file), src)
    }
    const app = 'pkg: {path: "corp.example/app"}\n'
    const x = 'aontu_meta/vendor/corp.example/x/'
    const vendored = Path.join(dir, 'aontu_meta', 'vendor', 'corp.example', 'x')
    put(x + 'main.aontu', 'v: 1\n')
    put(x + 'name.aontu', 'a: 1\nb: ]\n')
    put('local.aontu', 'v: 3\n')
    put('logo.png', 'x')
    const read = (src: string): string => {
      put('main.aontu', 'x: ' + src + '\n')
      try {
        return JSON.stringify(new Aontu({ trust: { unpinned: true } } as any)
          .generate('@"' + srcPath(Path.join(dir, 'main.aontu')) + '"'))
      }
      catch (err: any) {
        return String(err.message).split('\n')[0]
      }
    }
    const refused = (file: string, cause: string): string =>
      '[aontu/package_invalid]: package file does not evaluate: ' + file + ' (' + cause + ')'

    put('pkg.aontu', app)
    for (const [src, cause] of [
      ['pkg: {main: 1 & 2}\n', 'scalar_value: Cannot unify values at path $.pkg.main'],
      ['pkg: {version: string}\n', 'mapval_no_gen: Cannot resolve value at path $.pkg.version'],
      ['pkg: {main: ]}\n', 'unexpected: unexpected character(s): ] at 1:13'],
      ['pkg: {main: @"./name.aontu"}\n', 'unexpected: unexpected character(s): ] at DIR/name.aontu:2:4'],
    ]) {
      put(x + 'pkg.aontu', src)
      Assert.equal(read('@"corp.example/x"'), refused(
        Path.join(vendored, 'pkg.aontu'),
        cause.replace('DIR/name.aontu', Path.join(vendored, 'name.aontu'))))
    }
    // A file that evaluates and declares no entry has the default one.
    for (const src of ['', '1\n', 'pkg: 1\n']) {
      put(x + 'pkg.aontu', src)
      Assert.equal(read('@"corp.example/x"'), '{"x":{"v":1}}')
    }

    // The project's own file answers for an alias and for the lists, and
    // for nothing that needs neither.
    put('pkg.aontu', app + 'dep: {"alias:x": {v: "1.0.0", pkg: "corp.example/x"}}\nn: 1 & 2\n')
    const own = refused(Path.join(dir, 'pkg.aontu'),
      'scalar_value: Cannot unify values at path $.n')
    Assert.equal(read('@"alias:x"'), own)
    Assert.equal(read('@"./logo.png"'), own)
    Assert.equal(read('@"logo.png"'), own)
    Assert.equal(read('@"./local.aontu"'), '{"x":{"v":3}}')
    Assert.equal(read('@"corp.example/x"'), '{"x":{"v":1}}')
  })


  // Twin: go/mod_test.go TestAVendoredPackagesExtensionsAreASCII.
  // corp.example/kelvin names U+212A, M and D, so its own include of
  // notes.kmd is refused, and nothing can pin it: local mode reads it.
  test('a-vendored-packages-extensions-are-ascii', () => {
    const main = Path.join(__dirname, '..', '..', 'test', 'spec', 'files', 'modextname', 'main.aontu')
    const local = new Aontu({ trust: { unpinned: true } } as any)
    Assert.throws(() => local.generate('x: @"' + srcPath(main) + '"'),
      (err: any) => 'package_ext' === err.errs()[0].why &&
        err.message.includes('package extensions: pkg.text_ext (not a list of extensions)'))
  })


  test('cache-is-content-addressed', () => {
    const w = world('cache')
    const a0 = new Aontu({ mod: { cache: w.cache } } as any)
    Assert.deepEqual(
      a0.generate('x: @"' + srcPath(w.main) + '"'),
      { x: { svc: { name: 'auth', port: 8080 } } })
  })


  test('cache-is-not-consulted-under-a-root', () => {
    const w = world('cache')
    const a0 = new Aontu({
      mod: { cache: w.cache },
      trust: { include: { root: w.dir } },
    } as any)
    Assert.throws(
      () => a0.generate('x: @"' + srcPath(w.main) + '"'),
      (err: any) => String(err.message).includes('module not fetched:'))
  })


  test('cache-defaults-to-the-platform-location', () => {
    const w = world('cache')
    const xdg = Path.join(w.dir, 'xdg')
    Fs.mkdirSync(Path.join(xdg, 'aontu'), { recursive: true })
    Fs.renameSync(w.cache, Path.join(xdg, 'aontu', 'pkg'))

    const saved = process.env.XDG_CACHE_HOME
    process.env.XDG_CACHE_HOME = xdg
    try {
      Assert.deepEqual(
        new Aontu().generate('x: @"' + srcPath(w.main) + '"'),
        { x: { svc: { name: 'auth', port: 8080 } } })
    }
    finally {
      if (undefined === saved) {
        delete process.env.XDG_CACHE_HOME
      }
      else {
        process.env.XDG_CACHE_HOME = saved
      }
    }
  })


  test('cache-falls-back-to-the-home-directory', () => {
    // No XDG_CACHE_HOME: `~/.cache/aontu/pkg` is the platform default
    // this falls back to, and HOME is pointed at a temporary directory
    // for the same reason XDG was above.
    const w = world('cache')
    const home = Path.join(w.dir, 'home')
    Fs.mkdirSync(Path.join(home, '.cache', 'aontu'), { recursive: true })
    Fs.renameSync(w.cache, Path.join(home, '.cache', 'aontu', 'pkg'))

    const savedXdg = process.env.XDG_CACHE_HOME
    const savedHome = process.env.HOME
    delete process.env.XDG_CACHE_HOME
    process.env.HOME = home
    try {
      Assert.deepEqual(
        new Aontu().generate('x: @"' + srcPath(w.main) + '"'),
        { x: { svc: { name: 'auth', port: 8080 } } })
    }
    finally {
      if (undefined !== savedXdg) {
        process.env.XDG_CACHE_HOME = savedXdg
      }
      if (undefined === savedHome) {
        delete process.env.HOME
      }
      else {
        process.env.HOME = savedHome
      }
    }
  })


  test('cache-dir-rule', () => {
    const at = (...p: string[]) => Path.join(...p)

    // The explicit override wins on every platform.
    Assert.equal(
      modCacheDirFor('linux', { XDG_CACHE_HOME: '/x', HOME: '/h' }),
      at('/x', 'aontu', 'pkg'))
    Assert.equal(
      modCacheDirFor('win32', { XDG_CACHE_HOME: '/x', LOCALAPPDATA: 'C:/L' }),
      at('/x', 'aontu', 'pkg'))

    Assert.equal(
      modCacheDirFor('win32', { LOCALAPPDATA: 'C:/L', HOME: '/h' }),
      at('/h', '.cache', 'aontu', 'pkg'))
    Assert.equal(
      modCacheDirFor('linux', { LOCALAPPDATA: 'C:/L', HOME: '/h' }),
      at('/h', '.cache', 'aontu', 'pkg'))

    // And LOCALAPPDATA is the platform default BENEATH both, which is
    // the whole addition: Windows sets neither of the two above by
    // default.
    Assert.equal(
      modCacheDirFor('win32', { LOCALAPPDATA: 'C:/L' }),
      at('C:/L', 'aontu', 'pkg'))
    Assert.equal(modCacheDirFor('linux', { LOCALAPPDATA: 'C:/L' }), undefined)

    // An empty variable is not a location, and nowhere to put one is a
    // MISS rather than a failure.
    Assert.equal(modCacheDirFor('win32', { LOCALAPPDATA: '', HOME: '' }), undefined)
    Assert.equal(modCacheDirFor('win32', {}), undefined)
    Assert.equal(modCacheDirFor('linux', { XDG_CACHE_HOME: '' }), undefined)
  })


  test('no-home-means-no-cache', () => {
    // A host with no home directory has no cache, and that is a MISS
    // rather than a failure: the module is simply not in any store this
    // evaluation can read, which is what the message says.
    const w = world('cache')
    const savedXdg = process.env.XDG_CACHE_HOME
    const savedHome = process.env.HOME
    delete process.env.XDG_CACHE_HOME
    delete process.env.HOME
    try {
      Assert.throws(
        () => new Aontu().generate('x: @"' + srcPath(w.main) + '"'),
        (err: any) => String(err.message).includes('module not fetched:'))
    }
    finally {
      if (undefined !== savedXdg) {
        process.env.XDG_CACHE_HOME = savedXdg
      }
      if (undefined !== savedHome) {
        process.env.HOME = savedHome
      }
    }
  })


  test('host-filesystem-reports-a-missing-module', () => {
    // The same channel, missing: a store the host's filesystem does not
    // have is a module that is not fetched, not a crash on the stat.
    const w = world('vendor')
    Fs.rmSync(Path.join(w.dir, 'aontu_meta', 'vendor'), { recursive: true })
    const a0 = new Aontu({ fs: Fs } as any)
    Assert.throws(
      () => a0.generate('x: @"' + srcPath(w.main) + '"'),
      (err: any) => String(err.message).includes('module not fetched:'))
  })


  test('host-filesystem-is-the-one-modules-are-read-from', () => {
    const w = world('vendor')
    const a0 = new Aontu({ fs: Fs } as any)
    Assert.deepEqual(
      a0.generate('x: @"' + srcPath(w.main) + '"'),
      { x: { svc: { name: 'auth', port: 8080 } } })
  })


  // The entry of an evaluator with a base and no path, as a language
  // server's open document is, reads a module and a file from the base.
  test('an-entry-with-a-base-reads-from-it', () => {
    const w = world('vendor')
    Fs.writeFileSync(Path.join(w.dir, 'b.aontu'), 'name: "auth"\n')
    const src = Fs.readFileSync(w.main, 'utf8') + 'svc: @"./b.aontu"\n'
    Assert.deepEqual(new Aontu({ base: w.dir }).generate(src),
      { svc: { name: 'auth', port: 8080 } })
    Assert.throws(() => new Aontu().generate(src),
      (err: any) => String(err.message).includes('module not fetched:'))
  })


  // An empty path names no file, so the entry reads from the base too.
  test('an-entry-with-an-empty-path-reads-from-the-base', () => {
    const w = world('vendor')
    Fs.writeFileSync(Path.join(w.dir, 'b.aontu'), 'name: "auth"\n')
    const src = Fs.readFileSync(w.main, 'utf8') + 'svc: @"./b.aontu"\n'
    Assert.deepEqual(new Aontu({ base: w.dir, path: '' }).generate(src),
      { svc: { name: 'auth', port: 8080 } })
  })


  // A project above the confinement root is as if absent. Twin:
  // TestModVendorAboveTheRootIsNotRead in go/mod_test.go.
  test('a-vendor-store-above-the-root-is-not-read', () => {
    const w = world('vendor')
    const sub = Path.join(w.dir, 'sub')
    Fs.mkdirSync(sub)
    const main = Path.join(sub, 'main.aontu')
    Fs.copyFileSync(w.main, main)

    const a0 = new Aontu({ trust: { include: { root: sub } } } as any)
    Assert.throws(
      () => a0.generate('x: @"' + srcPath(main) + '"'),
      (err: any) => String(err.message).includes('module not fetched:'))
  })


  test('verification-depth-is-bounded', () => {
    const w = world('vendor')
    const a0 = new Aontu({ mod: { depth: 16 } } as any)
    Assert.throws(
      () => a0.generate('x: @"' + srcPath(w.main) + '"'),
      (err: any) => String(err.message).includes('module depth:'))
  })


  // A closure of pinned packages costs a step for each level, not twice the
  // cost of the level below. Twin: TestAModuleIsVerifiedOnceInAnEvaluation
  // in go/mod_test.go.
  test('a-module-is-verified-once-in-an-evaluation', () => {
    const w = world('vendor')
    const levels = 5
    let hash = w.hash
    let pkg = 'corp.example/schemas/service'
    for (let i = 1; i <= levels; i++) {
      const dir = Path.join(w.dir, 'aontu_meta', 'vendor', 'corp.example', 'm' + i)
      Fs.mkdirSync(dir, { recursive: true })
      const main = Path.join(dir, 'main.aontu')
      Fs.writeFileSync(Path.join(dir, 'pkg.aontu'), 'pkg: {path: "corp.example/m' + i + '"}\n')
      Fs.writeFileSync(main, 'n: @"' + pkg + '#' + hash + '"\n')
      const a0 = new Aontu()
      hash = canonHash(a0.unify(Fs.readFileSync(main, 'utf8'), { path: main }, a0.ctx({ collect: true })))
      pkg = 'corp.example/m' + i
    }

    let reads = 0
    const fs = {
      ...Fs, readFileSync: (p: any, enc: any) => {
        reads += String(p).endsWith('service.aontu') ? 1 : 0
        return Fs.readFileSync(p, enc)
      },
    }
    const src = 'svc: @"' + pkg + '#' + hash + '"\nsvc: ' + 'n: '.repeat(levels) + 'name: "auth"\n'
    let got: any = new Aontu({ fs } as any).generate(src, { path: w.main }).svc
    for (let i = 0; i < levels; i++) {
      got = got.n
    }
    Assert.equal(got.port, 8080)
    Assert.ok(reads <= 2 * levels, 'reads ' + reads)

    // The memory is of one evaluation: a file that changed is read again.
    const a1 = new Aontu()
    a1.generate(src, { path: w.main })
    Fs.writeFileSync(Path.join(w.dir, 'aontu_meta', 'vendor',
      'corp.example', 'schemas', 'service', 'service.aontu'), 'name: string\nport: 1\n')
    Assert.throws(() => a1.generate(src, { path: w.main }),
      (err: any) => String(err.message).includes('module integrity:'))
  })


  // Twin: TestTheDepthLimitDoesNotDependOnTheOrder in go/mod_test.go.
  test('the-depth-limit-does-not-depend-on-the-order', () => {
    const w = world('vendor')
    let pin = 'corp.example/schemas/service#' + w.hash
    const imports = ['m1', 'm2'].map((name) => {
      const main = Path.join(w.dir, 'aontu_meta', 'vendor', 'corp.example', name, 'main.aontu')
      Fs.mkdirSync(Path.dirname(main), { recursive: true })
      Fs.writeFileSync(Path.join(Path.dirname(main), 'pkg.aontu'), 'pkg: {path: "corp.example/' + name + '"}\n')
      const src = 'n: @"' + pin + '"\n'
      Fs.writeFileSync(main, src)
      const a0 = new Aontu()
      pin = 'corp.example/' + name + '#' + canonHash(a0.unify(src, { path: main }, a0.ctx({ collect: true })))
      return name + ': @"' + pin + '"\n'
    })
    const stands = (src: string, depth: number) => {
      const a0 = new Aontu({ mod: { depth } } as any)
      const ctx = a0.ctx({ collect: true })
      a0.unify(src, { path: w.main }, ctx)
      return 0 === ctx.err.length
    }
    Assert.equal(stands(imports[0] + imports[1], 13), true)
    Assert.equal(stands(imports[0], 14), true)
    Assert.equal(stands(imports[0] + imports[1], 14), false)
    Assert.equal(stands(imports[1] + imports[0], 14), false)
  })


  test('an-alias-resolves-from-the-cache-by-the-package-it-names', () => {
    // The lock entry carries the alias's package, so the store lookup
    // has both halves of its key; without the lock, the package file's
    // own declaration supplies it.
    const w = world('cache')
    Fs.writeFileSync(Path.join(w.dir, 'pkg.aontu'),
      'pkg: {path: "corp.example/app"}\n' +
      'dep: {"alias:legacy": {pkg: "corp.example/schemas/service", v: "1.0.0"}}\n')
    Fs.writeFileSync(w.main,
      'svc: @"alias:legacy#' + w.hash + '"\nsvc: name: "auth"\n')
    const a0 = new Aontu({ mod: { cache: w.cache } } as any)
    Assert.deepEqual(
      a0.generate('x: @"' + srcPath(w.main) + '"'),
      { x: { svc: { name: 'auth', port: 8080 } } })

    // An alias the lockfile names resolves without a pin in the import.
    Fs.mkdirSync(Path.join(w.dir, 'aontu_meta'), { recursive: true })
    Fs.writeFileSync(Path.join(w.dir, 'aontu_meta', 'pkg-lock.aontu'),
      '{"lock":{"alias:legacy":{"archive":"","canon":"' + w.hash +
      '","pkg":"corp.example/schemas/service","v":"1.0.0"}}}\n')
    Fs.writeFileSync(w.main, 'svc: @"alias:legacy"\nsvc: name: "auth"\n')
    Assert.deepEqual(
      a0.generate('x: @"' + srcPath(w.main) + '"'),
      { x: { svc: { name: 'auth', port: 8080 } } })

    // A lock entry that is no object pins nothing, and a declaration that is hollow or in no file declares nothing.
    const refused = (why: RegExp) =>
      Assert.throws(() => a0.generate('x: @"' + srcPath(w.main) + '"'), why)
    Fs.writeFileSync(Path.join(w.dir, 'aontu_meta', 'pkg-lock.aontu'), '{"lock":{"alias:legacy":1}}\n')
    refused(/module not fetched/)
    Fs.writeFileSync(Path.join(w.dir, 'pkg.aontu'), 'dep: {"alias:legacy": 1}\n')
    refused(/alias not declared: alias:legacy/)
    Fs.writeFileSync(Path.join(w.dir, 'pkg.aontu'), 'dep: 1\n')
    refused(/alias not declared: alias:legacy/)
    Fs.rmSync(Path.join(w.dir, 'pkg.aontu'))
    refused(/alias not declared: alias:legacy/)
  })

})
