/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"bytes"
	"cmp"
	"fmt"
	"math"
	"math/big"
	"regexp"
	"slices"
	"strconv"
	"strings"
	"sync"
)

// scalarType is a type made by the convention of `path()`, one entry of
// scalarTypes. Twin of ts/src/scalartype.ts.
type scalarType struct {
	name    string
	grammar string
	// canon is the canonical text of what the named grammar has read, or
	// why there is none.
	canon func(text, grammar string) (string, string)
	order func(a, b string) int
	// ordered is whether order places the pair by value. nil, it places
	// every pair; set, order is a total order extending the partial one.
	ordered func(a, b string) bool
	// encodings are the grammars a second argument of the call may name in
	// place of grammar.
	encodings []string
	// size is the length len reads in a value. nil, a value has none.
	size func(text string) int
	kind Kind
}

var semverDigits = regexp.MustCompile(`^[0-9]+$`)

// cmpIdent: an identifier of digits is numeric, and below any other.
func cmpIdent(a, b string) int {
	an := semverDigits.MatchString(a)
	bn := semverDigits.MatchString(b)
	switch {
	case an && bn:
		return cmpDigits(a, b)
	case an:
		return -1
	case bn:
		return 1
	}
	return strings.Compare(a, b)
}

// semverParts leaves out the build, which is no part of precedence.
func semverParts(s string) ([]string, []string) {
	v, _, _ := strings.Cut(s, "+")
	core, pre, found := strings.Cut(v, "-")
	if !found {
		return strings.Split(core, "."), nil
	}
	return strings.Split(core, "."), strings.Split(pre, ".")
}

// semverOrder is precedence, by section 11 of semver.org 2.0.0.
func semverOrder(a, b string) int {
	ac, ap := semverParts(a)
	bc, bp := semverParts(b)
	for i := 0; i < 3; i++ {
		if c := cmpDigits(ac[i], bc[i]); 0 != c {
			return cmp.Compare(c, 0)
		}
	}
	if nil == ap || nil == bp {
		switch {
		case nil == ap && nil == bp:
			return 0
		case nil == ap:
			return 1
		}
		return -1
	}
	for i := 0; i < len(ap) && i < len(bp); i++ {
		if c := cmpIdent(ap[i], bp[i]); 0 != c {
			return cmp.Compare(c, 0)
		}
	}
	return cmp.Compare(len(ap), len(bp))
}

func keepText(text, _ string) (string, string) { return text, "" }

func leapYear(y int) bool {
	return 0 == y%4 && (0 != y%100 || 0 == y%400)
}

func monthDays(y, m int) int {
	switch m {
	case 2:
		if leapYear(y) {
			return 29
		}
		return 28
	case 4, 6, 9, 11:
		return 30
	}
	return 31
}

func digitsOf(s string) int {
	n, _ := strconv.Atoi(s)
	return n
}

var clockText = regexp.MustCompile(`^.{8}(?:\.([0-9]+))?(.*)$`)

// utcClock is a full-time in UTC, and the days (-1, 0 or 1) its offset
// moves the date. The second is kept as written, so a leap second stays one.
func utcClock(text string) (string, int) {
	m := clockText.FindStringSubmatch(text)
	frac, zone := strings.TrimRight(m[1], "0"), m[2]
	off := 0
	if "Z" != strings.ToUpper(zone) {
		off = digitsOf(zone[1:3])*60 + digitsOf(zone[4:6])
		if '-' == zone[0] {
			off = -off
		}
	}
	at := digitsOf(text[0:2])*60 + digitsOf(text[3:5]) - off
	shift := 0
	if at < 0 {
		shift = -1
	} else if 1440 <= at {
		shift = 1
	}
	at -= shift * 1440
	out := fmt.Sprintf("%02d:%02d", at/60, at%60) + text[5:8]
	if "" != frac {
		out += "." + frac
	}
	return out + "Z", shift
}

