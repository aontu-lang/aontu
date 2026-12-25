.PHONY: all build test clean build-ts build-go test-ts test-go clean-ts clean-go spec gofmt \
        install install-ts install-go \
        publish publish-go check-go-major tags-go reset cov cov-ts cov-go sig \
        helpdoc aontu formats formatgen unicodegen vocabularies metaschemas prose \
        prose-counts comments hooks quick coverage-counts

all: build test

build: build-ts build-go

test: test-ts test-go

clean: clean-ts clean-go

# INSTALL FROM THE CLONE, EACH BUILD BY ITS OWN TOOLCHAIN.
#
#   make install       # both
#   make install-ts    # npm link: the global `aontu` IS this checkout
#   make install-go    # go install: a build of ./cmd/aontu and ./cmd/aontu-lsp
#
# The two builds ship the same commands under the same names, and each
# toolchain puts them where it always does -- npm's global bin
# (`npm prefix -g`/bin, so this needs the write access `npm install -g`
# needs) and Go's (`go env GOBIN`, else GOPATH/bin). With both installed,
# PATH order decides which `aontu` answers and `aontu --version` says
# which did: the npm series or the Go series. The TypeScript install is
# a LINK, so `make build-ts` updates it in place; the Go install is a
# build, so rerun `make install-go` after a change. Undo with
# `npm uninstall -g aontu` and by deleting the two Go binaries.
install: install-ts install-go

install-ts: build-ts
	cd ts && npm link --no-audit --no-fund
	@echo "install-ts: aontu, aontu-lsp and aontu-mcp in $$(npm prefix -g)/bin link to $(CURDIR)/ts"

install-go:
	cd go && go install ./cmd/aontu ./cmd/aontu-lsp
	@bin=$$(cd go && go env GOBIN); [ -n "$$bin" ] || bin=$$(cd go && go env GOPATH)/bin; \
	  echo "install-go: aontu and aontu-lsp built into $$bin"

# The code-comment gate (DEV-PROCESS.md, "Code comments"). Reads the
# source admin/scripts/comment-gate.json names: every .ts, .go and .rs
# file and the bundled models, outside the generated files and the
# worked-example corpora; refuses narrative, requirements, stale
# references and unverifiable claims. The same checker runs in
# ts/test/comments.test.ts (so CI runs it on every push) and in
# .githooks/pre-push.
comments:
	node admin/scripts/comment-gate.cjs

# The Go sources in gofmt's layout. The same check runs in
# go/gofmt_test.go, so CI runs it on every push.
gofmt:
	@out=$$(cd go && gofmt -l .); test -z "$$out" || { echo "gofmt: run gofmt -w on:"; echo "$$out"; exit 1; }

# Point git at the hooks this repository ships: pre-push runs the
# comment gate before the push leaves the machine.
hooks:
	git config core.hooksPath .githooks
	@echo "hooks: core.hooksPath -> .githooks (undo: git config --unset core.hooksPath)"

# The prose gate (see STYLE-GUIDE.md). Vale over the reader-facing
# pages, at the levels set in .vale.ini, on the same file list
# ts/test/docs.test.ts reads. Requires `vale` on PATH and one
# `vale sync` to fetch the pinned Google package; CI does both in
# .github/workflows/docs.yml. Warnings are advisory, errors fail.
prose:
	vale --minAlertLevel=error $$(node ts/scripts/gated-docs.cjs)
	node ts/scripts/vale-counts.cjs

# Re-measure what .vale.ini records, after a change to the pages or to
# the rules moves the numbers.
prose-counts:
	node ts/scripts/vale-counts.cjs --write

# Test coverage (see docs/test-coverage.md). The two gates run SIDE BY
# SIDE: each is a property of its own port, neither reads the other's
# files, and CI's coverage job has a wall clock -- the TypeScript gate
# alone re-runs its suite when the runner drops observations
# (ts/test/covrun.js), so running the Go gate after it rather than
# beside it is time the job does not have.
cov:
	$(MAKE) -j2 cov-ts cov-go

