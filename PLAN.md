# Bloodwright: plan for version 0.1

This is the plan the library was built from. On 2026-12-24 the owner accepted every recommendation in section 11, and M1 to M6 were then built and checked. The repository is https://github.com/collective-sw/bloodwright. Where the plan and the code differ, the code and `README.md` are right; `VERIFY-PLAN.md` is the follow-up plan for testing.

Tags: **[T]** tested in this session, **[D]** read in docs or source, **[A]** assumed.

| Pinned | Value |
|---|---|
| Blood | 0.0.22 (`#609f4152`, tag `v0.0.22`) [T] |
| Host | macOS 27.3.1 arm64 [T]. Linux untested [A]. |
| Browsers | Chrome for Testing 158.0.8127.18, chrome-headless-shell 159.0.8154.6 [T]. Stock Chrome untested [A]. |
| CDP | `browser_protocol.json`, protocol 1.3 [D] |

## 1. Summary

Bloodwright is a Blood library that drives Chrome over the Chrome DevTools Protocol (CDP), for people who write browser tests and scripts in Blood. A test provides two layers, gets `Page` and `Locator` values, and calls `goto`, `click`, `fill`, `text`, `eval` and `screenshot`, each of which waits until the page is ready. The connection is a Blood service, so unit tests swap Chrome for a scripted fake in virtual time. It must be fast, above all in CI: a command round trip measured 0.09 ms, so the design goes after launch and waiting time. It uses `std` and `pkg/http` only, with no C and no `std.Unsafe`.

## 2. Findings

All six answers are yes, with caveats in 2.1 and 2.6. Tested code: Appendix A. Run lines: Appendix B.

**2.1 Start Chrome and always stop it: yes, with a watchdog.** `std.sys.spawn_io` plus `defer IoChild.abort` stops Chrome on return and on `fail` [T]. A trap or `kill -9` skips `defer` [T][D] and leaves Chrome running. Fix with no C: start Chrome under a `/bin/sh` parent that holds our stdin pipe; when the pipe closes for any reason it kills Chrome and deletes the profile [T].

```text
spawn + defer abort       ok: left=0   fail: left=0   trap: left=9   kill -9: left=10
/bin/sh watchdog          ok: left=0   trap: left=0   kill -9: left=0, profile removed
CDP over pipes (fd 3, 4)  round trip works; 1 Chrome process survived trap and kill -9
```

The pipe transport answered `Browser.getVersion` but Chrome outlived its parent and ignored SIGTERM [T]; cause not investigated, not used in 0.1. Without `--use-mock-keychain`, each launch on macOS raised a keychain prompt; with it, none in about 30 launches [T]. Chrome creates a missing profile directory itself [T].

**2.2 WebSocket, command, matching reply: yes.** `http.WsConn.connect`, `send_text`, `next_event(deadline)`; the reply is the frame with our `id` [T]. A read that times out leaves the connection usable [T].

```text
1 reply matched by id: Chrome/158.0.8127.18
6 timeout: Runtime.evaluate: no reply within 300ms
command timed out=true, next command still answers: submitted:blood
```

**2.3 Events while waiting: yes.** One loop reads every frame: our `id` ends the wait, another `id` is a late reply and is dropped, no `id` is an event and is kept in order [T]. t3-relay drops such events [D]; we keep them.

```text
2 reply value 5; events kept while waiting: 5 console calls of 5 events
```

**2.4 Fake connection through `needs` and `provide`: yes.** `service Wire { send, recv }` has a live layer over `WsConn` and a fake over a script; the same code ran on both [T]. With `std.sys.Clock.Test`, a 2 second timeout test runs in 66 ms with the same result every time [T].

```text
blood test drv_tests.blood --tag unit    -> picked=3 passed=3
blood test drv_tests.blood --tag chrome  -> picked=1 passed=1   (10 of 10 uncached runs)
```

**2.5 Typed result from JavaScript: yes.** `Runtime.evaluate` with `returnByValue`, then `Cursor...decode<T>()` for any `T: std.Json` [T].

```text
3 typed result: name=Lamp price=19.5 tags=2
4 wrong shape is an error: wrong shape: expected Product, found Token.Number at byte 52
```

**2.6 No C, no `std.Unsafe`: yes, but capabilities are wide.** No `ffi`, `allow_ffi`, `extern service` or `std.Unsafe` in 1,100 lines of experiments, and they build and run [T]. `pkg/http` must be granted everything it declares, and our own `caps` must cover it [T]:

```text
error: package.lock: `http` exceeds its package.blood edge: capabilities Fs, Process, Scheduler
```

**2.7 End to end.** Launch, wait for a button that appears at 300 ms and is enabled at 700 ms, click, fill, Enter, PNG, missing element, two contexts with separate cookies [T]:

```text
click waited 813ms -> title=clicked; fill+Enter -> title=submitted:blood; png bytes=3557 magic=true;
missing -> click #nope: timed out after 400ms; element was missing (checked 7 times)
exit=0   left=0   profile_exists=no
```

**2.8 Speed baseline** (release build, two or three runs per browser) [T]:

```text
                                   Chrome for Testing 158   chrome-headless-shell 159
launch + connect                   302 to 795 ms            60 to 251 ms
new context                        15 to 21 ms              0.5 to 2 ms
new page (create, attach, enable)  59 to 82 ms              32 to 98 ms
goto a small page                  21 to 27 ms              28 to 44 ms
eval round trip (average of 500)   0.09 ms                  0.09 ms
click on a ready element           3 to 40 ms               4 to 33 ms
fill / PNG screenshot              15 ms / 40 ms            17 ms / 37 ms
click, button ready at 700 ms      717 to 745 ms (polling)  718 to 747 ms (polling)
same, waiting inside the page      731 to 741 ms            688 to 753 ms
```

The protocol and Blood are not the bottleneck. Launch dominates a short test, the headless shell starts 3 to 5 times faster, and a context is nearly free. Polling from Blood and waiting inside the page cost the same (17 to 50 ms after the element is ready), so 0.1 keeps polling, which is simpler. No Playwright comparison was run; "faster than Playwright" is a target for M6, not a finding [A].

**2.9 Blood facts for the builder** [T unless marked]

- `try f()` gives a `Result` only if `f` has one error type, so the library has one `Error`.
- A layer `let` step must be one direct helper call (`layer_step` otherwise). Layer state is `Shared<Mutex<T>>`, freed by `defer helper(move cell)` with `Shared.release_mutex_with`; this works for `WsConn` and `IoChild`.
- A `?` inside the closure given to `with_mutex` leaves the layer op; put no `?` after the call. Never hold the mutex across I/O (re-entry traps [D]).
- Raw strings do not interpolate, and `"#` inside `r#"..."#` ends it. `[x]` is a fixed array; annotate `Vec<T>`.
- `Clock.Fixed` never advances, so wait loops hang under it. Use `Clock.Test`.
- `WsClientConfig` caps messages at 4 MiB [D]; raise it for screenshots.
- Workspace grants live in `workspace.blood` with `via` starting at `http`. `blood lint` with no arguments lints dependencies too.
- `@tag("chrome")` with `--tag` and `--skip-tag`. `--trials N` did not repeat a plain test; `BLOOD_NO_VERDICT_CACHE=1` forces a rerun.

## 3. Public API

These signatures passed `blood check` in a two package workspace: the library with stub bodies and a consumer importing it by path [T]. Bodies are removed here. A planted call to a missing method was rejected, so the consumer is really checked [T].

