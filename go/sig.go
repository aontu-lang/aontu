package aontu

import (
	_ "embed"
	"fmt"
	"regexp"
	"strings"
)

//go:embed sigdecl.txt
var sigDeclText string

type ArgMode string

const (
	ModeValue     ArgMode = "value"
	ModeCapture   ArgMode = "capture"
	ModeTemplate  ArgMode = "template"
	ModeTrial     ArgMode = "trial"
	ModeProjector ArgMode = "projector"
	ModeText      ArgMode = "text"
)

// GroupSig is one member of a rest-group argument (match's
// pattern/result pair): a mode and a type, no name -- the group
// repeats.
type GroupSig struct {
	Mode ArgMode
	Type string
}

type ArgSig struct {
	Name  string
	Mode  ArgMode
	Type  string
	Opt   bool
	Rest  bool
	Group []GroupSig
}

type FuncSig struct {
	Name string
	Args []ArgSig
	Out  string
}

var sigArgModes = map[string]bool{
	"capture": true, "template": true, "trial": true,
	"projector": true, "text": true,
}

var (
	sigHead   = regexp.MustCompile(`^([a-z][a-z0-9]*)\(`)
	sigSlot   = regexp.MustCompile(`^(?:(\.\.\.)|([a-z]+) )?([a-z]+)(\?)?: (.+)$`)
	sigMember = regexp.MustCompile(`^(?:(capture|template|trial|projector|text) )?(.+)$`)
	sigResult = regexp.MustCompile(`^[a-z][a-z0-9]*(\|[a-z][a-z0-9]*)*$`)
	sigPlain  = regexp.MustCompile(`^[ -~]*$`)
	// Words alone are a choice of them: two side by side are a mode that
	// is no mode, and a list to the language's parser.
	sigWords  = regexp.MustCompile(`^[\w |]*$`)
	sigChoice = regexp.MustCompile(`^\w+( ?\| ?\w+)*$`)
)

const sigLongest = 400

var sigCloser = map[byte]byte{'(': ')', '[': ']', '{': '}'}

func sigBad(why, text string) error {
	return fmt.Errorf("signature: %s: %s", why, text)
}

// sigPastString is the index past the quoted string that starts at i.
func sigPastString(s string, i int) (int, error) {
	quote := s[i]
	for i++; i < len(s); i++ {
		if quote == s[i] {
			return i + 1, nil
		}
		if '\\' == s[i] {
			i++
		}
	}
	return i, sigBad("unterminated string", s)
}

// sigScan is the index of the first `stop` at or after i outside every
// bracket and string, or the length.
func sigScan(s string, i int, stop byte) (int, error) {
	held := []byte{}
	for i < len(s) {
		c := s[i]
		if 0 == len(held) && stop == c {
			return i, nil
		}
		switch c {
		case '"', '\'':
			past, err := sigPastString(s, i)
			if nil != err {
				return i, err
			}
			i = past
			continue
		case '`', '#':
			return i, sigBad("a "+string(c)+" outside a string", s)
		case '(', '[', '{':
			held = append(held, sigCloser[c])
		case ')', ']', '}':
			n := len(held) - 1
			if 0 > n || c != held[n] {
				return i, sigBad("unbalanced bracket", s)
			}
			held = held[:n]
		}
		i++
	}
	if 0 < len(held) {
		return i, sigBad("unbalanced bracket", s)
	}
	return i, nil
}

// sigParts reads text a scan of its line has passed, as the readers of
// an argument do, so no scan of it fails.
func sigParts(s string) []string {
	out := []string{}
	for i := 0; i <= len(s); {
		end, _ := sigScan(s, i, ',')
		out = append(out, strings.TrimSpace(s[i:end]))
		i = end + 1
	}
	return out
}

func sigValueText(text string) (string, error) {
	if sigWords.MatchString(text) && !sigChoice.MatchString(text) {
		return "", sigBad("no choice of words", text)
	}
	if colon, _ := sigScan(text, 0, ':'); colon < len(text) {
		return "", sigBad("a colon outside a bracket", text)
	}
	return text, nil
}

func readSigMember(text string) (GroupSig, error) {
	m := sigMember.FindStringSubmatch(text)
	if nil == m {
		return GroupSig{}, sigBad("incomplete group member", text)
	}
	g := GroupSig{Mode: ModeValue}
	if "" != m[1] {
		g.Mode = ArgMode(m[1])
	}
	var err error
	g.Type, err = sigValueText(strings.TrimSpace(m[2]))
	return g, err
}

func readSigArg(text string) (ArgSig, error) {
	m := sigSlot.FindStringSubmatch(text)
	if nil == m {
		return ArgSig{}, sigBad("incomplete argument", text)
	}
	if "" != m[2] && !sigArgModes[m[2]] {
		return ArgSig{}, sigBad("unknown mode", text)
	}
	a := ArgSig{Name: m[3], Mode: ModeValue, Opt: "" != m[4], Rest: "" != m[1]}
	if "" != m[2] {
		a.Mode = ArgMode(m[2])
	}
	value := strings.TrimSpace(m[5])
	if a.Rest && strings.HasPrefix(value, "(") {
		if end, _ := sigScan(value, 1, ')'); len(value)-1 == end {
			for _, member := range sigParts(value[1:end]) {
				g, err := readSigMember(member)
				if nil != err {
					return a, err
				}
				a.Group = append(a.Group, g)
			}
			return a, nil
		}
	}
	var err error
	a.Type, err = sigValueText(value)
	return a, err
}

