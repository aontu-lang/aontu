import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { FuncBaseVal } from './FuncBaseVal';
declare class MaybeFuncVal extends FuncBaseVal {
    isMaybeFunc: boolean;
    forgives: boolean;
    staged: boolean;
    waits: boolean;
    hit: boolean;
    constructor(spec: ValSpec, ctx?: AontuContext);
    funcname(): string;
    prepare(_ctx: AontuContext, _args: Val[]): null;
    unify(peer: Val, ctx: AontuContext): Val;
    due(ctx: AontuContext): boolean;
    private hits;
    get askedAt(): string;
    asksOnly(ctx: AontuContext, path: Val): boolean;
    private read;
    resolve(ctx: AontuContext, args: Val[]): Val;
}
export { MaybeFuncVal, };
