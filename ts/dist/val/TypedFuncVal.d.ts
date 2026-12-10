import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import type { ScalarType } from '../scalartype';
import { FuncBaseVal } from './FuncBaseVal';
declare class TypedFuncVal extends FuncBaseVal {
    isTypedFunc: boolean;
    stype: ScalarType;
    constructor(stype: ScalarType, spec: ValSpec, ctx?: AontuContext);
    funcname(): string;
    resolve(ctx: AontuContext, args: Val[]): any;
}
declare const TYPED_FUNCS: Record<string, any>;
export { TYPED_FUNCS, TypedFuncVal, };
