import type { Val, FST, AontuOptions } from './type';
import type { IncludeLoad } from './site';
import { NilVal } from './val/NilVal';
type AontuContextConfig = {
    cc?: number;
    err?: any[];
    explain?: any[] | boolean | null;
    prov?: any;
    reads?: Set<string>;
    fs?: any;
    errfs?: any;
    path?: string[];
    root?: Val;
    seen?: Record<string, number>;
    seenI?: number;
    src?: string;
    srcpath?: string;
    vars?: Record<string, Val>;
    texts?: Record<string, string>;
    vc?: number;
    collect?: boolean;
    opts?: AontuOptions;
    deps?: Record<string, any>;
};
declare class AontuContext {
    root?: Val;
    path: string[];
    vc: number;
    cc: number;
    settle: boolean;
    freeze: boolean;
    vars: Record<string, Val>;
    texts?: Record<string, string>;
    src?: string;
    fs?: FST;
    errfs?: FST;
    seenI: number;
    seen: Record<string, number>;
    collect: boolean;
    probe: boolean;
    genat?: string[];
    plain?: boolean;
    prov?: any;
    reads?: Set<string>;
    err: any[];
    explain: any[] | null;
    srcpath?: string;
    deps: Record<string, any>;
    opts: AontuOptions;
    _pathstr: string | undefined;
    _pathidx: number | undefined;
    _pathmap: Map<string, number>;
    _pathTrie: Map<number, Map<string, {
        idx: number;
        path: string[];
    }>>;
    _keyed: Map<string, boolean>;
    _pathidxNext: {
        n: number;
    };
    _depth: {
        n: number;
    };
    _fixroot: any;
    _tableNames?: Set<string>;
    _ownroot: any;
    _armAt?: Map<string, [Val, Val | undefined, boolean]>;
    _besideAt?: Map<string, [Val | undefined, Val | undefined]>;
    _restAt?: Map<string, Val[]>;
    budget: {
        passes: number;
        revisits: number;
        depth: number;
        alias: number;
        trials: number;
        range: number;
    };
    _trials: {
        n: number;
        memo: Map<string, boolean>;
        range: number;
    };
    manifest: {
        path: string;
        capability: string;
        src?: string;
    }[];
    loads: IncludeLoad[];
    _trialMode?: boolean;
    _matchRead?: boolean;
    _toward?: {
        v: any;
    };
    _childCache?: Map<string, AontuContext>;
    constructor(cfg: AontuContextConfig);
    clone(cfg: {
        root?: Val;
        path?: string[];
        err?: any[];
        collect?: boolean;
        explain?: any[] | boolean | null;
    }): AontuContext;
    turn(same: boolean): void;
    holdArm(path: string[], arm: Val, peer?: Val, own?: boolean): AontuContext;
    holdRest(path: string[], rest: Val[]): AontuContext;
    holdBeside(path: string[], data?: Val, lit?: Val): AontuContext;
    holds(keyed: boolean): void;
    keyedAt(path: string[]): boolean | undefined;
    descend(key: string): AontuContext;
    addopts(opts?: AontuOptions): void;
    adderr(err: NilVal): void;
    errmsg(): string;
    find(path: string[]): Val | undefined;
    get pathidx(): number;
    get pathstr(): string;
}
export { AontuContext, AontuContextConfig };
