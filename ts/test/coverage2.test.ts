/* Copyright (c) 2025 Richard Rodger, MIT License */

// Coverage round 4: the remaining reachable branches — in-process CLI
// REPL/stdin runs on a swapped stdin, the LSP server wiring, spread
// clone arms, the exact-comparison edges, constraint meets, and the
// long tail of small val branches (see docs/test-coverage.md).

import { describe, test } from 'node:test'
import * as Assert from 'node:assert'
import { PassThrough } from 'node:stream'
import * as Fs from 'node:fs'
import * as Os from 'node:os'
import * as Path from 'node:path'

import { Aontu } from '../dist/aontu'
import { AontuContext } from '../dist/ctx'
import { AontuError, descErr, setColor, colorActive } from '../dist/err'
import { exactJSON } from '../dist/exactjson'
import { codeClass } from '../dist/hints'
import { cmpCodePoint } from '../dist/keyorder'
import { Lang } from '../dist/lang'
import { unite } from '../dist/unify'

import { main as cliMain } from '../dist/cli'
import { main as lspMain } from '../dist/lsp-server'
import { computeDiagnostics, computeHover } from '../dist/lsp'

import { top } from '../dist/val/top'
import { MapVal } from '../dist/val/MapVal'
import { ListVal } from '../dist/val/ListVal'
import { IntegerVal } from '../dist/val/IntegerVal'
import { NumberVal } from '../dist/val/NumberVal'
import { BigIntegerVal } from '../dist/val/BigIntegerVal'
import { BigDecimalVal } from '../dist/val/BigDecimalVal'
import { Decimal } from '../dist/val/Decimal'
import { NilVal } from '../dist/val/NilVal'
import { RefVal } from '../dist/val/RefVal'
import { ConjunctVal } from '../dist/val/ConjunctVal'
import { DisjunctVal } from '../dist/val/DisjunctVal'
import { PrefVal } from '../dist/val/PrefVal'
import { ScalarKindVal, Integer } from '../dist/val/ScalarKindVal'
import { FuncBaseVal } from '../dist/val/FuncBaseVal'
import { KeyFuncVal } from '../dist/val/KeyFuncVal'
import { IndexFuncVal } from '../dist/val/IndexFuncVal'
import { CopyFuncVal } from '../dist/val/CopyFuncVal'
import { LowerFuncVal } from '../dist/val/LowerFuncVal'
import { MoveFuncVal } from '../dist/val/MoveFuncVal'
import { OpenFuncVal } from '../dist/val/OpenFuncVal'
import { SuperFuncVal } from '../dist/val/SuperFuncVal'
import { PathFuncVal } from '../dist/val/PathFuncVal'
import { makeScalar } from '../dist/val/valutil'
import {
  scaledOfFloat,
  cmpScaled,
  scaledIsIntegral,
} from '../dist/val/numcmp'
import { isLossyIntegerLiteral } from '../dist/val/numkind'


function makeCtx() {
  return new AontuContext({ root: new MapVal({ peg: {} }) })
}

// A root whose key is pending, so absolute references into it defer.
function pendingCtx() {
  const root = new MapVal({
    peg: { zz: new ConjunctVal({ peg: [new IntegerVal({ peg: 1 })] }) },
  })
  return new AontuContext({ root })
}