# THE GATE IS covrun, AND IT RUNS THE SUITE ITSELF. `npm run test-cov`
# ran it once more for the per-file table alone, which is a whole extra
# pass of the suite -- three passes in the job where two decide
# anything, and the fifteen-minute wall clock is what that bought.
# covcheck already names every uncovered item, which is the half a
# reader acts on; the table is still one command away by hand.
cov-ts:
	cd ts && npm run test-cov-check

# Unit-test statement coverage, plus GOCOVERDIR integration runs of the
# two command binaries so their literal main() functions are counted —
# go test cannot execute a main() that os.Exits. The two profiles are
# unioned by scripts/covmerge. Beside covrun, the root package outruns
# go test's ten-minute default, so the run has thirty.
cov-go:
	cd go && go test -timeout 30m -cover -coverprofile=coverage-unit.out $$(go list ./... | grep -v /scripts/)
	cd go && rm -rf covdata && mkdir -p covdata bin \
		&& go build -cover -o bin/aontu-cov ./cmd/aontu \
		&& go build -cover -o bin/aontu-lsp-cov ./cmd/aontu-lsp
	cd go && GOCOVERDIR=covdata ./bin/aontu-cov --version >/dev/null
	cd go && echo 'a:1' | GOCOVERDIR=covdata ./bin/aontu-cov >/dev/null
	cd go && GOCOVERDIR=covdata ./bin/aontu-lsp-cov </dev/null >/dev/null || true
	cd go && go tool covdata textfmt -i=covdata -o coverage-main.out
	cd go && go run ./scripts/covmerge coverage-unit.out coverage-main.out > coverage.out
	cd go && go tool cover -func=coverage.out | tail -1
	@cd go && n=$$(awk '$$NF==0' coverage.out | wc -l | tr -d ' '); \
		if [ "$$n" != "0" ]; then \
			echo "covcheck: $$n uncovered block(s) — ADR-103 requires 100%:"; \
			awk '$$NF==0 {print "  " $$1}' coverage.out; \
			echo; \
			echo "Close each with a shared spec row (preferred), a Go test, or —"; \
			echo "only when genuinely unreachable — a //coverage:ignore marker"; \
			echo "carrying its justification. See ADR.md."; \
			exit 1; \
		fi; \
		echo "covcheck: 100% (ADR-103)"
	cd go && rm -rf covdata bin coverage-unit.out coverage-main.out

# TypeScript (canonical implementation, package lives in ts/)
build-ts: sig helpdoc aontu formats vocabularies metaschemas coverage-counts
	cd ts && npm run build
	node ts/scripts/figures.cjs

# Write the counts docs/test-coverage.md states -- the cases of each
# shared spec file, and each Go coverage marker with its reason -- from
# the tree, between the page's coverage-counts markers. A count written
# by hand goes stale with the first row added; ts/test/docs.test.ts
# fails on a page this would change, as the happy path does.
coverage-counts:
	node ts/scripts/coverage-counts.cjs

# Regenerate the build-time-inlined copies of the BUILT-IN aontu:
# MODELS -- the models the `aontu:` scheme serves -- from the canonical
# tree in aontu/, one subfolder per module, into ts/src/aontumodel.ts
# and go/aontumodel/ + go/aontumodel.go. The Go half must be a committed
# copy: //go:embed cannot read above its own package directory. Both
# suites assert byte identity with the tree, so a stale copy fails
# rather than ships.
aontu:
	node ts/scripts/aontu.cjs

# Regenerate the build-time-inlined copies of the committed format
# grammars (ADR-105) from grammar/format/ into ts/src/formatgrammars.ts
# and go/formatgrammars/. The Go half must be a committed copy:
# //go:embed cannot read above its own package directory. Both suites
# assert byte identity with the sources, so a stale copy fails rather
# than ships.
formats:
	node ts/scripts/formats.cjs

