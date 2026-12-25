/* Copyright (c) 2025 Richard Rodger, MIT License */


import { join as pathJoin, dirname as pathDirname, sep as pathSep } from 'node:path'


export type ModuleRef = {
  // The package path, or the alias key `alias:<name>` when the import
  // spells one; an alias is resolved by lookup, never by shape.
  path: string
  // The inline canon-hash pin, if the import froze one.
  hash?: string
}


export type ModuleFs = {
  existsSync: (p: string) => boolean
  readFileSync: (p: string, enc: string) => string
}


// A package path is `<domain>/<path>` and carries no major (ADR-111).
const MODULE_RE =
  /^([a-z0-9][a-z0-9-]*(?:\.[a-z0-9][a-z0-9-]*)+(?:\/[A-Za-z0-9._-]+)*)(?:#(aon1-[A-Za-z0-9_-]+))?$/

const ALIAS_RE = /^(alias:[A-Za-z0-9._-]+)(?:#(aon1-[A-Za-z0-9_-]+))?$/

export const ALIAS_PREFIX = 'alias:'


export function parseModuleRef(spec: string): ModuleRef | undefined {
  const m = MODULE_RE.exec(spec) ?? ALIAS_RE.exec(spec)
  if (null == m) {
    return undefined
  }
  return {
    path: m[1],
    ...(null == m[2] ? {} : { hash: m[2] }),
  }
}


export function isAlias(path: string): boolean {
  return path.startsWith(ALIAS_PREFIX)
}


export const MODULE_MAX_PATH = 512
export const MODULE_MAX_ELEMS = 32


const RESERVED_ELEMS = new Set([
  'con', 'prn', 'aux', 'nul',
  'com1', 'com2', 'com3', 'com4', 'com5', 'com6', 'com7', 'com8', 'com9',
  'lpt1', 'lpt2', 'lpt3', 'lpt4', 'lpt5', 'lpt6', 'lpt7', 'lpt8', 'lpt9',
])


export function validateModulePath(path: string): string | undefined {
  if (MODULE_MAX_PATH < path.length) {
    return 'longer than ' + MODULE_MAX_PATH + ' characters'
  }

  const elems = path.split('/')
  if (MODULE_MAX_ELEMS < elems.length) {
    return 'more than ' + MODULE_MAX_ELEMS + ' elements'
  }

  for (const elem of elems) {
    if ('' === elem) {
      return 'an element is empty'
    }
    if (elem.startsWith('.') || elem.endsWith('.')) {
      return 'an element begins or ends with "."'
    }
    if (RESERVED_ELEMS.has(elem.split('.')[0].toLowerCase())) {
      return 'an element is a reserved device name'
    }
  }

  return undefined
}


// The final element of a routed path, when it carries an extension the
// include table knows, was meant as a file: the commonest mistake once
// the major left the name (ADR-111), so it gets its own message.
export function localFileExt(path: string): string | undefined {
  const last = path.split('/').pop() as string
  const m = /\.([^.]+)$/.exec(last)
  return null == m ? undefined : m[1].toLowerCase()
}


export function escapeElem(elem: string): string {
  return elem.replace(/[A-Z]/g, (c) => '!' + c.toLowerCase())
}


// The directory a key lives at under a store: one directory per
// element, uppercase escaped; an alias under `alias/<name>`, which no
// package path can spell because a domain carries a dot.
export function moduleDir(store: string, path: string): string {
  const elems = isAlias(path) ?
    ['alias', path.slice(ALIAS_PREFIX.length)] : path.split('/')
  return pathJoin(store, ...elems.map(escapeElem))
}


export const PKG_FILE = 'pkg.aontu'
export const LOCK_FILE = 'pkg-lock.aontu'
export const META_DIR = 'aontu_meta'
export const VENDOR_DIR = 'vendor'


// ASCII alone, where trim() and toLowerCase() read Unicode.
const EXT_AS_WRITTEN = /^[ \t\n\r\f\v]*\.?([A-Za-z0-9]+)[ \t\n\r\f\v]*$/

export function extName(raw: string): string | undefined {
  const m = EXT_AS_WRITTEN.exec(raw)
  return null == m ? undefined : m[1].toLowerCase()
}


// What a package file says its includes read as text and as bytes.
export type PackageReads = { text: string[], bytes: string[], refused?: string, failed?: string }

// Why a package file cannot say what it declares.
export function packageInvalid(file: string, failed: string): string {
  return 'package file does not evaluate: ' + file + ' (' + failed + ')'
}

export const NO_READS: PackageReads = { text: [], bytes: [] }

// A manifest restates the lists at its top level, with no prefix.
export function packageReads(pkg: any, prefix = 'pkg.'): PackageReads {
  const lists: string[][] = []
  for (const field of ['text_ext', 'bytes_ext']) {
    const list = pkg?.[field] ?? []
    const exts = Array.isArray(list) ?
      list.map((e: any) => 'string' === typeof e ? extName(e) : undefined) : [undefined]
    if (exts.includes(undefined)) {
      return { ...NO_READS, refused: prefix + field + ' (not a list of extensions)' }
    }
    lists.push(exts as string[])
  }
  const [text, bytes] = lists
  const both = text.find((e) => bytes.includes(e))
  return undefined === both ? { text, bytes } :
    { ...NO_READS, refused: prefix + 'bytes_ext (' + both + ' is in ' + prefix + 'text_ext too)' }
}


// Under a root, a document outside it is in no project at all.
export function projectRoots(
  from: string, fs: ModuleFs, outside: (dir: string) => boolean = () => false,
): string[] {
  const roots: string[] = []
  for (let dir = from; !outside(dir); dir = pathDirname(dir)) {
    if (fs.existsSync(pathJoin(dir, PKG_FILE))) {
      roots.push(dir)
    }
    if (pathDirname(dir) === dir) {
      break
    }
  }
  return 0 < roots.length || outside(from) ? roots : [from]
}


// The projects whose lockfiles and vendor trees answer for an import
// written in `from`, innermost first. The package `from` is in is not
// one of them where a project imported or vendored it.
function answering(from: string, roots: string[], loaded: Loaded): string[] {
  for (let dir = from; ; dir = pathDirname(dir)) {
    const importers = loaded.importers.get(dir)
    if (undefined !== importers) {
      return importers
    }
    if (pathDirname(dir) === dir) {
      break
    }
  }
  const vendored = (dir: string): boolean =>
    roots.some((r) => dir.startsWith(pathJoin(r, META_DIR, VENDOR_DIR) + pathSep))
  return roots.filter((r) => !vendored(r))
}


export function lockJson(text: string): string {
  return text
    .split('\n')
    .filter((line) => !line.trimStart().startsWith('#'))
    .join('\n')
}


export function modCacheDir(): string | undefined {
  return modCacheDirFor(process.platform, process.env)
}


export function modCacheDirFor(
  platform: string,
  env: Record<string, string | undefined>,
): string | undefined {
  const xdg = env.XDG_CACHE_HOME
  if ('string' === typeof xdg && '' !== xdg) {
    return pathJoin(xdg, 'aontu', 'pkg')
  }
  const home = env.HOME
  if ('string' === typeof home && '' !== home) {
    return pathJoin(home, '.cache', 'aontu', 'pkg')
  }
  if ('win32' === platform) {
    const local = env.LOCALAPPDATA
    if ('string' === typeof local && '' !== local) {
      return pathJoin(local, 'aontu', 'pkg')
    }
  }
  return undefined
}


// The user cache's trees.
export function cacheStoreDir(cache: string, hash: string, pkg: string): string {
  return moduleDir(pathJoin(cache, 'store', hash), pkg)
}

export function cacheDownloadDir(cache: string, pkg: string): string {
  return pathJoin(moduleDir(pathJoin(cache, 'download'), pkg), '@v')
}

export function cacheSeenDir(cache: string, pkg: string): string {
  return moduleDir(pathJoin(cache, 'seen'), pkg)
}


export type LockPins = { canon?: string, pkg?: string }


export function lockEntry(root: string, key: string, fs: ModuleFs,
  options?: ModuleOptions): LockPins | undefined {
  const file = pathJoin(root, META_DIR, LOCK_FILE)
  if (!fs.existsSync(file)) {
    return undefined
  }

  confine(file, options)
  let lock: any
  try {
    lock = JSON.parse(lockJson(fs.readFileSync(file, 'utf8')))
  }
  catch {
    return undefined
  }

  const entry = lock?.lock?.[key]
  if (null == entry || 'object' !== typeof entry) {
    return undefined
  }
  return {
    ...('string' === typeof entry.canon ? { canon: entry.canon } : {}),
    ...('string' === typeof entry.pkg ? { pkg: entry.pkg } : {}),
  }
}


// A package file, evaluated for its lists by the include table alone, or whole.
export type PackageFile = 'lists' | 'whole'

// A module's hash, or what a package file generates and why it failed.
export type ModuleEval =
  (src: string, path: string, packageFile?: PackageFile, loaded?: Loaded) =>
    { gen?: any, hash?: string, failed?: string }

// Each file verified in an evaluation: its hash, and how deep, as the limit is on depth.
// `importers` names, for a package's directory, the projects whose
// lockfiles answer in it: those of the document that imported it.
export type Loaded = {
  verified: Map<string, { hash: string, depth: number }>
  importers: Map<string, string[]>
}

export function nothingLoaded(): Loaded {
  return { verified: new Map(), importers: new Map() }
}


export const MODULE_MAX_DEPTH = 16


export type ModuleOptions = {
  // The content-addressed user cache. Consulted only when the expected
  // hash and the package path are both known, which is what its key
  // is made of.
  cache?: string
  eval: ModuleEval
  // How many module verifications deep this evaluation already is.
  depth?: number
  loaded: Loaded
  // Local mode: an import neither the lock nor a hash pins loads unchecked.
  unpinned?: boolean
  root?: ModuleRoot
}


export type ModuleRoot = {
  outside: (path: string) => boolean
  deny: (path: string) => never
}


// A file inside the root whose real path leaves it is refused unread.
function confine(file: string, options?: ModuleOptions): void {
  if (options?.root?.outside(file)) {
    options.root.deny(file)
  }
}


// A project further out is not read once an inner one answers.
function innermost<T>(roots: string[], answer: (root: string) => T | undefined):
  T | undefined {
  for (const root of roots) {
    const found = answer(root)
    if (undefined !== found) {
      return found
    }
  }
  return undefined
}


export type ModuleFound = {
  // The module's main file, as an absolute path.
  full: string
  src: string
}


export const MODULE_REFUSAL_CODES: ReadonlySet<string> = new Set([
  'module_path', 'module_missing', 'module_integrity', 'module_depth',
  'module_local', 'module_moved', 'module_unpinned', 'package_invalid',
])


function refuse(code: string, message: string): never {
  const err: any = new Error(message)
  err.code = code
  throw err
}


export function refuseLocalFile(path: string): never {
  return refuse('module_local',
    'local files need a ./ prefix: ' + path + ' (write @"./' + path + '")')
}


export function refusePackageExt(refused: string, file: string): never {
  return refuse('package_ext', 'package extensions: ' + refused + ', in ' + file)
}


export function resolveModule(
  ref: ModuleRef,
  fromDir: string,
  fs: ModuleFs,
  options: ModuleOptions,
): ModuleFound {
  const alias = isAlias(ref.path)
  const badpath = alias ? undefined : validateModulePath(ref.path)
  if (undefined !== badpath) {
    refuse('module_path', 'module path: ' + ref.path + ' (' + badpath + ')')
  }

  if (MODULE_MAX_DEPTH <= (options.depth ?? 0)) {
    refuse('module_depth',
      'module depth: ' + ref.path +
      ' (verification nested past ' + MODULE_MAX_DEPTH + ')')
  }

  const enclosing = projectRoots(fromDir, fs, options.root?.outside)
  const roots = answering(fromDir, enclosing, options.loaded)
  const locked = innermost(roots, (r) => lockEntry(r, ref.path, fs, options))
  const expect = ref.hash ?? locked?.canon
  // The store is keyed by hash AND package path; an alias names its
  // package in the lockfile, else in the package file that declares it,
  // which may be the importing package's own.
  const pkg = alias ?
    (locked?.pkg ?? innermost(enclosing, (r) => aliasTarget(r, ref.path, fs, options))) :
    ref.path

  if (alias && null == pkg) {
    refuse('module_missing',
      'alias not declared: ' + ref.path + ' (declare it under dep in ' +
      PKG_FILE + ')')
  }

  const stores: string[] =
    roots.map((r) => moduleDir(pathJoin(r, META_DIR, VENDOR_DIR), ref.path))
  if (null != options.cache && null != expect) {
    stores.push(cacheStoreDir(options.cache, expect, pkg as string))
  }

  const dir = stores.find((d) => fs.existsSync(pathJoin(d, PKG_FILE)))
  if (undefined === dir) {
    refuse('module_missing',
      'module not fetched: ' + ref.path + ' (run: aontu sync)')
  }

  options.loaded.importers.set(dir, roots)

  // The package's own file names its entry and says whether it moved.
  // Read with the evaluator rather than a regexp: a package file is
  // ordinary Aontu, and the language reading its own metadata is the
  // point.
  const self = packageSelf(pathJoin(dir, PKG_FILE), fs, options)
  if (null != self.moved) {
    refuse('module_moved',
      'module moved: ' + ref.path + ' (now ' + self.moved +
      '; import that instead, nothing follows a move)')
  }
  const full = pathJoin(dir, self.main)

  if (!fs.existsSync(full)) {
    refuse('module_missing',
      'module not fetched: ' + ref.path + ' (run: aontu sync)')
  }
  confine(full, options)
  if (null == expect && true !== options.unpinned) {
    refuse('module_unpinned',
      'module not pinned: ' + ref.path + ' (run: aontu sync)')
  }

  const src = fs.readFileSync(full, 'utf8')

  if (null != expect) {
    // VERIFICATION IS ALWAYS LOCAL. The repository's manifest is a
    // claim; what decides is the hash of the module as it is on this
    // machine, recomputed now.
    const depth = options.depth ?? 0
    const { verified } = options.loaded
    const id = [...roots, full].join('\n')
    let got = verified.get(id)
    if (null == got || got.depth < depth) {
      got = { hash: options.eval(src, full, undefined, options.loaded).hash as string, depth }
    }
    if (got.hash !== expect) {
      refuse('module_integrity',
        'module integrity: ' + ref.path +
        ' expected ' + expect + ' got ' + got.hash)
    }
    verified.set(id, got)
  }

  return { full, src }
}


export function refusePackageFile(failed: string, file: string): never {
  return refuse('package_invalid', packageInvalid(file, failed))
}


function packageFileGen(file: string, fs: ModuleFs, options: ModuleOptions): any {
  confine(file, options)
  const { gen, failed } = options.eval(fs.readFileSync(file, 'utf8'), file, 'whole', options.loaded)
  if (failed) {
    refusePackageFile(failed, file)
  }
  return gen
}


type PackageSelf = { main: string, moved?: string }

function packageSelf(file: string, fs: ModuleFs, options: ModuleOptions):
  PackageSelf {
  const gen: any = packageFileGen(file, fs, options)
  const main = gen?.pkg?.main
  const moved = gen?.moved
  return {
    main: 'string' === typeof main && '' !== main ? main : DEFAULT_MAIN,
    ...('string' === typeof moved && '' !== moved ? { moved } : {}),
  }
}


function aliasTarget(
  root: string, key: string, fs: ModuleFs, options: ModuleOptions,
): string | undefined {
  const file = pathJoin(root, PKG_FILE)
  if (!fs.existsSync(file)) {
    return undefined
  }
  const gen: any = packageFileGen(file, fs, options)
  const pkg = gen?.dep?.[key]?.pkg
  return 'string' === typeof pkg && '' !== pkg ? pkg : undefined
}


const DEFAULT_MAIN = 'main.aontu'
