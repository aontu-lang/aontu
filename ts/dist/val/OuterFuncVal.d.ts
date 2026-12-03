import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { FuncBaseVal } from './FuncBaseVal';
declare class OuterFuncVal extends FuncBaseVal {
    isOuterFunc: boolean;
    constructor(spec: ValSpec, ctx?: AontuContext);
    funcname(): string;
    resolve(ctx: AontuContext, args: Val[]): import("./NilVal").NilVal | Val;
}
export { OuterFuncVal, };
