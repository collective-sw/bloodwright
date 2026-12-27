# Debug tests

This guide helps you find out why a test fails, on your machine and in CI.

## Read the message

A failure says what was tried, for how long, and what was there last:

```text
click by_role("button").named("Save"): timed out after 5000ms; element was covered by <div#modal> (checked 151 times)
```

| The message says | Look for |
|---|---|
| `element was missing` | A wrong locator, or a page that did not get there. Check the address and the title in the failure |
| `matched 3 elements` | A locator that is too wide. [Narrow it down](locators.md#narrow-it-down) |
| `element was covered by ...` | A dialog, a banner or a spinner that is still open |
| `net::ERR_CONNECTION_REFUSED` | A server that does not run. See [`webServer`](test-runner.md#start-your-app) |

`blood test` prints only the type of an error that leaves a test. `page_test` and `run_test` print the whole message. In a test without them, wrap the code in [`expect_ok`](../api/launching.md#expect_ok).

## Watch the test

```sh
bloodwright-test --headed -g "sign in"
```

`--headed` shows the browser. `--debug` also stops before the first step and opens the inspector, where you go on step by step and try locators. `bloodwright-test --ui` opens a page to run tests from, with their results.

To stop at one place, put a pause there and run with `--headed`:

```blood
page.pause()?
```

A browser without a window goes past it.

## Record a trace

A trace holds every action, with the page before and after it, the requests and the console. Turn it on for tests that fail:

```sh
bloodwright-test --trace retain-on-failure
```

Or in `bloodwright.config.json`, with a video:

```json
{
    "use": {
        "trace": "on-first-retry",
        "video": "retain-on-failure",
        "screenshot": "only-on-failure"
    }
}
```

The files are in `test-results`, and in the HTML report. Open `trace.zip` with Playwright's viewer:

```sh
npx playwright show-trace test-results/<folder of the test>/trace.zip
```

| Mode of `trace` and `video` | Keeps |
|---|---|
| `off`, `on` | Nothing, or everything |
| `retain-on-failure` | Each failed try |
| `on-first-retry`, `on-all-retries` | The first retry, or every retry |
| `retain-on-first-failure` | The first try, when it failed |

A trace shows whatever the page showed, such as names and tokens. Take care where you upload it.

## Look at the page from the test

```blood
page.screenshot(full_page: true)?.save("now.png")?
for message in page.console_messages()? { std.sys.Stdio.eprintln(message.text) }
for failed in page.failed_requests("**")? { std.sys.Stdio.eprintln(failed.url) }
```

## When a test fails only sometimes

1. Repeat it until it fails: `bloodwright-test -g "sign in" --repeat-each 20 --trace retain-on-failure`.
2. Look for reads that do not wait: `count`, `all_texts` or `is_visible` right after an action. Use `expect` in their place.
3. Look for tests that share something, such as a user or a file. `bloodwright.test_info().parallel_index` gives each worker a number of its own.
4. See whether it needs the clock. [`page.clock()`](../api/context.md#clock) lets the test set the time.

Retries hide such a test. `--fail-on-flaky-tests` makes the run fail when a test passed only on a retry.

## Next

- [Recording reference](../api/recording.md)
- [Run tests](test-runner.md)
