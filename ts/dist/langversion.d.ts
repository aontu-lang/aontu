declare const ANNOTATION_NAME = "%aontu";
type VersionRefusal = {
    code: string;
    msg: string;
};
type Place = {
    row: number;
    col: number;
};
type AnnotationRefusal = VersionRefusal & {
    at: Place;
};
declare function engineVersion(): string;
declare function versionRefusal(text: string): VersionRefusal | undefined;
declare function annotationRefusal(val: any, name: Place, here: (v: any) => boolean): AnnotationRefusal | undefined;
export { ANNOTATION_NAME, annotationRefusal, engineVersion, versionRefusal, };