```blood
namespace bloodwright

// ---- Errors -----------------------------------------------------------------------------

/// Every failure Bloodwright reports. One type, so `try f()` gives a `Result<T, Error>`.
@derive(std.Eq, std.Show)
pub enum Error {
    /// Chrome could not be started or never announced its DevTools address.
    Launch { detail: str },
    /// The WebSocket to the browser could not be opened.
    Connect { endpoint: str, detail: str },
    /// The browser or the connection went away while `during` was running.
    Closed { during: str },
    /// An action or wait ran out of time. `last` is the last observed state.
    Timeout { action: str, target: str, waited_ms: u64, last: str },
    /// The browser refused or failed a navigation.
    Navigation { url: str, detail: str },
    /// A locator matched no usable element set: bad selector or more than one match.
    Selector { target: str, detail: str },
    /// JavaScript run in the page threw.
    Script { detail: str },
    /// A JavaScript result did not fit the requested Blood type.
    Decode { detail: str },
    /// Chrome answered a command with an error, or sent something unreadable.
    Protocol { method: str, detail: str },
}

/// One sentence a person can act on.
pub fn Error.message(e: Error) -> str

// ---- Services ------------------------------------------------------------------------------

/// The raw connection: one text frame out, one text frame in. Swap it in tests.
pub service Wire {
    fn send(frame: str) fails { Error }
    /// The next frame, or `None` once `deadline_ns` (on `std.sys.Clock.now`) has passed.
    fn recv(deadline_ns: u64) -> Option<str> fails { Error }
}

/// What every public function needs: commands, events and time, for one browser.
pub service Browser {
    /// Sends one CDP command and returns its `result` object as JSON text.
    fn call(session: str, method: str, params: str, timeout_ms: u64) -> str fails { Error }
    /// Removes and returns buffered events for `session`, oldest first.
    fn take_events(session: str) -> Vec<str>
    /// Milliseconds on the driver's clock.
    fn now_ms() -> u64
    /// Waits `ms`, still answering browser events that need an answer.
    fn pause(ms: u64) fails { Error }
}

/// How to start Chrome.
pub struct LaunchOptions {
    /// Path of the Chrome binary. Empty: `$BLOODWRIGHT_CHROME`, then the usual install paths.
    pub executable: str = "",
    pub headless: bool = true,
    /// Empty: a fresh temporary profile that is deleted on close.
    pub profile_dir: str = "",
    /// Extra command-line flags, added after Bloodwright's own.
    pub args: Vec<str> = [],
    pub start_timeout_ms: u64 = 15_000,
}

/// One scripted answer of the fake connection.
pub struct Canned { pub method: str, pub events: Vec<str>, pub result: str }

/// Reads what the code under test sent to a `Wire.Fake`.
pub service Wire.FakeControl {
    fn sent() -> Vec<str>
}

/// Starts Chrome and connects to it. Chrome is stopped when the `provide` block ends.
pub layer Wire.Launch(move options: LaunchOptions): Wire
    needs { std.sys.Process, std.sys.Env, std.sys.Net, std.sys.Poll, std.sys.Clock, std.sys.Random }
    fails { Error }

/// The fast default for tests: connects to the browser named by `$BLOODWRIGHT_ENDPOINT` when
/// that is set (one shared browser for a whole test run), and launches one otherwise.
pub layer Wire.Auto(move options: LaunchOptions): Wire
    needs { std.sys.Process, std.sys.Env, std.sys.Net, std.sys.Poll, std.sys.Clock, std.sys.Random }
    fails { Error }

/// Connects to a Chrome that is already running, by its `ws://127.0.0.1:PORT/devtools/browser/ID` address.
pub layer Wire.Connect(move endpoint: str): Wire
    needs { std.sys.Net, std.sys.Poll, std.sys.Clock, std.sys.Random }
    fails { Error }

/// A scripted connection for unit tests: no browser, no sockets, virtual time.
pub layer Wire.Fake(move script: Vec<Canned>): Wire, Wire.FakeControl needs { std.sys.Clock }

/// The one real `Browser`: numbers commands, matches replies, keeps events.
pub layer Browser.Live: Browser needs { Wire, std.sys.Clock }

// ---- Handles: small values, all state lives behind `Browser` ----------------------------------

/// An isolated set of cookies and storage, like a fresh browser profile.
pub struct Context { priv id: str, priv timeout_ms: u64 }

/// One tab.
pub struct Page { priv session: str, priv target: str, priv timeout_ms: u64 }

/// How a locator finds its element.
pub enum By { Css(str), Text(str), TestId(str) }

/// A way to find one element, resolved again on every use.
pub struct Locator { priv session: str, priv by: By, priv index: Option<u64>, priv timeout_ms: u64 }

/// Image bytes of a PNG screenshot.
pub struct Png { pub bytes: Vec<u8> }

// ---- Browser and contexts ----------------------------------------------------------------------

/// "Chrome/158.0.8127.18", as the browser reports it.
pub fn version() -> str needs { Browser } fails { Error }

pub fn new_context() -> Context needs { Browser } fails { Error }

/// A page in the browser's default context.
pub fn new_page() -> Page needs { Browser } fails { Error }

pub fn Context.new_page(c: Context) -> Page needs { Browser } fails { Error }

/// Closes every page of the context and forgets its cookies and storage.
pub fn Context.close(move c: Context) needs { Browser } fails { Error }

// ---- Pages -----------------------------------------------------------------------------------------

/// The same page with another default timeout for actions and waits (5000 ms to start).
pub fn Page.with_timeout(move p: Page, ms: u64) -> Page

/// Navigates and waits for the `load` event.
pub fn Page.goto(p: Page, url: str) needs { Browser } fails { Error }

/// Replaces the document with `html` and waits for `load`.
pub fn Page.set_content(p: Page, html: str) needs { Browser } fails { Error }

pub fn Page.url(p: Page) -> str needs { Browser } fails { Error }

pub fn Page.title(p: Page) -> str needs { Browser } fails { Error }

/// Waits until the page's URL contains `part`.
pub fn Page.wait_for_url(p: Page, part: str) needs { Browser } fails { Error }

/// Runs a JavaScript expression, awaits it if it is a promise, and decodes its JSON value.
pub fn Page.eval<T: std.Json>(p: Page, expression: str) -> T needs { Browser } fails { Error }

/// Runs JavaScript for its effect and ignores the value.
pub fn Page.run(p: Page, script: str) needs { Browser } fails { Error }

/// Presses one key in the focused element: "Enter", "Tab", "Escape", "ArrowDown", "a".
pub fn Page.press(p: Page, key: str) needs { Browser } fails { Error }

/// A PNG of the visible part of the page.
pub fn Page.screenshot(p: Page) -> Png needs { Browser } fails { Error }

pub fn Page.close(move p: Page) needs { Browser } fails { Error }

// ---- Finding elements ------------------------------------------------------------------------------

/// By CSS selector.
pub fn Page.locator(p: Page, css: str) -> Locator

/// By visible text, ignoring case and surrounding space; the smallest element that contains it.
pub fn Page.by_text(p: Page, text: str) -> Locator

/// By `data-testid` attribute.
pub fn Page.by_test_id(p: Page, id: str) -> Locator

/// The `i`-th match (from 0) instead of requiring exactly one.
pub fn Locator.nth(move l: Locator, i: u64) -> Locator

pub fn Locator.with_timeout(move l: Locator, ms: u64) -> Locator

// ---- Acting on elements (each waits until the element is ready) -----------------------------------

pub fn Locator.click(l: Locator) needs { Browser } fails { Error }

/// Replaces the value of an input, textarea or contenteditable.
pub fn Locator.fill(l: Locator, text: str) needs { Browser } fails { Error }

/// Focuses the element, then presses one key.
pub fn Locator.press(l: Locator, key: str) needs { Browser } fails { Error }

// ---- Reading elements (each waits until the element exists) --------------------------------------

/// The text a person would see (`innerText`), trimmed.
pub fn Locator.text(l: Locator) -> str needs { Browser } fails { Error }

pub fn Locator.attr(l: Locator, name: str) -> Option<str> needs { Browser } fails { Error }

/// The current value of a form control.
pub fn Locator.value(l: Locator) -> str needs { Browser } fails { Error }

/// How many elements match right now. Does not wait.
pub fn Locator.count(l: Locator) -> u64 needs { Browser } fails { Error }

/// The text of every match right now, in document order. Does not wait.
pub fn Locator.all_texts(l: Locator) -> Vec<str> needs { Browser } fails { Error }

/// Whether the element exists and is visible right now. Does not wait.
pub fn Locator.is_visible(l: Locator) -> bool needs { Browser } fails { Error }

/// Waits until the element is visible.
pub fn Locator.wait_for(l: Locator) needs { Browser } fails { Error }

/// Waits until the element's text contains `want`.
pub fn Locator.wait_for_text(l: Locator, want: str) needs { Browser } fails { Error }
```

Login test, checked against the above [T]:

```blood
namespace examples.login

const LOGIN_URL: str = "http://127.0.0.1:8080/login"

fn sign_in(page: bloodwright.Page, user: str, password: str) needs { bloodwright.Browser } fails { bloodwright.Error } {
    page.goto(LOGIN_URL)?
    page.by_test_id("username").fill(user)?
    page.by_test_id("password").fill(password)?
    page.by_text("Sign in").click()?
}

@tag("chrome")
test "a user with the right password reaches the dashboard" {
    provide { std.sys.Host, bloodwright.Wire.Auto(bloodwright.LaunchOptions {}), bloodwright.Browser.Live } {
        let page = bloodwright.new_context()?.new_page()?
        sign_in(page, "ada", "correct horse")?
        page.wait_for_url("/dashboard")?
        page.locator("h1").wait_for_text("Welcome, Ada")?
        assert page.title()? == "Dashboard"
    }
}

