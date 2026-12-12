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
type AnnotationNote = Place & {
    src: string;
    version: string;
};
declare function engineVersion(): string;
declare function versionRefusal(text: string): VersionRefusal | undefined;
declare function annotationRefusal(val: any, name: Place, here: (v: any) => boolean): AnnotationRefusal | undefined;
declare function readingAnnotations<T>(notes: AnnotationNote[], parse: () => T): T;
declare function noteAnnotation(ver: any): void;
export type { AnnotationNote };
export { ANNOTATION_NAME, annotationRefusal, engineVersion, noteAnnotation, readingAnnotations, versionRefusal, };
