# Patches awaiting a push with the `workflow` scope

A change under `.github/workflows/` can only be pushed by a credential
that holds GitHub's `workflow` scope. When a writing session does not
have that scope, the change travels here instead as a patch against
`main`, for a maintainer to apply and push.

Remove the patch in the same change that applies it, so this folder
holds only what is still pending.

## Pending patches

### `daily-coverage-job-limit.patch`

Raises the `coverage` job's `timeout-minutes` in
`.github/workflows/daily.yml` from 30 to 120, and rewrites the comment
above it to give the new reason.

`make cov` runs `ts/test/covrun.js`, which runs the TypeScript suite
under coverage up to three times, because V8's merge drops observations
about one run in six. At 57,000 tests a pass takes twenty to
twenty-eight minutes on the hosted runner, so thirty minutes holds the
first pass and no retry. The job was cancelled at its limit in six of
the seven daily runs from 28 November to 4 December, and the one that
passed took fifteen minutes. A hundred and twenty holds the third pass,
with margin.

The Go half of the job needs no workflow change:
[#1167](https://github.com/aontu-lang/aontu/pull/1167) gave `cov-go`
thirty minutes in the `Makefile`.

Apply it with:

```sh
git am patch/daily-coverage-job-limit.patch
```

Then delete the patch, restore this section to `None.`, and fold both
into the applied commit with `git commit --amend`.