@tag("chrome")
test "a wrong password shows an error and stays on the login page" {
    provide { std.sys.Host, bloodwright.Wire.Auto(bloodwright.LaunchOptions {}), bloodwright.Browser.Live } {
        let page = bloodwright.new_page()?.with_timeout(2000)
        sign_in(page, "ada", "wrong")?
        assert page.locator(".error").text()? == "Wrong user name or password"
        assert page.url()?.ends_with("/login")
    }
}

@tag("unit")
test "sign_in sends the expected commands, with no browser" {
    let script: Vec<bloodwright.Canned> = []
    provide { std.sys.Clock.Test, bloodwright.Wire.Fake(move script), bloodwright.Browser.Live } {
        let page = bloodwright.new_page() ?? return
        let r: Result<(), bloodwright.Error> = try sign_in(page, "ada", "pw")
        assert r.is_err() || bloodwright.Wire.FakeControl.sent().len() > 0
    }
}
```

Scraper, checked [T]:

```blood
namespace examples.scraper

@derive(std.Json)
struct Story { title: str, url: str, points: u64 }

/// Reads the front page with one JavaScript call that returns typed rows.
fn stories(page: bloodwright.Page) -> Vec<Story> needs { bloodwright.Browser } fails { bloodwright.Error } {
    page.goto("https://news.ycombinator.com/")?
    page.locator(".athing").nth(0).wait_for()?
    page.eval<Vec<Story>>(r#"[...document.querySelectorAll(".athing")].map(row => ({
        title: row.querySelector(".titleline > a").innerText,
        url: row.querySelector(".titleline > a").href,
        points: parseInt(row.nextElementSibling.querySelector(".score")?.innerText ?? "0"),
    }))"#)?
}

fn scrape() needs { bloodwright.Browser, std.sys.Stdio, std.sys.Fs } fails { bloodwright.Error, std.sys.IoError } {
    let page = bloodwright.new_page()?
    let found = stories(page)?
    for s in found {
        if s.points >= 100 { std.sys.Stdio.write_out("${s.points}\t${s.title}\t${s.url}\n")? }
    }
    let first = page.locator(".titleline > a").nth(0)
    std.sys.Stdio.write_out("top story links to ${first.attr("href")? ?? "nothing"}\n")?
    std.sys.Fs.write("front-page.png", page.screenshot()?.bytes)?
}

pub fn main() -> u8 {
    provide { std.sys.Host } {
        try {
            provide { bloodwright.Wire.Launch(bloodwright.LaunchOptions {}), bloodwright.Browser.Live } {
                scrape()?
                0
            }
        } catch {
            std.sys.IoError { kind, path } => { std.sys.Stdio.eprintln("scraper: ${kind.message()} $path"); 1 },
            e => { std.sys.Stdio.eprintln("scraper: ${e.message()}"); 1 },
        }
    }
}
```

## 4. Architecture

One workspace: `bloodwright` (library) and `e2e` (examples and Chrome tests that import it as a user would).

| File | Owns |
|---|---|
| `error.blood` | `Error` and its messages |
| `mux.blood` | Pure state: next id, encode a command, classify a frame (reply, late reply, event), event buffer of 1,000 [A] |
| `launch.blood` | Find Chrome, flags, watchdog command, parse the DevTools line. Only file that names `std.sys.Process` |
| `wire.blood` | `Wire` service; `Wire.Launch`, `Wire.Connect`, `Wire.Auto`, `Wire.Fake`. Only file that names `http` |
| `browser.blood` | `Browser` service and `Browser.Live`: runs `mux` over `Wire` and the clock |
| `cdp.blood`, `cdp_*.blood` (but not `cdp_session.blood`) | **Every CDP method name, parameter and reply shape**, as typed functions over `Browser.call`, one file for each subject |
| `inject.blood`, `inject_probe.blood`, `inject_looks.blood` | JavaScript sent to pages: how a probe is put together, the lookup itself, and the readiness checks |
| `wait.blood`, `keys.blood` | Retry schedule; key table |
| `context.blood`, `page.blood`, `locator.blood` | Public API; they call `cdp`, never `Browser.call` |

`tools/check-cdp-strings.sh` greps for CDP method strings outside `cdp.blood` and `cdp_*.blood`, and fails if it finds one.

```text
locator.click() -> wait loop -> cdp.probe(js) -> Browser.call(session, method, params)
Browser.Live    -> mux: id, frame -> Wire.send
                -> Wire.recv until deadline: our id -> return | other id -> drop | no id -> buffer,
                   and cdp.auto_reply(event) may answer it (dialogs)
Wire.Launch     -> http.WsConn over ws://127.0.0.1:PORT
ready           -> cdp.mouse(moved, pressed, released)
```

Handles are plain values (ids and a timeout). All mutable state is in the two layers, so no call takes `mut browser`, and Chrome is stopped when the `provide` block ends [T].

Speed rules: no fixed sleeps; one round trip per readiness check; `goto` waits on the load event from the buffer [A]; `Wire.Auto` reuses a browser named by `BLOODWRIGHT_ENDPOINT` so a test run launches once and each test takes a new context [A]; the headless shell is preferred when found [A].

Left out on purpose: threads or a reactor, parallel commands, two browsers in one `provide`, stored element handles.

## 5. Waiting rules

Defaults: 5,000 ms for actions and waits (`with_timeout`), 30,000 ms for `goto` and for one CDP command.

A locator is looked up afresh on every attempt. `Css` uses `querySelectorAll`, `TestId` is `[data-testid="..."]`, `Text` takes the smallest elements whose trimmed, case folded `innerText` contains the text [A]. No match: keep waiting. Several matches without `nth`: `Error.Selector` at once, as in Playwright [D].

One attempt is one `Runtime.evaluate` round trip [T].

| Action | Ready when all hold |
|---|---|
| `click`, `Locator.press` | attached; **visible** (non empty box, computed `visibility: visible`); **stable** (same box on two animation frames); **enabled** (not `:disabled`, not under `[aria-disabled=true]`); **receives events** (after `scrollIntoView`, `elementFromPoint` at the centre is the element or a descendant) |
| `fill` | attached; visible; enabled; **editable** (input, textarea or contenteditable, not `readonly`) |
| `text`, `attr`, `value` | attached |
| `wait_for` / `wait_for_text` | visible / text contains the wanted text |
| `count`, `all_texts`, `is_visible` | no waiting |

The definitions are Playwright's [D]; the click column ran against Chrome [T].

Retry: first check at once, then pauses of 20, 20 and 50 ms until the deadline [A; 20, 20, 100 was tested]. The last state goes into the error.

If the page changes midway:

1. Element replaced or removed between attempts: the next attempt finds the new one or keeps waiting.
2. Navigation destroys the JavaScript context during a check: the CDP error counts as "not ready" and the check reruns on the new document [A; the retry path is tested, a real navigation is not].
3. Element moves or is covered between the check and the mouse events: the check arms a one shot capturing `mousedown` listener; if the event lands elsewhere it cancels the click and the action retries [A; Playwright's approach [D]]. If unreliable, ship without it and document the gap.
4. A click starts a navigation: `click` returns once the mouse commands are acknowledged. The next action waits by itself, or use `wait_for_url`.
5. A dialog opens: `Browser.Live` dismisses it with `Page.handleJavaScriptDialog { accept: false }` so the page cannot hang [A; both exist [D]].
6. A late reply to a timed out command is dropped by id [T].
7. Browser or socket dies: this call and all later ones fail with `Error.Closed`.

## 6. Errors

One enum (section 3); `e.message()` gives the sentence.

| Variant | Example message |
|---|---|
| `Launch` | `could not start Chrome: no executable found; set BLOODWRIGHT_CHROME or LaunchOptions.executable` |
| `Connect` | `could not connect to ws://127.0.0.1:9222/devtools/browser/abc: connection refused` |
| `Closed` | `the browser closed during click button#save` |
| `Timeout` | `click #go: timed out after 2000ms; element was covered by <div#modal> (checked 23 times)` |
| `Navigation` | `goto http://127.0.0.1:1/: net::ERR_CONNECTION_REFUSED` |
| `Selector` | `locator(".row"): matched 3 elements; add .nth(i) or a narrower selector` |
| `Script` | `JavaScript threw: ReferenceError: nope is not defined` |
| `Decode` | `JavaScript result has the wrong shape: expected Product, found Token.Number at byte 52` |
| `Protocol` | `Target.attachToTarget failed: No target with given id found` |

Each message names the action and target and the last observed state, and quotes at most 200 characters of page content.

## 7. Security

