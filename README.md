# Bloodwright

Bloodwright is a browser automation library for the [Blood](https://github.com/anomalyco/blood) programming language. It drives Chrome over the Chrome DevTools Protocol, for people who write browser tests and scripts in Blood. It starts Chrome and always stops it, opens isolated contexts and pages, finds elements, clicks, types, reads, runs JavaScript with typed results and takes screenshots. Every action waits until the page is ready for it, so a test never needs to sleep.

This is the development version after 0.1.0. It is not released yet.

It has 473 of the 530 members of Playwright's API for Chrome, and 37 more in part. It also has helpers for writing tests, a runner with workers, retries, projects, shards, reports and a UI mode, trace files, videos, and a code recorder; [docs/coverage-test-api.md](docs/coverage-test-api.md) compares those with Playwright Test, and [docs/gaps.md](docs/gaps.md) lists what is still open. [docs/playwright-coverage.md](docs/playwright-coverage.md) lists every member with its Bloodwright call, and says which ones will not be built and why. This page explains the base of the library. The guides below explain the rest.

## Guides

| Guide | What it covers |
|---|---|
| [Locators and waits](docs/0.2-locators.md) | Roles and names, labels, chained locators, filters, patterns, waits |
| [Locators and assertions](docs/0.3-locators.md) | `expect` and `expect_not`, action options, files, drag and drop, touch, shadow roots, XPath, aria snapshots, the calls on a page |
| [Closer to Playwright](docs/0.3-parity.md) | What each action waits for, how text is matched, and how to see why a test failed |
| [Pages, contexts and the network](docs/0.2-page-network.md) | Viewport, media, history, mouse and keyboard, dialogs, routes, requests, downloads |
| [The network](docs/0.3-network.md) | Full requests and responses, routes that decide in code, settings of a context, HAR files, API requests without a page |
| [Contexts, storage, clocks and launching](docs/0.3-context.md) | Devices, language, time zone, place, permissions, saved logins, a clock for tests, launch options, PDF, coverage |
| [Events, pages and frames](docs/0.3-events-frames.md) | The log of events, console messages, pop ups, frames of any site, workers, functions the test answers, WebSockets |
| [Frames](docs/0.4-frames.md) | Locators through frames of any site at any depth, every selector call on a `Frame`, the frame of a request, init scripts of a context |
| [Files, overlays, pictures and recordings](docs/0.4-files-shots.md) | File choosers, handlers for overlays, JPEG and picture options, HAR recording, labels that stand for their fields, IndexedDB in saved logins |
| [Snapshots](docs/0.2-snapshots.md) | Pictures and texts compared with a stored baseline |
| [Writing tests](docs/0.5-testing.md) | `page_test`, steps, soft checks, `poll` and `to_pass`, skips, attachments, what a failed test leaves behind, the settings of a project |
| [The runner](docs/0.5-runner.md) | `bloodwright-test`: retries, projects, shards, reports, a web server, a config file, a shared browser |
| [Traces, videos and HAR files](docs/0.5-recordings.md) | Trace files for Playwright's trace viewer, videos of pages, HAR files in a zip, recordings around a test |
| [The code recorder](docs/0.5-codegen.md) | `bloodwright-codegen`, the inspector window, `page.pause()` with steps, a locator for an element |
| [The runner's core](docs/0.6-runner-core.md) | Live results, workers, what a test knows of itself, serial groups, `only` and `skip` for groups, set-up once for a group |
| [Reports and UI mode](docs/0.6-reports-ui.md) | Reporters of your own, `show-report`, picture comparison and traces in the html report, `--ui` with a watch mode |
| [More for writing tests](docs/0.6-testing.md) | Snapshot settings of a project, `--headed` and `--debug`, steps as groups in a trace, recordings of every context, more checks of values |
| [More of the library](docs/0.6-library.md) | WebM videos, API requests with a proxy or certificates, context settings as options, `BrowserObject`, names in traces |
| [Element handles and more](docs/0.5-handles.md) | Element handles, waits that a closure decides, default timeouts as settings, selector engines, highlight |

## Requirements

- **Blood 0.0.22.** Blood changes quickly, so Bloodwright is pinned to exactly this version. The `toolchain` line below makes `blood` switch to it.
- **Chrome, or `chrome-headless-shell`,** which starts faster. Bloodwright does not download a browser. It uses the one that `BLOODWRIGHT_CHROME` names, and otherwise looks in the usual places. The tests ran on `chrome-headless-shell` 159.0.8154.6.
- **macOS on Apple silicon.** That is the only system it has been tested on. Linux is meant to work and has not been tested. Windows is not supported.

## Install

In Blood 0.0.22 a package can depend on another one by path only when both are real folders inside the same workspace. A path that leads out of the workspace is refused, and so is a symbolic link. So a local copy of the library goes into your project:

```text
shop/
  workspace.blood
  bloodwright/        a copy of the folder bloodwright/ of this repository
  login/              your package
    package.blood
    login.html
    login_tests.blood
```

```sh
mkdir -p shop/login && cd shop
cp -R /path/to/this/repository/bloodwright bloodwright
```

`workspace.blood`:

```blood
Workspace {
    members: ["login", "bloodwright"]
    toolchain: "0.0.22"
    grants: [
        Grant { via: ["http", "schedule"], caps: [.Clock] }
        Grant { via: ["http", "tls.io"], caps: [.Fs, .Net] }
    ]
}
```

`login/package.blood`:

```blood
Package {
    name: "login"
    caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler]
    deps: [
        Dep { name: "bloodwright", source: .Path { path: "../bloodwright" }, caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler] }
    ]
}
```

Then run `blood pkg lock` in `shop/`. It fetches Blood's own `http` package, which Bloodwright uses for its WebSocket, and writes `package.lock`. Run it again whenever you change a dependency.

### What the capabilities are for

Blood gives a package only the capabilities that you name. Your package must have those that it passes on to Bloodwright.

| Capability | Why it is needed |
|---|---|
| `.Process` | Starts Chrome and a small `/bin/sh` watchdog that stops it, even when your program crashes |
| `.Net` | The WebSocket to Chrome, on this machine only |
| `.Clock` | Timeouts and pauses |
| `.Random` | WebSocket keys and the name of the temporary profile |
| `.Env` | Reads `BLOODWRIGHT_CHROME`, `BLOODWRIGHT_ENDPOINT`, `HOME` and `TMPDIR`, and for snapshots `BLOODWRIGHT_SNAPSHOT_DIR` and `BLOODWRIGHT_UPDATE_SNAPSHOTS` |
| `.Fs` | Only the calls that say so in their `needs`: snapshot baselines, saved login state, reading and copying downloads, and files for a file input. The `http` package and its TLS packages also ask for it |
| `.Scheduler` | Bloodwright does not use it. The `http` package asks for it |

- **The `grants` in `workspace.blood`** give access to the packages that `http` brings along: `schedule` needs the clock, `tls` reads files, and `tls.io` reads files and uses the network. Bloodwright never opens a TLS connection.
- **`.Stdio`** is not needed by Bloodwright. Add it to `caps` if your own code prints something.

### Install from a repository

This form needs no copy of the library, but one more grant and longer chains in the others, because Bloodwright is then a fetched package and `http` belongs to it. No release is tagged yet, so the line follows the `main` branch. There is no `workspace.blood` in this form, so `blood test` runs in the folder of the package itself, and the page address in the quick start becomes `file://$folder/$name`. This form was tested against the repository with the two quick start tests:

```blood
Package {
    name: "login"
    toolchain: "0.0.22"
    caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler]
    deps: [
        Dep { name: "bloodwright", source: .Git { url: "https://github.com/collective-sw/bloodwright.git", branch: "main", path: "bloodwright" }, caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler] }
    ]
    grants: [
        Grant { via: ["bloodwright", "http"], caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
        Grant { via: ["bloodwright", "http", "schedule"], caps: [.Clock] }
        Grant { via: ["bloodwright", "http", "tls.io"], caps: [.Fs, .Net] }
        Grant { via: ["bloodwright", "tls"], caps: [.Fs] }
    ]
}
```

## Quick start

This is a login page that needs no server, and two tests of it. The same page and tests are in this repository as `e2e/pages/login.html` and `e2e/login_tests.blood`.

`login/login.html`:

```html
<!doctype html>
<html lang="en">
<meta charset="utf-8">
<title>Log in</title>
<main>
  <h1>Log in to your account</h1>
  <form>
    <label>User name <input data-testid="username"></label>
    <label>Password <input data-testid="password" type="password"></label>
    <button>Sign in</button>
    <p class="error" role="alert"></p>
  </form>
</main>
<script>
  // There is no server, so the page itself knows the one right password.
  document.querySelector("form").addEventListener("submit", event => {
    event.preventDefault()
    const [user, password] = document.querySelectorAll("input")
    if (user.value === "ada" && password.value === "correct horse") {
      location.hash = "dashboard"
      document.title = "Dashboard"
      document.querySelector("main").innerHTML = "<h1>Welcome, Ada</h1>"
    } else {
      document.querySelector(".error").textContent = "Wrong user name or password"
    }
  })
</script>
</html>
```

`login/login_tests.blood`:

```blood
namespace login

/// The address of a file in `login/`. `blood test` runs in the folder of the workspace.
fn page_file(name: str) -> str needs { std.sys.Process } fails { std.sys.IoError } {
    let folder = std.sys.Process.run_status(std.sys.command("/bin/pwd"))?.stdout.trim()
    "file://$folder/login/$name"
}

fn sign_in(page: bloodwright.Page, user: str, password: str) needs { bloodwright.Browser } fails { bloodwright.Error } {
    page.by_test_id("username").fill(user)?
    page.by_test_id("password").fill(password)?
    page.by_text("Sign in").click()?
}

@tag("chrome")
test "a user with the right password reaches the dashboard" {
    provide { std.sys.Host, bloodwright.Wire.Auto(bloodwright.LaunchOptions {}), bloodwright.Browser.Live } {
        let page = bloodwright.new_context()?.new_page()?
        page.goto(page_file("login.html")?)?
        sign_in(page, "ada", "correct horse")?
        page.wait_for_url("#dashboard")?
        page.locator("h1").wait_for_text("Welcome, Ada")?
        assert page.title()? == "Dashboard"
    }
}

@tag("chrome")
test "a wrong password shows an error and stays on the login page" {
    provide { std.sys.Host, bloodwright.Wire.Auto(bloodwright.LaunchOptions {}), bloodwright.Browser.Live } {
        let page = bloodwright.new_context()?.new_page()?
        page.goto(page_file("login.html")?)?
        sign_in(page, "ada", "wrong")?
        page.locator(".error").wait_for_text("Wrong user name or password")?
        assert page.url()?.ends_with("/login.html")
        assert page.title()? == "Log in"
    }
}
```

Run it in `shop/`:

```sh
export BLOODWRIGHT_CHROME=/path/to/chrome-headless-shell
blood test login
```

It ends with `passed=2 failed=0`. Without `login`, `blood test` runs Bloodwright's own tests too.

- **The three layers.** `std.sys.Host` is the real system. `Wire.Auto` starts Chrome, or uses a browser that is already running (see [Share one browser](#share-one-browser-across-a-test-run)). `Browser.Live` turns that connection into commands. When the `provide` block ends, for whatever reason, Chrome is stopped and its temporary profile is deleted.
- **A context for each test.** `new_context()` has its own cookies and storage, so tests do not see each other's logins.
- **No server is needed,** but any address works: `page.goto("http://127.0.0.1:8080/login")?`.

## API overview

### Programs, contexts and pages

A program provides the same layers. This one prints the links of a page and saves a picture of it. It also needs `.Stdio` in `caps`, and `entry: "login.links.main"` in `login/package.blood` if you start it with `blood run`.

`login/links.blood`:

```blood
namespace login.links

@derive(std.Json)
struct Link { text: str, url: str }

fn read_links(address: str) needs { bloodwright.Browser, std.sys.Stdio, std.sys.Fs } fails { bloodwright.Error, std.sys.IoError } {
    let context = bloodwright.new_context()?
    let page = context.new_page()?
    page.goto(address)?
    std.sys.Stdio.write_out("${page.title()?} at ${page.url()?}\n")?

    let links = page.eval<Vec<Link>>("[...document.links].map(a => ({ text: a.innerText, url: a.href }))")?
    for link in links { std.sys.Stdio.write_out("${link.text}: ${link.url}\n")? }

    page.run("document.body.style.background = 'white'")?
    std.sys.Fs.write("page.png", page.screenshot()?.bytes)?
    context.close()?
}

pub fn main() -> () fails { bloodwright.Error, std.sys.IoError } {
    provide { std.sys.Host, bloodwright.Wire.Launch(bloodwright.LaunchOptions {}), bloodwright.Browser.Live } {
        read_links("https://example.com/")?
    }
}
```

| Call | What it does |
|---|---|
| `bloodwright.new_context()` | Opens a context. `context.close()` closes its pages too |
| `context.new_page()` | Opens a page in it. `page.close()` closes the page |
| `bloodwright.new_page()` | Opens a page in the default context, which all users of a shared browser share |
| `bloodwright.version()` | The version of the browser |
| `page.goto(url)` | Navigates and returns when the page has loaded. It has 30 seconds |
| `page.set_content(html)` | Replaces the document and returns when it has loaded |
| `page.url()`, `page.title()` | Read the address and the title |
| `page.eval<T>(expression)` | Runs a JavaScript expression, awaits it if it is a promise, and decodes the value into any type with `@derive(std.Json)` |
| `page.run(statements)` | Runs JavaScript statements and ignores the value |
| `page.screenshot()` | A PNG of the visible part of the page, in `.bytes` |

- **JavaScript.** `undefined` and `null` decode as `None`, so ask for an `Option<T>` where they can occur. Write an object as `({ a: 1 })`. `eval` and `run` have 30 seconds.
- **Dialogs.** None of them can hang a test. `alert`, `confirm` and `prompt` are dismissed at once. The question a page may ask before it is left is answered with yes, so the navigation goes on.
- **The connection.** `Wire.Launch` always starts a browser. `Wire.Connect(address)` uses a running one, on this machine only. `Wire.Auto` picks between the two. `LaunchOptions` sets `executable`, `headless`, `profile_dir`, `args` and `start_timeout_ms`.

### Find, act and read

```blood
fn read_order(page: bloodwright.Page) -> str needs { bloodwright.Browser } fails { bloodwright.Error } {
    page.locator("#search").fill("lamp")?
    page.locator("#search").press("Enter")?
    page.by_text("My orders").click()?
    page.wait_for_url("/orders")?
    page.by_test_id("status").wait_for_text("Ready")?

    let rows = page.locator("table .order")
    if rows.count()? == 0 { return "no orders" }
    let first = rows.nth(0)
    first.wait_for()?
    let link = page.by_text("Track parcel").attr("href")? ?? "no link"
    "${first.text()?}: $link"
}
```

| Find an element | |
|---|---|
| `page.locator(css)` | By CSS selector |
| `page.by_text(text)` | The smallest element whose text contains it, in any case. Hidden text counts too, as in Playwright |
| `page.by_test_id(id)` | By its `data-testid` attribute |
| `.nth(i)` | The match with number `i`, counted from 0 |

| Act on it | |
|---|---|
| `click()` | Clicks its middle with the left mouse button |
| `fill(text)` | Replaces the text in an input, a textarea or a `contenteditable` element. An empty text clears it |
| `press(key)` | Gives it the focus, then presses one key or a combination such as `Shift+Tab`. `page.press(key)` presses it wherever the focus is |

| Read it or wait for it | |
|---|---|
| `text()`, `attr(name)`, `value()` | Wait until the element exists, then read it. `attr` gives `None` for an attribute that is not there |
| `wait_for()` | Waits until the element is visible: it has a box that is not empty and is not hidden by `visibility` |
| `wait_for_text(want)` | Waits until the text of the element contains `want`, in the same case |
| `count()`, `all_texts()` | Read all matches as they are now, without waiting |
| `is_visible()` | Answers at once. A missing element is not visible |

- A locator is a plain value. It looks for its element again each time it is used, so it still works after the page has replaced the element or gone to another document.
- A locator means one element. When several match, everything but `count` and `all_texts` fails at once with `Error.Selector`. Add `.nth(i)`, `.first()` or `.last()`, or write a narrower selector.
- Waits last up to 5 seconds. `page.with_timeout(ms)` changes that for the page and the locators made from it, and `locator.with_timeout(ms)` for one locator. The error says what the wait saw last: `text locator("#total"): timed out after 5000ms; element was missing (checked 103 times)`.
- `page.wait_for_url(part)` waits until the address contains `part` and the new document is parsed, so the next read does not see half a page. Images may still be loading.

`e2e/scraper.blood` is a whole program. Build and run it from the root of this repository:

```sh
blood build e2e.scraper.main -o scraper && ./scraper front-page.png
```

## Waiting rules

Each action looks for its element, checks that it is ready, and looks again until it is: every 20 ms for `click` and `press`, and every 50 ms for the others. You never need to sleep.

| Action | Waits until the element is there and |
|---|---|
| `click` | visible, enabled, at rest for two frames, and not covered by another element. Scrolls to it when it has to |
| `fill` | visible, enabled and not `readonly` |
| `press` | able to take the focus. It may be covered |
| `text`, `attr`, `value` | nothing more |

The table for every action is in [Closer to Playwright](docs/0.3-parity.md).

- **Enabled** means not `disabled`, and not inside something with `aria-disabled="true"`.
- **The error says what was wrong last:** `click locator("#go"): timed out after 5000ms; element was covered by <div#modal> (checked 151 times)`.
- **What waiting cannot mend fails at once** with `Error.Selector`: several matches, a selector that is not valid, a `fill` of something that is not made for text, a `press` on something that cannot have the focus, or a key that does not exist.
- **When the page changes at the last moment,** so that something else would get the click, that click is kept from the page and `click` tries again within the same time. If the page itself moves or covers the element in answer to the mouse button going down, as some menus do, the click is not repeated.
- **When a click or a key leads to another page,** the call returns at once. The next call waits by itself.
- **The page sees a real edit.** `fill` makes trusted `beforeinput` and `input` events. `change` follows when the field loses the focus or Enter is pressed in it, as it does for a person.

## Errors

Every function fails with one type, `bloodwright.Error`, and `e.message()` says what happened in one sentence.

| Error | When | Example of its message |
|---|---|---|
| `Launch` | Chrome did not start | `could not start Chrome: no executable found; set BLOODWRIGHT_CHROME or LaunchOptions.executable` |
| `Connect` | There is no connection to the browser | `could not connect to ws://127.0.0.1:9222/devtools/browser/abc: connection refused` |
| `Closed` | The browser went away | `the browser closed during click locator("#save")` |
| `Timeout` | A wait ran out of time | `click locator("#go"): timed out after 5000ms; element was covered by <div#modal> (checked 151 times)` |
| `Navigation` | The browser could not open a page | `goto http://127.0.0.1:1/: net::ERR_CONNECTION_REFUSED` |
| `Selector` | A locator or a key cannot work, however long you wait | `locator(".row"): matched 3 elements; add .nth(i) or a narrower selector` |
| `Script` | JavaScript threw | `JavaScript threw: ReferenceError: nope is not defined` |
| `Decode` | A result does not fit the type you asked for | `JavaScript result has the wrong shape: expected Product, found Token.Number at byte 52` |
| `Protocol` | Chrome refused a command, or the page crashed or was closed | `Runtime.evaluate failed: the page is closed` |

To check an error in a test, catch it with `try`:

```blood
@tag("chrome")
test "a button that is not there is reported by name" {
    provide { std.sys.Host, bloodwright.Wire.Auto(bloodwright.LaunchOptions {}), bloodwright.Browser.Live } {
        let page = bloodwright.new_context()?.new_page()?
        page.goto(page_file("login.html")?)?
        let r = try page.by_text("Sign up").with_timeout(200).click()
        assert r.is_err()
        if r is .Err(e) { assert e.message().contains("element was missing") }
    }
}
```

## Keys

`press` takes one character of a US keyboard, such as `"a"`, `"A"` or `"?"`, or one of these names: `Enter`, `Tab`, `Escape`, `Backspace`, `Delete`, `Space`, `ArrowLeft`, `ArrowUp`, `ArrowRight`, `ArrowDown`, `Home`, `End`, `PageUp`, `PageDown` and `F1` to `F12`.

## Test without a browser

`Wire.Fake` answers from a script, and with `std.sys.Clock.Test` a timeout takes no real time. The answers are those of the Chrome DevTools Protocol. `e2e/login_tests.blood` does this for a whole login.

```blood
@tag("unit")
test "the title is read with one command" {
    let script: Vec<bloodwright.Canned> = [
        bloodwright.Canned { method: "Target.createTarget", events: [], result: r#"{"targetId":"T1"}"# },
        bloodwright.Canned { method: "Target.attachToTarget", events: [], result: r#"{"sessionId":"S1"}"# },
        bloodwright.Canned { method: "Page.enable", events: [], result: "{}" },
        bloodwright.Canned { method: "Page.setLifecycleEventsEnabled", events: [], result: "{}" },
        bloodwright.Canned { method: "Runtime.evaluate", events: [], result: r#"{"result":{"type":"string","value":"Dashboard"}}"# },
    ]
    provide { std.sys.Clock.Test, bloodwright.Wire.Fake(move script), bloodwright.Browser.Live } {
        assert bloodwright.new_page()?.title()? == "Dashboard"
        assert bloodwright.Wire.FakeControl.sent().len() == 5
    }
}
```

## Run the tests of this repository

Run everything from the root of the repository. The library is in `bloodwright/`. The `e2e/` package uses it the way your own package would.

| Command | What it does |
|---|---|
| `blood check && blood lint bloodwright e2e runner codegen` | Checks the code |
| `blood test --skip-tag chrome` | Runs the unit tests, which need no browser |
| `blood test --tag chrome` | Runs the tests in Chrome, on local pages only. Set `BLOODWRIGHT_CHROME` first |
| `tools/soak.sh 20` | Runs the Chrome tests 20 times and lists every test that failed even once |
| `tools/leak-check.sh` | Checks that no Chrome process and no temporary profile is left after a normal exit, a failure, a trap or `kill -9` |
| `tools/bench.sh` | Measures single actions, and fails when one is over its budget |
| `tools/check-cdp-strings.sh` | Checks that only `bloodwright/cdp.blood` names Chrome DevTools Protocol methods |
| `tools/check-test-helpers.sh` | Runs tests that fail on purpose and checks what they print and leave behind |
| `tools/runner-check.sh` | Builds `bloodwright-test` and runs it in every way that its guide names. Needs python3 |
| `tools/reports-check.sh` | Builds `bloodwright-test` and checks reporters that are programs, `show-report` and UI mode. Needs python3 |
| `tools/codegen-check.sh` | Builds `bloodwright-codegen`, records three sessions without a window, and runs the tests that it wrote |
| `tools/consumer-check.sh` | Makes a project that fetches the library as a package from the last commit, and runs a test in it |
| `node tools/compare/run.mjs <work folder>` | Times the login test against Playwright. Needs Node and npm |

Blood remembers the results of tests that passed. Set `BLOOD_NO_VERDICT_CACHE=1` to run them again.

### Share one browser across a test run

`Wire.Auto` connects to the browser named by `BLOODWRIGHT_ENDPOINT` when that is set, and launches its own when it is not. To launch once for a whole run, as in CI:

```sh
eval "$(tools/start-browser.sh)"
trap tools/stop-browser.sh EXIT
blood test --tag chrome
```

In a shell you keep using, run `tools/stop-browser.sh` and then `unset BLOODWRIGHT_ENDPOINT` instead of the `trap` line. Both scripts also work from your own project: copy them, or call them by their path in this repository.

## Speed

All numbers are from one machine: an Apple M4 with 10 cores, macOS, `chrome-headless-shell` 159.0.8154.6, all pages local. Expect others on yours.

### Single actions

From `tools/bench.sh`, a release build, the middle one of three runs:

| Action | Time |
|---|---|
| Launch Chrome and connect | 68 ms |
| One command to Chrome and its reply | 0.05 ms |
| New context and new page | 22 ms |
| `goto` a small local page | 5 ms |
| `text()` of an element that is there | 0.1 ms |
| `fill` | 1.2 ms |
| `click` on a ready button, which includes watching it for two frames | 33 ms |
| Screenshot | 29 ms |

### The same login test in Playwright

The test opens a context and a page, goes to `login.html`, fills in two fields, clicks, waits for the new address and checks the heading and the title. Both sides used the same browser program, headless, with its sandbox on. Playwright was 1.65.1, the release made for this browser, on Node 22.23.4. Each number is the median of 12 runs, with the range in brackets. The times inside the test come from more samples where one run has several tests.

| Milliseconds, less is better | Bloodwright | Playwright |
|---|---|---|
| **One test, whole command** (`blood test`, `npx playwright test`) | | |
| Nothing changed since the last run | 1026 (1022 to 1087) | 704 (700 to 716) |
| After a small edit | 1250 (1129 to 1337) | 730 (726 to 736) |
| After running a different choice of tests | 2854 (2769 to 2990) | not measured |
| First run, with an empty build store | 2819 (2742 to 2963) | not measured |
| **Inside the test, from the new context to the last check** | | |
| Browser just started | 68 (67 to 75) | 104 (102 to 104) |
| Browser already in use, one test at a time | 69 (63 to 81) | 83 (65 to 93) |
| While 20 tests share the machine | 120 (71 to 146) | 120 (93 to 225) |
| **20 login tests, whole command** | | |
| Bloodwright with a browser for each test, Playwright with 1 worker | 2172 (2144 to 2328) | 2320 (2243 to 2387) |
| Bloodwright with a shared browser, Playwright with its default workers | 1232 (1204 to 1331) | 1325 (1301 to 1347) |

- **Playwright is faster for a single test,** by about 0.3 s when nothing has changed and 0.5 s after an edit. `blood test` has to check and link a program first. When it cannot reuse the last one, that takes about 2 s more.
- **Inside the test Bloodwright is a little faster, and with 20 tests at once they are the same.** Over 20 tests the whole commands are within 10 percent of each other.
- **The rows for 20 tests are not quite alike.** Bloodwright runs tests at the same time in both rows, Playwright only in the second one. The shared browser was already running, and starting it takes another 125 ms once.
- **This is a tiny test of one local page.** On a real site the server and the page take most of the time, and that is the same for both.
- "Empty build store" means a new `.blood` folder. Blood itself, its standard library and the `http` package were already on the machine.

`tools/compare/run.mjs` measures all of this again. It copies the tests to a work folder outside this repository and installs Playwright there from npm, without its browsers:

```sh
export BLOODWRIGHT_CHROME=/path/to/chrome-headless-shell
node tools/compare/run.mjs /path/to/a/work/folder 12
```

### A real suite

A web app with 176 Playwright tests was ported to Bloodwright test for test. Both suites then ran against recorded answers of the app, so that the app server is no part of the time. One test fails against the recorded build in both libraries and was left out. Both sides used the same `chrome-headless-shell`, headless, with the sandbox on. Medians of 10 runs that took turns, on a 10 core Mac:

| 175 tests, whole command, milliseconds | Median | Range |
|---|---|---|
| Bloodwright, one shared browser | 9421 | 8864 to 9830 |
| Playwright, default workers (5) | 11505 | 11436 to 11933 |
| Bloodwright, a browser for each test | 13568 | 13366 to 13990 |
| Playwright, 1 worker | 40940 | 40794 to 41084 |

- **With a shared browser Bloodwright is about 18 percent faster than Playwright with its default workers.** With a browser for each test it is about 18 percent slower, because it starts 175 browsers and Playwright starts 5.
- **Every run passed** in all four rows, and the replay had an answer for every request.
- The shared browser was already running. Two of the 175 tests still start a browser of their own (see Limits, pop ups).
- These numbers are from before locators could go through frames of other sites. That work made this suite about 3 percent slower on a shared browser (9124 against 8892 ms, medians of 8 runs that took turns).

## Limits

- Blood cannot keep a function for later, so nothing takes a callback. Events are read from a log (`page.events`, `page.wait_for_event`), and a route answers with a fixed reply, is held for the test (`route_manual`), or asks a `RouteHandler` service. A handler for an overlay does a fixed action: a click, a key or a script.
- Chrome only. There is no Firefox and no Safari.
- The code recorder, the inspector window, `--headed` and `--debug` were tried in Chrome for Testing with input sent through the browser, not yet by a person's hand.
- Each test is a process of its own. So `once` and `start_helper` share a text or a program between the tests of a group, not a variable or a page, and the runner hears of a test when it ends only if the test uses `page_test` or `run_test`.
- UI mode has no picking of locators and no view of the source code.
- A closed shadow root cannot be reached, and XPath does not enter shadow roots.
- Locators go through frames of any site. Between two sites there is no HTML drag and drop, and a frame that is rotated or skewed is not supported.
- A HAR recording is written by `context.close_and_save()`, not by `close()`. It holds cookies and tokens, so look at it before you commit it.
- When a test run shares one browser (`BLOODWRIGHT_ENDPOINT`), a pop up is not held at its start, so the routes of its context can come too late for its first requests. A test that needs them should launch its own browser with `Wire.Launch`.
- A second session on the same page (`page.new_cdp_session`) makes Chrome drop the emulated media of that page at its next navigation to another site.
- API requests use HTTP/1.1. With `ignore_https_errors` or a client certificate they go through a TLS 1.3 handshake that the library does itself, with the ciphers and the certificate rules of the official `tls` package. All other requests use the official client.
- `set_content` keeps the address and the global variables of the page, so a second one cannot declare the same top level `const` again. Go to `about:blank` first for a clean start.
- After a page has crashed, every call on it fails at once. Close it and open a new one.
- Only macOS on Apple silicon has been tested, and only with `chrome-headless-shell` and Chrome for Testing.

## License

MIT. See [LICENSE](LICENSE).
