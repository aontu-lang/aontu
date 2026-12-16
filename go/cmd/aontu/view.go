/* Copyright (c) 2026 Richard Rodger, MIT License */

// THE VIEWS (sketch/VIEWS.0.md, the Go side of ts/src/cli.ts):
// the figure on stdout, the loss report on stderr, and --out / --check
// / --strict around them.

package main

import (
	"bytes"
	"encoding/json"
	"io"
	"os"
	"path/filepath"
	"strconv"
	"strings"

	aontu "github.com/aontu-lang/aontu/go"
)

const viewHelp = "aontu view <kind> [options] <file>... (try --help)"

var viewKinds = []string{"doc", "lattice", "tree", "matrix", "graph", "layer", "sets", "layers", "ladder", "poset",
	"state", "sequence", "lane", "treemap"}

var viewProfiles = []string{"text", "mermaid", "dot", "er", "svg"}

var viewEdges = []string{"upward", "all", "none"}

// The styles the command accepts (VIEWS.0.md, "7. Styling"). `auto` is
// here and NOT a value the library takes: resolving it means knowing
// whether stdout is a terminal, which is the command's to know and the
// library's never -- the same division SetColor already draws for the
// error frames.
var viewStyles = []string{"auto", "none", "ansi", "css"}

func viewStyleFor(asked, as string, stdout io.Writer) string {
	if "" != asked && "auto" != asked {
		return asked
	}
	if "text" == as && nil == colorFor(stdout) && "" == os.Getenv("NO_COLOR") {
		return "ansi"
	}
	return ""
}

// The figure was drawn (0, `lossy` included: the loss report says what
// it could not draw, and --strict is the gate on that), or the document
// could not be drawn (4). An EMPTY figure is a drawing, not a failure:
// a model with no links has nothing to draw, honestly.
var viewExit = map[string]int{
	"rendered": 0,
	"lossy":    0,
	"error":    4,
}

// The refusals that are USAGE, not the document's fault: exit 2.
var viewUsageCodes = map[string]bool{
	"view_kind_unknown": true, "view_profile_unknown": true,
	"view_rows_exceeded": true, "view_at_required": true,
	"view_sets_required": true, "view_group_required": true,
	"view_document_shape": true,
	"view_style_profile":  true, "view_style_unknown": true,
	"view_steps_required": true, "view_split_kind": true,
	"view_part_names": true,
}

func hasString(list []string, s string) bool {
	for _, x := range list {
		if x == s {
			return true
		}
	}
	return false
}