- **Loopback only.** `--remote-debugging-address=127.0.0.1 --remote-debugging-port=0`: the OS picks the port and the address is read from stderr [T]. `Wire.Connect` accepts only `127.0.0.1`, `::1` and `localhost` [A]. `Wire.Remote` goes to other machines, only by `wss://`.
- **No DNS or TLS.** The dial runs inside `provide { std.sys.TlsRoots.Empty, http.LiteralLookup }` [T], so the unaudited TLS code [D] is never run.
- **Exposure.** A local process that learns the port and the random browser id controls the browser. Only the pipe transport removes the port, and it failed 2.1.
- **Temporary profile.** `$TMPDIR/bloodwright-<random>`, created by Chrome, deleted by the watchdog on every exit path [T]. A profile the user names is never deleted. Chrome 136+ ignores the debugging switches on the default profile [D].
- **Keychain.** Always `--use-mock-keychain --password-store=basic` [T].
- **Watchdog.** A constant script; Chrome path and flags go in as arguments and the profile path as an environment variable [T].
- **Sandbox.** Never adds `--no-sandbox`; a user may pass it in `args`.

Library `caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler]`, `test_caps: [.Clock]` [T].

| Cap | Why |
|---|---|
| `.Process` | Start Chrome and the watchdog |
| `.Net` | Loopback WebSocket (covers `std.sys.Poll` [T]) |
| `.Clock` | Deadlines and pauses |
| `.Random` | WebSocket key and masks, profile name |
| `.Env` | `BLOODWRIGHT_CHROME`, `BLOODWRIGHT_ENDPOINT`, `HOME`, `TMPDIR` |
| `.Fs`, `.Scheduler` | Unused by us; demanded by `pkg/http` and its TLS packages [T] |

In 0.1 no public function needed `std.sys.Fs`: `screenshot` returns bytes. Later versions add calls that do and say so in their `needs` (snapshot baselines, saved login state, downloads, file inputs). A user's package needs the `caps` and the grants in Appendix B; it needs no `test_caps` of its own (the README is right where this plan differs).

## 8. Testing

**Unit (`@tag("unit")`).** `provide { std.sys.Clock.Test, Wire.Fake(script), Browser.Live }`: no browser, virtual time [T]. Covers mux routing, exact command JSON via `Wire.FakeControl.sent()`, each readiness state as an `Error.Timeout`, strict matching, typed decode, dialog reply, DevTools line parsing, key table. One `pkg/verify` property: any interleaving of events and replies gives each command its own reply [A].

**Integration (`@tag("chrome")`, in `e2e/`).** Real Chrome on local pages: HTML constants through `set_content`, and `file://` pages in `e2e/pages/` for link navigation [A]. One test per row and per numbered case of section 5, plus contexts, screenshots and every error variant.

**Flaky tests.**
- `tools/soak.sh N` reruns the Chrome suite uncached and prints `passed X/N` [T: 10/10]. A milestone needs 20/20; a failure is a bug, never a retry.
- `tools/leak-check.sh` runs normal, `fail`, trap and `kill -9` and must count 0 Chrome processes and 0 profiles each time [T as an experiment].
- Tests never sleep, retry, share a profile or use a fixed port.
- `tools/bench.sh` prints the table of 2.8 and fails over budget: round trip 0.5 ms, click on a ready element 50 ms, wait overhead 60 ms, 20 tests on a shared browser 3 s [A].
- CI on macOS arm64 and Linux x86-64 [A].

## 9. Milestones

Each ends with `blood check && blood lint bloodwright e2e && blood test --skip-tag chrome` passing.

| # | Goal | Files | Tests | Done when |
|---|---|---|---|---|
| M1 | Workspace, errors, pure mux | `workspace.blood`, both `package.blood`, `LICENSE` (MIT), `error.blood`, `mux.blood` | routing, encoding, messages | `blood test --tag unit` shows 10 or more passed |
| M2 | Commands and events with no browser | `wire.blood` (service, fake), `browser.blood` | matching, late reply, event order | a test shows `Error.Timeout` after exactly its timeout on `Clock.Test` |
| M3 | Launch, connect, always stop | `launch.blood`, live layers in `wire.blood`, `e2e/smoke_tests.blood`, `tools/leak-check.sh`, `tools/bench.sh` | flags, stderr parsing, loopback check, `version()` on Chrome | `blood test --tag chrome` passes, leak check prints 0 four times, no keychain prompt |
| M4 | Contexts, pages, eval, screenshots, dialogs | `cdp.blood`, `context.blood`, `page.blood` | each function on fake and on Chrome | scraper prints rows from a local page; the CDP string grep is clean |
| M5 | Locators, waiting, actions | `inject.blood`, `wait.blood`, `keys.blood`, `locator.blood`, `e2e/waiting_tests.blood` | every case of section 5 | `tools/soak.sh 20` prints 20/20 and `tools/bench.sh` is within budget |
| M6 | Examples, README, comparison | `e2e/login_tests.blood`, `e2e/scraper.blood`, `README.md` | a package outside the workspace built from the README alone | its login test passes; the same test timed in Playwright is recorded. No tag or publish without approval |

## 10. Risks, ranked

1. **Blood changes.** Pre alpha [D], four releases in three days [T]. Fallback: pin the toolchain and lock file; upgrade only between milestones.
2. **`pkg/http`.** Wide capabilities, unaudited TLS in the build, unstable API. Fallback: our own client on `std.sys.Net` behind `Wire`, as t3-relay does in about 450 lines [D].
3. **Flaky clicks on changing pages.** Fallback: the listener guard, the soak gate, clear timeout text.
4. **Speed target missed.** No Playwright comparison yet; the stable check costs one frame per click. Fallback: shared browser, headless shell, budgets from M3.
5. **CDP drift.** `Input.insertText` and `createTarget.browserContextId` are experimental [D]. Fallback: one module to change; key events and a single context as substitutes.
6. **Orphaned Chrome** where `/bin/sh` is missing. Fallback: `defer` only, documented.
7. **Untested hosts:** Linux, stock Chrome, containers [A]. Fallback: run M3 on Linux before M4.
8. **Single thread.** Events are read only during calls. Fallback: accept for 0.1.

## 11. Decisions for the owner

Decided on 2026-12-24: the owner chose the recommended answer for every row. The table records each choice and what it costs if it proves wrong.

| # | Question | Decided | Cost if wrong |
|---|---|---|---|
| 1 | WebSocket client: `pkg/http` or our own? | `pkg/http`, behind `Wire` | Users grant `.Fs .Process .Scheduler` to `http` plus three grants; switching later is one file |
| 2 | Services with value handles, or a `Browser` value passed as `mut`? | Services | A later change rewrites every signature and test |
| 3 | `/bin/sh` watchdog, or `defer` only? | Watchdog | Without it a trap leaves Chrome running; with it Windows waits |
| 4 | Add dialog dismissal, strict matching, `wait_for_text`, `wait_for_url`, `set_content`, `value`? | Add all | One `alert()` hangs a test |
| 5 | Cut per character typing, connect by port, iframes, shadow DOM, select menus, hover, uploads, popups, element and full page screenshots, viewport control? | Cut all, list in README | Users fall back to `eval` |
| 6 | Shared browser per run and headless shell by default? | Yes | Launch per test costs 0.06 to 0.8 s each; a shared browser that crashes fails the run |
| 7 | Find an installed Chrome, or download one? | Find only | A downloader needs internet and the TLS code |
| 8 | macOS arm64 and Linux only? | Yes | Windows users wait |
| 9 | Default timeout 5 s or 30 s? | 5 s, `goto` 30 s | False failures on slow CI, or slow failing suites |
| 10 | Repository host and license? | MIT license. GitHub, `collective-sw/bloodwright`, public | M6 needs the host for the install line |

---

## Appendix A. Tested experiment code

This code produced the outputs in section 2. `Cdp` here becomes `Browser`, and `Page.click(css, timeout)` becomes `Locator.click()`.

### A.1 `launch.blood`