// datetimeCanon is the date-time's instant, written in UTC.
func datetimeCanon(text, _ string) (string, string) {
	y, m, d := digitsOf(text[0:4]), digitsOf(text[5:7]), digitsOf(text[8:10])
	clock, shift := utcClock(text[11:])
	switch {
	case shift < 0 && 1 < d:
		d--
	case shift < 0:
		if 1 == m {
			y, m = y-1, 12
		} else {
			m--
		}
		d = monthDays(y, m)
	case 0 < shift && d < monthDays(y, m):
		d++
	case 0 < shift:
		if 12 == m {
			y, m = y+1, 1
		} else {
			m++
		}
		d = 1
	}
	switch {
	case y < 0:
		return "", "its instant in UTC is before 0000-01-01"
	case 9999 < y:
		return "", "its instant in UTC is after 9999-12-31"
	}
	return fmt.Sprintf("%04d-%02d-%02dT", y, m, d) + clock, ""
}

// clockOrder: canonical texts in UTC order as their first width bytes
// do, and then as their fractions of a second, which carry no trailing zero.
func clockOrder(width int) func(a, b string) int {
	frac := func(s string) string {
		if width+1 < len(s) {
			return s[width+1 : len(s)-1]
		}
		return ""
	}
	return func(a, b string) int {
		if c := strings.Compare(a[:width], b[:width]); 0 != c {
			return c
		}
		return strings.Compare(frac(a), frac(b))
	}
}

var (
	bigDay = big.NewInt(86400)
	// meanMonth is the mean month of the Gregorian calendar's 400-year
	// cycle, in seconds.
	meanMonth = big.NewInt(146097 * 86400 / 4800)
)

type durationUnit struct{ months, seconds int64 }

var (
	dateUnits = map[byte]durationUnit{'Y': {12, 0}, 'M': {1, 0}, 'W': {0, 7 * 86400}, 'D': {0, 86400}}
	timeUnits = map[byte]durationUnit{'H': {0, 3600}, 'M': {0, 60}, 'S': {0, 1}}
)

// durationValue is a duration's value: its months, and its seconds.
func durationValue(text string) (*big.Int, *big.Int) {
	months, seconds := new(big.Int), new(big.Int)
	units := dateUnits
	digits := ""
	for _, c := range []byte(strings.ToUpper(text[1:])) {
		switch {
		case 'T' == c:
			units = timeUnits
		case c <= '9':
			digits += string(c)
		default:
			n, _ := new(big.Int).SetString(digits, 10)
			months.Add(months, new(big.Int).Mul(n, big.NewInt(units[c].months)))
			seconds.Add(seconds, new(big.Int).Mul(n, big.NewInt(units[c].seconds)))
			digits = ""
		}
	}
	return months, seconds
}

// unitRun writes the units from the first that is not zero to the last,
// as RFC 3339's grammar skips no unit between the first and the last.
func unitRun(ns []*big.Int, names string) string {
	first, last := 0, len(ns)-1
	for first <= last && 0 == ns[first].Sign() {
		first++
	}
	for first < last && 0 == ns[last].Sign() {
		last--
	}
	out := ""
	for i := first; i <= last; i++ {
		out += ns[i].String() + names[i:i+1]
	}
	return out
}

func durationCanon(text, _ string) (string, string) {
	months, seconds := durationValue(text)
	y, mo := new(big.Int).QuoRem(months, big.NewInt(12), new(big.Int))
	d, rest := new(big.Int).QuoRem(seconds, bigDay, new(big.Int))
	h, r := new(big.Int).QuoRem(rest, big.NewInt(3600), new(big.Int))
	mi, sec := new(big.Int).QuoRem(r, big.NewInt(60), new(big.Int))
	date := unitRun([]*big.Int{y, mo, d}, "YMD")
	clock := unitRun([]*big.Int{h, mi, sec}, "HMS")
	switch {
	case "" != clock:
		clock = "T" + clock
	case "" == date:
		clock = "T0S"
	}
	return "P" + date + clock, ""
}

// monthStarts is the day of the first of each month of two 400-year
// cycles, and monthSpans, for each count of months below a cycle, the
// fewest and most days it spans from the first of a month.
var (
	monthMu     sync.Mutex
	monthStarts []int
	monthSpans  = map[int][2]int64{}
)

func monthSpanOf(r int) [2]int64 {
	monthMu.Lock()
	defer monthMu.Unlock()
	if span, ok := monthSpans[r]; ok {
		return span
	}
	if nil == monthStarts {
		monthStarts = []int{0}
		for i := 0; i < 9600; i++ {
			monthStarts = append(monthStarts, monthStarts[i]+monthDays(i/12, i%12+1))
		}
	}
	lo, hi := math.MaxInt, 0
	for i := 0; i < 4800; i++ {
		days := monthStarts[i+r] - monthStarts[i]
		lo, hi = min(lo, days), max(hi, days)
	}
	span := [2]int64{int64(lo), int64(hi)}
	monthSpans[r] = span
	return span
}

