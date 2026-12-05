import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { FuncBaseVal } from './FuncBaseVal';
declare class PathFuncVal extends FuncBaseVal {
    isPathFunc: boolean;
    prepared: number;
    captured: boolean;
    constructor(spec: ValSpec, ctx?: AontuContext);
    make(_ctx: AontuContext, spec: ValSpec): Val;
    funcname(): string;
    prepare(ctx: AontuContext, args: Val[]): import("./NilVal").NilVal[] | Val[];
    get canon(): string;
    resolve(ctx: AontuContext, args: Val[]): any;
}
export { PathFuncVal, };
