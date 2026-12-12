/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"regexp"
	"strings"
)

// THE LANGUAGE A FILE IS WRITTEN IN: its `%aontu = { version: "x.y" }`
// declaration, read as written (rulings 37 and 118 to 121).

const annotationName = "%aontu"

var (
	minorRe   = regexp.MustCompile(`^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$`)
	releaseRe = regexp.MustCompile(`^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$`)
	quotedRe  = regexp.MustCompile("^[\"'`]")
)

const (
	formNotMap    = `%aontu must be a map written here, { version: "x.y" }`
	formNoVersion = `%aontu names no version: write { version: "x.y" }`
	formNotString = `the version must be written as a string, "x.y"`
	formNotMinor  = `the version must be a major and a minor release, "x.y"`
)

// annotationNote is a version string a parse read, for Upgrade.
type annotationNote struct {
	at      int
	src     string
	version string
}

const annotationMetaKey = reservedKeyPrefix + "annotations"

// The engine's language: its release's major and minor.
func engineVersion() string {
	major, rest, _ := strings.Cut(VERSION, ".")
	minor, _, _ := strings.Cut(rest, ".")
	return major + "." + minor
}

// Each spells a number with no leading zero, so length orders first.
func cmpDigits(a, b string) int {
	if len(a) != len(b) {
		return len(a) - len(b)
	}
	return strings.Compare(a, b)
}

// What the version string says, or no code for one this engine reads.
func versionRefusal(text string) (code, msg string) {
	m := minorRe.FindStringSubmatch(text)
	if nil == m {
		if r := releaseRe.FindStringSubmatch(text); nil != r {
			return "version_form", `the version names a full release: write its minor release, "` +
				r[1] + "." + r[2] + `"`
		}
		return "version_form", formNotMinor
	}
	engine := engineVersion()
	major, minor, _ := strings.Cut(engine, ".")
	c := cmpDigits(m[1], major)
	if 0 < c || (0 == c && 0 < cmpDigits(m[2], minor)) {
		return "version_newer", "this file is written in language version " + text +
			", newer than this engine's " + engine
	}
	return "", ""
}

// What is wrong in a `%aontu` declaration, at the value, or at its name
// where no one place in this file wrote the value.
func annotationRefusal(node any, name int) (code, msg string, sp int) {
	m, isMap := node.(map[string]any)
	if !isMap || !rawWrittenHere(m) {
		return "version_form", formNotMap, name
	}
	ver, ok := m["version"]
	if !ok {
		return "version_form", formNoVersion, name
	}
	sv, isScalar := ver.(*ScalarVal)
	if !isScalar || KindString != sv.kind || !writtenHere(sv) || !quotedRe.MatchString(sv.srctext()) {
		return "version_form", formNotString, nodePos(ver, name)
	}
	code, msg = versionRefusal(sv.peg.(string))
	return code, msg, sv.pos()
}

// A value this file wrote, not one an include brought.
func writtenHere(v Val) bool {
	_, _, loaded := v.load()
	return "" == v.srcurl() && !loaded && 0 <= v.pos()
}

func rawWrittenHere(m map[string]any) bool {
	_, stamped := m[urlKey]
	_, loaded := m[loadKey]
	return !stamped && !loaded
}

// Where this file wrote a value, or else at the declaration's name.
func nodePos(node any, name int) int {
	switch n := node.(type) {
	case Val:
		if writtenHere(n) {
			return n.pos()
		}
	case map[string]any:
		if p, ok := n[posKey].(int); ok && rawWrittenHere(n) {
			return p
		}
	}
	return name
}