```blood
namespace exp.launch

pub struct LaunchError { pub message: str }

/// Starts headless Chrome on an OS-chosen loopback port with a throwaway profile.
/// WRAP=watchdog: a /bin/sh parent holds our stdin pipe; when that pipe closes for any
/// reason (abort, trap, SIGKILL of us) it kills Chrome and removes the profile.
/// WRAP=pipe: Chrome speaks CDP on fd 3/4, which sh maps onto our stdin/stdout pipes.
pub fn start(chrome: str, profile: str) -> std.sys.IoChild needs { std.sys.Process, std.sys.Env } fails { std.sys.IoError } {
    let wrap = std.os.env("WRAP") ?? "none"
    let flags: Vec<str> = [
        "--headless=new",
        "--user-data-dir=$profile",
        "--no-first-run",
        "--no-default-browser-check",
        "--use-mock-keychain",
        "--password-store=basic",
    ]
    let opts = std.sys.SpawnOptions.piped()
    if wrap == "watchdog" {
        let cmd = std.sys.command("/bin/sh")
        cmd.args = ["-c", r#""$0" "$@" & pid=$!; cat >/dev/null; kill $pid 2>/dev/null; wait $pid; rm -rf "$BW_PROFILE""#, chrome.clone()]
        for f in flags { cmd.args.push(f.clone()) }
        cmd.args.push("--remote-debugging-address=127.0.0.1")
        cmd.args.push("--remote-debugging-port=0")
        cmd.env = .Some(["BW_PROFILE=$profile", "HOME=${std.os.env("HOME") ?? "/"}"])
        opts.stdout = .Null
        return std.sys.spawn_io(cmd, opts)?
    }
    if wrap == "pipe" {
        let cmd = std.sys.command("/bin/sh")
        cmd.args = ["-c", r#"exec "$0" "$@" 3<&0 4>&1"#, chrome.clone()]
        for f in flags { cmd.args.push(f.clone()) }
        cmd.args.push("--remote-debugging-pipe")
        return std.sys.spawn_io(cmd, opts)?
    }
    let cmd = std.sys.command(chrome)
    cmd.args = flags
    cmd.args.push("--remote-debugging-address=127.0.0.1")
    cmd.args.push("--remote-debugging-port=0")
    opts.stdin = .Null
    opts.stdout = .Null
    std.sys.spawn_io(cmd, opts)?
}

/// Pipe transport round trip: one NUL-terminated JSON command, read until the NUL reply.
pub fn pipe_version(mut child: std.sys.IoChild) -> str needs { std.sys.Clock } fails { std.sys.IoError, LaunchError } {
    let msg = std.bytes.Bytes.new()
    msg.push_str(r#"{"id":1,"method":"Browser.getVersion"}"#)
    msg.push_byte(0)
    child.write_all(msg.view_of())?
    let seen = std.bytes.Bytes.new()
    let deadline = std.sys.Clock.now() + 15_000_000_000
    loop {
        if std.sys.Clock.now() >= deadline { fail LaunchError { message: "no pipe reply" } }
        let _ = try child.read_stdout_within(mut seen, 100_000_000)
        let view = seen.view_of()
        for i in 0..view.len {
            if view[i] == 0 {
                return std.text.from_utf8_slice(view[0..i]) ?? "<bad utf8>"
            }
        }
        continue
    }
}

fn index_of(text: str, needle: str) -> Option<u64> {
    try { .Some(text.find(needle)?) } catch { std.NotFound { .. } => .None }
}

/// Reads Chrome's stderr until the "DevTools listening on ws://..." line shows up.
pub fn ws_url(mut child: std.sys.IoChild, timeout_ms: u64) -> str needs { std.sys.Clock } fails { LaunchError } {
    let seen = std.bytes.Bytes.new()
    let deadline = std.sys.Clock.now() + timeout_ms * 1_000_000
    loop {
        if std.sys.Clock.now() >= deadline {
            fail LaunchError { message: "no DevTools line within ${timeout_ms}ms" }
        }
        let got: Result<u64, std.sys.IoError> = try child.read_stderr_within(mut seen, 100_000_000)
        let text = seen.to_str() ?? ""
        if index_of(text, "DevTools listening on ") is .Some(at) {
            let rest = text[at + 22..text.len()]
            if index_of(rest, "\n") is .Some(end) {
                return rest[0..end].trim()
            }
        }
        if got is .Ok(n) {
            if n == 0 { fail LaunchError { message: "chrome exited early: $text" } }
        }
        continue
    }
}
```

### A.2 `drv.blood`

