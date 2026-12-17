import { Jsonic } from '@tabnas/jsonic';
import type { Val, AontuOptions } from './type';
import { Site } from './site';
import { RefVal } from './val/RefVal';
export declare function includeFormat(ext: string, textExt?: string[], bytesExt?: string[]): string | undefined;
export declare function widens(ext: string): boolean;
export declare function operandFormat(path: string | undefined): string | undefined;
declare function filedPaths(root: Val): {
    ref: RefVal;
    at: string[];
}[];
declare class Lang {
    jsonic: Jsonic;
    opts: AontuOptions;
    idcount: number | undefined;
    constructor(options?: Partial<AontuOptions>);
    parse(src: string, opts?: Partial<AontuOptions>): Val;
}
export { Lang, Site, filedPaths, };
