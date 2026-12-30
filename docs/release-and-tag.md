# How to release and tag

aontu ships **two artifacts from one repository**, and they release by
different mechanisms:

| artifact | source of the version | released by | tag |
| --- | --- | --- | --- |
| npm `aontu` | `ts/package.json` `"version"` | publishing to the registry | `v<version>` |
| Go `github.com/aontu-lang/aontu/go` | `go/aontu.go` `const VERSION` | **the tag itself** | `go/v<version>` |
| the Go binaries, `aontu` and `aontu-lsp` | the same `VERSION` | a GitHub Release at the Go tag, and the image on GHCR, by the same run | `go/v<version>` |

That second row is the one that surprises people. A Go module has no
registry upload step: `proxy.golang.org` serves whatever a tag points at, so
**pushing the tag *is* the release**. There is nothing else to do, and
nothing to undo it.

This page blends how-to and explanation on purpose, under the exception
[STYLE-GUIDE.md](../STYLE-GUIDE.md) makes for it: a release is irreversible
enough that the rationale stays beside the commands.

> **This path is proven.** Its first end-to-end run was 2026-08-28:
> one dispatch from `main` at `2cec558` published npm `aontu@0.53.0`
> over OIDC and pushed both `v0.53.0` and `go/v0.1.11`. The trusted
> publisher registration on npmjs.com does name `aontu-lang/aontu` and
> `publish.yml`: that was the open question after the repository move,
> and the green run answers it.

## Two branches: `main` and `release`

Pull requests merge into `main`, and every push to it runs the standard
checks, `build.yml`: the happy path and one sampled group of the tests,
on Linux, in about three minutes. A release does not come from `main`.
It comes from `release`, a branch that is always a fast-forward of
`main`: `make publish` moves it to the commit it has just pushed, and
the publish workflow refuses a dispatch from any other ref, and a
`release` that carries a commit `main` does not.

The full run, `daily.yml` (three operating systems, both suites whole,
the coverage gate, the use cases, the system, the specification, the prose
gate, the CUE corpus and the release packages), runs nightly on `main`
and on every push to `release`, so the commit a release is cut from has
the whole of it run beside the publish run, which runs both suites once
more itself.

To create the branch, or to move it by hand:

```
git fetch origin main
git push origin origin/main:release   # a fast-forward, or it refuses
```

A `release` that does not fast-forward has commits of its own. Merge
`release` into `main` first, in a pull request like any other, and then
move it again.

## The normal path

```
make publish V=0.71.0 GOV=0.71.0   # the only shape there is
```

Bumps whichever versions you give (`V` for `ts/package.json`, `GOV` for
`go/aontu.go`) runs `make all` (both builds, both suites), commits, pushes
`main`, fast-forwards `release` to the same commit, and dispatches the
publish workflow on `release` with matching inputs, which publishes to
npm and writes `v<V>` and `go/v<GOV>`.