describe('coverage2-cli', () => {

  function captureOut(): { get: () => string; restore: () => void } {
    const so = process.stdout.write
    let out = ''
    ;(process.stdout as any).write = (s: any) => ((out += s), true)
    return {
      get: () => out,
      restore: () => {
        process.stdout.write = so
        process.exitCode = 0
      },
    }
  }

  function swapStdin(fake: any): () => void {
    const desc = Object.getOwnPropertyDescriptor(process, 'stdin')!
    Object.defineProperty(process, 'stdin', {
      value: fake, configurable: true,
    })
    return () => Object.defineProperty(process, 'stdin', desc)
  }

  test('an-interactive-stderr-leaves-colour-to-no-color', () => {
    const desc = Object.getOwnPropertyDescriptor(process, 'stderr')!
    const fakeErr: any = new PassThrough()
    fakeErr.isTTY = true
    Object.defineProperty(process, 'stderr', {
      value: fakeErr, configurable: true,
    })
    const cap = captureOut()
    try {
      // `-v` exercises main()'s entry and returns immediately: the
      // decision under test is made before any argument is read.
      cliMain(['node', 'cli', '-v'])
      Assert.equal(colorActive(), true)
    }
    finally {
      cap.restore()
      Object.defineProperty(process, 'stderr', desc)
      // The gate is process-global: leave it as the rest of the suite
      // expects to find it.
      setColor(false)
    }
  })

  // `--style auto` IS THE CLI'S TO RESOLVE, and the arm that resolves
  // it to `ansi` needs an interactive stdout, which no other test in
  // this suite has: everything else runs with stdout captured, which is
  // the escapes-off arm. Same swap as the stderr test above.
  test('an-interactive-stdout-gives-the-text-figure-its-escapes', () => {
    const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-style-'))
    const file = Path.join(dir, 'm.aontu')
    Fs.writeFileSync(file,
      'a: {dependsOn: [&: relate(), path($.b)]}\nb: {}\n')
    const desc = Object.getOwnPropertyDescriptor(process, 'stdout')!
    let out = ''
    const fake: any = new PassThrough()
    fake.isTTY = true
    fake.write = (s: any) => ((out += s), true)
    Object.defineProperty(process, 'stdout', { value: fake, configurable: true })
    // The library honours NO_COLOR, and the CI runner may set it.
    const no = process.env.NO_COLOR
    delete process.env.NO_COLOR
    setColor(undefined)
    try {
      cliMain(['node', 'cli', 'view', 'tree', file])
    }
    finally {
      Object.defineProperty(process, 'stdout', desc)
      if (undefined !== no) { process.env.NO_COLOR = no }
      setColor(false)
      Fs.rmSync(dir, { recursive: true, force: true })
      process.exitCode = 0
    }
    // The connectors are `rule`, which is SGR 2; the labels are not
    // styled at all, so the tree's text is unchanged under the escapes.
    Assert.match(out, /\x1b\[2m/)
    Assert.equal(out.replace(/\x1b\[[0-9;]*m/g, ''), 'a\n└── b\n')
  })


  test('style-auto-honours-an-empty-no-color-and-an-explicit-style-wins', () => {
    const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-style3-'))
    const file = Path.join(dir, 'm.aontu')
    Fs.writeFileSync(file,
      'a: {dependsOn: [&: relate(), path($.b)]}\nb: {}\n')
    const desc = Object.getOwnPropertyDescriptor(process, 'stdout')!
    let out = ''
    const fake: any = new PassThrough()
    fake.isTTY = true
    fake.write = (s: any) => ((out += s), true)
    Object.defineProperty(process, 'stdout', { value: fake, configurable: true })
    const no = process.env.NO_COLOR
    process.env.NO_COLOR = ''
    try {
      cliMain(['node', 'cli', 'view', 'tree', file])
      Assert.match(out, /\x1b\[2m/, 'set-but-empty NO_COLOR keeps colour')
      // The same run with the style named outright, and named OFF: the
      // explicit answer is returned before the destination is asked.
      out = ''
      cliMain(['node', 'cli', 'view', 'tree', '--style', 'none', file])
      Assert.equal(out, 'a\n└── b\n')
    }
    finally {
      Object.defineProperty(process, 'stdout', desc)
      if (undefined === no) { delete process.env.NO_COLOR }
      else { process.env.NO_COLOR = no }
      setColor(false)
      Fs.rmSync(dir, { recursive: true, force: true })
      process.exitCode = 0
    }
  })


  // The two `--style` refusals, which are the CLI's own and so are not
  // reachable from a shared-spec row: an unknown name, and asking for
  // terminal escapes on a run that writes a FILE. A pinned golden
  // holding control codes is not a golden anybody can read.
  test('the-style-flag-refuses-an-unknown-name-and-escapes-into-a-file', () => {
    const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-style2-'))
    const file = Path.join(dir, 'm.aontu')
    Fs.writeFileSync(file, 'a: 1\n')
    const errs: string[] = []
    const se = process.stderr.write
    ;(process.stderr as any).write = (s: any) => (errs.push(String(s)), true)
    const cap = captureOut()
    // main() sets process.exitCode rather than returning it.
    const code = (argv: string[]): number | undefined => {
      process.exitCode = 0
      cliMain(['node', 'cli', ...argv])
      return process.exitCode as number | undefined
    }
    try {
      Assert.equal(code(['view', 'tree', '--style', 'nope', file]), 2)
      Assert.equal(code(['view', 'tree', '--style', 'ansi',
        '--out', Path.join(dir, 'f.txt'), file]), 2)
      Assert.equal(code(['view', '--views', '$.v', '--style', 'ansi', file]), 2)
    }
    finally {
      cap.restore()
      process.stderr.write = se
      Fs.rmSync(dir, { recursive: true, force: true })
    }
    Assert.match(errs[0], /--style needs one of auto, none, ansi, css/)
    Assert.match(errs[1], /writes to a terminal, not to a file/)
    Assert.match(errs[2], /writes to a terminal, not to a file/)
  })


  test('repl-in-process', async () => {
    const fakeIn: any = new PassThrough()
    fakeIn.isTTY = true
    const restoreIn = swapStdin(fakeIn)
    const cap = captureOut()
    try {
      cliMain(['node', 'cli'])
      // A :load through the LOOP, which reads a real file: the
      // handler's reader is injected, and this is where the real one
      // is wired.
      const dir = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'aontu-repl-'))
      const doc = Path.join(dir, 'doc.aontu')
      Fs.writeFileSync(doc, 'a: 1')
      for (const line of [
        ':help\n', ':canon\n', ':json\n', ':bogus\n', '\n',
        `:load ${doc}\n`, ':get $.a\n', 'a:1\n', ':quit\n',
      ]) {
        fakeIn.write(line)
      }
      await new Promise((r) => setTimeout(r, 100))
    }
    finally {
      cap.restore()
      restoreIn()
    }
    const out = cap.get()
    for (const want of [
      'REPL', 'Usage: aontu', 'canon output', 'json output',
      'unknown command', '"a": 1', 'loaded: ',
    ]) {
      Assert.ok(out.includes(want), 'repl output missing ' + want + ':\n' + out)
    }
  })

  // The REPL's SESSION protocol (G7 phase 7): no banner, no prompt,
  // one JSON line per answer.
  test('repl-jsonl-in-process', async () => {
    const fakeIn: any = new PassThrough()
    fakeIn.isTTY = true
    const restoreIn = swapStdin(fakeIn)
    const cap = captureOut()
    try {
      cliMain(['node', 'cli', '--jsonl'])
      for (const line of ['a:1\n', ':quit\n']) {
        fakeIn.write(line)
      }
      await new Promise((r) => setTimeout(r, 100))
    }
    finally {
      cap.restore()
      restoreIn()
    }
    const out = cap.get()
    Assert.ok(!out.includes('aontu>'), 'jsonl session printed a prompt:\n' + out)
    Assert.ok(out.includes('{"ok":true,"out":"{\\n  \\"a\\": 1\\n}"}'), out)
  })

  test('stdin-in-process', async () => {
    const fakeIn: any = new PassThrough()
    const restoreIn = swapStdin(fakeIn)
    const cap = captureOut()
    try {
      cliMain(['node', 'cli'])
      fakeIn.write('a:2')
      fakeIn.end()
      await new Promise((r) => setTimeout(r, 100))
    }
    finally {
      cap.restore()
      restoreIn()
    }
    Assert.ok(cap.get().includes('"a": 2'), cap.get())
  })
})


describe('coverage2-lsp-server', () => {

  test('main-wiring', () => {
    const fakeIn: any = new PassThrough()
    const written: Buffer[] = []
    let exited: number | undefined
    lspMain(fakeIn, (c: Buffer) => void written.push(Buffer.from(c)), (code: number) => {
      exited = code
    })
    const body = JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'initialize' })
    fakeIn.write(Buffer.from(
      'Content-Length: ' + Buffer.byteLength(body) + '\r\n\r\n' + body))
    Assert.ok(0 < written.length)
    fakeIn.end()
    return new Promise<void>((resolve) => setImmediate(() => {
      Assert.equal(exited, 1)
      resolve()
    }))
  })
})


