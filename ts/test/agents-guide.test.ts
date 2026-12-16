/* Copyright (c) 2026 Richard Rodger, MIT License */

// AGENTS.md is an index, not the manual. The cap is the enforcement:
// without it the file reaccumulates the detail that belongs in
// docs/contributing/, and an agent reads a manual instead of a map.

import { describe, test } from 'node:test'
import * as Assert from 'node:assert'
import * as Fs from 'node:fs'
import * as Path from 'node:path'

const REPO = Path.join(__dirname, '..', '..')

const CAP = 1200

// The sections from this heading on are carried whole, so the index
// cap counts what stands before it and they have a cap of their own.
const CLIENT = '\n## Client work\n'
const CLIENT_CAP = 900

// Whitespace-separated tokens, the `wc -w` count, so the number a
// contributor checks by hand is the number that fails the build.
function words(md: string): number {
  return md.split(/\s+/).filter((w) => '' !== w).length
}


describe('agents-guide', () => {

  test('agents-md-is-within-the-word-cap', () => {
    const md = Fs.readFileSync(Path.join(REPO, 'AGENTS.md'), 'utf8')
    const at = md.indexOf(CLIENT)
    Assert.ok(-1 !== at, 'AGENTS.md has no "Client work" section')
    const count = words(md.slice(0, at))
    Assert.ok(count <= CAP,
      `AGENTS.md is ${count} words before "Client work", over the `
      + `${CAP}-word cap by ${count - CAP}. It is an index: move the `
      + 'detail into docs/contributing/ and link it.')
    const client = words(md.slice(at))
    Assert.ok(client <= CLIENT_CAP,
      `AGENTS.md is ${client} words from "Client work" on, over the `
      + `${CLIENT_CAP}-word cap by ${client - CLIENT_CAP}. Those `
      + 'sections are carried as given, and nothing is added to them.')
  })

  test('claude-md-is-the-same-file', () => {
    const claude = Path.join(REPO, 'CLAUDE.md')
    const target = Fs.lstatSync(claude).isSymbolicLink() ?
      Fs.readlinkSync(claude) :
      Fs.readFileSync(claude, 'utf8').trim()
    Assert.equal(target, 'AGENTS.md',
      'CLAUDE.md must be a link to AGENTS.md, not a second copy. A '
      + 'checkout without symlink support writes the target as the '
      + 'contents, which is still one file and passes here.')
  })

  test('every-link-resolves', () => {
    const dir = Path.join(REPO, 'docs', 'contributing')
    const pages = [['AGENTS.md', REPO]].concat(
      Fs.readdirSync(dir).filter((f) => f.endsWith('.md'))
        .map((f) => [Path.join('docs', 'contributing', f), dir]))
    let checked = 0
    for (const [file, from] of pages) {
      const md = Fs.readFileSync(Path.join(REPO, file), 'utf8')
      for (const m of md.matchAll(/\]\(([^)]+)\)/g)) {
        const target = m[1]
        if (target.startsWith('http') || target.startsWith('#')) {
          continue
        }
        const [rel, anchor] = target.split('#')
        const path = Path.join(from, rel)
        Assert.ok(Fs.existsSync(path), `${file} links to ${target}`)
        if (null != anchor && '' !== anchor) {
          const slugs = [...Fs.readFileSync(path, 'utf8')
            .matchAll(/^#+\s+(.*)$/gm)]
            .map((h) => h[1].toLowerCase().replace(/[^a-z0-9 -]/g, '')
              .trim().replace(/ /g, '-'))
          Assert.ok(slugs.includes(anchor),
            `${file} links to ${target}, and that heading is not there`)
        }
        checked++
      }
    }
    Assert.ok(20 < checked, `only ${checked} links checked`)
  })

})