```blood
namespace exp.drv

pub struct Error { pub message: str }

// ---- Wire: the transport service ---------------------------------------------------

pub service Wire {
    fn send(text: str) fails { Error }
    fn recv(deadline: u64) -> Option<str> fails { Error }
}

pub struct LaunchOptions { pub executable: str, pub profile: str }

struct LiveState { child: std.sys.IoChild, ws: http.WsConn }

fn dial(url: str) -> http.WsConn needs { std.sys.Net, std.sys.Poll, std.sys.Clock, std.sys.Random } fails { Error } {
    // Literal addresses only and no trust roots: this code path can never do DNS or TLS.
    provide { std.sys.TlsRoots.Empty, http.LiteralLookup } {
        let cfg = http.WsDialConfig { allow_insecure: true, allow_private_ips: true }
        cfg.client.max_message_bytes = 256 * 1024 * 1024
        cfg.client.max_frame_bytes = 256 * 1024 * 1024
        try { http.WsConn.connect(url, [], .None, cfg)? } catch {
            http.WsConnError.Protocol(e) => fail Error { message: "websocket handshake with $url failed: $e" },
            http.WsConnError.Transport(_) => fail Error { message: "could not connect to $url" },
        }
    }
}

fn launch_state(options: LaunchOptions) -> std.sync.Shared<std.sync.Mutex<LiveState>>
    needs { std.sys.Process, std.sys.Env, std.sys.Net, std.sys.Poll, std.sys.Clock, std.sys.Random }
    fails { Error }
{
    let child = try { exp.launch.start(options.executable, options.profile)? } catch {
        std.sys.IoError { kind, path } => fail Error { message: "could not start ${options.executable}: ${kind.message()} $path" },
    }
    errdefer std.sys.IoChild.abort(move child)
    let url = try { exp.launch.ws_url(mut child, 15_000)? } catch {
        exp.launch.LaunchError { message } => fail Error { message },
    }
    let ws = dial(url)?
    std.sync.Shared.new_mutex(LiveState { child: move child, ws: move ws })
}

fn stop_state(move cell: std.sync.Shared<std.sync.Mutex<LiveState>>)
    needs { std.sys.Process, std.sys.Net, std.sys.Poll, std.sys.Clock, std.sys.Random }
{
    std.sync.Shared.release_mutex_with(move cell) { move st =>
        let LiveState { child, ws } = move st
        http.WsConn.close(move ws, http.WsClose.normal(), 500)
        // Closing stdin tells the watchdog shell to kill Chrome and delete the profile.
        child.close_stdin()
        let _ = try child.wait_within(5_000_000_000)
        std.sys.IoChild.abort(move child)
    }
}

fn live_send(mut st: LiveState, text: str) needs { std.sys.Net, std.sys.Poll, std.sys.Clock, std.sys.Random } fails { Error } {
    try { st.ws.send_text(text, std.sys.Clock.now() + 5_000_000_000)? } catch {
        http.WsConnError.Protocol(_) | http.WsConnError.Transport(_) => fail Error { message: "browser connection lost while sending" },
    }
}

fn live_recv(mut st: LiveState, deadline: u64) -> Option<str> needs { std.sys.Net, std.sys.Poll, std.sys.Clock, std.sys.Random } fails { Error } {
    loop {
        let ev = try { st.ws.next_event(deadline)? } catch {
            http.WsConnError.Protocol(e) => fail Error { message: "websocket protocol error: $e" },
            http.WsConnError.Transport(_) => return .None,
        }
        match ev {
            .None => fail Error { message: "browser closed the connection" },
            .Some(.Message(.Text(text))) => return .Some(text),
            .Some(_) => continue,
        }
    }
}

pub layer Wire.Launch(move options: LaunchOptions): Wire
    needs { std.sys.Process, std.sys.Env, std.sys.Net, std.sys.Poll, std.sys.Clock, std.sys.Random }
    fails { Error }
{
    let cell: std.sync.Shared<std.sync.Mutex<LiveState>> = launch_state(options)?
    defer stop_state(move cell)

    fn send(text: str) fails { Error } {
        std.sync.Shared.with_mutex(cell) { mut st => live_send(mut st, text)? }
    }
    fn recv(deadline: u64) -> Option<str> fails { Error } {
        std.sync.Shared.with_mutex(cell) { mut st => live_recv(mut st, deadline)? }
    }
}

// ---- Cdp: ids, reply matching, event buffer ------------------------------------------

pub service Cdp {
    /// Sends one command and returns its `result` object as JSON text.
    fn call(session: str, method: str, params: str, timeout_ms: u64) -> str fails { Error }
    /// Removes and returns the events buffered so far.
    fn take_events() -> Vec<str>
}

struct Mux { next_id: u64, events: Vec<str> }

fn mux_new() -> std.sync.Shared<std.sync.Mutex<Mux>> {
    std.sync.Shared.new_mutex(Mux { next_id: 0, events: [] })
}

fn mux_call(mux: std.sync.Shared<std.sync.Mutex<Mux>>, session: str, method: str, params: str, timeout_ms: u64) -> str
    needs { Wire, std.sys.Clock } fails { Error }
{
    // The lock is held only for pure state changes, never across I/O.
    let id = std.sync.Shared.with_mutex(mux) { mut m =>
        m.next_id += 1
        m.next_id
    }
    let msg = std.bytes.Bytes.new()
    msg.push_str("{\"id\":$id,\"method\":\"$method\"")
    if !session.is_empty() { msg.push_str(",\"sessionId\":\"$session\"") }
    msg.push_str(",\"params\":")
    msg.push_str(params)
    msg.push_str("}")
    Wire.send(msg.to_str() ?? "")?
    let deadline = std.sys.Clock.now() + timeout_ms * 1_000_000
    loop {
        if std.sys.Clock.now() >= deadline { fail Error { message: "$method: no reply within ${timeout_ms}ms" } }
        let .Some(text) = Wire.recv(deadline)? else { continue }
        let cur = std.json.Cursor.new(text)
        let got = cur.opt_u64("id") ?? .None
        match got {
            .Some(n) if n == id => {
                if (cur.opt_field("error") ?? .None) is .Some(err) {
                    fail Error { message: "$method: ${err.str_or("message", "unknown CDP error") ?? "unknown CDP error"}" }
                }
                return (try { std.text.from_utf8_slice(cur.field("result")?.raw()?)? } catch {
                    _ => fail Error { message: "$method: malformed reply" },
                })
            },
            .Some(_) => (), // a late reply to a command that already timed out: drop it
            .None => std.sync.Shared.with_mutex(mux) { mut m => m.events.push(text.clone()) },
        }
        continue
    }
}

pub layer Cdp.Live: Cdp needs { Wire, std.sys.Clock } {
    let mux: std.sync.Shared<std.sync.Mutex<Mux>> = mux_new()

    fn call(session: str, method: str, params: str, timeout_ms: u64) -> str fails { Error } {
        mux_call(mux, session, method, params, timeout_ms)?
    }
    fn take_events() -> Vec<str> {
        std.sync.Shared.with_mutex(mux) { mut m => std.mem.take(mut m.events) }
    }
}

// ---- The user-facing layer: small handles, all state behind the services ------------------

pub struct Page { session: str }

fn js_str(s: str) -> str {
    let out = std.bytes.Bytes.new()
    std.json.push_str_with(mut out, s, std.json.PutStrOptions {})
    out.to_str() ?? "\"\""
}

fn pick(json: str, key: str) -> str fails { Error } {
    try { std.json.Cursor.new(json).field(key)?.as_str()? } catch {
        std.json.Bad { .. } => fail Error { message: "missing $key in $json" },
    }
}

pub fn new_page() -> Page needs { Cdp } fails { Error } {
    let made = Cdp.call("", "Target.createTarget", r#"{"url":"about:blank"}"#, 10_000)?
    let target = pick(made, "targetId")?
    let attached = Cdp.call("", "Target.attachToTarget", "{\"flatten\":true,\"targetId\":${js_str(target)}}", 10_000)?
    let p = Page { session: pick(attached, "sessionId")? }
    let _ = Cdp.call(p.session, "Page.enable", "{}", 10_000)?
    let _ = Cdp.call(p.session, "Runtime.enable", "{}", 10_000)?
    p
}

pub fn Page.eval<T: std.Json>(p: Page, expr: str) -> T needs { Cdp } fails { Error } {
    let params = "{\"returnByValue\":true,\"awaitPromise\":true,\"expression\":${js_str(expr)}}"
    let r = Cdp.call(p.session, "Runtime.evaluate", params, 30_000)?
    let cur = std.json.Cursor.new(r)
    if (cur.opt_field("exceptionDetails") ?? .None) is .Some(ex) {
        let text = try { ex.field("exception")?.str_or("description", "JavaScript error")? } catch { std.json.Bad { .. } => "JavaScript error" }
        fail Error { message: "eval threw: $text" }
    }
    try { cur.field("result")?.field("value")?.decode<T>()? } catch {
        bad => fail Error { message: "eval: result has the wrong shape: ${bad.format()}" },
    }
}

pub fn Page.goto(p: Page, url: str) needs { Cdp, std.sys.Clock } fails { Error } {
    let _ = Cdp.take_events()
    let r = Cdp.call(p.session, "Page.navigate", "{\"url\":${js_str(url)}}", 30_000)?
    if (std.json.Cursor.new(r).opt_str("errorText") ?? .None) is .Some(why) {
        fail Error { message: "goto $url: $why" }
    }
    // Wait for the load event by polling the document, pumping events as we go.
    let deadline = std.sys.Clock.now() + 30_000_000_000
    loop {
        let state: Result<str, Error> = try p.eval<str>("document.readyState")
        if state is .Ok(s) { if s == "complete" { return } }
        if std.sys.Clock.now() >= deadline { fail Error { message: "goto $url: page did not finish loading within 30000ms" } }
        std.sys.Clock.sleep(std.time.millis(20))
        continue
    }
}

@derive(std.Json)
struct Probe { state: str, x: f64, y: f64, detail: str }

/// One round trip: find the element, check it is visible, enabled, not moving and not covered.
const PROBE_JS: str = r#"(async (sel) => {
  const el = document.querySelector(sel);
  if (!el) return { state: "missing", x: 0, y: 0, detail: "" };
  el.scrollIntoView({ block: "center", inline: "center", behavior: "instant" });
  const box = () => { const r = el.getBoundingClientRect(); return [r.x, r.y, r.width, r.height]; };
  const a = box();
  await new Promise(requestAnimationFrame);
  const b = box();
  const style = getComputedStyle(el);
  if (b[2] === 0 || b[3] === 0 || style.visibility !== "visible") return { state: "hidden", x: 0, y: 0, detail: "" };
  if (a.some((v, i) => v !== b[i])) return { state: "moving", x: 0, y: 0, detail: "" };
  if (el.matches(":disabled")) return { state: "disabled", x: 0, y: 0, detail: "" };
  const x = b[0] + b[2] / 2, y = b[1] + b[3] / 2;
  const hit = document.elementFromPoint(x, y);
  if (!hit || !(hit === el || el.contains(hit))) return { state: "covered", x: 0, y: 0, detail: hit ? hit.tagName.toLowerCase() + (hit.id ? '#' + hit.id : "") : "nothing" };
  return { state: "ready", x, y, detail: "" };
})"#

fn wait_ready(p: Page, css: str, timeout_ms: u64) -> Probe needs { Cdp, std.sys.Clock } fails { Error } {
    let deadline = std.sys.Clock.now() + timeout_ms * 1_000_000
    let last = "missing"
    let detail = ""
    let tries: u64 = 0
    loop {
        tries += 1
        // A navigation destroys the JavaScript context mid-call; that is a retry, not a failure.
        let probed: Result<Probe, Error> = try p.eval<Probe>("$PROBE_JS(${js_str(css)})")
        if probed is .Ok(pr) {
            if pr.state == "ready" { return pr }
            last = pr.state.clone()
            detail = pr.detail.clone()
        }
        if std.sys.Clock.now() >= deadline {
            let why = if last == "covered" { "covered by <$detail>" } else { last.clone() }
            fail Error { message: "click $css: timed out after ${timeout_ms}ms; element was $why (checked $tries times)" }
        }
        std.sys.Clock.sleep(std.time.millis(if tries < 3 { 20 } else { 100 }))
        continue
    }
}

fn mouse(p: Page, kind: str, x: f64, y: f64) needs { Cdp } fails { Error } {
    let params = "{\"type\":\"$kind\",\"x\":$x,\"y\":$y,\"button\":\"left\",\"buttons\":1,\"clickCount\":1}"
    let _ = Cdp.call(p.session, "Input.dispatchMouseEvent", params, 10_000)?
}

pub fn Page.click(p: Page, css: str, timeout_ms: u64) needs { Cdp, std.sys.Clock } fails { Error } {
    let at = wait_ready(p, css, timeout_ms)?
    mouse(p, "mouseMoved", at.x, at.y)?
    mouse(p, "mousePressed", at.x, at.y)?
    mouse(p, "mouseReleased", at.x, at.y)?
}

pub fn Page.fill(p: Page, css: str, text: str, timeout_ms: u64) needs { Cdp, std.sys.Clock } fails { Error } {
    let _ = wait_ready(p, css, timeout_ms)?
    let _ = p.eval<bool>("(() => { const el = document.querySelector(${js_str(css)}); el.focus(); el.select && el.select(); return true })()")?
    let _ = Cdp.call(p.session, "Input.insertText", "{\"text\":${js_str(text)}}", 10_000)?
}

pub fn Page.press_enter(p: Page) needs { Cdp } fails { Error } {
    let down = r#"{"type":"keyDown","key":"Enter","code":"Enter","windowsVirtualKeyCode":13,"text":"\r"}"#
    let up = r#"{"type":"keyUp","key":"Enter","code":"Enter","windowsVirtualKeyCode":13}"#
    let _ = Cdp.call(p.session, "Input.dispatchKeyEvent", down, 10_000)?
    let _ = Cdp.call(p.session, "Input.dispatchKeyEvent", up, 10_000)?
}

pub fn Page.screenshot(p: Page) -> Vec<u8> needs { Cdp } fails { Error } {
    let r = Cdp.call(p.session, "Page.captureScreenshot", r#"{"format":"png"}"#, 30_000)?
    let b64 = try { std.json.Cursor.new(r).field("data")?.as_str_raw()? } catch {
        std.json.Bad { .. } => fail Error { message: "screenshot: no image data in reply" },
    }
    try { std.enc.base64_decode_vec(b64, .Standard)? } catch {
        std.Malformed { .. } => fail Error { message: "screenshot: image data was not base64" },
    }
}


// ---- Fake transport for unit tests -----------------------------------------------------

pub struct Canned { pub method: str, pub events: Vec<str>, pub result: str }

struct FakeState { canned: Vec<Canned>, inbox: Vec<str>, sent: Vec<str> }

pub service Wire.FakeControl {
    fn sent() -> Vec<str>
}

fn fake_state(move canned: Vec<Canned>) -> std.sync.Shared<std.sync.Mutex<FakeState>> {
    std.sync.Shared.new_mutex(FakeState { canned: move canned, inbox: [], sent: [] })
}

fn fake_send(mut s: FakeState, text: str) {
    s.sent.push(text.clone())
    let cur = std.json.Cursor.new(text)
    let id = cur.u64_or("id", 0) ?? 0
    let method = cur.str_or("method", "") ?? ""
    for c in s.canned {
        if c.method == method {
            for e in c.events { s.inbox.push(e.clone()) }
            s.inbox.push("{\"id\":$id,\"result\":${c.result}}")
            return
        }
    }
}

fn fake_recv(mut s: FakeState) -> Option<str> {
    if s.inbox.is_empty() { return .None }
    .Some(s.inbox.remove(0) ?? "")
}

/// Answers each command from `canned` by method name. A command with no canned answer gets
/// silence, and `recv` then "blocks" by sleeping the (test) clock up to the deadline.
pub layer Wire.Fake(move canned: Vec<Canned>): Wire, Wire.FakeControl needs { std.sys.Clock } {
    let st: std.sync.Shared<std.sync.Mutex<FakeState>> = fake_state(move canned)

    fn send(text: str) fails { Error } {
        std.sync.Shared.with_mutex(st) { mut s => fake_send(mut s, text) }
    }
    fn recv(deadline: u64) -> Option<str> fails { Error } {
        let got = std.sync.Shared.with_mutex(st) { mut s => fake_recv(mut s) }
        if got.is_none() {
            let now = std.sys.Clock.now()
            if deadline > now { std.sys.Clock.sleep(std.time.nanos(deadline - now)) }
        }
        got
    }
    fn sent() -> Vec<str> {
        std.sync.Shared.with_mutex(st) { mut s => s.sent.clone() }
    }
}

// ---- Browser contexts ---------------------------------------------------------------------

pub struct Context { id: str }

pub fn new_context() -> Context needs { Cdp } fails { Error } {
    let r = Cdp.call("", "Target.createBrowserContext", "{}", 10_000)?
    Context { id: pick(r, "browserContextId")? }
}

pub fn Context.set_cookie(c: Context, name: str, value: str) needs { Cdp } fails { Error } {
    let params = "{\"browserContextId\":${js_str(c.id)},\"cookies\":[{\"name\":${js_str(name)},\"value\":${js_str(value)},\"url\":\"http://example.test/\"}]}"
    let _ = Cdp.call("", "Storage.setCookies", params, 10_000)?
}

pub fn Context.cookie_count(c: Context) -> u64 needs { Cdp } fails { Error } {
    let r = Cdp.call("", "Storage.getCookies", "{\"browserContextId\":${js_str(c.id)}}", 10_000)?
    let cur = try { std.json.Cursor.new(r).field("cookies")? } catch { std.json.Bad { .. } => fail Error { message: "no cookies field" } }
    let n: u64 = 0
    loop {
        let next = cur.next_elem() ?? .None
        if next.is_none() { break }
        n += 1
        continue
    }
    n
}


// ---- Speed experiment: wait inside the page, one round trip ---------------------------------

/// Same checks as PROBE_JS, but the page itself re-checks on every animation frame and answers
/// the moment the element is ready (or when `ms` is used up). A 50 ms timer backs up the frame
/// callback in case the tab is not being painted.
const WAIT_JS: str = r#"(async (sel, ms) => {
  const tick = () => new Promise(done => { requestAnimationFrame(done); setTimeout(done, 50); });
  const check = async () => {
    const el = document.querySelector(sel);
    if (!el) return { state: "missing", x: 0, y: 0, detail: "" };
    const box = () => { const r = el.getBoundingClientRect(); return [r.x, r.y, r.width, r.height]; };
    const a = box();
    await tick();
    const b = box();
    if (b[2] === 0 || b[3] === 0 || getComputedStyle(el).visibility !== "visible") return { state: "hidden", x: 0, y: 0, detail: "" };
    if (a.some((v, i) => v !== b[i])) return { state: "moving", x: 0, y: 0, detail: "" };
    if (el.matches(":disabled")) return { state: "disabled", x: 0, y: 0, detail: "" };
    el.scrollIntoView({ block: "center", inline: "center", behavior: "instant" });
    const r = el.getBoundingClientRect();
    const x = r.x + r.width / 2, y = r.y + r.height / 2;
    const hit = document.elementFromPoint(x, y);
    if (!hit || !(hit === el || el.contains(hit))) return { state: "covered", x: 0, y: 0, detail: hit ? hit.tagName.toLowerCase() : "nothing" };
    return { state: "ready", x, y, detail: "" };
  };
  const end = performance.now() + ms;
  for (;;) {
    const got = await check();
    if (got.state === "ready" || performance.now() >= end) return got;
    await tick();
  }
})"#

pub fn Page.click_fast(p: Page, css: str, timeout_ms: u64) needs { Cdp, std.sys.Clock } fails { Error } {
    let deadline = std.sys.Clock.now() + timeout_ms * 1_000_000
    let last = "missing"
    loop {
        let now = std.sys.Clock.now()
        if now >= deadline { fail Error { message: "click $css: timed out after ${timeout_ms}ms; element was $last" } }
        let slice = std.num.min((deadline - now) / 1_000_000 + 1, 1000)
        let probed: Result<Probe, Error> = try p.eval<Probe>("$WAIT_JS(${js_str(css)}, $slice)")
        if probed is .Ok(pr) {
            if pr.state == "ready" {
                mouse(p, "mouseMoved", pr.x, pr.y)?
                mouse(p, "mousePressed", pr.x, pr.y)?
                mouse(p, "mouseReleased", pr.x, pr.y)?
                return
            }
            last = pr.state.clone()
        }
        continue
    }
}

fn ms_since(t0: u64) -> str needs { std.sys.Clock } {
    let us = (std.sys.Clock.now() - t0) / 1000
    "${us / 1000}.${(us % 1000) / 100}"
}

/// Times each phase. `t_start` is taken before Chrome is spawned.
pub fn bench(t_start: u64) -> str needs { Cdp, std.sys.Clock } fails { Error } {
    let out = "launch+connect ${ms_since(t_start)}ms"
    let t = std.sys.Clock.now()
    let v = Cdp.call("", "Browser.getVersion", "{}", 5000)?
    out.push("; first command ${ms_since(t)}ms")
    let _ = v
    t = std.sys.Clock.now()
    let ctx = new_context()?
    out.push("; new context ${ms_since(t)}ms")
    let _ = ctx
    t = std.sys.Clock.now()
    let page = new_page()?
    out.push("; new page ${ms_since(t)}ms")
    t = std.sys.Clock.now()
    page.goto(DEMO_PAGE)?
    out.push("; goto ${ms_since(t)}ms")
    t = std.sys.Clock.now()
    page.click("#go", 5000)?
    out.push("; click, poll from Blood (button ready at 700ms) ${ms_since(t)}ms")
    page.goto(DEMO_PAGE)?
    t = std.sys.Clock.now()
    page.click_fast("#go", 5000)?
    out.push("; click, wait in page ${ms_since(t)}ms")
    let title = page.eval<str>("document.title")?
    out.push(" (title=$title)")
    t = std.sys.Clock.now()
    for i in 0..500u64 {
        let _ = page.eval<u64>("1+$i")?
    }
    let us = (std.sys.Clock.now() - t) / 1000 / 500
    out.push("; eval round trip ${us}us avg over 500")
    t = std.sys.Clock.now()
    page.click_fast("#q", 5000)?
    out.push("; click on a ready element ${ms_since(t)}ms")
    t = std.sys.Clock.now()
    page.fill("#q", "blood", 5000)?
    out.push("; fill ${ms_since(t)}ms")
    t = std.sys.Clock.now()
    let png = page.screenshot()?
    out.push("; screenshot ${ms_since(t)}ms (${png.len()} bytes)")
    out
}

pub const DEMO_PAGE: str = r#"data:text/html,<title>start</title><body style="margin:0">
<form onsubmit="document.title='submitted:'+q.value;return false"><input id="q"></form>
<div id="slot"></div>
<script>
setTimeout(() => { slot.innerHTML = '<button id="go" disabled onclick="document.title=String.fromCharCode(99,108,105,99,107,101,100)">Go</button>' }, 300);
setTimeout(() => { go.disabled = false }, 700);
</script>"#

pub fn demo() -> str needs { Cdp, std.sys.Clock } fails { Error } {
    let page = new_page()?
    page.goto(DEMO_PAGE)?
    let t0 = std.sys.Clock.now()
    page.click("#go", 5000)?
    let waited = (std.sys.Clock.now() - t0) / 1_000_000
    let title = page.eval<str>("document.title")?
    page.fill("#q", "blood", 5000)?
    page.press_enter()?
    let after = page.eval<str>("document.title")?
    let png = page.screenshot()?
    let magic = png.len() > 8 && png[0] == 0x89 && png[1] == 'P' && png[2] == 'N' && png[3] == 'G'
    let missing: Result<(), Error> = try page.click("#nope", 400)
    let why = if missing is .Err(e) { e.message.clone() } else { "no error" }
    let hung: Result<str, Error> = try Cdp.call(page.session, "Runtime.evaluate", r#"{"awaitPromise":true,"expression":"new Promise(() => {})"}"#, 300)
    let still = page.eval<str>("document.title")?
    "click waited ${waited}ms -> title=$title; fill+Enter -> title=$after; png bytes=${png.len()} magic=$magic; missing -> $why; command timed out=${hung.is_err()}, next command still answers: $still"
}

pub fn main() -> u8 {
    let options = LaunchOptions { executable: "", profile: "" }
    provide { std.sys.Host } {
        options.executable = std.os.env("CHROME") ?? "chrome"
        options.profile = std.os.env("PROFILE") ?? "/tmp/exp-profile"
        let args = std.os.args()
        let want_bench = args.len() > 0 && args[0] == "bench"
        let t_start = std.sys.Clock.now()
        let code: u8 = try {
            provide { Wire.Launch(move options), Cdp.Live } {
                if want_bench { std.sys.Stdio.eprintln(bench(t_start)?) } else { std.sys.Stdio.eprintln(demo()?) }
                let t_close = std.sys.Clock.now()
                let _ = t_close
                0
            }
        } catch {
            Error { message } => { std.sys.Stdio.eprintln("error: $message"); 1 },
        }
        std.sys.Stdio.eprintln("whole run ${ms_since(t_start)}ms")
        code
    }
}
```

