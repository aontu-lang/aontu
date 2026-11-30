/* Copyright (c) 2025 Richard Rodger, MIT License */

package main

import (
	"bytes"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// The same files and the same expected text as ts/test/cli.test.ts.
var operandFiles = map[string]string{
	"schema.aontu": "name: string\nport: integer & min(1)\ntags: [&: string]\n",
	"d.yaml":       "name: web\nport: 8080\ntags:\n  - a\n  - b\n",
	"d.toml":       "name = \"web\"\nport = 8080\ntags = [\"a\", \"b\"]\n",
	"d.json":       "name: \"web\", port: 8080, tags: [\"a\", \"b\"]\n",
	"d.data":       "name: web\nport: 8080\ntags: [a, b]\n",
	"bad.toml":     "name = \"web\"\nport = 0\ntags = [\"a\", \"b\"]\n",
	"broken.yaml":  "a: [1\nb: 2\n",
	"broken.toml":  "a = [1\n",
	"p.toml":       "port = 1\n",
	"q.aontu":      "port: 1\n",
	"d.yml":        "a: 1\n",
	"d.ini":        "a = 1\n",
	"d.json5":      "{a: 1}\n",
	"d.jsonc":      "{\"a\": 1}\n",
	"d.jsonic":     "a: 1\n",
	"d.jsc":        "a: 1\n",
	"g.yaml":       "a:  1\n#- b:   2\n",
}

var operandCases = []struct {
	args []string
	code int
	text string
}{
	{[]string{"-c", "d.yaml"}, 2, "aontu: d.yaml is yaml data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"fmt", "d.yaml"}, 2, "aontu: d.yaml is yaml data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"-c", "d.yml"}, 2, "aontu: d.yml is yaml data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"fmt", "d.yml"}, 2, "aontu: d.yml is yaml data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"-c", "d.toml"}, 2, "aontu: d.toml is toml data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"fmt", "d.toml"}, 2, "aontu: d.toml is toml data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"-c", "d.ini"}, 2, "aontu: d.ini is ini data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"fmt", "d.ini"}, 2, "aontu: d.ini is ini data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"-c", "d.json5"}, 2, "aontu: d.json5 is json5 data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"fmt", "d.json5"}, 2, "aontu: d.json5 is json5 data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"-c", "d.jsonc"}, 2, "aontu: d.jsonc is jsonc data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"fmt", "d.jsonc"}, 2, "aontu: d.jsonc is jsonc data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"-c", "d.jsonic"}, 2, "aontu: d.jsonic is jsonic data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"fmt", "d.jsonic"}, 2, "aontu: d.jsonic is jsonic data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"-c", "d.jsc"}, 2, "aontu: d.jsc is jsonic data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"fmt", "d.jsc"}, 2, "aontu: d.jsc is jsonic data, not aontu source: fmt and --canon refuse it, and the bare command prints its value as JSON [aontu/operand_data]\n"},
	{[]string{"d.yaml"}, 0, "{\n  \"name\": \"web\",\n  \"port\": 8080,\n  \"tags\": [\n    \"a\",\n    \"b\"\n  ]\n}\n"},
	{[]string{"fmt", "g.yaml"}, 0, "a:  1\n#- b: 2\n"},
	{[]string{"-c", "d.json"}, 0, "{\"name\":\"web\",\"port\":8080,\"tags\":[\"a\",\"b\"]}\n"},
	{[]string{"-c", "d.data"}, 0, "{\"name\":\"web\",\"port\":8080,\"tags\":[\"a\",\"b\"]}\n"},
	{[]string{"vet", "schema.aontu", "d.yaml", "d.toml", "d.json", "d.data"}, 0, "verdict: valid\n"},
	{[]string{"vet", "schema.aontu", "bad.toml"}, 1,
		"verdict: invalid\n\n$.port: constraint [conflict]\n" +
			"  [aontu/constraint]: Cannot unify values at path $.port\n" +
			"  expected: integer&min(1)\n  actual:   0\n  data: bad.toml:-1:-1 (0)\n" +
			"  schema: schema.aontu:2:17 (integer&min(1))\n"},
	{[]string{"broken.yaml"}, 1,
		"[aontu/unexpected]: unexpected character(s): \n\n" +
			"The text is not valid Aontu syntax. The frame points at the\n" +
			"character the parser stopped on; the fault is usually just before\n" +
			"it, and commenting out the suspect lines with # isolates which.\n\n" +
			" unexpected character(s): \n  --> broken.yaml:3:1\n" +
			"  1 | a: [1\n  2 | b: 2\n  3 | \n      ^ unexpected character(s): \n" +
			"  4 | \n  5 | \n\n"},
	{[]string{"vet", "schema.aontu", "broken.toml"}, 1,
		"verdict: invalid\n\n$: syntax [parse]\n" +
			"  [aontu/unexpected]: unexpected character(s): \n" +
			"  data: broken.toml:2:1 (nil)\n"},
	{[]string{"hash", "d.yaml"}, 0, "aon1-6pedjVnb7z2Yp37UYQM7f2pvCrsd3VgmoCvu1Rxgrrc\n"},
	{[]string{"hash", "d.toml"}, 0, "aon1-6pedjVnb7z2Yp37UYQM7f2pvCrsd3VgmoCvu1Rxgrrc\n"},
	{[]string{"hash", "d.data"}, 0, "aon1-6pedjVnb7z2Yp37UYQM7f2pvCrsd3VgmoCvu1Rxgrrc\n"},
	{[]string{"view", "poset", "p.toml", "q.aontu"}, 0,
		"%% aontu subsumption poset  profile=defaults  documents=2  nodes=1\n" +
			"graph BT\n  n0[\"p.toml = q\"]\n"},
	{[]string{"view", "ladder", "--at", "$.port", "p.toml"}, 0,
		"graph TD\n  any((\"any\"))\n  c0[\"1<br/>literal | p.toml:-1:-1\"]\n" +
			"  val{{\"1\"}}\n  any --> c0\n  c0 --> val\n"},
}

