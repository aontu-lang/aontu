export type ModuleRef = {
    path: string;
    hash?: string;
};
export type ModuleFs = {
    existsSync: (p: string) => boolean;
    readFileSync: (p: string, enc: string) => string;
};
export declare const ALIAS_PREFIX = "alias:";
export declare function parseModuleRef(spec: string): ModuleRef | undefined;
export declare function isAlias(path: string): boolean;
export declare const MODULE_MAX_PATH = 512;
export declare const MODULE_MAX_ELEMS = 32;
export declare function validateModulePath(path: string): string | undefined;
export declare function localFileExt(path: string): string | undefined;
export declare function escapeElem(elem: string): string;
export declare function moduleDir(store: string, path: string): string;
export declare const PKG_FILE = "pkg.aontu";
export declare const LOCK_FILE = "pkg-lock.aontu";
export declare const META_DIR = "aontu_meta";
export declare const VENDOR_DIR = "vendor";
export declare function extName(raw: string): string | undefined;
export type PackageReads = {
    text: string[];
    bytes: string[];
    refused?: string;
    failed?: string;
};
export declare function packageInvalid(file: string, failed: string): string;
export declare const NO_READS: PackageReads;
export declare function packageReads(pkg: any, prefix?: string): PackageReads;
export declare function projectRoots(from: string, fs: ModuleFs, outside?: (dir: string) => boolean): string[];
export declare function lockJson(text: string): string;
export declare function modCacheDir(): string | undefined;
export declare function modCacheDirFor(platform: string, env: Record<string, string | undefined>): string | undefined;
export declare function cacheStoreDir(cache: string, hash: string, pkg: string): string;
export declare function cacheDownloadDir(cache: string, pkg: string): string;
export declare function cacheSeenDir(cache: string, pkg: string): string;
export type LockPins = {
    canon?: string;
    pkg?: string;
};
export declare function lockEntry(root: string, key: string, fs: ModuleFs, options?: ModuleOptions): LockPins | undefined;
export type PackageFile = 'lists' | 'whole';
export type ModuleEval = (src: string, path: string, packageFile?: PackageFile, loaded?: Loaded) => {
    gen?: any;
    hash?: string;
    failed?: string;
};
export type Loaded = {
    verified: Map<string, {
        hash: string;
        depth: number;
    }>;
    importers: Map<string, string[]>;
};
export declare function nothingLoaded(): Loaded;
export declare const MODULE_MAX_DEPTH = 16;
export type ModuleOptions = {
    cache?: string;
    eval: ModuleEval;
    depth?: number;
    loaded: Loaded;
    unpinned?: boolean;
    root?: ModuleRoot;
};
export type ModuleRoot = {
    outside: (path: string) => boolean;
    deny: (path: string) => never;
};
export type ModuleFound = {
    full: string;
    src: string;
};
export declare const MODULE_REFUSAL_CODES: ReadonlySet<string>;
export declare function refuseLocalFile(path: string): never;
export declare function refusePackageExt(refused: string, file: string): never;
export declare function resolveModule(ref: ModuleRef, fromDir: string, fs: ModuleFs, options: ModuleOptions): ModuleFound;
export declare function refusePackageFile(failed: string, file: string): never;