func runView(argv []string, stdout, stderr io.Writer) int {
	argv, trust, trustOK := takeTrust(argv, stderr)
	if !trustOK {
		return 2
	}
	var rest []string
	format := "text"
	out := ""
	check := false
	strict := false
	relations := []string{}
	roots := []string{}
	opts := aontu.ViewOptions{}

	valued := map[string]*string{
		"--as": &opts.As, "--at": &opts.At, "--order": &opts.Order,
		"--group-by": &opts.GroupBy, "--label": &opts.Label,
		"--sets": &opts.Sets, "--member": &opts.Member,
		"--universe": &opts.Universe, "--profile": &opts.Profile,
		"--views": &opts.Views, "--edges": &opts.Edges,
		"--of": &opts.Of, "--columns": &opts.Columns,
		"--count-by": &opts.CountBy, "--split-by": &opts.SplitBy,
		"--steps": &opts.Steps, "--from": &opts.From, "--to": &opts.To,
		"--size": &opts.Size,
	}
	flagged := map[string]*bool{
		"--closure": &opts.Closure, "--ghosts": &opts.Ghosts,
		"--counts": &opts.Counts, "--collapse": &opts.Collapse,
		"--split-roots": &opts.SplitRoots,
	}
	// The style ASKED FOR, which may be `auto` -- a word ViewOptions
	// does not carry, because resolving it is the command's job.
	style := ""
	// The first option that shapes one figure, which a view document
	// refuses: its declarations shape their own.
	figureFlag := ""
	figure := func(flag string) {
		if "" == figureFlag {
			figureFlag = flag
		}
	}
	counted := map[string]*int{
		"--max-rows": &opts.MaxRows, "--max-cols": &opts.MaxCols,
		"--min-degree": &opts.MinDegree, "--min-size": &opts.MinSize,
		"--depth": &opts.Depth, "--budget": &opts.Budget,
	}

	for i := 0; i < len(argv); i++ {
		arg := argv[i]
		switch {
		case "-h" == arg, "--help" == arg:
			io.WriteString(stdout, helpText)
			return 0
		case "--format" == arg:
			i++
			if len(argv) <= i || ("text" != argv[i] && "json" != argv[i]) {
				io.WriteString(stderr, "aontu: --format needs text or json\n")
				return 2
			}
			format = argv[i]
		case "--relation" == arg:
			i++
			if len(argv) <= i || "" == argv[i] {
				io.WriteString(stderr, "aontu: --relation needs a name\n")
				return 2
			}
			relations = append(relations, argv[i])
			figure(arg)
		case "--root" == arg:
			i++
			if len(argv) <= i {
				io.WriteString(stderr, "aontu: --root needs a node path\n")
				return 2
			}
			roots = append(roots, argv[i])
			figure(arg)
		case "-o" == arg, "--out" == arg:
			i++
			if len(argv) <= i {
				io.WriteString(stderr, "aontu: --out needs a file\n")
				return 2
			}
			out = argv[i]
			figure("--out")
		case "--style" == arg:
			i++
			if len(argv) <= i || !hasString(viewStyles, argv[i]) {
				io.WriteString(stderr,
					"aontu: --style needs one of "+strings.Join(viewStyles, ", ")+"\n")
				return 2
			}
			style = argv[i]
		case "--check" == arg:
			check = true
		case "--strict" == arg:
			strict = true
		case nil != flagged[arg]:
			*flagged[arg] = true
			figure(arg)
		case "--layers" == arg:
			i++
			if len(argv) <= i || "" == argv[i] {
				io.WriteString(stderr, "aontu: --layers needs a comma-separated list\n")
				return 2
			}
			opts.Layers = strings.Split(argv[i], ",")
			figure(arg)
		case nil != valued[arg]:
			i++
			if len(argv) <= i || "" == argv[i] {
				io.WriteString(stderr, "aontu: "+arg+" needs a value\n")
				return 2
			}
			*valued[arg] = argv[i]
			if "--views" != arg {
				figure(arg)
			}
		case nil != counted[arg]:
			i++
			n, err := -1, error(nil)
			if len(argv) > i {
				n, err = strconv.Atoi(argv[i])
			}
			if len(argv) <= i || nil != err || 0 > n {
				io.WriteString(stderr, "aontu: "+arg+" needs a count\n")
				return 2
			}
			*counted[arg] = n
			figure(arg)
		case strings.HasPrefix(arg, "-"):
			io.WriteString(stderr,
				"aontu: unknown view option "+arg+" (try --help)\n")
			return 2
		default:
			rest = append(rest, arg)
		}
	}

	if "ansi" == style && ("" != out || "" != opts.Views) {
		io.WriteString(stderr,
			"aontu: --style ansi writes to a terminal, not to a file\n")
		return 2
	}

	// THE VIEW DOCUMENT draws every figure a document declares, so it
	// names no kind: the declarations do, one each.
	if "" != opts.Views {
		opts.Style = viewStyleFor(style, "", stdout)
		return runViewSet(rest, &opts, trust, format, check, strict, figureFlag, stdout, stderr)
	}

	if 2 > len(rest) {
		io.WriteString(stderr,
			"aontu: view needs a kind and a file\n"+viewHelp+"\n")
		return 2
	}
	kind := rest[0]
	if !hasString(viewKinds, kind) {
		io.WriteString(stderr,
			"aontu: unknown view kind "+kind+" (the kinds are: "+strings.Join(viewKinds, ", ")+")\n")
		return 2
	}
	if "" != opts.As && !hasString(viewProfiles, opts.As) {
		io.WriteString(stderr, "aontu: --as needs one of "+strings.Join(viewProfiles, ", ")+"\n")
		return 2
	}
	if "" != opts.Order && "canon" != opts.Order && "partition" != opts.Order {
		io.WriteString(stderr, "aontu: --order needs canon or partition\n")
		return 2
	}
	if "" != opts.Edges && !hasString(viewEdges, opts.Edges) {
		io.WriteString(stderr, "aontu: --edges needs one of "+strings.Join(viewEdges, ", ")+"\n")
		return 2
	}
	if "" != opts.Profile && !hasString([]string{"values", "defaults", "gen"}, opts.Profile) {
		io.WriteString(stderr, "aontu: --profile needs values, defaults or gen\n")
		return 2
	}
	if "poset" != kind && 2 != len(rest) {
		io.WriteString(stderr, "aontu: view "+kind+" takes one file\n")
		return 2
	}
	if "graph" == kind || "state" == kind || "lane" == kind {
		opts.Relations = relations
	} else if 1 < len(relations) {
		io.WriteString(stderr, "aontu: view "+kind+" takes one --relation\n")
		return 2
	} else if 1 == len(relations) {
		opts.Relation = relations[0]
	}
	if check && "" == out {
		io.WriteString(stderr, "aontu: --check needs --out\n")
		return 2
	}
	if "" != out && aontu.ViewSplits(&opts) && !strings.Contains(out, aontu.ViewPartToken) {
		io.WriteString(stderr,
			"aontu: a split figure writes one file per part; --out needs "+aontu.ViewPartToken+"\n")
		return 2
	}
	opts.Kind = kind
	opts.Roots = roots
	as := opts.As
	if "" == as {
		as = aontu.ViewDefaultProfile(kind)
	}
	opts.Style = viewStyleFor(style, as, stdout)

	files := rest[1:]
	srcs := []string{}
	for _, file := range files {
		src, err := os.ReadFile(file)
		if nil != err {
			io.WriteString(stderr,
				"aontu: cannot read "+file+": "+err.Error()+"\n")
			return 2
		}
		srcs = append(srcs, string(src))
	}
	for i, file := range files[1:] {
		opts.Docs = append(opts.Docs, aontu.ViewDoc{Src: srcs[i+1], Path: file})
	}

	report := operand(aontuForFileTrust(files[0], trust)).View(srcs[0], &opts)

	// A poset of several documents draws their order, which emptying the
	// first of them can leave as it was.
	if 1 == len(files) && "error" != report.Verdict && nil != report.Text {
		bare := aontuForFileTrust(files[0], trust).View("{}", &opts)
		if "error" != bare.Verdict && nil != bare.Text &&
			*bare.Text == *report.Text {
			vacuous(stderr, "nothing to draw",
				"this figure is what the same view draws for an empty document"+
					" — the model declares nothing this kind can show")
		}
	}

	if "json" == format {
		io.WriteString(stdout, renderViewJSON(report)+"\n")
	} else if "error" == report.Verdict {
		lines := []string{}
		for _, f := range report.Errors {
			lines = append(lines, renderFinding(f))
		}
		io.WriteString(stderr, strings.Join(lines, "\n")+"\n")
	} else {
		// THE FIGURE AND NOTHING ELSE on stdout (or in the file): stdout
		// is what a golden diff reads, and a verdict line would be part
		// of every drawing. The loss report goes to stderr.
		if "" == out {
			io.WriteString(stdout, *report.Text+"\n")
		} else {
			differ := 0
			for _, one := range viewFigureFiles(out, report.Text, report.Parts, aontu.ViewSplits(&opts)) {
				if check {
					have, err := os.ReadFile(one.file)
					if nil != err || string(have) != one.text {
						differ++
						io.WriteString(stderr, "aontu: "+one.file+" differs from the "+kind+" figure\n")
					}
				} else if err := os.WriteFile(one.file, []byte(one.text), 0o644); nil != err {
					io.WriteString(stderr, "aontu: cannot write "+one.file+": "+err.Error()+"\n")
					return 2
				}
			}
			if 0 < differ {
				return 1
			}
		}
		if 0 < len(report.Loss) {
			io.WriteString(stderr, renderViewLoss(report.Loss)+"\n")
		}
	}

	if "error" == report.Verdict {
		if 0 < len(report.Errors) && viewUsageCodes[report.Errors[0].Code] {
			return 2
		}
		return viewExit["error"]
	}
	if strict && "lossy" == report.Verdict {
		return 1
	}
	return viewExit[report.Verdict]
}

