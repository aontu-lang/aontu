import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { FuncBaseVal } from './FuncBaseVal';
export declare function effectiveScrutinee(v: Val): Val;
declare function generates(v: Val): boolean;
declare function defaulted(v: Val): boolean;
declare const given: (v: Val) => boolean;
declare function heldToMatch(ctx: AontuContext, res: Val): void;
declare class MatchFuncVal extends FuncBaseVal {
    isMatchFunc: boolean;
    staged: boolean;
    chooses: boolean;
    private asks?;
    constructor(spec: ValSpec, ctx?: AontuContext);
    clone(ctx: AontuContext, spec?: ValSpec): Val;
    funcname(): string;
    callname(): string;
    prepare(_ctx: AontuContext, _args: Val[]): null;
    hasDefault(): boolean;
    choice(): Val[];
    asked(): Val[];
    readsOwn(): boolean;
    results(ctx: AontuContext): Val[];
    private defaultAt;
    unify(peer: Val, ctx: AontuContext): Val;
    due(ctx: AontuContext): boolean;
    settledOn(ctx: AontuContext): Val | undefined;
    private drive;
    certain(ctx: AontuContext): boolean;
    private taking;
    resolve(ctx: AontuContext, args: Val[]): import("./NilVal").NilVal | Val;
}
declare class KeyedFuncVal extends MatchFuncVal {
    callname(): string;
    get called(): string;
}
export { MatchFuncVal, KeyedFuncVal, defaulted, generates, given, heldToMatch, };
