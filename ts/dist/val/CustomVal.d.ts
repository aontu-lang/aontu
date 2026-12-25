import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { ScalarVal } from './ScalarVal';
declare class CustomVal extends ScalarVal {
    isCustom: boolean;
    refusal?: [any, string[]];
    constructor(spec: ValSpec, ctx?: AontuContext);
    clone(ctx: AontuContext, spec?: ValSpec): Val;
    get canon(): any;
}
export { CustomVal, };