func runViewSet(rest []string, opts *aontu.ViewOptions, trust trustArg,
	format string, check, strict bool, flag string,
	stdout, stderr io.Writer) int {
	if 1 != len(rest) {
		io.WriteString(stderr, "aontu: view --views takes one file\n")
		return 2
	}
	if "" != flag {
		io.WriteString(stderr, "aontu: "+flag+" is per figure in a view "+
			"document; each declares its own\n")
		return 2
	}
	file := rest[0]
	src, err := os.ReadFile(file)
	if nil != err {
		io.WriteString(stderr, "aontu: cannot read "+file+": "+err.Error()+"\n")
		return 2
	}

	report := operand(aontuForFileTrust(file, trust)).ViewSet(string(src), opts)

	if "json" == format {
		io.WriteString(stdout, renderViewSetJSON(report)+"\n")
	} else if 0 < len(report.Errors) {
		lines := []string{}
		for _, f := range report.Errors {
			lines = append(lines, renderFinding(f))
		}
		io.WriteString(stderr, strings.Join(lines, "\n")+"\n")
	} else {
		for _, fig := range report.Views {
			if 0 < len(fig.Errors) {
				lines := []string{}
				for _, f := range fig.Errors {
					lines = append(lines, renderFinding(f))
				}
				io.WriteString(stderr, fig.Name+" ("+fig.Kind+"):\n"+
					strings.Join(lines, "\n")+"\n")
			} else if 0 < len(fig.Loss) {
				lines := []string{}
				for _, l := range strings.Split(renderViewLoss(fig.Loss), "\n") {
					lines = append(lines, fig.Name+"  "+l)
				}
				io.WriteString(stderr, strings.Join(lines, "\n")+"\n")
			}
		}
	}
	if "error" == report.Verdict {
		return viewSetExit(report)
	}

	// EVERY FIGURE RENDERED, so the whole set is written -- or, under
	// --check, the whole set is compared and every difference named.
	abs, aerr := filepath.Abs(file)
	if nil != aerr { //coverage:ignore Abs fails only on an unreadable cwd
		abs = file
	}
	dir := filepath.Dir(abs)
	differ := 0
	for _, fig := range report.Views {
		// A declaration's out holds the token exactly when it splits.
		for _, one := range viewFigureFiles(fig.Out, fig.Text, fig.Parts,
			strings.Contains(fig.Out, aontu.ViewPartToken)) {
			path := one.file
			if !filepath.IsAbs(path) {
				path = filepath.Join(dir, path)
			}
			if check {
				have, rerr := os.ReadFile(path)
				if nil != rerr || string(have) != one.text {
					differ++
					io.WriteString(stderr,
						"aontu: "+one.file+" differs from the "+fig.Name+" figure\n")
				}
				continue
			}
			if werr := os.WriteFile(path, []byte(one.text), 0o644); nil != werr {
				io.WriteString(stderr, "aontu: cannot write "+one.file+": "+werr.Error()+"\n")
				return 2
			}
			if "json" != format {
				io.WriteString(stderr, "wrote "+one.file+"  "+fig.Name+" ("+fig.Kind+")\n")
			}
		}
	}
	if 0 < differ {
		return 1
	}
	if strict && "lossy" == report.Verdict {
		return 1
	}
	return viewExit[report.Verdict]
}

