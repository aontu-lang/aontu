import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { FuncBaseVal } from './FuncBaseVal';
declare class KeyFuncVal extends FuncBaseVal {
    isKeyFunc: boolean;
    constructor(spec: ValSpec, ctx?: AontuContext);
    make(_ctx: AontuContext, spec: ValSpec): Val;
    funcname(): string;
    staged: boolean;
    due(ctx: AontuContext): boolean;
    reads(ctx: AontuContext): {
        here: string[];
        at: number;
    } | undefined;
    level(ctx: AontuContext): {
        here: string[];
        at: number;
        waits: boolean;
    } | Val;
    resolve(ctx: AontuContext, _args: Val[]): Val;
    gen(_ctx: AontuContext): any;
}
export { KeyFuncVal, };