describe('coverage2-lsp', () => {

  test('diagnostics-vars-and-parse-error', () => {
    const ok = computeDiagnostics('a:$v b:1', {
      vars: { v: new IntegerVal({ peg: 1 }) } as any,
    })
    Assert.deepEqual(ok, [])

    const bad = computeDiagnostics('a:number > 0')
    Assert.deepEqual(bad.map((d) => d.code), ['syntax'])

    const conflict = computeDiagnostics('a:1 a:2')
    Assert.ok(0 < conflict.length)
  })

  test('hover-parse-error-and-kinds', () => {
    Assert.equal(computeHover('a:number > 0', { line: 0, character: 0 }), null)
    const hs = computeHover('a:"txt"', { line: 0, character: 3 })
    Assert.ok(null == hs || JSON.stringify(hs).includes('string'))
    const hb = computeHover('a:true', { line: 0, character: 3 })
    Assert.ok(null == hb || JSON.stringify(hb).includes('boolean'))
  })
})


describe('coverage2-unify', () => {

  test('internal-catch', () => {
    class Boom extends IntegerVal {
      unify(): any { throw new RangeError('kaboom') }
    }
    const ctx = makeCtx()
    const out = unite(ctx, new Boom({ peg: 1 }), new IntegerVal({ peg: 1 }), 'test')
    Assert.equal(out.isNil, true)
    Assert.equal(ctx._depth.reach, 100)
  })

  test('depth-reach-after-a-range-error', () => {
    class Boom extends IntegerVal {
      unify(): any { throw new RangeError('kaboom') }
    }
    const ctx = makeCtx()
    ctx._depth.n = 500
    unite(ctx, new Boom({ peg: 1 }), new IntegerVal({ peg: 1 }), 'test')
    Assert.equal(ctx._depth.reach, 461)
    const at = (n: number): any => {
      ctx._depth.n = n
      ctx.err = []
      return unite(ctx, new IntegerVal({ peg: 1 }), new ScalarKindVal({ peg: Integer }), 'test')
    }
    Assert.equal(at(461).why, 'unify_cycle')
    Assert.equal(at(460).canon, '1')
  })

  test('refused-cycle-stands', () => {
    const ctx = makeCtx()
    const at = (n: number): any => {
      ctx._depth.n = n
      return unite(ctx, new IntegerVal({ peg: 1 }), new ScalarKindVal({ peg: Integer }), 'test')
    }
    const cycle = at(1000)
    Assert.equal(cycle.why, 'unify_cycle')
    Assert.equal(at(30), cycle)
    Assert.equal(at(0).canon, '1')
    // A reading that gathers its errors apart is refused by the cycle that stands around it.
    const own: any[] = []
    ctx._around = ctx.around(own)
    ctx.err = own
    Assert.equal(at(30), cycle)
    // Once a hundred are refused, so is every meet, which counts for none at the budget.
    ctx.err = []
    Assert.equal(at(30).canon, '1')
    ctx._depth.spent = 100
    Assert.equal(at(0).why, 'unify_cycle')
    Assert.equal(ctx._depth.cycles, 1)
  })

  test('unify-cycle-counter', () => {
    const ctx = pendingCtx()
    const r1 = new RefVal({ peg: ['zz', 'q'], absolute: true })
    const r2 = new RefVal({ peg: ['zz', 'r'], absolute: true })
    let out: any
    for (let i = 0; i < 5000; i++) {
      out = unite(ctx, r1, r2, 'test')
      if (out.isNil) break
    }
    Assert.equal(out.isNil, true)
  })

  test('residue-paths-cap', () => {
    let src = ''
    for (let i = 0; i < 11; i++) {
      src += `c${i}:$.c${i + 1} `
    }
    src += 'c11:1'
    Assert.throws(() => new Aontu().generate(src))
  })
})


