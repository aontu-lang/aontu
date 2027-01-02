import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { FuncBaseVal } from './FuncBaseVal';
declare class SuperFuncVal extends FuncBaseVal {
    isSuperFunc: boolean;
    constructor(spec: ValSpec, ctx?: AontuContext);
    make(_ctx: AontuContext, spec: ValSpec): Val;
    funcname(): string;
    deferResolve(_ctx: AontuContext, args?: Val[]): boolean;
    resolve(ctx: AontuContext, args: Val[]): Val;
}
declare function probeOf(ctx: AontuContext, v: any): Val | undefined;
declare function unprobe(v: any): Val;
type Opener = {
    deep: boolean;
    wrap: (v: Val) => Val;
    meet: (a: Val, b: Val) => Val;
    read: (v: Val) => Val | undefined;
};
declare function superOf(ctx: AontuContext, v: any, opens?: Opener): Val;
export { SuperFuncVal, superOf, probeOf, unprobe, };
