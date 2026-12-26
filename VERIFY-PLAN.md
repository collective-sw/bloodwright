# Bloodwright: test and verification plan

Follow-up to `PLAN.md`. The library is built (M1 to M6). This plan says how to prove it works, how to run every check, and how to compare it with Playwright on the same tests. Nothing here is built yet unless marked.

Marks: **[T]** tested in this project, **[D]** read in docs or tool help, **[A]** assumed.

Pinned: Blood 0.0.22, chrome-headless-shell 159.0.8154.6, Playwright 1.65.1 on Node 22.23.4, macOS 27.3 arm64.

## 1. Questions this plan answers

| # | Question | Answered by |
|---|---|---|
| Q1 | Does each function do what section 3 and 5 of `PLAN.md` say? | Unit and Chrome suites, mutation run (sections 2, 5) |
| Q2 | Does it behave like Playwright wherever both offer the same thing? | Parity run on one shared scenario set (section 3) |
| Q3 | Is it faster than Playwright, and where? | Speed run on the same scenarios (section 4) |
| Q4 | Is it at least as steady under load? | Flake run (section 4.4) |
| Q5 | Does it work off this one Mac? | Linux, CI, Chrome versions (section 6) |

## 2. What exists today

All of this passes on the headless shell, re-run by hand after every milestone [T].

| Check | Command | Size today | Proves |
|---|---|---|---|
| Types, lint | `blood check && blood lint bloodwright e2e` | 0 findings | builds clean |
| Unit, no browser | `blood test --skip-tag chrome` | 125 tests | command JSON, routing, timeouts on a virtual clock, key table |
| Chrome | `blood test --tag chrome` | 85 tests | real behaviour on local pages |
| Soak | `tools/soak.sh 20` | 20 of 20 | no flaky test, nothing left running |
| Leaks | `tools/leak-check.sh` | 4 exit paths | Chrome and its profile always go away |
| Speed budgets | `tools/bench.sh` | 12 budget rows | each step stays under its budget |
| CDP isolation | `tools/check-cdp-strings.sh` | 1 rule | protocol names only in `cdp.blood` and `cdp_*.blood` |
| Shared browser | `tools/start-browser.sh`, `BLOODWRIGHT_ENDPOINT`, `tools/stop-browser.sh` | same Chrome suite | one browser for a whole run |
| Playwright timing | `node tools/compare/run.mjs <work folder> 12` | 1 login test, 12 runs | first data point only (section 4.0) |

Add `BLOOD_NO_VERDICT_CACHE=1` to any `blood test` line to force a real run. Without it Blood replays cached verdicts [T].

Done by hand once, not repeatable yet [T]: 15 deliberate breakages of the library, 14 caught by tests, a test added for the 15th.

**Known gaps.**

1. Linux has never been run [T: not run].
2. No CI. Every result is from one machine.
3. Parity with Playwright rests on reading its docs, not on running both.
4. The speed comparison is one tiny login test on a local file, and it does not yet show a clear win (section 4.0).
5. No test page uses a real front-end framework (controlled inputs, virtual lists, route changes).
6. The mutation run is not scripted, so it cannot be repeated.
7. No coverage number. `blood test --help` lists no coverage flag [D].
8. Only two Chrome builds tried (159 headless shell, 158 Chrome for Testing).
9. Longest run so far is 20 suites. No memory or file handle watch over thousands of pages.
10. One rare failure (click on an animation that is only just starting) is fixed on statistical evidence: 0 failures in 100 suite runs since, not a proof [T].

## 3. Parity with Playwright: one scenario set, two runners

Hand-writing each test twice drifts. Instead, write each scenario once as data and run it through both libraries.

```
compare/
  scenarios/
    click-waits-for-enabled/
      page.html        the page under test, local, no network
      steps.json       what to do and what to expect
  run_bloodwright.blood   reads steps.json, drives Bloodwright
  run_playwright.mjs      reads steps.json, drives Playwright (library, not the test runner)
  diff.mjs                compares the two result files
  DIFFERENCES.md          every accepted difference, with the reason
```

`steps.json` uses only what both libraries have, which is exactly the 0.1 scope:

```json
{
  "name": "click-waits-for-enabled",
  "timeout_ms": 2000,
  "steps": [
    { "do": "goto", "page": "page.html" },
    { "do": "click", "by": "text", "value": "Save" },
    { "do": "read_text", "by": "css", "value": "#status" },
    { "do": "count", "by": "test_id", "value": "row" }
  ]
}
```

Step kinds: `goto`, `set_content`, `click`, `fill`, `press`, `read_text`, `read_attr`, `read_value`, `count`, `all_texts`, `is_visible`, `wait_for`, `wait_for_text`, `wait_for_url`, `eval`, `title`, `url`. Locators: `css`, `text`, `test_id`, optional `nth`.

Each runner prints one JSON line per scenario:

```json
{ "name": "click-waits-for-enabled", "outcome": "ok", "values": ["Saved", 3], "error": null, "ms": 41.2 }
```

