import type { ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { Val } from './Val';
declare class NilVal extends Val {
    isNil: boolean;
    isGenable: boolean;
    nil: boolean;
    why: any;
    primary?: Val;
    secondary?: Val;
    msg: string;
    attempt?: string;
    details?: Record<string, any>;
    declaredAt?: string;
    ownPlace?: boolean;
    overKind?: boolean;
    static make: (ctx?: AontuContext, why?: any, av?: Val, bv?: Val, attempt?: string, details?: Record<string, any>) => NilVal;
    constructor(spec?: {
        why?: string;
        msg?: string;
        err?: NilVal | NilVal[] | Error | Error[];
    } | string, ctx?: AontuContext);
    unify(_peer: Val, _ctx: AontuContext): this;
    clone(ctx: AontuContext, spec?: ValSpec): Val;
    get canon(): string;
    get class(): string;
    gen(ctx: AontuContext): undefined;
    superior(): Val;
    inspection(): any;
}
declare const TRIAL_NIL: NilVal;
declare const TRIAL_OVER_KIND: NilVal;
export { NilVal, TRIAL_NIL, TRIAL_OVER_KIND, };
