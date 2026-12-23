/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"encoding/json"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
)

type vetEvalRow struct {
	file, name, schema, data string
	noFill, exact            bool
	trust                    *TrustOptions
}

func loadVetEvalRows(t *testing.T) []vetEvalRow {
	t.Helper()
	specDir := filepath.Join("..", "test", "spec")
	entries, err := os.ReadDir(specDir)
	if err != nil {
		t.Fatalf("cannot read spec dir %s: %v", specDir, err)
	}
	rows := []vetEvalRow{}
	for _, e := range entries {
		if e.IsDir() || !strings.HasSuffix(e.Name(), ".tsv") {
			continue
		}
		raw, err := os.ReadFile(filepath.Join(specDir, e.Name()))
		if err != nil { //coverage:ignore ReadDir just listed the file
			t.Fatalf("cannot read %s: %v", e.Name(), err)
		}
		for _, line := range strings.Split(string(raw), "\n") {
			line = strings.TrimSuffix(line, "\r")
			if "" == line || strings.HasPrefix(line, "#") {
				continue
			}
			parts := strings.Split(line, "\t")
			if 5 > len(parts) || "vet" != parts[1] {
				continue
			}
			var expect struct {
				Opts struct {
					At           string `json:"at"`
					Closed       bool   `json:"closed"`
					Partial      bool   `json:"partial"`
					MaxErrors    *int   `json:"maxErrors"`
					NoFill       bool   `json:"noFill"`
					ExactNumbers bool   `json:"exactNumbers"`
					Trust        *struct {
						Budget TrustBudget `json:"budget"`
					} `json:"trust"`
				} `json:"opts"`
			}
			if err := json.Unmarshal(
				[]byte(unescapeSpec(parts[4])), &expect); err != nil {
				//coverage:ignore the spec runner rejects a malformed cell first
				t.Fatalf("%s:%s: %v", e.Name(), parts[0], err)
			}
			o := expect.Opts
			if "" != o.At || o.Closed || o.Partial || nil != o.MaxErrors {
				continue
			}
			schema, data := unescapeSpec(parts[2]), unescapeSpec(parts[3])
			// A row naming the shared fixtures loads files, and the
			// one-document form would resolve them from a different
			// base -- a difference in the TEST rather than the engines.
			if strings.Contains(schema, "__FIXTURES__") ||
				strings.Contains(data, "__FIXTURES__") {
				continue
			}
			row := vetEvalRow{file: e.Name(), name: parts[0],
				schema: schema, data: data, noFill: o.NoFill, exact: o.ExactNumbers}
			if nil != o.Trust {
				row.trust = &TrustOptions{Budget: o.Trust.Budget}
			}
			rows = append(rows, row)
		}
	}
	return rows
}

var vetEvalDeclRe = regexp.MustCompile(
	`(?m)^[ \t]*(%[A-Za-z_][A-Za-z0-9_-]*)[ \t]*=`)

// A NAME DECLARED IN BOTH has no single-document spelling either:
// concatenation makes the second a REdeclaration, which asks a
// different question from a name scoped to each document.
func vetEvalSharesDecl(schema, data string) bool {
	both := map[string]bool{}
	for _, m := range vetEvalDeclRe.FindAllStringSubmatch(schema, -1) {
		both[m[1]] = true
	}
	for _, m := range vetEvalDeclRe.FindAllStringSubmatch(data, -1) {
		if both[m[1]] {
			return true
		}
	}
	return false
}

func vetEvalUnion(schema, data string) string {
	if vetEvalSharesDecl(schema, data) {
		return ""
	}
	if vetEvalStatements(schema) && vetEvalStatements(data) {
		return schema + "\n" + data + "\n"
	}
	if strings.Contains(schema, "$.") || strings.Contains(data, "$.") {
		return ""
	}
	return vetEvalWrap(schema) + "\n" + vetEvalWrap(data) + "\n"
}

// vetEvalStatements reports whether the source is written as key
// statements at the root, rather than as one literal.
func vetEvalStatements(src string) bool {
	t := strings.TrimSpace(src)
	if strings.HasPrefix(t, "{") || strings.HasPrefix(t, "[") {
		return false
	}
	v, err := New().Unify(src)
	if nil != err || nil == v {
		return false
	}
	_, isMap := v.(*MapVal)
	return isMap
}

