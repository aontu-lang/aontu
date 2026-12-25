"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.MODULE_REFUSAL_CODES = exports.MODULE_MAX_DEPTH = exports.NO_READS = exports.VENDOR_DIR = exports.META_DIR = exports.LOCK_FILE = exports.PKG_FILE = exports.MODULE_MAX_ELEMS = exports.MODULE_MAX_PATH = exports.ALIAS_PREFIX = void 0;
exports.parseModuleRef = parseModuleRef;
exports.isAlias = isAlias;
exports.validateModulePath = validateModulePath;
exports.localFileExt = localFileExt;
exports.escapeElem = escapeElem;
exports.moduleDir = moduleDir;
exports.extName = extName;
exports.packageInvalid = packageInvalid;
exports.packageReads = packageReads;
exports.projectRoots = projectRoots;
exports.lockJson = lockJson;
exports.modCacheDir = modCacheDir;
exports.modCacheDirFor = modCacheDirFor;
exports.cacheStoreDir = cacheStoreDir;
exports.cacheDownloadDir = cacheDownloadDir;
exports.cacheSeenDir = cacheSeenDir;
exports.lockEntry = lockEntry;
exports.nothingLoaded = nothingLoaded;
exports.refuseLocalFile = refuseLocalFile;
exports.refusePackageExt = refusePackageExt;
exports.resolveModule = resolveModule;
exports.refusePackageFile = refusePackageFile;
const node_path_1 = require("node:path");
// A package path is `<domain>/<path>` and carries no major (ADR-111).
const MODULE_RE = /^([a-z0-9][a-z0-9-]*(?:\.[a-z0-9][a-z0-9-]*)+(?:\/[A-Za-z0-9._-]+)*)(?:#(aon1-[A-Za-z0-9_-]+))?$/;
const ALIAS_RE = /^(alias:[A-Za-z0-9._-]+)(?:#(aon1-[A-Za-z0-9_-]+))?$/;
exports.ALIAS_PREFIX = 'alias:';
function parseModuleRef(spec) {
    const m = MODULE_RE.exec(spec) ?? ALIAS_RE.exec(spec);
    if (null == m) {
        return undefined;
    }
    return {
        path: m[1],
        ...(null == m[2] ? {} : { hash: m[2] }),
    };
}
function isAlias(path) {
    return path.startsWith(exports.ALIAS_PREFIX);
}
exports.MODULE_MAX_PATH = 512;
exports.MODULE_MAX_ELEMS = 32;
const RESERVED_ELEMS = new Set([
    'con', 'prn', 'aux', 'nul',
    'com1', 'com2', 'com3', 'com4', 'com5', 'com6', 'com7', 'com8', 'com9',
    'lpt1', 'lpt2', 'lpt3', 'lpt4', 'lpt5', 'lpt6', 'lpt7', 'lpt8', 'lpt9',
]);
function validateModulePath(path) {
    if (exports.MODULE_MAX_PATH < path.length) {
        return 'longer than ' + exports.MODULE_MAX_PATH + ' characters';
    }
    const elems = path.split('/');
    if (exports.MODULE_MAX_ELEMS < elems.length) {
        return 'more than ' + exports.MODULE_MAX_ELEMS + ' elements';
    }
    for (const elem of elems) {
        if ('' === elem) {
            return 'an element is empty';
        }
        if (elem.startsWith('.') || elem.endsWith('.')) {
            return 'an element begins or ends with "."';
        }
        if (RESERVED_ELEMS.has(elem.split('.')[0].toLowerCase())) {
            return 'an element is a reserved device name';
        }
    }
    return undefined;
}
// The final element of a routed path, when it carries an extension the
// include table knows, was meant as a file: the commonest mistake once
// the major left the name (ADR-111), so it gets its own message.
function localFileExt(path) {
    const last = path.split('/').pop();
    const m = /\.([^.]+)$/.exec(last);
    return null == m ? undefined : m[1].toLowerCase();
}
function escapeElem(elem) {
    return elem.replace(/[A-Z]/g, (c) => '!' + c.toLowerCase());
}
// The directory a key lives at under a store: one directory per
// element, uppercase escaped; an alias under `alias/<name>`, which no
// package path can spell because a domain carries a dot.
function moduleDir(store, path) {
    const elems = isAlias(path) ?
        ['alias', path.slice(exports.ALIAS_PREFIX.length)] : path.split('/');
    return (0, node_path_1.join)(store, ...elems.map(escapeElem));
}
exports.PKG_FILE = 'pkg.aontu';
exports.LOCK_FILE = 'pkg-lock.aontu';
exports.META_DIR = 'aontu_meta';
exports.VENDOR_DIR = 'vendor';
// ASCII alone, where trim() and toLowerCase() read Unicode.
const EXT_AS_WRITTEN = /^[ \t\n\r\f\v]*\.?([A-Za-z0-9]+)[ \t\n\r\f\v]*$/;
function extName(raw) {
    const m = EXT_AS_WRITTEN.exec(raw);
    return null == m ? undefined : m[1].toLowerCase();
}
// Why a package file cannot say what it declares.
function packageInvalid(file, failed) {
    return 'package file does not evaluate: ' + file + ' (' + failed + ')';
}
exports.NO_READS = { text: [], bytes: [] };
// A manifest restates the lists at its top level, with no prefix.
function packageReads(pkg, prefix = 'pkg.') {
    const lists = [];
    for (const field of ['text_ext', 'bytes_ext']) {
        const list = pkg?.[field] ?? [];
        const exts = Array.isArray(list) ?
            list.map((e) => 'string' === typeof e ? extName(e) : undefined) : [undefined];
        if (exts.includes(undefined)) {
            return { ...exports.NO_READS, refused: prefix + field + ' (not a list of extensions)' };
        }
        lists.push(exts);
    }
    const [text, bytes] = lists;
    const both = text.find((e) => bytes.includes(e));
    return undefined === both ? { text, bytes } :
        { ...exports.NO_READS, refused: prefix + 'bytes_ext (' + both + ' is in ' + prefix + 'text_ext too)' };
}
// Under a root, a document outside it is in no project at all.
function projectRoots(from, fs, outside = () => false) {
    const roots = [];
    for (let dir = from; !outside(dir); dir = (0, node_path_1.dirname)(dir)) {
        if (fs.existsSync((0, node_path_1.join)(dir, exports.PKG_FILE))) {
            roots.push(dir);
        }
        if ((0, node_path_1.dirname)(dir) === dir) {
            break;
        }
    }
    return 0 < roots.length || outside(from) ? roots : [from];
}
// The projects whose lockfiles and vendor trees answer for an import
// written in `from`, innermost first. The package `from` is in is not
// one of them where a project imported or vendored it.
function answering(from, roots, loaded) {
    for (let dir = from;; dir = (0, node_path_1.dirname)(dir)) {
        const importers = loaded.importers.get(dir);
        if (undefined !== importers) {
            return importers;
        }
        if ((0, node_path_1.dirname)(dir) === dir) {
            break;
        }
    }
    const vendored = (dir) => roots.some((r) => dir.startsWith((0, node_path_1.join)(r, exports.META_DIR, exports.VENDOR_DIR) + node_path_1.sep));
    return roots.filter((r) => !vendored(r));
}
function lockJson(text) {
    return text
        .split('\n')
        .filter((line) => !line.trimStart().startsWith('#'))
        .join('\n');
}
function modCacheDir() {
    return modCacheDirFor(process.platform, process.env);
}
function modCacheDirFor(platform, env) {
    const xdg = env.XDG_CACHE_HOME;
    if ('string' === typeof xdg && '' !== xdg) {
        return (0, node_path_1.join)(xdg, 'aontu', 'pkg');
    }
    const home = env.HOME;
    if ('string' === typeof home && '' !== home) {
        return (0, node_path_1.join)(home, '.cache', 'aontu', 'pkg');
    }
    if ('win32' === platform) {
        const local = env.LOCALAPPDATA;
        if ('string' === typeof local && '' !== local) {
            return (0, node_path_1.join)(local, 'aontu', 'pkg');
        }
    }
    return undefined;
}
// The user cache's trees.
function cacheStoreDir(cache, hash, pkg) {
    return moduleDir((0, node_path_1.join)(cache, 'store', hash), pkg);
}
function cacheDownloadDir(cache, pkg) {
    return (0, node_path_1.join)(moduleDir((0, node_path_1.join)(cache, 'download'), pkg), '@v');
}
function cacheSeenDir(cache, pkg) {
    return moduleDir((0, node_path_1.join)(cache, 'seen'), pkg);
}
function lockEntry(root, key, fs, options) {
    const file = (0, node_path_1.join)(root, exports.META_DIR, exports.LOCK_FILE);
    if (!fs.existsSync(file)) {
        return undefined;
    }
    confine(file, options);
    let lock;
    try {
        lock = JSON.parse(lockJson(fs.readFileSync(file, 'utf8')));
    }
    catch {
        return undefined;
    }
    const entry = lock?.lock?.[key];
    if (null == entry || 'object' !== typeof entry) {
        return undefined;
    }
    return {
        ...('string' === typeof entry.canon ? { canon: entry.canon } : {}),
        ...('string' === typeof entry.pkg ? { pkg: entry.pkg } : {}),
    };
}
function nothingLoaded() {
    return { verified: new Map(), importers: new Map() };
}
exports.MODULE_MAX_DEPTH = 16;
// A file inside the root whose real path leaves it is refused unread.
function confine(file, options) {
    if (options?.root?.outside(file)) {
        options.root.deny(file);
    }
}
// A project further out is not read once an inner one answers.
function innermost(roots, answer) {
    for (const root of roots) {
        const found = answer(root);
        if (undefined !== found) {
            return found;
        }
    }
    return undefined;
}
exports.MODULE_REFUSAL_CODES = new Set([
    'module_path', 'module_missing', 'module_integrity', 'module_depth',
    'module_local', 'module_moved', 'module_unpinned', 'package_invalid',
]);
function refuse(code, message) {
    const err = new Error(message);
    err.code = code;
    throw err;
}
function refuseLocalFile(path) {
    return refuse('module_local', 'local files need a ./ prefix: ' + path + ' (write @"./' + path + '")');
}
function refusePackageExt(refused, file) {
    return refuse('package_ext', 'package extensions: ' + refused + ', in ' + file);
}
function resolveModule(ref, fromDir, fs, options) {
    const alias = isAlias(ref.path);
    const badpath = alias ? undefined : validateModulePath(ref.path);
    if (undefined !== badpath) {
        refuse('module_path', 'module path: ' + ref.path + ' (' + badpath + ')');
    }
    if (exports.MODULE_MAX_DEPTH <= (options.depth ?? 0)) {
        refuse('module_depth', 'module depth: ' + ref.path +
            ' (verification nested past ' + exports.MODULE_MAX_DEPTH + ')');
    }
    const enclosing = projectRoots(fromDir, fs, options.root?.outside);
    const roots = answering(fromDir, enclosing, options.loaded);
    const locked = innermost(roots, (r) => lockEntry(r, ref.path, fs, options));
    const expect = ref.hash ?? locked?.canon;
    // The store is keyed by hash AND package path; an alias names its
    // package in the lockfile, else in the package file that declares it,
    // which may be the importing package's own.
    const pkg = alias ?
        (locked?.pkg ?? innermost(enclosing, (r) => aliasTarget(r, ref.path, fs, options))) :
        ref.path;
    if (alias && null == pkg) {
        refuse('module_missing', 'alias not declared: ' + ref.path + ' (declare it under dep in ' +
            exports.PKG_FILE + ')');
    }
    const stores = roots.map((r) => moduleDir((0, node_path_1.join)(r, exports.META_DIR, exports.VENDOR_DIR), ref.path));
    if (null != options.cache && null != expect) {
        stores.push(cacheStoreDir(options.cache, expect, pkg));
    }
    const dir = stores.find((d) => fs.existsSync((0, node_path_1.join)(d, exports.PKG_FILE)));
    if (undefined === dir) {
        refuse('module_missing', 'module not fetched: ' + ref.path + ' (run: aontu sync)');
    }
    options.loaded.importers.set(dir, roots);
    // The package's own file names its entry and says whether it moved.
    // Read with the evaluator rather than a regexp: a package file is
    // ordinary Aontu, and the language reading its own metadata is the
    // point.
    const self = packageSelf((0, node_path_1.join)(dir, exports.PKG_FILE), fs, options);
    if (null != self.moved) {
        refuse('module_moved', 'module moved: ' + ref.path + ' (now ' + self.moved +
            '; import that instead, nothing follows a move)');
    }
    const full = (0, node_path_1.join)(dir, self.main);
    if (!fs.existsSync(full)) {
        refuse('module_missing', 'module not fetched: ' + ref.path + ' (run: aontu sync)');
    }
    confine(full, options);
    if (null == expect && true !== options.unpinned) {
        refuse('module_unpinned', 'module not pinned: ' + ref.path + ' (run: aontu sync)');
    }
    const src = fs.readFileSync(full, 'utf8');
    if (null != expect) {
        // VERIFICATION IS ALWAYS LOCAL. The repository's manifest is a
        // claim; what decides is the hash of the module as it is on this
        // machine, recomputed now.
        const depth = options.depth ?? 0;
        const { verified } = options.loaded;
        const id = [...roots, full].join('\n');
        let got = verified.get(id);
        if (null == got || got.depth < depth) {
            got = { hash: options.eval(src, full, undefined, options.loaded).hash, depth };
        }
        if (got.hash !== expect) {
            refuse('module_integrity', 'module integrity: ' + ref.path +
                ' expected ' + expect + ' got ' + got.hash);
        }
        verified.set(id, got);
    }
    return { full, src };
}
function refusePackageFile(failed, file) {
    return refuse('package_invalid', packageInvalid(file, failed));
}
function packageFileGen(file, fs, options) {
    confine(file, options);
    const { gen, failed } = options.eval(fs.readFileSync(file, 'utf8'), file, 'whole', options.loaded);
    if (failed) {
        refusePackageFile(failed, file);
    }
    return gen;
}
function packageSelf(file, fs, options) {
    const gen = packageFileGen(file, fs, options);
    const main = gen?.pkg?.main;
    const moved = gen?.moved;
    return {
        main: 'string' === typeof main && '' !== main ? main : DEFAULT_MAIN,
        ...('string' === typeof moved && '' !== moved ? { moved } : {}),
    };
}
function aliasTarget(root, key, fs, options) {
    const file = (0, node_path_1.join)(root, exports.PKG_FILE);
    if (!fs.existsSync(file)) {
        return undefined;
    }
    const gen = packageFileGen(file, fs, options);
    const pkg = gen?.dep?.[key]?.pkg;
    return 'string' === typeof pkg && '' !== pkg ? pkg : undefined;
}
const DEFAULT_MAIN = 'main.aontu';
//# sourceMappingURL=mod.js.map