`diff.mjs` compares `outcome`, `values` and the error class. Time is kept for section 4, never compared here. Error classes map as: Playwright `TimeoutError` to `Error.Timeout`, strict mode violation to `Error.Selector`, evaluation failure to `Error.Script`, navigation failure to `Error.Navigation` [A: mapping to confirm when built].

Every difference gets one of three verdicts:

- **Bug in Bloodwright.** Fix it and add a test in `e2e/`.
- **Chosen difference.** Write it in `DIFFERENCES.md` with the reason. Known ones today [T]: `beforeunload` questions are accepted, `by_text` matches shown text only and not submit input labels, key combinations are refused, `fill` refuses date, color, range, checkbox and select.
- **Outside 0.1.** Remove the scenario.

**Where scenarios come from.**

1. Each of the Chrome tests we already have, restated as a scenario (about 80).
2. Each row of the waiting rules in `PLAN.md` section 5, with a pass case and a timeout case.
3. Playwright's published actionability table and locator docs, read as a checklist of behaviours [D].
4. The names of the cases in Playwright's own tests for click, fill, press, locators and waiting, read as a checklist. We write our own page and steps for each. See decision 2.
5. Four small apps we write ourselves under `compare/apps/`: a to-do list with inputs driven by script state, a list that renders rows late, a dialog that animates in, and a page that changes route without loading.

Target: 150 scenarios. Both runners use the same browser binary through `executablePath`, headless, with the mock keychain flags.

Limit of this method [A]: it can only show differences inside the shared feature set, and only on pages we thought to write.

## 4. Speed against Playwright

The complaint to beat is slow CI runs, so measure what a CI run pays for, on CI-sized machines.

### 4.0 Where we stand

One login test, same browser binary, sandbox on for both, median of 12 runs on an Apple M4 [T]:

| Milliseconds | Bloodwright | Playwright |
|---|---|---|
| One test, whole command, nothing changed | 1026 | **704** |
| One test, whole command, after a small edit | 1250 | **730** |
| One test, whole command, build not reusable | 2854 | not measured |
| Inside the test, browser just started | **68** | 104 |
| Inside the test, 20 tests at once | 120 | 120 |
| 20 tests, shared browser against default workers | **1232** | 1325 |

Read plainly: the library is quicker inside a test, the two are level under parallel load, and `blood test` itself costs 0.3 to 2 seconds before the first test runs. The "much faster than Playwright" goal is **not shown yet**. The first job of the speed work is to find where that start-up time goes (`BLOOD_TEST_PROFILE=1` prints phase timings [D]) and whether a prebuilt test program or a release build removes it.

### 4.1 Rules for a fair run

- Same machine, same browser binary, same pages, same scenario set.
- At least 10 runs each. Report median and range. Alternate the two libraries (A B A B) so drift hits both.
- Give Playwright its best settings as well as its defaults: one browser reused, `fullyParallel`, worker count stated.
- Build caches warm for both, and the cold first run reported apart.
- Sandbox on for both. Playwright turns it off unless told otherwise, so the config sets `chromiumSandbox: true` [T].
- A row may be called faster only when its median is better and the ranges do not overlap.

### 4.2 What to measure

| Row | Bloodwright | Playwright | Why it matters |
|---|---|---|---|
| S1 One test, whole command | `blood test -k login` | `npx playwright test login` | the edit and run loop |
| S2 Test body only, browser up | timer in the runner | timer in the runner | library cost without start-up |
| S3 Start-up | launch and connect | `chromium.launch()` | paid once per run or per worker |
| S4 New context and page | per scenario | per scenario | paid by every test |
| S5 Full scenario set, one at a time | one browser | 1 worker | cost per test at scale |
| S6 Full scenario set, in parallel | default, shared browser | default workers, `fullyParallel` | what CI really runs |
| S0 Runner start-up | `blood test` on an empty test, by phase | `npx playwright test` on an empty test | the 0.3 to 2 s gap of section 4.0 |
| S7 Wait overhead | time from "ready" to "action done" | same | hidden cost of auto-waiting |
| S8 Peak memory and CPU seconds | `/usr/bin/time -l` | same | CI runner size |

S1, S2 and a first form of S5 and S6 exist for one test through `tools/compare/run.mjs` [T]. The rest is new.

### 4.3 Parallel runs

Playwright runs test files across worker processes. `blood test` already runs tests at the same time, with or without a shared browser [T: seen in the 20 test run], but its help shows no flag for the number of workers or for shards [D]. To measure: how many run at once, how that scales from 20 to 500 tests, how it behaves on a 2 core CI runner, and how to split one suite over several CI machines (several `blood test` commands, each with its own target list). Until then, claim nothing about parallel speed.

### 4.4 Steadiness under load

Run the whole scenario set 200 times through each library while every core is busy. Report failures per 1,000 scenario runs for both. Bloodwright's target is 0. Any failure is a bug to fix, never a retry.

### 4.5 Where the numbers go

`tools/compare/run.sh` writes `compare/results/<date>-<machine>.json` and a table in Markdown. The README shows the latest table with machine, versions and date. If Bloodwright is slower on a row, the row stays in.

## 5. Correctness beyond the comparison