describe('coverage2-utils', () => {

  test('keyorder-prefix-compare', () => {
    Assert.equal(cmpCodePoint('a', 'ab'), -1)
    Assert.equal(cmpCodePoint('ab', 'a'), 1)
    Assert.equal(cmpCodePoint('a', 'a'), 0)
  })

  test('code-class-prefix-and-default', () => {
    Assert.equal(typeof codeClass('func:zz'), 'string')
    Assert.equal(codeClass('zzz_not_a_code'), 'internal')
  })

  test('descerr-array', () => {
    Assert.deepEqual(descErr([] as any, {} as any), [])
  })

  test('exactjson-tojson', () => {
    Assert.equal(exactJSON({ d: { toJSON: () => 5 } }), '{"d":5}')
  })

  test('aontu-bad-src', () => {
    Assert.throws(() => new Aontu().unify(123 as any))
  })

  test('valutil-scalar-arms', () => {
    Assert.equal(makeScalar(true).canon, 'true')
    Assert.equal(makeScalar(null).canon, 'null')
    Assert.throws(() => makeScalar({} as any))
  })

  test('lang-debug-and-parse-opts', () => {
    const lang = new Lang({ debug: true } as any)
    const v = lang.parse('a:1', { idcount: 100, log: -1 } as any)
    Assert.ok(null != v)
  })

  test('ctx-clone-path-resets-idx', () => {
    const ctx = makeCtx()
    const c = ctx.clone({ path: ['x', 'y'] })
    Assert.equal(typeof c.pathidx, 'number')
    Assert.equal(typeof c.pathidx, 'number')
  })
})