# Regenerate the committed format grammars too large or too regular to
# write by hand, then stage them. The IDNA2008 tables come from the
# Unicode Character Database at the version ts/scripts/ucd.cjs pins,
# fetched once into a cache and held to its recorded hashes.
formatgen:
	node ts/scripts/formatgen.cjs
	node ts/scripts/formats.cjs

# Regenerate the Unicode property tables a pattern's \p{...} reads
# (ADR-105) into ts/src/unicodeprops.ts and go/unicodeprops.txt, from
# the same pinned Unicode Character Database, and the delta that holds
# the vendored test262 property escapes to them.
unicodegen:
	node ts/scripts/unicodegen.cjs
	node ts/scripts/unicodegen.cjs --delta

# Stage the published JSON Schema meta-schemas the importer ships
# from test/vectors/json-schema-spec/ into ts/src/metaschemas.ts
# and go/metaschemas/, with their licence. The Go half must be a
# committed copy: //go:embed cannot read above its own package directory.
# Both suites assert byte identity with the vendored documents, so a
# stale copy fails rather than ships.
metaschemas:
	node ts/scripts/metaschemas.cjs

# Stage the JSON Schema vocabulary table the importer reads
# from grammar/jsonschema/vocabularies.tsv into ts/src/vocabularies.ts and
# go/vocabularies.tsv. The Go half must be a committed copy: //go:embed
# cannot read above its own package directory. Both suites assert byte
# identity with the table, so a stale copy fails rather than ships.
vocabularies:
	node ts/scripts/vocabularies.cjs

# Regenerate the build-time-inlined copies of the signature
# declaration (ts/src/sigdecl.ts, go/sigdecl.txt) from the shared
# source test/spec/signature.tsv (sketch/SIGNATURES.0.md).
sig:
	node ts/scripts/sigdecl.cjs

# Regenerate the build-time-inlined TEACHING PACK -- the corpus
# `aontu help <topic>` serves (G11 phase 1) -- from docs/skill/*.md and
# grammar/aontu.abnf into ts/src/helpdoc.ts and go/cmd/aontu/helpdoc/,
# and with it the STARTING DOCUMENTS `aontu init` writes (G11 phase 6)
# from docs/skill/init/. The Go half must be a committed copy:
# //go:embed cannot read above its own package directory. Both suites
# assert byte identity with the sources, so a stale copy fails rather
# than ships.
helpdoc:
	node ts/scripts/helpdoc.cjs

test-ts:
	cd ts && npm test

# One sampled group of the TypeScript suite (ts/test/groups.tsv), as the
# standard CI runs it: make test-group G=2. Group 0 is the gate group;
# G=all runs every group.
test-group:
	cd ts && node scripts/test-group.cjs --run $(G)

# The check before a push, inside two minutes: the comment
# gate, both builds, the gate group and the Go suite. The other groups,
# the other operating systems, the prose gate and the definition are
# CI's: make test-group, make prose and make spec run them by hand.
quick: comments gofmt build-ts
	cd go && go build ./... && go vet ./...
	cd ts && node scripts/test-group.cjs --run 0
	cd go && go test ./...

clean-ts:
	rm -rf ts/dist ts/dist-test ts/.tsbuild

# Go
build-go:
	cd go && go build ./...

test-go:
	cd go && go test -v ./...

