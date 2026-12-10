/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"regexp"
	"sort"
	"strings"
)

// A FILE BROUGHT TO THE ENGINE'S LANGUAGE (LV3, ruling 129) by the
// smallest edit. The table of translations is empty: no form changes.
// Mirrors ts/src/upgrade.ts.

// SourceUpgradeReport is the text Upgrade writes, or why there is none.
type SourceUpgradeReport struct {
	Changed bool         `json:"changed"`
	Errors  []VetFinding `json:"errors,omitempty"`
	Text    string       `json:"text"`
	Verdict string       `json:"verdict"`
}

var (
	upgradeEOLRe    = regexp.MustCompile(`\r\n?|\n`)
	upgradeLineRe   = regexp.MustCompile(`^[ \t]*([^\r\n]*)(\r\n?|\n)?`)
	upgradeEndsRe   = regexp.MustCompile(`^[ \t]*(?:#[^\r\n]*)?(\r\n?|\n)`)
	upgradeIndentRe = regexp.MustCompile(`^[ \t]*`)
)

// Upgrade brings one file to the engine's language. It parses as Format
// does, so no include is followed.
func (a *Aontu) Upgrade(src string) SourceUpgradeReport {
	formatMu.Lock()
	defer formatMu.Unlock()

	src = toValidSource(src)
	toks := []fmtTok{}
	notes := []annotationNote{}
	if _, perr := formatParse(src, a.File, &toks, &notes); nil != perr {
		return SourceUpgradeReport{
			Verdict: "error",
			Errors:  []VetFinding{parseFinding(a.File, VetRoleData, perr)},
		}
	}
	version := engineVersion()
	if 0 < len(notes) {
		text := upgradeRestated(src, notes, version)
		return SourceUpgradeReport{Verdict: "upgraded", Text: text, Changed: text != src}
	}
	text := upgradeDeclared(src, toks, `%aontu = version: "`+version+`"`)
	if _, perr := formatParse(text, a.File, nil, nil); nil != perr {
		return SourceUpgradeReport{Verdict: "error", Errors: []VetFinding{upgradePlaceFinding()}}
	}
	return SourceUpgradeReport{Verdict: "upgraded", Text: text, Changed: true}
}

// Each older version names the engine's, in its own quotes.
func upgradeRestated(src string, notes []annotationNote, version string) string {
	older := map[int]string{}
	for _, n := range notes {
		if version != n.version {
			older[n.at] = n.src
		}
	}
	at := make([]int, 0, len(older))
	for p := range older {
		at = append(at, p)
	}
	sort.Sort(sort.Reverse(sort.IntSlice(at)))
	text := src
	for _, p := range at {
		tok := older[p]
		text = text[:p] + tok[:1] + version + tok[:1] + text[p+len(tok):]
	}
	return text
}

// In the braces of a file that is one map in braces, else first, or below
// an opening comment block a blank line ends: a comment keeps its entry.
func upgradeDeclared(src string, toks []fmtTok, decl string) string {
	if ob := upgradeBracedRoot(toks); -1 < ob {
		return upgradeInBraces(src, ob+1, decl)
	}
	eol := "\n"
	if m := upgradeEOLRe.FindString(src); "" != m {
		eol = m
	}
	end := 0
	for {
		m := upgradeLineRe.FindStringSubmatch(src[end:])
		if !strings.HasPrefix(m[1], "#") {
			if 0 == end || "" != m[1] {
				return decl + eol + src
			}
			return src[:end] + decl + eol + src[end:]
		}
		if "" == m[2] {
			return src + eol + decl
		}
		end += len(m[0])
	}
}

// The brace that opens a file whose last token closes it, or -1.
func upgradeBracedRoot(toks []fmtTok) int {
	sig := []fmtTok{}
	for _, t := range toks {
		if "#CM" != t.name && "#LN" != t.name {
			sig = append(sig, t)
		}
	}
	depth, close := 0, -1
	for i, t := range sig {
		if "#OB" == t.name {
			depth++
		} else if "#CB" == t.name {
			depth--
		}
		if 0 == depth {
			close = i
			break
		}
	}
	if 0 < len(sig) && "#OB" == sig[0].name && close == len(sig)-1 {
		return sig[0].sI
	}
	return -1
}

// Its own line after a brace that ends its line, else before the entry.
func upgradeInBraces(src string, p int, decl string) string {
	if m := upgradeEndsRe.FindStringSubmatch(src[p:]); nil != m {
		q := p + len(m[0])
		return src[:q] + upgradeIndentRe.FindString(src[q:]) + decl + m[1] + src[q:]
	}
	q := p + len(upgradeIndentRe.FindString(src[p:]))
	sep := ", "
	if strings.HasPrefix(src[q:], "}") {
		sep = ""
	}
	return src[:q] + decl + sep + src[q:]
}

func upgradePlaceFinding() VetFinding {
	return VetFinding{
		Class:    "parse",
		Code:     "version_place",
		Message:  "the top level of this file is not a map, so %aontu cannot be declared in it",
		Path:     "$",
		Severity: "error",
		Sites:    []VetSite{},
	}
}