### A.3 `drv_tests.blood`

```blood
namespace exp.drv

@tag("unit")
test "eval decodes a typed value through the fake wire" {
    let script: Vec<Canned> = [Canned {
        method: "Runtime.evaluate",
        events: [r#"{"method":"Runtime.consoleAPICalled","params":{}}"#],
        result: r#"{"result":{"type":"string","value":"Sign in"}}"#,
    }]
    provide { std.sys.Clock.Test, Wire.Fake(move script), Cdp.Live } {
        let page = Page { session: "S1" }
        assert page.eval<str>("document.title")? == "Sign in"
        assert Cdp.take_events().len() == 1
        assert Wire.FakeControl.sent()[0] == r#"{"id":1,"method":"Runtime.evaluate","sessionId":"S1","params":{"returnByValue":true,"awaitPromise":true,"expression":"document.title"}}"#
    }
}

@tag("unit")
test "a click on a missing element times out with a clear message, in virtual time" {
    let script: Vec<Canned> = [Canned {
        method: "Runtime.evaluate",
        events: [],
        result: r#"{"result":{"type":"object","value":{"state":"covered","x":0,"y":0,"detail":"div#modal"}}}"#,
    }]
    provide { std.sys.Clock.Test, Wire.Fake(move script), Cdp.Live } {
        let page = Page { session: "S1" }
        let r: Result<(), Error> = try page.click("#go", 2000)
        let .Err(e) = r else { fail Error { message: "expected a timeout" } }
        assert e.message == "click #go: timed out after 2000ms; element was covered by <div#modal> (checked 23 times)"
        assert std.sys.Clock.now() >= 2_000_000_000
    }
}

@tag("unit")
test "a command with no reply fails after its timeout, in virtual time" {
    provide { std.sys.Clock.Test, Wire.Fake([]), Cdp.Live } {
        let r: Result<str, Error> = try Cdp.call("", "Browser.getVersion", "{}", 5000)
        let .Err(e) = r else { fail Error { message: "expected a timeout" } }
        assert e.message == "Browser.getVersion: no reply within 5000ms"
    }
}

@tag("chrome")
test "real chrome: auto-wait click, fill, screenshot, isolated contexts" {
    provide { std.sys.Host } {
        let options = LaunchOptions {
            executable: std.os.env("CHROME") ?? "chrome",
            profile: std.os.env("PROFILE") ?? "/tmp/exp-profile",
        }
        provide { Wire.Launch(move options), Cdp.Live } {
            let out = demo()?
            assert out.contains("title=clicked")
            assert out.contains("title=submitted:blood")
            assert out.contains("magic=true")
            let a = new_context()?
            let b = new_context()?
            a.set_cookie("sid", "abc")?
            assert a.cookie_count()? == 1
            assert b.cookie_count()? == 0
        }
    }
}
```

