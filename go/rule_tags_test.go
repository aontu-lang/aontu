/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"
)

// The gate of the rule tags (docs/shared-spec.md, "Rule tags"), the twin
// of ts/scripts/rule-tags.cjs. test/rule-tags/cases.json holds the two to
// the same findings.

const (
	ruleTag      = "rules:"
	ruleTagBlock = "#" + ruleTag
)

var ruleTagSecondInput = []string{"vet", "verdict", "subsume", "subsumption", "query",
	"why", "patch", "diff", "agentsmd", "fmt-template", "fmt-template-lint",
	"jsonschema-output", "at", "describe", "define", "members", "refs",
	"rename", "actions"}

type ruleTagInput struct {
	Rules    string            `json:"rules"`
	Untagged string            `json:"untagged"`
	Rows     map[string]string `json:"rows"`
	Proved   map[string]string `json:"proved"`
}

type rowTag struct {
	at    string
	rules []string
}

func ruleTagRead(t *testing.T, path ...string) string {
	t.Helper()
	text, err := os.ReadFile(filepath.Join(path...))
	if err != nil {
		t.Fatal(err)
	}
	return strings.ReplaceAll(string(text), "\r\n", "\n")
}

func ruleTagTables(t *testing.T, dir ...string) map[string]string {
	t.Helper()
	path := filepath.Join(dir...)
	entries, err := os.ReadDir(path)
	if err != nil {
		t.Fatal(err)
	}
	out := map[string]string{}
	for _, e := range entries {
		if strings.HasSuffix(e.Name(), ".tsv") && "signature.tsv" != e.Name() {
			out[e.Name()] = ruleTagRead(t, path, e.Name())
		}
	}
	return out
}

func ruleTagCells(text string) [][]string {
	out := [][]string{}
	for _, line := range strings.Split(text, "\n") {
		if "" != line && !strings.HasPrefix(line, "#") {
			out = append(out, strings.Split(line, "\t"))
		}
	}
	return out
}

func ruleTagFirsts(text string) []string {
	out := []string{}
	for _, cell := range ruleTagCells(text) {
		out = append(out, cell[0])
	}
	return out
}

func sortedNames(m map[string]string) []string {
	out := []string{}
	for name := range m {
		out = append(out, name)
	}
	slices.Sort(out)
	return out
}

// Every tag, of a row or of a block of rows, and what is wrong with it.
func rowTags(rows map[string]string) (found []rowTag, wrong []string) {
	for _, file := range sortedNames(rows) {
		block, used := "", false
		done := func() {
			if "" != block && !used {
				wrong = append(wrong, block+" tags no row")
			}
		}
		for i, line := range strings.Split(rows[file], "\n") {
			if rules, is := strings.CutPrefix(line, ruleTagBlock); is {
				done()
				block, used = fmt.Sprintf("%s line %d", file, i+1), false
				found = append(found, rowTag{block, strings.Split(rules, ",")})
				continue
			}
			if "" == line || strings.HasPrefix(line, "#") {
				continue
			}
			used = true
			cell := strings.Split(line, "\t")
			at, from := file+":"+cell[0], 4
			if 1 < len(cell) && slices.Contains(ruleTagSecondInput, cell[1]) {
				from = 5
			}
			for k := from; k < len(cell); k++ {
				if rules, is := strings.CutPrefix(cell[k], ruleTag); is && k == from {
					found = append(found, rowTag{at, strings.Split(rules, ",")})
				} else {
					wrong = append(wrong, at+" has a column that is no tag: "+cell[k])
				}
			}
		}
		done()
	}
	return found, wrong
}

func checkRuleTags(in ruleTagInput) (wrong, without []string, count int) {
	all, listed := ruleTagFirsts(in.Rules), ruleTagFirsts(in.Untagged)
	found, wrong := rowTags(in.Rows)
	tagged, byRow := map[string]bool{}, map[string][]string{}
	for _, tag := range found {
		byRow[tag.at] = tag.rules
		for i := 1; i < len(tag.rules); i++ {
			if tag.rules[i-1] >= tag.rules[i] {
				wrong = append(wrong, tag.at+" does not list its rules in order, each once")
				break
			}
		}
		for _, rule := range tag.rules {
			tagged[rule] = true
			if !slices.Contains(all, rule) {
				wrong = append(wrong, tag.at+" is tagged "+rule+", which is no rule")
			}
		}
	}
	for _, rule := range all {
		if tagged[rule] {
			continue
		}
		without = append(without, rule)
		if !slices.Contains(listed, rule) {
			wrong = append(wrong, "no row is tagged "+rule+", and spec/untagged.tsv does not list it")
		}
	}
	for _, rule := range listed {
		if !slices.Contains(all, rule) {
			wrong = append(wrong, "spec/untagged.tsv lists "+rule+", which is no rule")
		} else if tagged[rule] {
			wrong = append(wrong, "spec/untagged.tsv lists "+rule+", which is tagged")
		}
	}
	for _, module := range sortedNames(in.Proved) {
		for _, cell := range ruleTagCells(in.Proved[module]) {
			row, lacks := cell[0]+":"+cell[1], []string{}
			if 2 < len(cell) {
				for _, rule := range strings.Split(cell[2], ",") {
					if "" != rule && !slices.Contains(byRow[row], rule) {
						lacks = append(lacks, rule)
					}
				}
			}
			if 0 < len(lacks) {
				wrong = append(wrong, row+" is proved by "+strings.Join(lacks, ", ")+
					", and is not tagged so: run node ts/scripts/conformance.cjs tag")
			}
		}
	}
	return wrong, without, len(all) - len(without)
}

func TestEveryRuleTagNamesARule(t *testing.T) {
	wrong, without, tagged := checkRuleTags(ruleTagInput{
		Rules:    ruleTagRead(t, "..", "spec", "rules.tsv"),
		Untagged: ruleTagRead(t, "..", "spec", "untagged.tsv"),
		Rows:     ruleTagTables(t, "..", "test", "spec"),
		Proved:   ruleTagTables(t, "..", "spec", "Conformance", "Rows"),
	})
	t.Logf("%d of %d rules tagged; untagged: %s",
		tagged, tagged+len(without), strings.Join(without, " "))
	for _, w := range wrong {
		t.Error(w)
	}
}

func TestRuleTagGateFindings(t *testing.T) {
	var cases []struct {
		What string `json:"what"`
		ruleTagInput
		Wrong  []string `json:"wrong"`
		Tagged int      `json:"tagged"`
	}
	if err := json.Unmarshal([]byte(ruleTagRead(t, "..", "test", "rule-tags", "cases.json")), &cases); err != nil {
		t.Fatal(err)
	}
	for _, c := range cases {
		wrong, _, tagged := checkRuleTags(c.ruleTagInput)
		if !slices.Equal(wrong, c.Wrong) || tagged != c.Tagged {
			t.Errorf("%s\n want: %d %q\n got:  %d %q", c.What, c.Tagged, c.Wrong, tagged, wrong)
		}
	}
}
