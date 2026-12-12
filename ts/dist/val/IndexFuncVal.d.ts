import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { KeyFuncVal } from './KeyFuncVal';
declare class IndexFuncVal extends KeyFuncVal {
    make(_ctx: AontuContext, spec: ValSpec): Val;
    funcname(): string;
    resolve(ctx: AontuContext, _args: Val[]): import("./NilVal").NilVal | Val;
}
export { IndexFuncVal, };
