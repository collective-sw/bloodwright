# Run tests

`bloodwright-test` runs the tests of a Blood package or workspace. It adds retries, projects, web servers, reports and a UI mode to `blood test`. Its options are those of `npx playwright test` wherever the option exists.

[Getting started](../getting-started.md#4-install-the-test-runner) says how to install it.

## Run

```sh
bloodwright-test                        # everything
bloodwright-test guests                 # files or names that contain "guests"
bloodwright-test shop/cart_tests.blood:21
bloodwright-test -g "signs? in"         # names that fit a regular expression
bloodwright-test --last-failed          # what failed the last time
bloodwright-test --only-changed main    # what your branch touches
bloodwright-test --list                 # show the tests, run none
bloodwright-test --ui                   # run them from a page
```

The exit code is 0 when all went well, and 1 when not.

## Options you will use most

| Option | What it does |
|---|---|
| `--headed`, `--debug` | Shows the browser, or goes step by step. See [Debug tests](debugging.md) |
| `--retries N` | Runs a failed test again, up to N times. One that then passes is called flaky |
| `-j`, `--workers N` | Runs N tests at the same time, or a part of the cores, such as `50%` |
| `--project NAME` | Runs these projects of the config. It takes every word that follows, so put filters before it |
| `--repeat-each N` | Runs each test N times |
| `--timeout MS` | Sets the time for one test. The default is 30 seconds, and 0 is no limit |
| `-x`, `--max-failures N` | Stops after the first failure, or after N |
| `-u`, `--update-snapshots` | Writes new [baselines](writing-tests.md#compare-with-a-snapshot) |
| `--trace MODE` | Records [traces](debugging.md#record-a-trace) |
| `--reporter NAMES` | Chooses the [reports](#reports) |

`bloodwright-test --help` lists all of them. An option on the command line wins over the config file.

## The config file

Put `bloodwright.config.json` in the folder where you run the tests. All of it is optional:

```json
{
    "timeout": 30000,
    "retries": 1,
    "workers": "50%",
    "reporter": [["list"], ["html"]],
    "expect": { "timeout": 5000 },
    "use": {
        "baseURL": "http://127.0.0.1:3000",
        "trace": "on-first-retry"
    },
    "webServer": {
        "command": "npm run start",
        "url": "http://127.0.0.1:3000",
        "reuseExistingServer": true
    }
}
```

With `baseURL`, tests can write `page.goto("/guests")?`.

| Key | What it says |
|---|---|
| `testDir`, `testMatch`, `testIgnore` | Which files hold tests: a folder, and globs over the paths |
| `grep`, `grepInvert` | Which names run, as regular expressions |
| `timeout`, `globalTimeout` | The time for a test, and for the whole run, in milliseconds |
| `expect` | `timeout` of the checks, and the rules for snapshots under `toHaveScreenshot`, `toMatchSnapshot`, `toMatchAriaSnapshot` and `toPass` |
| `retries`, `repeatEach`, `workers` | As the options of the same name |
| `fullyParallel` | Whether the tests of a file run side by side. `true` unless you say otherwise |
| `maxFailures`, `forbidOnly`, `failOnFlakyTests`, `passWithNoTests`, `quiet` | As the options of the same name |
| `outputDir`, `preserveOutput` | Where tests leave files (`test-results`), and whether to keep them: `always`, `never` or `failures-only` |
| `snapshotDir`, `snapshotPathTemplate`, `updateSnapshots`, `ignoreSnapshots` | Where baselines are, and what to do with them |
| `reporter`, `reportSlowTests` | The reports, and how many slow tests to name |
| `use` | [Options of the browser and the context](#options-under-use) |
| `projects` | [Several setups](#projects) |
| `webServer`, `globalSetup`, `globalTeardown` | [What to start before the tests](#start-your-app) |
| `shard`, `sharedBrowser`, `tag`, `name`, `metadata`, `captureGitInfo` | The rest. `sharedBrowser` uses one headless browser for all tests |

A key that the runner does not know is an error.

## Options under `use`

They reach every test that uses `page_test`, `run_test` or `new_test_context`.

| Option | Example |
|---|---|
| `baseURL` | `"http://127.0.0.1:3000"` |
| `device` | `"iPhone 13"`, `"Pixel 7"`, `"iPad 10"`, `"Desktop Chrome"`. The first three also with ` landscape` |
| `viewport`, `screen` | `{ "width": 1280, "height": 720 }` |
| `deviceScaleFactor`, `isMobile`, `hasTouch`, `userAgent` | `2`, `true`, `true`, `"..."` |
| `locale`, `timezoneId` | `"en-GB"`, `"Europe/Rome"` |
| `colorScheme`, `reducedMotion` | `"dark"`, `"reduce"` |
| `geolocation`, `permissions` | `{ "latitude": 52.5, "longitude": 13.4 }`, `["geolocation"]` |
| `storageState` | The path of a [saved login](../api/context.md#saved-logins) |
| `extraHTTPHeaders`, `httpCredentials` | `{ "X-Test": "1" }`, `{ "username": "ada", "password": "..." }` |
| `offline`, `ignoreHTTPSErrors`, `bypassCSP`, `javaScriptEnabled`, `acceptDownloads` | `true` or `false` |
| `serviceWorkers` | `"block"` |
| `proxy` | `{ "server": "http://127.0.0.1:8888" }` |
| `testIdAttribute` | `"data-qa"` |
| `actionTimeout`, `navigationTimeout` | `10000`, `60000` |
| `trace`, `video` | `"off"`, `"on"`, `"retain-on-failure"`, `"on-first-retry"`, `"on-all-retries"`, `"retain-on-first-failure"` |
| `screenshot`, `pageFiles` | `"off"`, `"on"`, `"only-on-failure"`, `"on-first-failure"` |
| `headless`, `channel` | `false`, `"chrome-beta"` |

What a test says in its own `TestOptions` wins.

## Projects

A project runs the tests with a setup of its own. Its options go over those of the whole config, one by one:

```json
{
    "projects": [
        { "name": "setup", "testMatch": "**/setup_tests.blood" },
        { "name": "desktop", "testIgnore": "**/setup_tests.blood", "dependencies": ["setup"] },
        { "name": "phone", "testIgnore": "**/setup_tests.blood", "dependencies": ["setup"], "use": { "device": "iPhone 13" } }
    ]
}
```

- `dependencies` run first. When one fails, the projects that need it do not run.
- `teardown` names a project that cleans up at the end.
- `bloodwright-test --project phone` runs `setup` and `phone`. `--no-deps` leaves out `setup`.

## Start your app

`webServer` starts a program, waits until it answers, and stops it after the run. It is an object, or a list of them.

| Key | What it says |
|---|---|
| `command` | The shell command. The only key that must be there |
| `url` or `port` | What to wait for: an address that answers, or an open port |
| `reuseExistingServer` | Uses a server that already runs. Otherwise that is an error |
| `timeout` | How long the start may take. 60 seconds unless you say otherwise |
| `cwd`, `env` | Its folder, from that of the config, and its variables |
| `stdout`, `stderr` | `"pipe"` shows the output, `"ignore"` hides it. Only errors are shown unless you say otherwise |
| `gracefulShutdown` | `{ "signal": "SIGINT", "timeout": 5000 }` |

`globalSetup` and `globalTeardown` are shell commands that run before and after all tests. A setup command passes variables on by writing lines such as `TOKEN=abc` to the file that `$BLOODWRIGHT_ENV_FILE` names.

## Reports

Without a choice you get `list`, and `dot` in CI. Name others with commas on the command line, or as a list in the config, each with its options.

| Reporter | What comes out |
|---|---|
| `list`, `line`, `dot` | The progress in the terminal, in more or less detail |
| `html` | A page with the results, traces and videos, in `bloodwright-report`. Its option is `outputFolder` |
| `json`, `junit` | A file for other programs, named by `outputFile`. Without it, the terminal |
| `github` | Marks on the lines of a pull request, in GitHub Actions |
| `blob` | Results to join later, in `blob-report` |
| `null` | Nothing |
| `./my-reporter` | Your own program |

Open the last HTML report:

```sh
bloodwright-test show-report
```

## Run in CI

This GitHub Actions job runs the tests in four parts and joins the reports. It assumes that `blood`, `bloodwright-test` and Chrome are installed by the steps that you put in place of the comment.

```yaml
name: tests
on: [push]
jobs:
  test:
    runs-on: ubuntu-latest
    strategy:
      fail-fast: false
      matrix:
        shard: [1, 2, 3, 4]
    steps:
      - uses: actions/checkout@v4
      # Install Blood, bloodwright-test and Chrome here.
      - run: bloodwright-test --shard ${{ matrix.shard }}/4 --retries 1 --forbid-only --reporter github,blob
        env:
          BLOODWRIGHT_CHROME: /path/to/chrome-headless-shell
      - uses: actions/upload-artifact@v4
        if: ${{ !cancelled() }}
        with:
          name: blob-${{ matrix.shard }}
          path: blob-report
```

When all parts are done, copy the contents of every `blob-report` into one folder, without subfolders for the parts. `actions/download-artifact` does so with `pattern: blob-*` and `merge-multiple: true`. Then make a single report:

```sh
bloodwright-test merge-reports --reporter html all-blobs
```

`--forbid-only` fails the run when somebody has left the tag `only` on a test.

## Environment variables

| Variable | What it does |
|---|---|
| `BLOODWRIGHT_CHROME` | The path of the browser |
| `BLOODWRIGHT_ENDPOINT` | The address of a browser that already runs, to use in place of a new one |
| `BLOODWRIGHT_UPDATE_SNAPSHOTS=1` | Writes new baselines, also with `blood test` |
| `BLOODWRIGHT_SNAPSHOT_DIR` | The folder of the baselines |
| `BLOODWRIGHT_OUTPUT` | Where tests leave files, with `blood test` |
| `PWDEBUG=1` | As `--debug`, without its time limits. Add `--timeout 0` |

## Without the runner

`blood test` runs the same tests, eight at a time, without the config file:

```sh
blood test                      # everything
blood test --tag chrome         # tests with a tag
blood test --skip-tag chrome    # the others
blood test "guests"             # by name
```

## Next

- [Debug tests](debugging.md)
- [Write tests](writing-tests.md)