func monthSpan(k *big.Int) (*big.Int, *big.Int) {
	q, r := new(big.Int).QuoRem(k, big.NewInt(4800), new(big.Int))
	span := monthSpanOf(int(r.Int64()))
	cycles := q.Mul(q, big.NewInt(146097))
	return new(big.Int).Add(cycles, big.NewInt(span[0])), new(big.Int).Add(cycles, big.NewInt(span[1]))
}

// durationOrder is by mean length, which extends durationOrdered's order.
func durationOrder(a, b string) int {
	am, as := durationValue(a)
	bm, bs := durationValue(b)
	d := new(big.Int).Sub(am, bm)
	d.Mul(d, meanMonth).Add(d, as).Sub(d, bs)
	return d.Sign()
}

// durationOrdered: one duration is at most another when it is not longer
// from the first of any month, so P1M and P30D are neither.
func durationOrdered(a, b string) bool {
	am, as := durationValue(a)
	bm, bs := durationValue(b)
	c := am.Cmp(bm)
	if 0 == c {
		return true
	}
	if c < 0 {
		am, as, bm, bs = bm, bs, am, as
	}
	lo, hi := monthSpan(new(big.Int).Sub(am, bm))
	ds := new(big.Int).Sub(as, bs)
	least := new(big.Int).Mul(lo, bigDay)
	most := new(big.Int).Mul(hi, bigDay)
	return 0 <= least.Add(least, ds).Sign() || most.Add(most, ds).Sign() <= 0
}

func ipv4Octets(text string) []int {
	var out []int
	for _, o := range strings.Split(text, ".") {
		out = append(out, digitsOf(o))
	}
	return out
}

func ipv4Order(a, b string) int { return slices.Compare(ipv4Octets(a), ipv4Octets(b)) }

func ipv6Part(part string) []int {
	if "" == part {
		return nil
	}
	var out []int
	for _, g := range strings.Split(part, ":") {
		if strings.Contains(g, ".") {
			o := ipv4Octets(g)
			out = append(out, o[0]*256+o[1], o[2]*256+o[3])
			continue
		}
		n, _ := strconv.ParseUint(g, 16, 16)
		out = append(out, int(n))
	}
	return out
}

// ipv6Groups is an address's groups, with `::` written out as zero
// groups. The octets of an embedded IPv4 address may carry the leading
// zeros an address literal allows.
func ipv6Groups(text string) []int {
	head, tail, gap := strings.Cut(text, "::")
	if !gap {
		return ipv6Part(text)
	}
	h, t := ipv6Part(head), ipv6Part(tail)
	return append(append(h, make([]int, 8-len(h)-len(t))...), t...)
}

// ipv6Text is RFC 5952's text: section 4's, with section 5's dotted quad
// for an IPv4-mapped address.
func ipv6Text(gs []int) string {
	if slices.Equal(gs[:6], []int{0, 0, 0, 0, 0, 0xffff}) {
		return fmt.Sprintf("::ffff:%d.%d.%d.%d", gs[6]>>8, gs[6]&255, gs[7]>>8, gs[7]&255)
	}
	run, n := -1, 1
	for i := 0; i < 8; i++ {
		j := i
		for j < 8 && 0 == gs[j] {
			j++
		}
		if n < j-i {
			run, n = i, j-i
		}
		i = j
	}
	hex := make([]string, 8)
	for i, g := range gs {
		hex[i] = strconv.FormatInt(int64(g), 16)
	}
	if -1 == run {
		return strings.Join(hex, ":")
	}
	return strings.Join(hex[:run], ":") + "::" + strings.Join(hex[run+n:], ":")
}

func ipv6Order(a, b string) int { return slices.Compare(ipv6Groups(a), ipv6Groups(b)) }

var (
	pctTriplet = regexp.MustCompile(`%[0-9A-Fa-f]{2}`)
	unreserved = regexp.MustCompile(`^[A-Za-z0-9._~-]$`)
)