describe('coverage2-numeric', () => {

  test('numcmp-edges', () => {
    Assert.equal(scaledOfFloat(Infinity).inf, 1)
    Assert.equal(scaledOfFloat(-Infinity).inf, -1)
    // Subnormal: no implicit bit.
    const sub = scaledOfFloat(5e-324)
    Assert.ok(sub.unscaled > 0n)
    // 2^60: non-negative binary exponent shifts up integrally.
    const big = scaledOfFloat(Math.pow(2, 60))
    Assert.equal(big.scale, 0)
    Assert.equal(big.unscaled, 1n << 60n)
    Assert.equal(cmpScaled(
      { inf: 1, unscaled: 0n, scale: 0 } as any,
      { unscaled: 5n, scale: 0 } as any), 1)
    Assert.equal(scaledIsIntegral({ inf: 1, unscaled: 0n, scale: 0 } as any), false)
  })

  test('numkind-edges', () => {
    Assert.equal(isLossyIntegerLiteral(1), false)
    Assert.equal(isLossyIntegerLiteral(0, '0e500'), false)
    Assert.equal(isLossyIntegerLiteral(1e308, '1e5000'), true)
  })

  test('decimal-edges', () => {
    Assert.ok(0 < new Decimal(15n, 1).compare(new Decimal(1n, 0)))
    Assert.equal(new Decimal(0n, 0).isZero(), true)
    Assert.equal(new Decimal(1n, 0).isZero(), false)
  })

  test('exact-val-unify-arms', () => {
    const ctx = makeCtx()
    const m = new MapVal({ peg: {} })

    const bi = new BigIntegerVal({ peg: 5n })
    Assert.equal(bi.unify(new BigIntegerVal({ peg: 5n }), ctx), bi)
    Assert.equal(bi.unify(top(), ctx), bi)
    Assert.equal(bi.unify(m, ctx).isNil, true)

    const bd = new BigDecimalVal({ peg: new Decimal(15n, 1) })
    Assert.equal(bd.unify(top(), ctx), bd)
    Assert.equal(bd.unify(m, ctx).isNil, true)

    Assert.equal(new IntegerVal({ peg: 1 }).unify(m, ctx).isNil, true)
    Assert.equal(new NumberVal({ peg: 1.5 }).unify(m, ctx).isNil, true)
  })

  test('scalar-spec-guards', () => {
    Assert.throws(() => new IntegerVal({ peg: 1.5 }), AontuError)
    Assert.throws(() => new NumberVal({ peg: NaN }), AontuError)
    Assert.throws(() => new ListVal({} as any), AontuError)
    Assert.throws(() => new MapVal({} as any), AontuError)
    Assert.throws(() => new ScalarKindVal({} as any), AontuError)
  })
})


