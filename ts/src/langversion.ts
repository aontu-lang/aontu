/* Copyright (c) 2026 Richard Rodger, MIT License */

// THE LANGUAGE A FILE IS WRITTEN IN: its `%aontu = { version: "x.y" }`
// declaration, read as written (rulings 37 and 118 to 121).

import { VERSION } from './aontu'
import { cmpDigits } from './val/numcmp'


const ANNOTATION_NAME = '%aontu'

const MINOR_RE = /^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$/
const RELEASE_RE = /^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$/
const QUOTED_RE = /^["'`]/

const FORM_NOT_MAP = '%aontu must be a map written here, { version: "x.y" }'
const FORM_NO_VERSION = '%aontu names no version: write { version: "x.y" }'
const FORM_NOT_STRING = 'the version must be written as a string, "x.y"'
const FORM_NOT_MINOR = 'the version must be a major and a minor release, "x.y"'


type VersionRefusal = { code: string, msg: string }

type Place = { row: number, col: number }

type AnnotationRefusal = VersionRefusal & { at: Place }

// A version string a parse read, where its token stands.
type AnnotationNote = Place & { src: string, version: string }

let NOTES: AnnotationNote[] | undefined


// The engine's language: its release's major and minor.
function engineVersion(): string {
  return VERSION.split('.').slice(0, 2).join('.')
}


// What the version string says, or undefined for one this engine reads.
function versionRefusal(text: string): VersionRefusal | undefined {
  const m = MINOR_RE.exec(text)
  if (null == m) {
    const r = RELEASE_RE.exec(text)
    return {
      code: 'version_form',
      msg: null == r ? FORM_NOT_MINOR :
        'the version names a full release: write its minor release, "' +
        r[1] + '.' + r[2] + '"',
    }
  }
  const engine = engineVersion()
  const [major, minor] = engine.split('.')
  const c = cmpDigits(m[1], major)
  return 0 < c || (0 === c && 0 < cmpDigits(m[2], minor)) ? {
    code: 'version_newer',
    msg: 'this file is written in language version ' + text +
      ', newer than this engine\'s ' + engine,
  } : undefined
}


// What is wrong in a `%aontu` declaration, at the value, or at its name
// where no one place in this file wrote the value.
function annotationRefusal(
  val: any, name: Place, here: (v: any) => boolean,
): AnnotationRefusal | undefined {
  if (true !== val?.isMap || !here(val)) {
    return { code: 'version_form', msg: FORM_NOT_MAP, at: name }
  }
  const ver = val.peg.version
  if (undefined === ver) {
    return { code: 'version_form', msg: FORM_NO_VERSION, at: name }
  }
  if (true !== ver.isString || !here(ver) || !QUOTED_RE.test(ver.site.src)) {
    return {
      code: 'version_form', msg: FORM_NOT_STRING, at: here(ver) ? ver.site : name,
    }
  }
  const refusal = versionRefusal(ver.peg)
  return undefined === refusal ? undefined : { ...refusal, at: ver.site }
}


// Each version string `parse` reads, for `aontu upgrade` to restate.
function readingAnnotations<T>(notes: AnnotationNote[], parse: () => T): T {
  NOTES = notes
  try {
    return parse()
  }
  finally {
    NOTES = undefined
  }
}

function noteAnnotation(ver: any): void {
  NOTES?.push({ row: ver.site.row, col: ver.site.col, src: ver.site.src, version: ver.peg })
} /* node:coverage ignore next 12 */


export type { AnnotationNote }

export {
  ANNOTATION_NAME,
  annotationRefusal,
  engineVersion,
  noteAnnotation,
  readingAnnotations,
  versionRefusal,
}
