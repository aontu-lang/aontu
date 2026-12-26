import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { FuncBaseVal } from './FuncBaseVal';
declare function mayBag(v: any): boolean;
declare function arrived(ctx: AontuContext, v: Val, lent?: boolean): Val;
declare class CloseFuncVal extends FuncBaseVal {
    isCloseFunc: boolean;
    arrives: boolean;
    lent: boolean;
    joined: boolean;
    constructor(spec: ValSpec, ctx?: AontuContext);
    make(_ctx: AontuContext, spec: ValSpec): Val;
    clone(ctx: AontuContext, spec?: ValSpec): Val;
    funcname(): string;
    get canon(): any;
    get framed(): string;
    resolve(ctx: AontuContext, args: Val[]): any;
}
export { CloseFuncVal, arrived, mayBag, };