func TestADataOperandIsReadByItsExtension(t *testing.T) {
	dir := t.TempDir()
	for name, src := range operandFiles {
		if err := os.WriteFile(filepath.Join(dir, name), []byte(src), 0o600); err != nil {
			t.Fatal(err)
		}
	}
	t.Chdir(dir)
	for _, c := range operandCases {
		var out bytes.Buffer
		code := run(c.args, strings.NewReader(""), &out, &out, false)
		if c.code != code || c.text != out.String() {
			t.Errorf("%v: code %d, want %d\n%q\nwant\n%q", c.args, code, c.code, out.String(), c.text)
		}
	}
}

// Twin: ts/test/cli.test.ts model-why-lists-the-value-a-call-answers.
func TestModelWhyListsTheValueACallAnswers(t *testing.T) {
	dir := t.TempDir()
	if err := os.WriteFile(filepath.Join(dir, "why.aontu"),
		[]byte("a: \"q\"\nx: upper($.a)\nw: lower($.x)\nv: $.x\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	t.Chdir(dir)
	for _, c := range []struct{ path, want string }{
		{"w", "$.w = \"q\"\n  1. \"Q\"  why.aontu:2:4\n  2. lower($.x)  why.aontu:3:4\n"},
		{"v", "$.v = \"Q\"\n  1. \"Q\"  why.aontu:2:4\n  2. $.x  why.aontu:4:4  (ref)\n"},
	} {
		var out bytes.Buffer
		if code := run([]string{"model", "why", c.path, "why.aontu"}, strings.NewReader(""), &out, &out, false); 0 != code || c.want != out.String() {
			t.Errorf("%s: code %d\n%q\nwant\n%q", c.path, code, out.String(), c.want)
		}
	}
}