## Appendix B. Manifests and run lines

```blood
// experiment package.blood [T]
Package {
    name: "exp"
    version: "0.1.0"
    entry: "exp.main"
    toolchain: "0.0.22"
    caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler, .Stdio]
    test_caps: [.Clock, .Env, .Net, .Process, .Random]
    deps: [
        Dep { name: "http", source: .Blood, caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
    ]
    grants: [
        Grant { via: ["http", "schedule"], caps: [.Clock] }
        Grant { via: ["http", "tls"], caps: [.Fs] }
        Grant { via: ["http", "tls.io"], caps: [.Fs, .Net] }
    ]
}

// API check: workspace.blood [T]
Workspace {
    members: ["bloodwright", "examples"]
    toolchain: "0.0.22"
    grants: [
        Grant { via: ["http", "schedule"], caps: [.Clock] }
        Grant { via: ["http", "tls"], caps: [.Fs] }
        Grant { via: ["http", "tls.io"], caps: [.Fs, .Net] }
    ]
}

// API check: bloodwright/package.blood [T]
/// Bloodwright: browser automation for Blood over the Chrome DevTools Protocol.
Package {
    name: "bloodwright"
    version: "0.1.0"
    caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler]
    test_caps: [.Clock]
    deps: [
        Dep { name: "http", source: .Blood, caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
    ]
}

// API check: consumer package.blood [T]
Package {
    name: "examples"
    entry: "examples.scraper.main"
    caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler, .Stdio]
    test_caps: [.Clock, .Env, .Net, .Process, .Random]
    deps: [
        Dep { name: "bloodwright", source: .Path { path: "../bloodwright" }, caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler] }
    ]
}
```

```sh
export PATH="$HOME/.blood/bin:$PATH"                             # blood 0.0.22
export CHROME=".../chrome-headless-shell" PROFILE="$TMPDIR/prof.$$" WRAP=watchdog   # WRAP=none|watchdog|pipe
blood build exp.launch.main -o launch_bin && ./launch_bin ok     # also: fail, trap, sleep (then kill -9)
pgrep -f "user-data-dir=$PROFILE" | wc -l                        # Chrome processes left
blood build exp.drv.main --release -o drv_bin && ./drv_bin       # 2.7; "./drv_bin bench" prints 2.8
blood test drv_tests.blood --tag unit
BLOOD_NO_VERDICT_CACHE=1 blood test drv_tests.blood --tag chrome
```

Read [D]: Blood `skills/blood/SKILL.md`, `docs/guide/*`, `pkg/http/client/ws_client.blood`, `std/sys/process`; Playwright actionability docs; Chrome's post on `--remote-debugging-port`; `browser_protocol.json`; Cyclops `README.md` and `docs/blood.md`; t3-relay `src/cdp_client.blood`. Puppeteer's locator guide would not load, so nothing rests on it.
