// Times the same login test in Bloodwright and in Playwright, on the same browser.
//
//   export BLOODWRIGHT_CHROME=/path/to/chrome-headless-shell
//   node tools/compare/run.mjs <work folder> [runs]
//
// The work folder must be outside this repository. Everything is written there, and Playwright is
// installed there from npm, without its browsers. The two sides take turns, so that a busy moment
// of the machine hits both. Any failed test stops the comparison.

import { spawnSync } from "node:child_process"
import { cpSync, existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs"
import { cpus, loadavg } from "node:os"
import { dirname, join, relative, resolve } from "node:path"
import { fileURLToPath } from "node:url"

const here = dirname(fileURLToPath(import.meta.url))
const project = resolve(here, "../..")
const runs = Number(process.argv[3] ?? 10)
const TESTS = 20

const stop = why => { console.error(`compare: ${why}`); process.exit(1) }
if (!process.argv[2]) stop("give a work folder outside this repository")
const work = resolve(process.argv[2])
if (!relative(project, work).startsWith("..")) stop("the work folder must be outside this repository")
if (!existsSync(process.env.BLOODWRIGHT_CHROME ?? "")) stop("set BLOODWRIGHT_CHROME to the path of a Chrome binary")
if (!(runs >= 1)) stop("the number of runs must be 1 or more")

const blood = join(work, "blood")
const playwright = join(work, "playwright")
const bodyTimes = join(work, "body-times")

// Blood keeps what it builds outside the project. A cache of its own can be emptied without touching the user's.
const cache = join(work, "blood-cache")
process.env.BLOOD_CACHE_DIR = cache

function command(cwd, program, args, env = {}) {
  const start = process.hrtime.bigint()
  const done = spawnSync(program, args, { cwd, env: { ...process.env, ...env }, encoding: "utf8" })
  const ms = Number(process.hrtime.bigint() - start) / 1e6
  if (done.status !== 0) stop(`${program} ${args.join(" ")} failed:\n${done.error ?? ""}${done.stdout}${done.stderr}`)
  return { ms, out: done.stdout + done.stderr }
}

const bodies = text => [...text.matchAll(/body_us (\d+)/g)].map(m => Number(m[1]) / 1000)

/** One timed `blood test`. The cache of earlier verdicts is off, so the tests really run. */
function runBlood(file, tests, env = {}) {
  const { ms, out } = command(blood, "blood", ["test", `login/${file}`, "--show-output"], { BLOOD_NO_VERDICT_CACHE: "1", ...env })
  if (!out.includes(` passed=${tests} `) || bodies(out).length !== tests) stop(`expected ${tests} passed tests:\n${out}`)
  return { ms, bodies: bodies(out) }
}

/** Empties the build store. The fetched packages and the toolchain stay, as on a machine that has them. */
function emptyBuildStore() {
  const drop = (folder, keep) => {
    for (const name of readdirSync(folder)) if (!keep.includes(name)) rmSync(join(folder, name), { recursive: true, force: true })
  }
  drop(cache, ["v1", "toolchain"])
  drop(join(cache, "v1"), ["pkgs"])
}

/** One timed `npx playwright test`. */
function runPlaywright(file, tests, args = []) {
  rmSync(bodyTimes, { force: true })
  const { ms, out } = command(playwright, "npx", ["playwright", "test", file, ...args], { BODY_TIMES: bodyTimes })
  const found = bodies(readFileSync(bodyTimes, "utf8"))
  if (!out.includes(`${tests} passed`) || found.length !== tests) stop(`expected ${tests} passed tests:\n${out}`)
  return { ms, bodies: found }
}

// ---- Set up ---------------------------------------------------------------------------------

for (const folder of [blood, playwright, cache]) rmSync(folder, { recursive: true, force: true })
mkdirSync(work, { recursive: true })
cpSync(join(here, "blood"), blood, { recursive: true })
cpSync(join(project, "bloodwright"), join(blood, "bloodwright"), { recursive: true })
cpSync(join(here, "playwright"), playwright, { recursive: true })
for (const folder of [blood, playwright]) cpSync(join(project, "e2e/pages/login.html"), join(folder, "login.html"))

const layers = "std.sys.Host, bloodwright.Wire.Auto(bloodwright.LaunchOptions {}), bloodwright.Browser.Live"
const numbers = Array.from({ length: TESTS }, (_, i) => i + 1)
writeFileSync(join(blood, "login/twenty_tests.blood"), "namespace login\n" + numbers.map(i => `\ntest "log in ${i}" {\n    provide { ${layers} } {\n        assert log_in()?\n    }\n}\n`).join(""))
writeFileSync(join(playwright, "twenty.spec.js"), `const { test } = require("@playwright/test")\nconst { logIn } = require("./login")\n\n` + numbers.map(i => `test("log in ${i}", logIn)\n`).join(""))

command(playwright, "npm", ["install", "--no-audit", "--no-fund"], { PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD: "1" })
command(blood, "blood", ["pkg", "lock"])

console.log(`machine: ${cpus()[0].model}, ${cpus().length} cores, load ${loadavg()[0].toFixed(2)}`)
console.log(command(work, "blood", ["--version"]).out.trim())
console.log(`playwright ${command(playwright, "npx", ["playwright", "--version"]).out.trim()}, node ${process.version}`)
console.log(command(work, process.env.BLOODWRIGHT_CHROME, ["--version"]).out.trim())
console.log(`${runs} runs of each\n`)

// ---- Measure --------------------------------------------------------------------------------

const results = new Map()
const note = (name, ...values) => results.set(name, [...(results.get(name) ?? []), ...values])

// The first run of each is not counted, except that of an empty build store.
runPlaywright("one.spec.js", 1)
for (let i = 0; i < runs; i++) {
  emptyBuildStore()
  note("(a) one test, Bloodwright, first run with an empty build store", runBlood("one_tests.blood", 1).ms)
}

for (let i = 0; i < runs; i++) {
  const ours = runBlood("one_tests.blood", 1)
  const theirs = runPlaywright("one.spec.js", 1)
  note("(a) one test, Bloodwright", ours.ms)
  note("(a) one test, Playwright", theirs.ms)
  note("(b) body on a browser just started, Bloodwright", ...ours.bodies)
  note("(b) body on a browser just started, Playwright", ...theirs.bodies)
}

// Blood reuses the program of the last `blood test` only for the same choice of tests.
for (let i = 0; i < runs; i++) {
  runBlood("twenty_tests.blood", TESTS)
  note("(a) one test, Bloodwright, after a run of other tests", runBlood("one_tests.blood", 1).ms)
}

runBlood("twenty_tests.blood", TESTS)
for (let i = 0; i < runs; i++) {
  const ours = runBlood("twenty_tests.blood", TESTS)
  const one = runPlaywright("twenty.spec.js", TESTS, ["--workers=1"])
  const many = runPlaywright("twenty.spec.js", TESTS)
  note(`(c) ${TESTS} tests, Bloodwright, a browser for each test`, ours.ms)
  note(`(c) ${TESTS} tests, Playwright, 1 worker`, one.ms)
  note(`(c) ${TESTS} tests, Playwright, default workers`, many.ms)
  // The first test of a run has a browser that was just started, so it is left out.
  note("(b) body on a running browser, nothing else running, Playwright", ...one.bodies.slice(1))
  note(`(b) body while ${TESTS} tests share the machine, Playwright, default workers`, ...many.bodies)
}

const tools = join(project, "tools")
const started = command(tools, "./start-browser.sh", [])
const shared = Object.fromEntries([...started.out.matchAll(/export (\w+)='([^']*)'/g)].map(m => [m[1], m[2]]))
process.on("exit", () => spawnSync(join(tools, "stop-browser.sh"), { env: { ...process.env, ...shared } }))
note("start of the shared browser, once for each run in CI", started.ms)
runBlood("twenty_tests.blood", TESTS, shared)
for (let i = 0; i < runs; i++) {
  const ours = runBlood("twenty_tests.blood", TESTS, shared)
  note(`(c) ${TESTS} tests, Bloodwright, shared browser already running`, ours.ms)
  note(`(b) body while ${TESTS} tests share the machine, Bloodwright, shared browser`, ...ours.bodies)
}
for (let i = 0; i < runs; i++) note("(b) body on a running browser, nothing else running, Bloodwright", ...runBlood("one_tests.blood", 1, shared).bodies)

// What a person waits for who changes a test and runs it again.
const edited = [join(blood, "login/login.blood"), join(playwright, "login.js")].map(file => ({ file, text: readFileSync(file, "utf8") }))
for (let i = 0; i < runs; i++) {
  // A new text every time, because Blood also remembers what it built for earlier ones.
  for (const { file, text } of edited) writeFileSync(file, text.replace(/login\.html"/, `login.html?edit=${i}"`))
  note("(d) one test after an edit, Bloodwright", runBlood("one_tests.blood", 1).ms)
  note("(d) one test after an edit, Playwright", runPlaywright("one.spec.js", 1).ms)
}
for (const { file, text } of edited) writeFileSync(file, text)

// ---- Report ---------------------------------------------------------------------------------

const median = sorted => (sorted[(sorted.length - 1) >> 1] + sorted[sorted.length >> 1]) / 2
for (const [name, values] of [...results].sort(([a], [b]) => a.localeCompare(b))) {
  const sorted = values.toSorted((a, b) => a - b)
  console.log(`${name}: median ${median(sorted).toFixed(0)} ms, range ${sorted[0].toFixed(0)} to ${sorted.at(-1).toFixed(0)}, n=${sorted.length}`)
}
console.log(`\nload at the end ${loadavg()[0].toFixed(2)}`)
