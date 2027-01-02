import type { Val } from './type';
import { sigHooks } from './sig';
import type { ArgSig, GroupSig } from './sig';
type SigArm = {
    kind: 'top' | 'scalar' | 'map' | 'list' | 'constraint' | 'other';
    val: Val;
};
type SigDecl = {
    text: string;
    val: Val;
    arms: SigArm[];
    top: boolean;
};
declare function sigValue(text: string): SigDecl;
declare function sigSlot(fn: string, i: number): ArgSig | undefined;
declare function sigMember(fn: string, i: number): GroupSig | undefined;
declare function sigDecl(fn: string, i: number): SigDecl | undefined;
declare function slotReads(fn: string, i: number, arg: Val): Val | undefined;
declare function countReads(fn: string, i: number, arg: Val): Val | undefined;
declare function settledArg(v: any): boolean;
declare function declFits(decl: SigDecl, arg: any): boolean;
declare function sigTrial(value: Val, arg: Val): boolean;
export type { SigArm, SigDecl, };
export { countReads, declFits, settledArg, sigDecl, sigHooks, sigMember, sigSlot, sigTrial, sigValue, slotReads, };