| Check | How | Done when |
|---|---|---|
| Mutation run | `tools/mutate.sh`: a folder of small patches, each applied to a scratch copy, tests must fail. Start with the 15 from M5b, grow to 40 | every patch is caught |
| Property tests | more `pkg/verify` properties: probe result decoding, key table, mux under any interleaving (exists) | `blood test --seeds 0:200` passes |
| Fuzzing | `blood test --fuzz 60s` on the reply and event decoders [D: flag exists] | no trap, no hang |
| Faults on the fake wire | dropped reply, broken JSON, close mid command, reply after timeout | each gives the right `Error`, connection stays usable where it should |
| Sanitizers | `blood test --release --asan` and `--tsan` on the unit suite [D: flags exist] | clean |
| Long run | 5,000 contexts and pages on one browser, sampling Chrome memory and open files | flat after warm-up, leak check clean |
| Security | port bound to 127.0.0.1 only (`lsof`), profile folder mode 0700 and removed, no `--no-sandbox` anywhere, `caps` list in `package.blood` unchanged from an approved snapshot | all four checked by one script |
| Outside package | a fresh package built from the README alone, by copy and from the repository | its test passes (by copy: done in M6 [T]) |
| Slow tests | `blood test --slowest 10` | nothing in the unit suite above 100 ms |

## 6. Other machines and other Chromes

- **Linux x86-64.** Run the whole gate in a container and on a hosted CI runner. Expect work on Chrome discovery paths, the watchdog shell script, and the sandbox on newer Ubuntu, which limits unprivileged user namespaces [A]. Never fall back to `--no-sandbox` without the owner's say (decision 5).
- **Chrome versions.** Weekly: the pinned build, current stable, and the newest Chrome for Testing build. This is the early warning for protocol changes, which is why raw CDP lives in one file.
- **Full Chrome.** Keep one job on Chrome for Testing, on CI only, since on a desktop Mac it shows up as an app.

### CI layout (needs decision 1)

| Job | When | Time budget |
|---|---|---|
| check, lint, unit, CDP rule | every push | under 1 minute |
| Chrome suite, leak check, bench budgets (macOS arm64, Linux x86-64) | every push | under 3 minutes |
| Parity run and speed table | nightly and on request | under 15 minutes |
| Soak 20, flake run, mutation run, long run | nightly | under 60 minutes |
| Chrome version matrix | weekly | under 15 minutes |

Cache `~/.blood` and `.blood/` between runs.

## 7. Gates for calling 0.1.0 verified

1. Every check in section 2 passes on macOS arm64 and Linux x86-64 in CI.
2. Parity: 150 scenarios, every difference fixed or written in `DIFFERENCES.md`.
3. Flake run: 0 Bloodwright failures in 200 runs under load.
4. Mutation run: every patch caught.
5. Speed table published with method, including any row where Playwright wins.
6. Long run flat, security script clean.

## 8. Milestones

| # | Goal | Done when |
|---|---|---|
| V1 | Scenario format, both runners, `diff.mjs`, 20 scenarios | the diff of the 20 is empty or explained |
| V2 | 150 scenarios and the four small apps | gate 2 |
| V3 | Speed and flake harness (`tools/compare/run.sh`), parallel question answered | table S1 to S8 from this Mac |
| V4 | `tools/mutate.sh`, property, fuzz, fault, long run, security script | section 5 all green |
| V5 | Linux and CI, Chrome matrix | gates 1 to 6 on CI |

V1 to V4 need nothing from the owner. V5 needs decision 1.

Order: V3's start-up profiling first, since it decides whether the speed goal holds. Then V1, V2, V4, V5.

## 9. Risks

1. **Linux needs real work** (sandbox, paths, shell differences). It is the least known part [A].
2. **The speed goal may not be reachable inside the library.** The gap today is in `blood test` start-up, which belongs to the toolchain. If profiling confirms that, the options are a prebuilt test program, an upstream report, or a narrower claim.
3. **The scenario set flatters us** if we only write pages we already pass. Sources 3 to 5 in section 3 exist to counter that.
4. **Blood is pre-alpha.** A toolchain update can break the build; keep the pin and test an update on a branch.

## 10. Decisions for the owner

| # | Question | Recommendation |
|---|---|---|
| 1 | CI provider? The repository is `collective-sw/bloodwright` on GitHub | GitHub Actions: hosted macOS arm64 and Linux runners |
| 2 | Playwright's own tests: use as a checklist, or port them? | Checklist only. It keeps to the "learn, don't copy code" rule. Porting gives more cases but copies Apache 2.0 code and needs a notice file |
| 3 | May the small test apps use a real framework build (vendored, MIT)? | Yes, one React build checked in under `compare/apps/vendor/`, loaded from disk, no network |
| 4 | If the runner start-up cannot be cut from our side, report it upstream to Blood and publish the narrower claim? | Yes |
| 5 | Linux CI sandbox: allow the runner setting that re-enables user namespaces, never `--no-sandbox`? | Yes |
| 6 | Wording of the public speed claim? | Only the table, with method. No "x times faster" headline until CI numbers exist |