// parseSigLine mirrors parseSigLine in ts/src/sig.ts.
func parseSigLine(line string) (*FuncSig, error) {
	if sigLongest < len(line) {
		return nil, sigBad("too long", line)
	}
	if !sigPlain.MatchString(line) {
		return nil, sigBad("not plain text", line)
	}
	head := sigHead.FindStringSubmatch(line)
	if nil == head {
		return nil, sigBad("incomplete declaration", line)
	}
	from := len(head[0])
	end, err := sigScan(line, from, ')')
	if nil != err {
		return nil, err
	}
	out, found := strings.CutPrefix(line[end:], ") : ")
	if !found || !sigResult.MatchString(out) {
		return nil, sigBad("incomplete declaration", line)
	}
	sig := &FuncSig{Name: head[1], Args: []ArgSig{}, Out: out}
	if from < end {
		for _, text := range sigParts(line[from:end]) {
			a, err := readSigArg(text)
			if nil != err {
				return nil, err
			}
			sig.Args = append(sig.Args, a)
		}
	}
	if line != renderSig(sig) {
		return nil, sigBad("not as rendered", line)
	}
	return sig, nil
}

// renderSigArg renders one argument of a signature -- the piece the
// LSP's signatureHelp parameters share with the whole-line renderer.
// Mirrors renderSigArg in ts/src/sig.ts.
func renderSigArg(a ArgSig) string {
	atype := a.Type
	if nil != a.Group {
		gm := make([]string, 0, len(a.Group))
		for _, g := range a.Group {
			gt := g.Type
			if ModeValue != g.Mode {
				gt = string(g.Mode) + " " + gt
			}
			gm = append(gm, gt)
		}
		atype = "(" + strings.Join(gm, ", ") + ")"
	}
	s := ""
	if a.Rest {
		s += "..."
	}
	if ModeValue != a.Mode && !a.Rest {
		s += string(a.Mode) + " "
	}
	s += a.Name
	if a.Opt {
		s += "?"
	}
	s += ": " + atype
	return s
}

// renderSig renders the canonical line for a parsed signature -- the
// round-trip twin of parseSigLine, and the one renderer every
// consumer (hints, LSP) uses. Mirrors renderSig in ts/src/sig.ts.
func renderSig(sig *FuncSig) string {
	args := make([]string, 0, len(sig.Args))
	for _, a := range sig.Args {
		args = append(args, renderSigArg(a))
	}
	return sig.Name + "(" + strings.Join(args, ", ") + ") : " + sig.Out
}

// parseSigText parses the whole declaration text: comment (#) and
// blank lines are the loader's to skip, one FuncSig per remaining
// line, name-keyed. A duplicate name is an error for the same reason
// a bad line is. Mirrors parseSigText in ts/src/sig.ts.
func parseSigText(text string) (map[string]*FuncSig, error) {
	reg := map[string]*FuncSig{}
	for _, rawline := range strings.Split(text, "\n") {
		line := strings.Trim(rawline, " \t\r")
		if "" == line || strings.HasPrefix(line, "#") {
			continue
		}
		sig, err := parseSigLine(line)
		if nil != err {
			return nil, err
		}
		if _, dup := reg[sig.Name]; dup {
			return nil, sigBad("duplicate declaration", sig.Name)
		}
		reg[sig.Name] = sig
	}
	return reg, nil
}

// FuncSignature answers the rendered declaration line for a built-in
// name, or "" for a name that is not a builtin. The LSP's completion
// detail and signature help render from this -- the same renderer the
// hints use, so no consumer can drift from the declaration. Twin: the
// TS LSP imports renderSig/funcSig directly (ts/src/lsp.ts).
func FuncSignature(name string) string {
	sig, ok := funcSig[name]
	if !ok {
		return ""
	}
	return renderSig(sig)
}

// FuncSignatureParams answers a builtin's rendered argument slots, or nil.
func FuncSignatureParams(name string) []string {
	sig, ok := funcSig[name]
	if !ok {
		return nil
	}
	out := make([]string, 0, len(sig.Args))
	for _, a := range sig.Args {
		out = append(out, renderSigArg(a))
	}
	return out
}

// funcSig is the parsed registry, built once from the embedded
// declaration. The panic on failure is init-time only: the embedded
// text is repository content whose parse the suite gates, so a
// failure here is a build defect, not a runtime condition.
var funcSig = mustParseSigText()

func mustParseSigText() map[string]*FuncSig {
	reg, err := parseSigText(sigDeclText)
	if nil != err { //coverage:ignore the embedded text is suite-gated; a parse failure is a build defect
		panic(err)
	}
	return reg
}