func vetEvalWrap(src string) string {
	t := strings.TrimSpace(src)
	if strings.HasPrefix(t, "{") || strings.HasPrefix(t, "[") {
		return "veteval: " + t
	}
	if vetEvalStatements(src) {
		return "veteval: {\n" + src + "\n}"
	}
	return "veteval: (" + t + ")"
}

// Under --no-fill or --exact-numbers the data is a value read its own
// way, so the one-document form is the meet of the schema's parse and the
// data's, and --no-fill asks the admission trial.
func vetEvalByValue(row vetEvalRow) bool {
	sval, err := New().Parse(row.schema)
	if nil != err {
		return false
	}
	da := New()
	da.ExactNumbers = row.exact
	dval, err := da.Parse(row.data)
	if nil != err {
		return false
	}
	if row.noFill {
		return Admits(sval, dval)
	}
	met, held := settledMeet(sval, dval)
	if !held {
		return false
	}
	_, ok := generatedOf(met, "")
	return ok
}

func TestVetEqualsEval(t *testing.T) {
	rows := loadVetEvalRows(t)

	// A filter that quietly matched nothing would make every assertion
	// below vacuous, and a vacuous differential check is worse than
	// none: it reads as coverage.
	if 20 >= len(rows) {
		t.Fatalf("vet rows found: %d", len(rows))
	}

	disagree := []string{}
	skipped := 0
	for _, row := range rows {
		report := Vet(row.schema, row.data, &VetOptions{SchemaURL: "schema",
			DataURL: "data", NoFill: row.noFill, ExactNumbers: row.exact,
			Trust: row.trust})
		vetAccepts := VetValid == report.Verdict

		var evalOK bool
		if row.noFill || row.exact {
			evalOK = vetEvalByValue(row)
		} else {
			one := vetEvalUnion(row.schema, row.data)
			if "" == one {
				skipped++
				continue
			}
			a := New()
			a.Trust = row.trust
			out, err := a.Generate(one)
			evalOK = nil == err && nil != out
		}

		if vetAccepts != evalOK {
			verb := "refuses"
			if evalOK {
				verb = "generates"
			}
			disagree = append(disagree,
				row.file+":"+row.name+" vet="+report.Verdict+" eval="+verb+
					" | schema: "+strings.ReplaceAll(row.schema, "\n", "\\n")+
					" | data: "+strings.ReplaceAll(row.data, "\n", "\\n"))
		}
	}

	if 0 < len(disagree) {
		t.Fatalf("vet and eval disagree on %d row(s):\n%s",
			len(disagree), strings.Join(disagree, "\n"))
	}

	// A skip list that quietly grew to swallow the corpus would leave
	// this green over nothing, so the proportion is bounded too.
	if skipped*4 >= len(rows) {
		t.Fatalf("too many rows have no single-document spelling: %d of %d",
			skipped, len(rows))
	}
}

// Twin: ts/test/veteval.test.ts a-mark-hides-nothing-from-an-admission.
func TestAMarkHidesNothingFromAnAdmission(t *testing.T) {
	for _, c := range []struct {
		trial, value string
		admitted     bool
	}{
		{"type({a: integer})", "{a: 1}", true},
		{"type({a: integer})", "{a: \"s\"}", false},
		{"hide(integer)", "1", true},
		{"{a: type(1)}", "{a: 1}", true},
		{"{a: hide(2)}", "{a: 1}", false},
		{"{a: 1, b: type(integer)}", "{a: 1}", false},
		{"{&: type(integer)}", "{a: \"s\"}", false},
		{"*type({a: 1}) | string", "{a: 1}", true},
		{"close(type({a: 1}) & {})", "{a: 1}", true},
		{"[1, hide(2)]", "[1]", true},
		{"type([&: integer])", "[1, 2]", true},
		{"{a: integer}", "hide({a: 1})", true},
		{"{a: 1, b: *2}", "hide({a: 1})", false},
	} {
		trial, terr := New().Parse(c.trial)
		value, verr := New().Parse(c.value)
		if nil != terr || nil != verr {
			t.Fatalf("%s over %s: %v %v", c.trial, c.value, terr, verr)
		}
		if got := Admits(trial, value); c.admitted != got {
			t.Errorf("%s over %s: %t, want %t", c.trial, c.value, got, c.admitted)
		}
	}
}
