// Command vetsweep prints the Go engine's answers for the documents of
// admin/scripts/vet-sweep/docs.cjs, read from stdin, in the line format
// of that folder's run.cjs.
package main

import (
	"bufio"
	"fmt"
	"os"
	"strings"
	"time"

	aontu "github.com/aontu-lang/aontu/go"
)

func verdict(schema, data string) (v string, found string) {
	defer func() {
		if r := recover(); nil != r {
			v, found = "PANIC", ""
		}
	}()
	rep := aontu.Vet(schema, data, &aontu.VetOptions{})
	parts := make([]string, 0, len(rep.Findings))
	for _, f := range rep.Findings {
		parts = append(parts, f.Code+"@"+f.Path)
	}
	return rep.Verdict, strings.Join(parts, " ")
}

func evaluates(src string) (e int) {
	defer func() {
		if r := recover(); nil != r {
			e = 0
		}
	}()
	out, err := aontu.New().Generate(src)
	if nil == err && nil != out {
		return 1
	}
	return 0
}

func main() {
	in := bufio.NewScanner(os.Stdin)
	in.Buffer(make([]byte, 1<<20), 1<<24)
	out := bufio.NewWriter(os.Stdout)
	defer out.Flush()
	t0, last, n := time.Now(), time.Now(), 0
	for in.Scan() {
		c := strings.Split(in.Text(), "\t")
		if len(c) < 5 {
			continue
		}
		schema := strings.ReplaceAll(c[3], "\\n", "\n")
		data := strings.ReplaceAll(c[4], "\\n", "\n")
		v, found := verdict(schema, data)
		fmt.Fprintf(out, "%s\t%s\t%d\t%s\t%s\t%s\n", c[0], v, evaluates(schema+"\n"+data+"\n"), c[3], c[4], found)
		n++
		if time.Since(last) >= 20*time.Second {
			last = time.Now()
			fmt.Fprintf(os.Stderr, "vetsweep: %d documents, %ds\n", n, int(time.Since(t0).Seconds()))
		}
	}
	fmt.Fprintf(os.Stderr, "vetsweep: done %d documents in %ds\n", n, int(time.Since(t0).Seconds()))
}