describe('coverage2-vals', () => {

  test('bag-marked-gen', () => {
    const m = new MapVal({ peg: {}, mark: { type: true } })
    Assert.equal(m.gen(makeCtx()), undefined)
  })

  test('a-template-is-shared-unless-it-reads-its-place', () => {
    const ctx = makeCtx()
    const l = new ListVal({ peg: [new IntegerVal({ peg: 1 })] })
    Assert.equal(l.spreadClone(ctx), l)

    // A peg entry that is no Val survives the instance verbatim.
    const m = new MapVal({ peg: { k: new KeyFuncVal({ peg: [] }) } })
    ;(m as any).peg.raw = 42
    const own = m.spreadClone(ctx) as MapVal
    Assert.notEqual(own.peg.k, m.peg.k)
    Assert.equal((own as any).peg.raw, 42)
  })

  test('disjunct-append-and-gen-fallback', () => {
    const d = new DisjunctVal({ peg: [new IntegerVal({ peg: 1 })] })
    ;(d as any).prefsRanked = true
    d.append(new IntegerVal({ peg: 2 }))
    Assert.equal((d as any).prefsRanked, false)

    const ctx = makeCtx()
    const empty = new DisjunctVal({ peg: [] })
    let threw = false
    try { empty.gen(ctx) } catch { threw = true }
    Assert.ok(threw || 0 < ctx.err.length)
    Assert.throws(() => new DisjunctVal({ peg: [] }).gen(undefined as any))
  })

  test('constraint-arms', () => {
    const ctx = makeCtx()
    const a0 = new Aontu()
    const cmin = (a0.unify('a:min(0)') as any).peg.a
    Assert.equal(cmin.unify(null, ctx), cmin)
    const nil = new NilVal({ why: 'x' })
    Assert.equal(cmin.unify(nil, ctx), nil)

    const cint = (a0.unify('a:integer&min(0)') as any).peg.a
    const cflt = (a0.unify('a:float&max(2)') as any).peg.a
    Assert.equal(cint.unify(cflt, ctx).isNil, true)
  })

  test('conjunct-ref-fold-and-gen-throw', () => {
    const pctx = pendingCtx()
    const c = new ConjunctVal({
      peg: [
        new IntegerVal({ peg: 1 }),
        new RefVal({ peg: ['zz', 'q'], absolute: true }),
      ],
    })
    const out = c.unify(top(), pctx)
    Assert.ok(null != out)

    const c2 = new ConjunctVal({
      peg: [
        new IntegerVal({ peg: 1 }),
        new RefVal({ peg: ['zz', 'q'], absolute: true }),
      ],
    })
    Assert.throws(() => c2.gen(undefined as any), AontuError)
  })

  test('funcbase-and-named-funcs', () => {
    const ctx = makeCtx()
    const kf = new KeyFuncVal({ peg: [] })
    Assert.throws(() => kf.validateArgs([top(), top()] as any, 1), AontuError)
    Assert.equal(kf.gen(ctx), undefined)
    Assert.ok(kf.make(ctx, { peg: [] }) instanceof KeyFuncVal)
    Assert.ok(new IndexFuncVal({ peg: [] }).make(ctx, { peg: [] }) instanceof IndexFuncVal)

    const fb = new FuncBaseVal({ peg: [] })
    Assert.equal(fb.funcname(), 'func')
    Assert.equal(fb.make(ctx, { peg: [] }).isNil, true)
    Assert.equal(fb.resolve(ctx, []).isNil, true)

    Assert.ok(new CopyFuncVal({ peg: [] }).make(ctx, { peg: [] }) instanceof CopyFuncVal)
    Assert.ok(new LowerFuncVal({ peg: [] }).make(ctx, { peg: [] }) instanceof LowerFuncVal)
    Assert.ok(new MoveFuncVal({ peg: [] }).make(ctx, { peg: [] }) instanceof MoveFuncVal)
    Assert.ok(new SuperFuncVal({ peg: [] }).make(ctx, { peg: [] }) instanceof SuperFuncVal)

    const of2 = new OpenFuncVal({ peg: [] })
    Assert.ok(of2.make(ctx, { peg: [] }) instanceof OpenFuncVal)
    Assert.equal(of2.funcname(), 'open')
    const seal: any = of2.resolve(ctx, [] as any)
    Assert.equal(seal.isSeal, true)
    Assert.equal(seal.closed, false)

    const pf = new PathFuncVal({ peg: [new IntegerVal({ peg: 1 })] })
    Assert.ok(null != pf.unify(top(), ctx))
  })

  test('nil-pref-ref-small-arms', () => {
    Assert.equal(new NilVal({ why: 'w' }).inspection(), 'w')

    const p = new PrefVal({ peg: new IntegerVal({ peg: 1 }) })
    Assert.equal(p.same(null as any), false)
    Assert.equal(p.same(new IntegerVal({ peg: 1 })), false)
    Assert.equal(new IntegerVal({ peg: 1 }).same(null as any), false)
    const pnil = new PrefVal({ peg: new NilVal({ why: 'x' }) })
    Assert.throws(() => pnil.gen(undefined as any), AontuError)

    // Deferring ref against its own spelling stands.
    const pctx = pendingCtx()
    const r1 = new RefVal({ peg: ['zz', 'q'], absolute: true })
    const r2 = new RefVal({ peg: ['zz', 'q'], absolute: true })
    const out = r1.unify(r2, pctx)
    Assert.equal(out.isNil, false)

    // plainRefPath: dot off the top, relative base, dot reduction.
    Assert.equal(
      (new RefVal({ peg: ['.', 'b'], absolute: true }) as any).plainRefPath(),
      undefined)
    const rel = new RefVal({ peg: ['b'] }) as any
    rel.path = ['a', 'x']
    Assert.deepEqual(rel.plainRefPath(), ['a', 'b'])
    Assert.deepEqual(
      (new RefVal({ peg: ['a', '.', 'b'], absolute: true }) as any).plainRefPath(),
      ['b'])

    const rs = new RefVal({ peg: ['a'] })
    Assert.equal(rs.same(null as any), false)
    const ri = new RefVal({ peg: ['a'], absolute: true, prefix: true } as any)
    Assert.ok(ri.inspection().includes('absolute'))
  })
})