// viewOutFile is one file a figure is written to.
type viewOutFile struct {
	file, text string
}

// viewFigureFiles is the files one figure is written to: one, or one
// per part, the part's name standing for the token in the file name.
func viewFigureFiles(out string, text *string, parts []aontu.ViewPart, split bool) []viewOutFile {
	if !split {
		return []viewOutFile{{file: out, text: *text + "\n"}}
	}
	files := []viewOutFile{}
	for _, p := range parts {
		files = append(files, viewOutFile{file: aontu.ViewPartFile(out, p.Name), text: p.Text + "\n"})
	}
	return files
}

// A set's exit code is the worst of its figures': a usage refusal
// anywhere is usage, and any other refusal is the document's fault.
func viewSetExit(report aontu.ViewSetReport) int {
	all := append([]aontu.VetFinding{}, report.Errors...)
	for _, v := range report.Views {
		all = append(all, v.Errors...)
	}
	for _, f := range all {
		if viewUsageCodes[f.Code] {
			return 2
		}
	}
	return viewExit["error"]
}

// The machine-readable form of a view document's run. Field order is
// LEXICOGRAPHIC, the canonical emitter's order.
type viewSetJSON struct {
	Aontu   subsumeProducerJSON `json:"aontu"`
	Errors  []aontu.VetFinding  `json:"errors,omitempty"`
	Verdict string              `json:"verdict"`
	Views   []aontu.ViewFigure  `json:"views"`
}

