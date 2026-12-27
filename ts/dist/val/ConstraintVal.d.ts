import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import type { Grammar } from '../formatgrammar';
import type { Inst } from '../regex';
import { FeatureVal } from './FeatureVal';
import { Site } from '../site';
type Bound = {
    v: any;
    open: boolean;
};
type ReAtom = {
    v: any;
    src: string;
    norm: string;
    prog: Inst[];
};
type MustAtom = {
    v: any;
    msg: any;
};
type NofAtom = {
    count: ConstraintState;
    cs: any[];
};
type WhenAtom = {
    c: any;
    t: any;
    e?: any;
};
type ContainsAtom = {
    c: any;
    count: ConstraintState;
};
type FormatAtom = {
    v: any;
    src: string;
    name: string;
    gs?: Grammar[];
};
type RestAtom = {
    t: any;
    covers: any[];
};
type ConstraintState = {
    domain?: Domain;
    kind?: any;
    lo?: Bound;
    hi?: Bound;
    los?: Bound[];
    his?: Bound[];
    neqs: any[];
    mults?: any[];
    res: ReAtom[];
    fmts?: FormatAtom[];
    count?: ConstraintState;
    uniq: boolean;
    uniqBy: string[];
    musts: MustAtom[];
    nofs?: NofAtom[];
    whens?: WhenAtom[];
    contains?: ContainsAtom[];
    rests?: RestAtom[];
    clash?: boolean;
    invalid?: string;
    nonEmpty?: boolean;
    emptyOk?: boolean;
    pathKind?: boolean;
    sites?: Map<any, Site>;
};
declare function normaliseRe(src: string): [string, string];
type Domain = string;
declare function sideBounds(s: {
    lo?: Bound;
    hi?: Bound;
    los?: Bound[];
    his?: Bound[];
}, lower: boolean): Bound[];
declare class ConstraintVal extends FeatureVal {
    isConstraint: boolean;
    cjo: number;
    domain?: Domain;
    kind?: any;
    lo?: Bound;
    hi?: Bound;
    los?: Bound[];
    his?: Bound[];
    neqs: any[];
    mults: any[];
    res: ReAtom[];
    fmts: FormatAtom[];
    count?: ConstraintState;
    uniq: boolean;
    uniqBy: string[];
    musts: MustAtom[];
    nofs: NofAtom[];
    whens: WhenAtom[];
    contains: ContainsAtom[];
    rests: RestAtom[];
    pending?: {
        atom: string;
        args: any[];
    };
    clash?: boolean;
    invalid?: string;
    refusedArg?: boolean;
    invalidWhy?: string;
    overKind?: boolean;
    never?: boolean;
    drove?: {
        pass: object;
        root?: Val;
        at: string;
        view: any[];
        args: any[];
    };
    ahead?: {
        at: string;
        args: any[];
    };
    awaited?: boolean;
    behind?: boolean;
    kept?: 'place' | 'data';
    admits?: string[];
    asked?: string;
    nonEmpty?: boolean;
    emptyOk?: boolean;
    pathKind?: boolean;
    sites: Map<any, Site>;
    constructor(spec: ValSpec & {
        atom?: string;
        state?: ConstraintState;
    }, ctx?: AontuContext);
    refuseArg(): void;
    private fromAtom;
    unify(peer: Val, ctx: AontuContext): Val;
    refuse(ctx?: AontuContext): Val;
    private condition;
    private placed;
    private awaitsData;
    private settle;
    private admit;
    private check;
    private holdOn;
    meetHeld(peer: ConstraintVal, ctx: AontuContext): Val;
    refusalOf(peer: any, ctx?: AontuContext): any;
    private checkRests;
    private checkMusts;
    private mustFails;
    private checkWhens;
    private checkNofs;
    settleContainer(peer: any, ctx: AontuContext): Val;
    private admitContainer;
    private hold;
    private beside;
    private meetKind;
    private meetConstraint;
    private finish;
    private fail;
    private at;
    private overBudget;
    private cloneState;
    allowEmpty(ctx: AontuContext, peer: Val): Val;
    atomArgs(peg: any[]): any[];
    clone(ctx: AontuContext, spec?: ValSpec): Val;
    get canon(): string;
    same(peer: any): boolean;
}
declare function readsPlace(v: any, place: string[]): boolean;
declare function ownRead(v: any, place: string[], ctx?: AontuContext): any;
declare function constraintSubsumesConstraint(g: ConstraintVal, s: ConstraintVal): boolean | 'undecided';
declare function constraintSubsumesKind(g: ConstraintVal, marker: any): boolean;
declare function constraintAdmitsScalar(g: ConstraintVal, scalar: any): boolean | 'undecided';
declare function constraintAdmitsSize(g: ConstraintVal, n: number): boolean;
declare class MinConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
declare class MaxConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
declare class AboveConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
declare class BelowConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
declare class NeqConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
declare class MulofConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
declare class ReConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
declare class FormatConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
declare class MustConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
declare class NofConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
declare class ContainsConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
declare class WhenConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
declare class RestConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
declare class LenConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
declare function nofCounts(n: NofAtom): boolean[];
declare function pendingNof(pending?: {
    atom: string;
    args: any[];
}): NofAtom | undefined;
declare class UniqueConstraintVal extends ConstraintVal {
    constructor(spec: ValSpec, ctx?: AontuContext);
}
export { ownRead, normaliseRe, nofCounts, pendingNof, readsPlace, sideBounds, constraintSubsumesConstraint, constraintSubsumesKind, constraintAdmitsScalar, constraintAdmitsSize, ConstraintVal, MinConstraintVal, MaxConstraintVal, AboveConstraintVal, BelowConstraintVal, NeqConstraintVal, MulofConstraintVal, ReConstraintVal, FormatConstraintVal, LenConstraintVal, UniqueConstraintVal, MustConstraintVal, NofConstraintVal, WhenConstraintVal, ContainsConstraintVal, RestConstraintVal, };