# THE DEFINITION (spec/, sketch/DEFINITION.0.md): check every proof,
# regenerate the rows the definition writes into test/spec/, and fail if
# the committed copy differs, as the coverage job does for ts/dist. Needs
# lean and lake from the release spec/lean-toolchain names on PATH; in CI,
# spec.yml fetches that release by hash.
spec:
	cd spec && lake build
	cd spec && lake exe oracle > ../test/spec/def-fragment.tsv
	cd spec && lake exe oracle bounds > ../test/spec/def-bounds.tsv
	cd spec && lake exe oracle choice > ../test/spec/def-choice.tsv
	cd spec && lake exe oracle gen > ../test/spec/def-gen.tsv
	cd spec && lake exe oracle verdict > ../test/spec/def-verdict.tsv
	cd spec && lake exe oracle alias > ../test/spec/def-alias.tsv
	cd spec && lake exe oracle paths > ../test/spec/def-path.tsv
	cd spec && lake exe oracle trials > ../test/spec/def-trial.tsv
	cd spec && lake exe oracle subsume > ../test/spec/def-subsume.tsv
	cd spec && lake exe oracle subsumedocs > ../test/spec/def-subsume-docs.tsv
	cd spec && lake exe oracle subsumerows > ../test/spec/def-subsume-rows.tsv
	cd spec && lake exe oracle calls > ../test/spec/def-call.tsv
	cd spec && lake exe oracle custom > ../test/spec/def-custom.tsv
	cd spec && lake exe oracle gaps > ../test/spec/def-gaps.tsv
	cd spec && lake exe oracle forms > forms.tsv
	git diff --exit-code --stat -- test/spec/def-fragment.tsv test/spec/def-bounds.tsv test/spec/def-choice.tsv test/spec/def-gen.tsv test/spec/def-verdict.tsv test/spec/def-alias.tsv test/spec/def-path.tsv test/spec/def-trial.tsv test/spec/def-subsume.tsv test/spec/def-subsume-docs.tsv test/spec/def-subsume-rows.tsv test/spec/def-call.tsv test/spec/def-custom.tsv test/spec/def-gaps.tsv spec/forms.tsv

clean-go:
	cd go && go clean