**Two inputs, one number**: the series are shared, so `V` and `GOV` are
both required and must be equal. Comparing only a stated pair would leave
`make publish V=0.71.0` bumping one file and not the other, which is the
same split by omission. See
[One version series, shared](#one-version-series-shared).

Every guard runs **before** anything is written, because half of this is
irreversible: npm never allows republishing a version, and
`proxy.golang.org` caches a Go module version immutably. It refuses unless
you are on `main`, with a clean tree, not behind `origin/main`, with
`release` carrying no commit `main` does not (so that it fast-forwards),
with neither tag already taken (asked of **origin**, since the clone's tag
list can be stale), and with the Go module path matching the major version.

### When `main` already names the version

The change that first gives a minor release of the language a meaning
moves `VERSION` on `main` to that minor's first release, so that a build
of `main` reads a file stating the new minor as its own. By the release,
`ts/package.json` and `go/aontu.go` already name the version
`make publish` takes, and there is nothing to bump. The target allows
for that: it runs `npm version` with `--allow-same-version`, it commits
only when the bump changed a file, and `release` moves to `main` as it
stands, the commit the run then tags.

### Or drive the workflow directly

Move `release` to `main` first (the section above), then **Actions →
publish → Run workflow**, on `release`, leaving `go` ticked unless only
the npm package changed. That single run publishes to npm and pushes
both tags.

The equivalent from a shell:

```
git push origin origin/main:release
gh workflow run publish.yml --ref release -f go=true \
  -f expect_sha=$(git rev-parse origin/release)
```

**There is no version input, deliberately.** The dispatch releases whatever
the ref already says, so bump the versions **first**, in a normal reviewed
PR:

```
# ts/package.json  "version": "0.54.0"
# go/aontu.go      const VERSION = "0.54.0"
```

A version input would let the dispatch and the files disagree: you would
tag `v0.54.0` on a package that says `0.53.0`. Reading from the files makes
that impossible by construction, and keeps the bump a diff someone approved
while the release stays a button.

Dispatch both halves. A TypeScript-only change still bumps both files to
the same number, and the Go tag it writes is a version with no Go change
in it, which costs nothing and keeps the series together. Leaving `go`
ticked with an unchanged `VERSION` is harmless either way: the workflow
refuses rather than moving an existing tag.

### Releasing without `gh`

**The dispatch is what publishes**, over OIDC, and it is the only thing
that may: a local publish goes over a token and bypasses the trusted
publisher entirely. So an environment without the `gh` CLI (an agent
session, a container that ships no forge tooling) does not get a
different release path. It gets the same one, driven through the API.

`make publish` refuses early in that environment, at its `command -v gh`
guard, and it refuses **before** it bumps anything, so nothing is left
half-done. Run what it would have run:

1. **Its guards, all of them, first.** On `main`, clean tree, not behind
   `origin/main`, `release` carrying no commit `main` does not, and
   neither tag already taken, asked of **origin**, because a clone's tag
   list is stale exactly when it matters. Everything after them is
   irreversible.
2. In `ts`,
   `npm version --no-git-tag-version --allow-same-version <V> && npm run sync-version`,
   which sets the version and then rewrites `ts/src/aontu.ts`'s
   `VERSION` to match, and the `perl` rewrite of `const VERSION` in
   `go/aontu.go`.
3. `make all`, both builds and both suites, against the bumped tree.
4. Stage the four paths the target stages: `ts/package.json`,
   `ts/src/aontu.ts`, `ts/dist` and `go/aontu.go`. **Three TypeScript
   paths, not one**: the source constant and the committed build move
   with the manifest, and `ts/test/version.test.ts` catches it in the
   publish job if they do not, which is after the tag push.
5. Commit `release: npm <V> go <GOV>` if step 2 changed a file, push
   `main`, and fast-forward `release` to it:
   `git push origin main:release`.
6. Dispatch `publish.yml` on `release` with `npm`, `go` and
   `expect_sha=<the commit release now resolves to>`, through
   `POST /repos/{owner}/{repo}/actions/workflows/publish.yml/dispatches`
   or any client for it.

`expect_sha` is the step to not skip. `--ref release` names a moving
branch, and the guard exists so that a push landing between yours
and the run cannot be released under the version just bumped. For the
same reason, **do not push to `release` while a publish run is in flight**:
the run resolves the ref more than once, and the tag it writes should be
the commit it tested.

First driven this way on 2026-09-10, for npm 0.62.0 and go 0.1.20.

## The trusted-publisher registration

The repository moved from `rjrodger/aontu` to `aontu-lang/aontu`, and **an
npm trusted publisher is bound to owner, repo, and workflow filename**. The
entry on npmjs.com must name `aontu-lang/aontu` and `publish.yml`, or the
OIDC exchange is refused: reported, unhelpfully, as a 404 (see below).
**The 0.53.0 release on 2026-08-28 published over OIDC, so the entry is
correct today.** It is recorded here because it breaks silently: an org
rename or a renamed workflow file voids it, and the failure lands after
the version bump is already pushed.

npmjs.com → the `aontu` package → Settings → Trusted Publisher → GitHub
Actions:

```
Organization or user:  aontu-lang
Repository:            aontu
Workflow filename:     publish.yml
Environment:           (blank — this workflow declares none)
```

## One version series, shared

**Since 0.70.0 the npm package and the Go module carry the same number**,
by [ADR-104](../ADR.md#adr-104--one-version-names-a-release-of-both-ports).
They were separate until then (npm on 0.6x, the module on 0.1.x), and
the argument for separating them was Go's semantic import versioning:

```
module github.com/aontu-lang/aontu/go      # ok for v0.x and v1.x
module github.com/aontu-lang/aontu/go/v2   # required from v2.x
```

Tagging `go/v2.0.0` while `go.mod` still declares the unsuffixed path
produces a version the Go toolchain will not resolve, and the tag cannot be
taken back. `make check-go-major` refuses that combination rather than
letting it reach a tag:

```
$ make check-go-major V=2.0.0
publish: go.mod says 'github.com/aontu-lang/aontu/go' but v2.0.0 is major 2.
         Go requires the major in the module path from v2 on:
           module github.com/aontu-lang/aontu/go/v2
         Every consumer's import path changes with it.
```

That constraint has not gone away. It **moved**, and the move is the
whole cost of sharing a number: the merge happened at major 0, where the
unsuffixed path is still correct, so nothing changed for a consumer
today. But npm's number is now the module's number, so **the release
that takes npm to 2.0.0 is the release that forces
`module github.com/aontu-lang/aontu/go/v2` and rewrites every consumer's
import path.** Before, npm could cross that line alone and the module
would not notice. The one-time, deliberate migration the separate series
deferred is now scheduled by whatever bumps the major, and `make
check-go-major` is what stops it happening by accident.

What is bought for that: one number to say, one number to read in a bug
report, and `aontu.version` the same string from both ports: the last
by-construction difference between the two ports' reports, which
[ADR-102](../ADR.md#adr-102--two-implementations-held-at-parity-by-shared-rows)
otherwise does not tolerate. `make publish` refuses `V` and `GOV` that
differ, so the two cannot drift back apart unnoticed, and a release of
one half alone is still possible. It just leaves the numbers unequal
until the next one squares them.

## The Go binaries

A Go release also carries the CLI as a download, so that an install
needs no toolchain. The `binaries` job cross-compiles `cmd/aontu` and
`cmd/aontu-lsp` for Linux, macOS and Windows on `amd64` and `arm64`,
pure Go with `CGO_ENABLED=0` and `-trimpath`, one archive per target
with the licence, plus `SHA256SUMS`; packages them for Linux; and
writes the installer and the package-manager manifests from the sums
(the next section). The `release` job puts all of it on a GitHub
Release at `go/v<version>`, and the `image` job pushes the Linux
binaries to GHCR. The script is `go/scripts/binaries.sh`, and run by
hand with the version and a directory it builds the same set for
inspection:

```
go/scripts/binaries.sh 0.1.15 dist
```

Three jobs, for the reason publish and tag are two: the build runs
project code with `contents: read` and hands the files on as an
artifact; the release job runs `gh` and nothing else, and is the second
place `contents: write` exists; the image job holds `packages: write`
and copies files into an image that runs nothing at build time. All
run only on the dispatch path with `go` ticked, after the tag, so a
release only ever exists for a tag that was written. Re-dispatching
after a partial run is safe here too: a release that already exists
has its assets replaced rather than failing the run, and an image tag
is simply pushed again. A prerelease version is marked as one on the
releases page and is not tagged `latest` on the registry.

A re-dispatch runs the same script at the same commit, so it does not
help when the script itself fails. The tags are out by then and hold
that commit, and the fix is a new one, so the binaries come with the
next patch version. 0.77.0 has none for that reason. The daily run
builds the same set on the publish run's toolchain: check that its
`Release packages` job is green before a release.

The binaries print the `VERSION` the commit declares, which `make
publish` set before tagging, so nothing is stamped at build time; the
script refuses a version the file does not declare. The `go install`
path is unchanged, and `go install …@v<version>` builds the same commit.

### The install channels

What a Go release carries, and what each channel still needs. The
channels that need nothing outside this repository are live from the
first release that carries them; the ones that need a repository of
their own are ready to seed, one copy per release from the release's
assets, until that is automated with a token for the repository.

| channel | on the release | needs |
| --- | --- | --- |
| `curl -fsSL https://aontu.dev/install.sh \| sh` | `install.sh`, the copy of `go/scripts/install.sh` | the site serves the same file from its `public/` directory, synced from the engine |
| the setup action, `aontu-lang/aontu/setup-action` | nothing: it runs the installer from its own checkout | nothing |
| `ghcr.io/aontu-lang/aontu:<version>` and `:latest` | pushed by the `image` job from `go/scripts/Dockerfile` | an owner of the organisation makes the package public, once, in the package's settings. A new package is private, and a pull without a login fails until then |
| `.deb`, `.rpm`, `.apk` for `amd64` and `arm64` | built by `nfpm` in `binaries.sh` | nothing; an apt or yum repository would be a separate decision |
| `nix run github:aontu-lang/aontu` | nothing: `flake.nix` builds from source | `go/vendorhash.txt` updated when `go.mod` or `go.sum` change, which `flake.nix` reads. `TestFlakeVendorHashMatchesTheModuleTree` in `go/flake_test.go` recomputes it and fails with the value to write; `nix build` names it too |
| Homebrew, `brew install aontu-lang/tap/aontu` | `aontu.rb`, the formula with the sums | the repository `aontu-lang/homebrew-tap`, with the file at `Formula/aontu.rb` |
| Scoop, `scoop install aontu` | `aontu.json`, with `checkver` and `autoupdate` | a bucket repository, `aontu-lang/scoop-bucket`, with the file in `bucket/`; Scoop's `checkver` then follows the releases |
| `winget`, `winget install AontuLang.Aontu` | `aontu_<version>_winget.tar.gz`, the three manifests in the `manifests/a/AontuLang/Aontu/<version>/` layout | a pull request to `microsoft/winget-pkgs` per release, by hand or with `wingetcreate` |
| AUR, `aontu-bin` | `aontu_<version>_aur.tar.gz`, `PKGBUILD` and `.SRCINFO` | an AUR account and a push of the two files per release |

The manifests are written by `go/scripts/manifests.sh`, which
`binaries.sh` runs last, from `SHA256SUMS`; run by hand with the version
and the directory it rewrites them. Every URL in them carries the tag
with its slash encoded, `go%2Fv<version>`, which is how GitHub serves a
release asset under a tag with a slash. Tools that read the latest
release from GitHub's API are unaffected by the tag's shape; the ones
that parse tag names as versions are the reason the release title
carries the plain version.

## Why publishing and tagging live in the same file

**npm allows exactly one workflow file per trusted publisher.** The entry
registered on npmjs.com names owner, repo, and a single workflow *filename*.
There is no second slot. The name itself is arbitrary: what matters is that
**only the registered file can publish**. So anything that must accompany a
publish (here, the tags) has to live inside that one file rather than in a
workflow of its own.

An OIDC token from an unregistered workflow is rejected, and npm reports it
as:

```
npm error 404 Not Found - PUT https://registry.npmjs.org/aontu
```

Read literally that says the package does not exist, which is nonsense: npm
answers an unregistered publisher with **404 rather than 403** so as not to
leak whether a package exists. Expect to lose an hour to the wrong
hypothesis unless you know this. The same 404 is what a stale owner/repo
registration produces after a repository move.

Renaming the registered file breaks publishing until the npm-side entry is
updated to match.

### Two credentials, easily conflated

Both are needed, and neither can do the other's job:

| permission | authority | does |
| --- | --- | --- |
| `id-token: write` | OIDC, exchanged for a short-lived credential *at npm* | publishes |
| `contents: write` | the per-run `GITHUB_TOKEN` | writes tags |

OIDC **cannot create a tag**: its audience is the registry, not GitHub.

**They live in separate jobs, and the split is a security boundary.** The
`publish` job runs `npm install`, the build and the tests (dependency
code and project code, with every lifecycle script refused by
`ts/.npmrc`) and keeps `contents: read`. The `tag`
job runs git and nothing else, and is the only place `contents: write`
exists. In one job they would share a credential: `checkout` persists its
token into the git config for the whole job, so every dependency
`postinstall` executed during `npm install` would be running alongside a
repository-write credential it has no business having.

And a second reason the two cannot be split across workflows: **a ref pushed
with `GITHUB_TOKEN` does not start another workflow run.** GitHub suppresses
that so workflows cannot trigger themselves. So "tag in workflow A, let the
publisher fire on the `v*` tag" publishes **nothing, silently**.

## What the workflow refuses to do

Guards that fail closed, in the order they run:

1. **A dispatch from any ref but `release`.** `gh workflow run --ref`
   accepts any branch, and the Makefile's guards only bind callers who went
   through `make publish`, so without this the Actions UI could release a
   feature branch, or `main` itself, irreversibly.
2. **A `release` that carries a commit `main` does not.** Every commit on
   `release` is on `main`, so what is released is what the pull requests
   merged and the checks ran on; a `release` patched beside `main` is
   refused until `main` carries the patch too.
3. **`release` having moved since the bump**, when `expect_sha` is given
   (as `make publish` does). `--ref release` names a mutable branch:
   between the release commit being pushed and the run resolving, another
   push can land and be released under the version just bumped.
4. **A tag that already exists *on a different commit*.** Means the version
   was not bumped, and moving it would rewrite a published release. A tag
   already pointing at **this** commit is the idempotent case (nothing to
   create, not an error) which is what makes re-dispatching after a partial
   release safe.
5. **A pushed tag that disagrees with the package version.** On the manual
   `v*` path only: pushing `v0.55.0` while `ts/package.json` still says
   `0.54.0` would resolve 0.54.0, find it already published, skip the
   publish and go green: leaving a tag with no release behind it.
6. **A failing build or test**, in both ports. `build.yml` runs the Go
   suite on every push and pull request, and `daily.yml` the full matrix
   on every push to `release`, so the commit is covered; the release
   re-runs both against the exact commit that becomes an immutable module
   version.

And one guard that fails *open*, on purpose:

7. **A version already on npm** is checked, not assumed. The registry is the
   source of truth for "is this released", not the tag: a run can publish and
   then fail before tagging, leaving a version on npm with nothing pointing
   at it. Without this check that state is unrecoverable: the publish step
   dies on `cannot publish over the previously published versions` before
   reaching the tag steps. Publishing only what is missing, and tagging
   either way, makes a dispatch idempotent and able to reconcile a
   half-finished release.

Skipping a publish assumes "same version means same code", which holds only
if `release` has not moved, so when the version is already present, the run
compares npm's recorded `gitHead` with the commit being released and refuses
a mismatch. An absent `gitHead` warns rather than blocks, because refusing
would make legitimate recovery impossible.

A prerelease (`0.54.0-beta.1`) publishes under the `next` dist-tag, not
`latest`, so it is never handed to an unpinned install.

Publishing happens **before** tagging, so a tag only ever exists for a
release that actually reached the registry. A failed publish writes no tag,
and the dispatch can simply be re-run.

## If something goes wrong

**The run failed at the tag step.** The publish succeeded; only the ref write
did not. Re-dispatch: the registry check skips the completed publish and
retries the tag. If it fails again, a tag protection rule is refusing
`GITHUB_TOKEN`, and that is a repository settings fix, not a workflow one.

**The version is on npm but untagged.** Same remedy: re-dispatch. This is
exactly the case guard 6 exists for.

**A tag was pushed pointing at the wrong commit.** For the Go module, assume
it is permanent. `proxy.golang.org` caches module versions immutably and by
design, so deleting and re-pushing a `go/vX.Y.Z` tag does **not** change what
consumers resolve. Do not try to fix a Go tag in place: bump to the next
patch version and tag that instead.

**npm refuses the publish.** That version already exists. npm does not allow
republishing a version, ever. Bump and re-release.

**npm answers 404 on a `PUT`.** The trusted publisher does not match this
run: wrong owner/repo (the move to `aontu-lang`), wrong workflow filename, or
no registration at all. It is not a missing package.

## The manual paths, and why to prefer the button

Pushing a `v*` tag by hand still triggers `publish.yml`, which publishes the
npm package. It does **not** tag the Go module: the tag job runs only on the
dispatch path.

`npm run repo-tag` (in `ts/`) commits, pushes, and tags from whatever branch
is checked out. It predates this workflow and has none of its guards.

`make publish-go V=x.y.z` rewrites `const VERSION`, commits, tags, and pushes
in one step, and it is sharper than it looks. It commits to whatever branch
is **currently checked out**, tags that commit, then runs
`git push origin main go/vX.Y.Z`. Run from a feature branch it therefore
publishes an immutable Go module version pointing at unreviewed code, while
pushing a `main` that does not contain that commit at all. The target now
refuses unless you are on `main`, with a clean tree, not behind
`origin/main`.

Prefer the dispatch anyway: it runs the tests and the guards, and it never
commits. Neither manual path moves `release`.

Neither path can double-publish: npm refuses an existing version, which is a
safe way to fail.

**Never run `npm run repo-publish` locally**: it publishes over a token and
bypasses OIDC entirely.