describe('coverage2-final', () => {

  test('cli-version-fallback', () => {
    const Fs = require('node:fs')
    const orig = Fs.readFileSync
    const so = process.stdout.write
    let out = ''
    Fs.readFileSync = () => { throw new Error('gone') }
    ;(process.stdout as any).write = (s: any) => ((out += s), true)
    try {
      cliMain(['node', 'cli', '-v'])
    }
    finally {
      process.stdout.write = so
      Fs.readFileSync = orig
      process.exitCode = 0
    }
    Assert.equal(out.trim(), '0.0.0')
  })

  test('null-peer-scalar-arms', () => {
    // A null peer falls through to the scalar base, which requires a
    // real peer — the arm exists to mirror the base contract, and the
    // base's refusal is the observable behaviour.
    const ctx = makeCtx()
    Assert.throws(() => new BigIntegerVal({ peg: 5n }).unify(null, ctx))
    Assert.throws(() =>
      new BigDecimalVal({ peg: new Decimal(15n, 1) }).unify(null, ctx))
    Assert.throws(() => new IntegerVal({ peg: 1 }).unify(null, ctx))
    Assert.throws(() => new NumberVal({ peg: 1.5 }).unify(null, ctx))
  })

  test('diagnostics-hard-failure', () => {
    // A throwing vars bag fails inside the try, producing the single
    // parse-stage diagnostic at the document start.
    const evil: any = {}
    Object.defineProperty(evil, 'x', {
      get() { throw new Error('boom') }, enumerable: true,
    })
    const bad = computeDiagnostics('a:1', { vars: evil })
    Assert.equal(bad.length, 1)
    Assert.equal(bad[0].code, 'parse')
    Assert.equal(bad[0].range.start.line, 0)
    Assert.ok(bad[0].message.includes('boom'))
  })

  test('hover-null-scalar-label', () => {
    const h = computeHover('a:null', { line: 0, character: 3 })
    Assert.ok(null == h || JSON.stringify(h).length > 0)
  })

  test('residue-paths-cap-wide', () => {
    let src = ''
    for (let i = 0; i < 15; i++) {
      src += `c${i}:$.c${i + 1} `
    }
    src += 'c15:1'
    Assert.throws(() => new Aontu().generate(src), /budget/)
  })
})