# ONE COMMAND, BOTH ARTIFACTS -- WITH THEIR OWN VERSION SERIES.
#
#   make publish V=0.53.0 GOV=0.2.0   # release both
#   make publish V=0.53.0             # npm only
#   make publish GOV=0.2.0            # Go module only
#
# npm and the Go module are versioned independently, deliberately: sharing a
# major would put the Go module at v2+, and Go requires the major in the
# module path from v2 on (see check-go-major), which changes every consumer's
# import path. Two numbers is the cheaper trade.
#
# Bumps whichever versions are given, runs the full suite, commits, pushes
# main, fast-forwards release to the same commit, and dispatches the
# publish workflow ON release with matching inputs. Pull requests merge
# into main; release is where main goes to be published, and the
# workflow refuses any other ref (docs/release-and-tag.md, "Two
# branches").
#
# Every guard runs BEFORE anything is written, because half of this cannot be
# taken back: npm never allows republishing a version, and proxy.golang.org
# caches a Go module version immutably.
#
# See docs/release-and-tag.md.
publish:
	@test -n "$(V)$(GOV)" || \
	  (echo "Usage: make publish [V=x.y.z] [GOV=x.y.z]   (npm version, Go module version)" && exit 1)
	@if [ -n "$(V)" ]; then \
	  echo "$(V)" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$$' || \
	    { echo "publish: V=$(V) is not a semver x.y.z (build metadata is not accepted)"; exit 1; }; \
	  case "$(V)" in *+*) echo "publish: V=$(V) carries +build metadata, which npm discards"; exit 1 ;; esac; \
	fi
	@if [ -n "$(GOV)" ]; then \
	  echo "$(GOV)" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$$' || \
	    { echo "publish: GOV=$(GOV) is not a semver x.y.z (build metadata is not accepted)"; exit 1; }; \
	  case "$(GOV)" in *+*) echo "publish: GOV=$(GOV) carries +build metadata"; exit 1 ;; esac; \
	  $(MAKE) --no-print-directory check-go-major V=$(GOV); \
	fi
	@# ONE NUMBER NAMES A RELEASE (ADR-104). Both must be given and equal:
	@# comparing only a STATED pair leaves `make publish V=x` bumping one file
	@# and not the other, which is the same split by omission. The invariant
	@# is also a test in both ports, which is what holds the publish workflow
	@# to it -- this guard is here to refuse BEFORE anything is written.
	@if [ "$(V)" != "$(GOV)" ]; then \
	  echo "publish: V='$(V)' and GOV='$(GOV)' must be given and equal:"; \
	  echo "         one number names a release (ADR-104, since 0.70.0)."; \
	  exit 1; fi
	@command -v gh >/dev/null 2>&1 || \
	  (echo "publish: needs the gh CLI to dispatch the workflow" && exit 1)
	@test "$$(git rev-parse --abbrev-ref HEAD)" = "main" || \
	  (echo "publish: must be on main (currently $$(git rev-parse --abbrev-ref HEAD))" && exit 1)
	@test -z "$$(git status --porcelain)" || \
	  (echo "publish: working tree is not clean" && exit 1)
	@git fetch origin main --quiet && test -z "$$(git rev-list HEAD..origin/main)" || \
	  (echo "publish: local main is behind origin/main" && exit 1)
	@# ASK THE REMOTE, NOT THE CLONE. `git fetch origin main` does not fetch
	@# tags, so a local rev-parse passes in a fresh or stale clone while the
	@# tag already exists on origin -- and by the time the workflow refuses,
	@# this target has already bumped and pushed main.
	@if [ -n "$(V)" ] && git ls-remote --exit-code --tags origin "refs/tags/v$(V)" >/dev/null 2>&1; then \
	  echo "publish: tag v$(V) already exists on origin"; exit 1; fi
	@if [ -n "$(GOV)" ] && git ls-remote --exit-code --tags origin "refs/tags/go/v$(GOV)" >/dev/null 2>&1; then \
	  echo "publish: tag go/v$(GOV) already exists on origin"; exit 1; fi
	@if [ -n "$(V)" ] && git rev-parse -q --verify "refs/tags/v$(V)" >/dev/null 2>&1; then \
	  echo "publish: tag v$(V) already exists locally"; exit 1; fi
	@# release IS A FAST-FORWARD OF main. A release that has a commit main
	@# does not cannot be fast-forwarded, and the push below would refuse
	@# AFTER the bump is on main -- so ask first. No release branch yet is
	@# fine: the push below creates it.
	@if git ls-remote --exit-code --heads origin release >/dev/null 2>&1; then \
	  git fetch origin release --quiet; \
	  git merge-base --is-ancestor origin/release HEAD || \
	    { echo "publish: origin/release has commits main does not; merge release into main first"; exit 1; }; \
	fi
	@if [ -n "$(GOV)" ] && git rev-parse -q --verify "refs/tags/go/v$(GOV)" >/dev/null 2>&1; then \
	  echo "publish: tag go/v$(GOV) already exists locally"; exit 1; fi
	@# main may already name the version, as the first change of a minor
	@# sets it (docs/release-and-tag.md): then nothing moves and nothing
	@# is committed, and release moves to main as it stands.
	@if [ -n "$(V)" ]; then cd ts && npm version --no-git-tag-version --allow-same-version $(V) && npm run sync-version; fi
	@if [ -n "$(GOV)" ]; then \
	  perl -pi -e 's/^const VERSION = ".*"/const VERSION = "$(GOV)"/' go/aontu.go; \
	  grep -q '^const VERSION = "$(GOV)"' go/aontu.go || \
	    { echo "publish: failed to set VERSION in go/aontu.go"; exit 1; }; \
	fi
	$(MAKE) all
	@# package-lock.json is gitignored in this repo, so only package.json moves.
	@# THREE PATHS, not one: `npm run sync-version` rewrites ts/src/aontu.ts's
	@# VERSION constant after `npm version`, and `make all` above rebuilds
	@# ts/dist from it -- both of which are committed. Staging package.json
	@# alone left the release commit claiming a version its own source and
	@# build did not, which ts/test/version.test.ts catches in the publish
	@# job, AFTER the tag push and before `npm publish`. It fails closed, and
	@# it fails late; staging all three is what makes it not happen.
	@if [ -n "$(V)" ];   then git add ts/package.json ts/src/aontu.ts ts/dist; fi
	@if [ -n "$(GOV)" ]; then git add go/aontu.go; fi
	git diff --cached --quiet || git commit -m "release:$(if $(V), npm $(V))$(if $(GOV), go $(GOV))"
	git push origin main
	@# release MOVES TO THIS COMMIT, as a fast-forward: a plain push refuses
	@# anything else, which is the guard above once more, at the remote.
	@# The first release creates the branch. The daily workflow runs the
	@# full matrix on every push to release, beside the publish run.
	git push origin HEAD:refs/heads/release
	@# `--ref release` is a MOVING target: another push can land between the
	@# push above and the run resolving, and be released under the version
	@# just bumped. Pin the dispatch to the SHA we pushed.
	gh workflow run publish.yml --ref release \
	  -f npm=$(if $(V),true,false) -f go=$(if $(GOV),true,false) \
	  -f expect_sha=$$(git rev-parse HEAD)
	@echo
	@echo "dispatched. watch with:  gh run list --workflow=publish.yml --limit 1"