// pctNormal decodes a percent-encoded unreserved character, and writes
// every other percent-encoding's hex digits in upper case.
func pctNormal(text string) string {
	return pctTriplet.ReplaceAllStringFunc(text, func(m string) string {
		n, _ := strconv.ParseUint(m[1:], 16, 8)
		if c := string(rune(n)); unreserved.MatchString(c) {
			return c
		}
		return strings.ToUpper(m)
	})
}

var hostRun = regexp.MustCompile(`%..|[^%]+`)

// hostLower writes a host in lower case, its percent-encodings' hex
// digits kept upper case.
func hostLower(host string) string {
	return hostRun.ReplaceAllStringFunc(host, func(s string) string {
		if '%' == s[0] {
			return s
		}
		return strings.ToLower(s)
	})
}

// removeDots is RFC 3986 section 5.2.4, for a path that begins with "/".
func removeDots(path string) string {
	out, rest := "", path
	for "" != rest {
		seg, after := rest, ""
		if end := strings.IndexByte(rest[1:], '/'); -1 != end {
			seg, after = rest[:end+1], rest[end+1:]
		}
		if "/.." == seg {
			out = out[:max(0, strings.LastIndexByte(out, '/'))]
		}
		if "/." == seg || "/.." == seg {
			rest = "/" + strings.TrimPrefix(after, "/")
		} else {
			out += seg
			rest = after
		}
	}
	return out
}

var (
	uriHost   = regexp.MustCompile(`^(\[[^\]]*\]|[^:]*)(.*)$`)
	ipLiteral = regexp.MustCompile(`^\[[0-9A-Fa-f:]`)
)

// uriCanon is RFC 3986 section 6.2.2's normalisation, which holds for
// every scheme.
func uriCanon(text, _ string) (string, string) {
	scheme, rest, _ := strings.Cut(text, ":")
	rest = pctNormal(rest)
	tail := ""
	if at := strings.IndexAny(rest, "?#"); -1 != at {
		rest, tail = rest[:at], rest[at:]
	}
	auth, hasAuth := "", strings.HasPrefix(rest, "//")
	if hasAuth {
		auth, rest = rest[2:], ""
		if end := strings.IndexByte(auth, '/'); -1 != end {
			auth, rest = auth[:end], auth[end:]
		}
		at := strings.IndexByte(auth, '@') + 1
		m := uriHost.FindStringSubmatch(auth[at:])
		host := hostLower(m[1])
		if ipLiteral.MatchString(m[1]) {
			host = "[" + ipv6Text(ipv6Groups(m[1][1:len(m[1])-1])) + "]"
		}
		auth = "//" + auth[:at] + host + m[2]
	}
	if strings.HasPrefix(rest, "/") {
		rest = removeDots(rest)
	}
	if !hasAuth && strings.HasPrefix(rest, "//") {
		rest = "/." + rest
	}
	return strings.ToLower(scheme) + ":" + auth + rest + tail, ""
}