func renderViewSetJSON(report aontu.ViewSetReport) string {
	var buf bytes.Buffer
	enc := json.NewEncoder(&buf)
	enc.SetEscapeHTML(false)
	enc.SetIndent("", "  ")
	_ = enc.Encode(viewSetJSON{
		Aontu:   subsumeProducerJSON{Verb: "view", Version: aontu.VERSION},
		Errors:  report.Errors,
		Verdict: report.Verdict,
		Views:   report.Views,
	})
	return strings.TrimSuffix(buf.String(), "\n")
}

// One line per code: the code, the count, and the detail if any.
func renderViewLoss(loss []aontu.ViewLoss) string {
	lines := []string{}
	for _, l := range loss {
		line := l.Code + "  " + strconv.Itoa(l.Count)
		if 0 < len(l.Detail) {
			line += "  " + strings.Join(l.Detail, " ")
		}
		lines = append(lines, line)
	}
	return strings.Join(lines, "\n")
}

// The machine-readable form. Field order is LEXICOGRAPHIC, the
// canonical emitter's order (see vetReportJSON).
type viewReportJSON struct {
	Aontu   subsumeProducerJSON `json:"aontu"`
	Errors  []aontu.VetFinding  `json:"errors,omitempty"`
	Kind    string              `json:"kind"`
	Loss    []aontu.ViewLoss    `json:"loss"`
	Parts   []aontu.ViewPart    `json:"parts,omitempty"`
	Text    *string             `json:"text,omitempty"`
	Verdict string              `json:"verdict"`
}

func renderViewJSON(report aontu.ViewReport) string {
	var buf bytes.Buffer
	enc := json.NewEncoder(&buf)
	enc.SetEscapeHTML(false)
	enc.SetIndent("", "  ")
	_ = enc.Encode(viewReportJSON{
		Aontu:   subsumeProducerJSON{Verb: "view", Version: aontu.VERSION},
		Errors:  report.Errors,
		Kind:    report.Kind,
		Loss:    report.Loss,
		Parts:   report.Parts,
		Text:    report.Text,
		Verdict: report.Verdict,
	})
	return strings.TrimSuffix(buf.String(), "\n")
}
