declare const ENCODE_NAMES: string[];
declare function isEncodeName(v: string): boolean;
declare function textBytes(src: string): number[];
declare function encodedWhy(src: string, name: string): string | undefined;
declare function encodeBytes(bytes: number[], name: string): string;
declare function decodeBytes(src: string, name: string): number[] | undefined;
declare function decodeText(src: string, name: string): [string, boolean];
export { ENCODE_NAMES, isEncodeName, textBytes, encodeBytes, decodeBytes, decodeText, encodedWhy, };