var (
	emailAtoms     = regexp.MustCompile("^[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+(\\.[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+)*$")
	quotedPair     = regexp.MustCompile(`\\(.)`)
	addressLiteral = regexp.MustCompile(`^\[(?:([Ii][Pp][Vv]6:)(.*)|(.*))\]$`)
	quoteEscape    = strings.NewReplacer(`\`, `\\`, `"`, `\"`)
)

// emailCanon is RFC 5321's mailbox. A quoted local part is the text it
// quotes, written bare where that is a dot-string, the domain is lower
// case, and an address literal is the address as ipv4 and ipv6 write it.
func emailCanon(text, _ string) (string, string) {
	at := strings.LastIndexByte(text, '@')
	local, domain := text[:at], text[at+1:]
	if strings.HasPrefix(local, `"`) {
		value := quotedPair.ReplaceAllString(local[1:len(local)-1], "$1")
		local = `"` + quoteEscape.Replace(value) + `"`
		if emailAtoms.MatchString(value) {
			local = value
		}
	}
	m := addressLiteral.FindStringSubmatch(domain)
	switch {
	case nil == m:
		domain = strings.ToLower(domain)
	case "" != m[1]:
		domain = "[IPv6:" + ipv6Text(ipv6Groups(m[2])) + "]"
	default:
		o := ipv4Octets(m[3])
		domain = fmt.Sprintf("[%d.%d.%d.%d]", o[0], o[1], o[2], o[3])
	}
	return local + "@" + domain, ""
}

// canonBytes are the bytes of a canonical text, which is standard base64
// whatever the call read.
func canonBytes(text string) []byte {
	out, _ := decodeBytes(text, "base64")
	return out
}

func bytesCanon(text, grammar string) (string, string) {
	out, _ := decodeBytes(text, grammar)
	return encodeBytes(out, "base64"), ""
}

// bytesOrder is byte by byte, unsigned, a prefix first.
func bytesOrder(a, b string) int {
	return bytes.Compare(canonBytes(a), canonBytes(b))
}

var scalarTypes = []*scalarType{
	{name: "semver", grammar: "semver", canon: keepText, order: semverOrder},
	{name: "date", grammar: "date", canon: keepText, order: strings.Compare},
	{name: "time", grammar: "time", order: clockOrder(8),
		canon: func(text, _ string) (string, string) { clock, _ := utcClock(text); return clock, "" }},
	{name: "datetime", grammar: "date-time", canon: datetimeCanon, order: clockOrder(19)},
	{name: "duration", grammar: "duration", canon: durationCanon, order: durationOrder, ordered: durationOrdered},
	{name: "uuid", grammar: "uuid", order: strings.Compare,
		canon: func(text, _ string) (string, string) { return strings.ToLower(text), "" }},
	{name: "uri", grammar: "uri", canon: uriCanon, order: strings.Compare},
	{name: "ipv4", grammar: "ipv4", canon: keepText, order: ipv4Order},
	{name: "ipv6", grammar: "ipv6", order: ipv6Order,
		canon: func(text, _ string) (string, string) { return ipv6Text(ipv6Groups(text)), "" }},
	{name: "email", grammar: "email", canon: emailCanon, order: strings.Compare},
	{name: "bytes", grammar: "base64", canon: bytesCanon, order: bytesOrder, encodings: encodeNames,
		size: func(text string) int { return len(canonBytes(text)) }},
}

func init() {
	for i, t := range scalarTypes {
		t.kind = KindTyped + Kind(i)
		funcSet[t.name] = true
		placesResult[t.name] = true
		sigKindWords[t.name] = t.kind
	}
}

// article is "an" where a name begins with a vowel's sound: the u of
// uuid and uri is said "you".
func article(name string) string {
	if strings.ContainsAny(name[:1], "aeio") {
		return "an"
	}
	return "a"
}

func typeOfKind(k Kind) *scalarType {
	if i := int(k - KindTyped); 0 <= i && i < len(scalarTypes) {
		return scalarTypes[i]
	}
	return nil
}

func scalarTypeNamed(name string) *scalarType {
	for _, t := range scalarTypes {
		if name == t.name {
			return t
		}
	}
	return nil
}

// readScalar is the canonical text of the value the named grammar reads,
// or why there is none.
func readScalar(t *scalarType, text, grammar string) (string, string) {
	var why string
	if isEncodeName(grammar) {
		why = encodedWhy(text, grammar)
	} else {
		_, gs, _, _ := formatOf(grammar)
		why = grammarWhy(gs, text)
	}
	if "" != why {
		return "", why
	}
	return t.canon(text, grammar)
}

// typedCall: with no argument the kind, and with text the value the
// type's grammar reads, or the grammar a second argument names.
func typedCall(ctx *Ctx, f *FuncVal, t *scalarType, args []Val) Val {
	if 0 == len(args) {
		return newScalarKind(t.kind)
	}
	a := unpref(args[0])
	var name Val
	if 1 < len(args) {
		name = unpref(args[1])
	}
	if a.Nil() {
		return a
	}
	grammar := t.grammar
	if nil != name {
		if name.Nil() {
			return name
		}
		text, ok := funcText(name)
		if !ok {
			return makeNilErr(ctx, "invalid-arg", f, nil)
		}
		if !slices.Contains(t.encodings, text) {
			return makeNilErr(ctx, "encode_name", f, nil)
		}
		grammar = text
	}
	sv, ok := a.(*ScalarVal)
	if !ok || (KindString != sv.kind && t.kind != sv.kind) {
		return makeNilErr(ctx, "invalid-arg", f, nil)
	}
	if t.kind == sv.kind {
		return sv
	}
	text, why := readScalar(t, sv.peg.(string), grammar)
	if "" != why {
		return makeNilErrFull(ctx, "scalar_text", f, sv, "",
			map[string]string{"a": article(t.name), "type": t.name, "reason": why})
	}
	return newScalar(t.kind, text)
}