# Go's semantic import versioning: from v2 on, the MAJOR must appear in the
# module path. Tagging go/v2.0.0 while go.mod still says
# `module github.com/aontu-lang/aontu/go` produces a version the toolchain
# will not resolve -- and the tag cannot be taken back. Refuse instead.
check-go-major:
	@test -n "$(V)" || (echo "Usage: make check-go-major V=x.y.z" && exit 1)
	@major=$$(echo "$(V)" | cut -d. -f1); \
	 path=$$(sed -n 's/^module //p' go/go.mod); \
	 if [ "$$major" -ge 2 ]; then \
	   case "$$path" in \
	     */v$$major) : ;; \
	     *) echo "publish: go.mod says '$$path' but v$(V) is major $$major."; \
	        echo "         Go requires the major in the module path from v2 on:"; \
	        echo "           module $$path/v$$major"; \
	        echo "         Every consumer's import path changes with it."; \
	        exit 1 ;; \
	   esac; \
	 else \
	   case "$$path" in \
	     */v[0-9]*) echo "publish: go.mod path '$$path' carries a major suffix but V=$(V) is major $$major." && exit 1 ;; \
	     *) : ;; \
	   esac; \
	 fi

# Publish Go module directly: make publish-go V=0.1.2
# Prefer `make publish GOV=...`, which runs the guards and the workflow.
publish-go: test-go
	@# BRANCH AND CLEANLINESS GUARDS, checked before anything is written.
	@#
	@# This target commits to the CURRENT branch, tags THAT commit, and then
	@# pushes `main` plus the tag. Run from a feature branch it therefore tags
	@# unreviewed code and publishes it as an immutable Go module version,
	@# while pushing a `main` that does not contain the commit at all -- a
	@# module release nobody reviewed, which proxy.golang.org caches forever.
	@test "$$(git rev-parse --abbrev-ref HEAD)" = "main" || \
	  (echo "publish-go: must be on main (currently $$(git rev-parse --abbrev-ref HEAD))" && exit 1)
	@test -z "$$(git status --porcelain)" || \
	  (echo "publish-go: working tree is not clean" && exit 1)
	@git fetch origin main --quiet && test -z "$$(git rev-list HEAD..origin/main)" || \
	  (echo "publish-go: local main is behind origin/main" && exit 1)
	@test -n "$(V)" || (echo "Usage: make publish-go V=x.y.z" && exit 1)
	# Portable in-place edit: `sed -i ''` is BSD/macOS only and fails on
	# GNU sed (it reads '' as the script), which left VERSION stale.
	perl -pi -e 's/^const VERSION = ".*"/const VERSION = "$(V)"/' go/aontu.go
	@grep -q '^const VERSION = "$(V)"' go/aontu.go || \
	  (echo "publish-go: failed to set VERSION in go/aontu.go" && exit 1)
	git add go/aontu.go
	git commit -m "go: v$(V)"
	git tag go/v$(V)
	git push origin main go/v$(V)
	if command -v gh >/dev/null 2>&1; then gh release create go/v$(V) --title "go/v$(V)" --notes "Go module release v$(V)"; fi

tags-go:
	git tag -l 'go/v*' --sort=-version:refname

reset:
	cd ts && npm run reset
	cd go && go clean -cache
	cd go && go build ./...
	cd go && go test -v ./...
