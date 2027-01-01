import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { FuncBaseVal } from './FuncBaseVal';
import type { EmitOrigin } from './Val';
type Template = {
    match: Val;
    body: Val;
    replace?: Val;
    esc: string;
    lits: LitSpot[];
    idx: number;
};
type LitSpot = {
    i: number;
    n?: number;
    text?: boolean;
    s: string;
};
type Refusal = {
    code: string;
    details?: Record<string, string>;
    table?: Val;
};
type Pair = [string, string];
type Fail = {
    ref?: string;
    code?: string;
    details?: Record<string, string>;
    waits?: boolean;
};
declare class EmitFuncVal extends FuncBaseVal {
    isEmitFunc: boolean;
    staged: boolean;
    chooses: boolean;
    constructor(spec: ValSpec, ctx?: AontuContext);
    funcname(): string;
    prepare(_ctx: AontuContext, _args: Val[]): null;
    unify(peer: Val, ctx: AontuContext): Val;
    table(ctx: AontuContext): any;
    resolve(ctx: AontuContext, args: Val[]): import("./NilVal").NilVal | Val;
    refuse(ctx: AontuContext, r: Refusal): Val;
    dispatch(ctx: AontuContext, node: Val, templates: Template[]): Template | string;
    replacements(ctx: AontuContext, node: Val, tmpl: Template, fail: Fail): Pair[] | undefined;
    instantiate(ctx: AontuContext, node: Val, tmpl: Template, out: Val[], fail: Fail, mark?: EmitOrigin): void;
}
export { EmitFuncVal, };
