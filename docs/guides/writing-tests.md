# Write tests

This guide shows how to structure a test, check values, share a login and compare with a snapshot. It assumes that you have [a package with a first test](../getting-started.md).

## The parts of a test

```blood
@tag("chrome")
test "guests > a guest can be added" {
    provide { bloodwright.ChromeTest } {
        bloodwright.page_test("guests > a guest can be added") { page => try {
            page.goto("http://127.0.0.1:3000/guests")?
            page.by_label("Name").fill("Ada")?
            page.by_role("button").named("Add").click()?
            page.locator("#guests li").expect(.Text("Ada"))?
        } }?
    }
}
```

- Test files end in `_tests.blood`.
- `test "..."` is Blood's own test. `page_test` adds a page, a time limit, a readable failure and entries in the report.
- Give both the same name. A name with ` > ` puts the test in a group.
- `@tag("chrome")` lets you leave out the tests that need a browser: `blood test --skip-tag chrome`.
- Each `page_test` has cookies and storage of its own, so tests do not disturb each other.

To set options for one test, pass `TestOptions`. For all tests, use the [config file](test-runner.md#the-config-file).

```blood
@tag("chrome")
test "the menu opens on a phone" {
    provide { bloodwright.ChromeTest } {
        bloodwright.page_test("the menu opens on a phone", context: bloodwright.devices.iphone_13(), timeout_ms: .Some(60_000)) { page => try {
            page.goto("http://127.0.0.1:3000/")?
            page.by_role("button").named("Menu").click()?
        } }?
    }
}
```

## Check things

Checks of a page or an element wait until they hold, for up to 5 seconds:

```blood
page.locator("h1").expect(.Text("Welcome"))?
page.locator("li").expect(.Count(3))?
page.locator(".spinner").expect_not(.Visible)?
page.expect(.Title("Inbox"))?
```

Checks of a value look once:

```blood
let total = page.locator("#total").text()?
bloodwright.expect_equal("the total", total, "12 euros")?
bloodwright.expect_true(total.ends_with("euros"), "the total is in euros")?
```

Prefer the first kind for whatever the page can change. To repeat several steps until they pass, use [`to_pass`](../api/assertions.md#to_pass). [Assertions](../api/assertions.md) lists every check.

A **soft check** lets the test go on. The test still fails at its end:

```blood
bloodwright.soft(try page.expect(.Title("Inbox")))
bloodwright.soft(try page.locator("nav").expect(.Visible))
```

## Name the steps

Steps show in the report, in traces and in the message of a failure:

```blood
bloodwright.step("sign in") {
    page.by_label("Email").fill("ada@example.com")?
    page.by_role("button").named("Sign in").click()?
}?
```

## Write helpers

A helper is a function that lists what it needs and how it fails:

```blood
fn add_guest(page: bloodwright.Page, name: str) needs { bloodwright.Browser } fails { bloodwright.Error } {
    page.by_label("Name").fill(name)?
    page.by_role("button").named("Add").click()?
}
```

## Skip a test, or expect it to fail

| Use | When |
|---|---|
| `@skip("reason")` before the test | It never runs |
| `bloodwright.skip("reason")?` in it | You decide while it runs |
| `bloodwright.fixme("reason")?` | It is broken and will be mended |
| `bloodwright.expect_failure("bug 17")` | It must fail. The test fails when it passes |
| `bloodwright.slow()` | It needs three times the usual time |

## Group tests

The group of a test is in its name: `guests > the list > sorts` is in `the list`, which is in `guests`. A tag that begins with `describe-` on any test of a group speaks for the whole group, when you use [`bloodwright-test`](test-runner.md):

| Tag | What it does to the group |
|---|---|
| `describe-serial` | Runs the tests one after another. After a failure the rest are skipped, and a retry runs all of them again |
| `describe-default` | Runs them one after another, whatever comes of them |
| `describe-parallel` | Runs them side by side |
| `describe-only`, `describe-skip`, `describe-fixme` | Runs only this group, or leaves it out |
| `describe-after` | On one test: runs it after the others, to clean up |
| `describe-retries-2`, `describe-timeout-60000` | Sets the retries, or the time in milliseconds |

On a test that is in no group, the tag speaks for the file.

## Sign in once

Signing in through the page in every test is slow. Sign in once, and start each test with the cookies that came of it. `once` runs its block one time for all tests that share it. It needs `bloodwright-test`.

```blood
fn signed_in() -> bloodwright.StorageState
    needs { bloodwright.Browser, bloodwright.Test, std.sys.Fs }
    fails { bloodwright.Error }
{
    let login = bloodwright.once("sign in", .Run) { => try {
        let context = bloodwright.new_context()?
        let page = context.new_page()?
        page.goto("http://127.0.0.1:3000/login")?
        page.by_label("Email").fill("ada@example.com")?
        page.by_label("Password").fill("correct horse")?
        page.by_role("button").named("Sign in").click()?
        page.wait_for_url("/inbox")?
        context.storage_state()?.to_json()
    } }?
    bloodwright.read_storage_state(login)?
}

@tag("chrome")
test "the inbox opens" {
    provide { bloodwright.ChromeTest } {
        bloodwright.run_test("the inbox opens") { => try {
            let page = bloodwright.new_test_context(storage_state: .Some(signed_in()?))?.new_page()?
            page.goto("http://127.0.0.1:3000/inbox")?
            page.locator("h1").expect(.Text("Inbox"))?
        } }?
    }
}
```

A saved login lets anyone in who has it. Do not commit one.

## Compare with a snapshot

A snapshot is a file that holds what was right before:

```blood
page.expect_screenshot("home", bloodwright.test_snapshots())?
page.locator("nav").expect_aria_snapshot("nav", bloodwright.test_snapshots())?
bloodwright.expect_snapshot("menu", page.locator("nav").text()?, bloodwright.test_snapshots())?
```

1. Run the test. There is no baseline yet, so it writes one and fails.
2. Look at the new file in the folder `snapshots`.
3. Run the test again. It passes. With `--retries`, the retry already does, so the first run counts the test as flaky.
4. Commit the file.

After a change that you want, accept the new look with `bloodwright-test -u`, or with `BLOODWRIGHT_UPDATE_SNAPSHOTS=1 blood test`. Look at the difference before you commit it.

Fonts differ between systems, so take the screenshots on the system that your CI uses. Cover whatever changes each time:

```blood
let options = bloodwright.SnapshotOptions { mask: [page.locator(".clock")], ..bloodwright.test_snapshots() }
page.expect_screenshot("home", options)?
```

## Test without a browser

A test of an HTTP API needs no browser. Provide `ApiTest`:

```blood
test "the API lists the guests" {
    provide { bloodwright.ApiTest } {
        bloodwright.run_test("the API lists the guests") { => try {
            let api = bloodwright.new_api_context(base_url: "http://127.0.0.1:3000")?
            let answer = api.get("/api/guests")?
            answer.expect_ok()?
        } }?
    }
}
```

## Next

- [Run tests](test-runner.md)
- [Testing reference](../api/testing.md)
