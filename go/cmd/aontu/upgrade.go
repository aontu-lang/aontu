/* Copyright (c) 2026 Richard Rodger, MIT License */

package main

import (
	"fmt"
	"io"
	"os"
	"strings"

	aontu "github.com/aontu-lang/aontu/go"
)

const upgradeHelp = "aontu upgrade [-w|-l|--check|-d] <file>... (try --help)"

type upgradeFlags struct {
	write, list, check, diff bool
}

// The write, a variable as fmtWriteFile is.
var upgradeWriteFile = os.WriteFile

// The options mean what fmt's mean. No include is followed, so none of
// the trust options applies. Mirrors runUpgrade in ts/src/cli.ts.
func runUpgrade(argv []string, stdin io.Reader, stdout, stderr io.Writer) int {
	var files []string
	flags := upgradeFlags{}
	for _, arg := range argv {
		switch {
		case "-h" == arg, "--help" == arg:
			io.WriteString(stdout, helpText)
			return 0
		case "-w" == arg, "--write" == arg:
			flags.write = true
		case "-l" == arg, "--list" == arg:
			flags.list = true
		case "--check" == arg:
			flags.check = true
		case "-d" == arg, "--diff" == arg:
			flags.diff = true
		case strings.HasPrefix(arg, "-"):
			io.WriteString(stderr, "aontu: unknown upgrade option "+arg+" (try --help)\n")
			return 2
		default:
			files = append(files, arg)
		}
	}

	if 0 == len(files) {
		if flags.write {
			io.WriteString(stderr, "aontu: --write needs a file\n"+upgradeHelp+"\n")
			return 2
		}
		src, err := io.ReadAll(stdin)
		if nil != err {
			io.WriteString(stderr, "aontu: cannot read standard input: "+err.Error()+"\n")
			return 2
		}
		return upgradeOne("<stdin>", string(src), flags, stdout, stderr)
	}

	if 1 < len(files) && !upgradeQuiet(flags) {
		io.WriteString(stderr, fmt.Sprintf(
			"aontu: upgrade prints one file; with %d, say --write, --list, --check or --diff\n%s\n",
			len(files), upgradeHelp))
		return 2
	}

	worst := 0
	for _, file := range files {
		if !strings.HasSuffix(file, ".aontu") {
			io.WriteString(stderr, "aontu: "+file+
				" is not aontu source (.aontu), so there is no aontu in it to upgrade\n")
			return 2
		}
		src, err := os.ReadFile(file)
		if nil != err {
			io.WriteString(stderr, "aontu: cannot read "+file+": "+err.Error()+"\n")
			return 2
		}
		if code := upgradeOne(file, string(src), flags, stdout, stderr); worst < code {
			worst = code
		}
	}
	return worst
}

func upgradeQuiet(flags upgradeFlags) bool {
	return flags.write || flags.list || flags.check || flags.diff
}

// One file: 0 printed, current or written; 1 a --check that would
// change; 2 a file that cannot be written; 4 a file not upgraded.
func upgradeOne(name, src string, flags upgradeFlags, stdout, stderr io.Writer) int {
	a := aontu.New()
	a.File = name
	report := a.Upgrade(src)
	if "error" == report.Verdict {
		lines := make([]string, 0, len(report.Errors))
		for _, f := range report.Errors {
			lines = append(lines, renderFinding(f))
		}
		io.WriteString(stderr, "aontu: "+name+" was not upgraded\n"+strings.Join(lines, "\n")+"\n")
		return 4
	}
	if !upgradeQuiet(flags) {
		io.WriteString(stdout, report.Text)
		return 0
	}
	if !report.Changed {
		return 0
	}
	if flags.list || flags.check {
		io.WriteString(stdout, name+"\n")
	}
	if flags.diff {
		io.WriteString(stdout, aontu.UnifiedDiff(name, src, report.Text))
	}
	if flags.write {
		if err := upgradeWriteFile(name, []byte(report.Text), 0o600); nil != err {
			io.WriteString(stderr, "aontu: cannot write "+name+": "+err.Error()+"\n")
			return 2
		}
	}
	if flags.check {
		return 1
	}
	return 0
}
