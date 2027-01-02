/* Copyright (c) 2025 Richard Rodger, MIT License */


import { describe, test } from 'node:test'
import { readFileSync } from 'node:fs'
import { join } from 'node:path'

import { strict as assert } from 'node:assert'

import { expect } from './expect'

import { VERSION } from '..'


describe('version', () => {

  test('the package carries one parser and all the peers its plugins need', () => {
    const dir = join(__dirname, '..')
    const pkg = JSON.parse(readFileSync(join(dir, 'package.json'), 'utf8'))
    const stack = Object.keys(pkg.dependencies).filter(name => name.startsWith('@tabnas/'))
    assert.deepEqual(pkg.bundleDependencies, stack)
    for (const name of stack) {
      const file = join(dir, 'node_modules', name, 'package.json')
      const plugin = JSON.parse(readFileSync(file, 'utf8'))
      assert.equal(plugin.version, pkg.dependencies[name], name)
      for (const peer of Object.keys(plugin.peerDependencies ?? {})) {
        assert.ok(stack.includes(peer), name + ' needs ' + peer)
      }
    }
  })


  test('matches package.json', () => {
    // At runtime __dirname is dist-test/, so one level up is ts/.
    const pkg = JSON.parse(
      readFileSync(join(__dirname, '..', 'package.json'), 'utf8'))

    expect(VERSION).equal(pkg.version)
  })


  test('is a plain semver triple', () => {
    expect(/^\d+\.\d+\.\d+$/.test(VERSION)).equal(true)
  })


  // ADR-104: one number names a release, so this reads the other port's
  // literal.
  test('matches the Go module', () => {
    const src = readFileSync(
      join(__dirname, '..', '..', 'go', 'aontu.go'), 'utf8')
    const found = /^const VERSION = "([^"]*)"/m.exec(src)

    expect(null != found).equal(true)
    expect(VERSION).equal(found?.[1])
  })

})
