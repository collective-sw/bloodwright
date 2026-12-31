# Launching and layers

A program or a test reaches the browser through layers that a `provide` block names. The connection to Chrome lives as long as the block.

```blood
provide { std.sys.Host, bloodwright.Wire.Auto(bloodwright.LaunchOptions {}), bloodwright.Browser.Live } {
    let page = bloodwright.new_context()?.new_page()?
    page.goto("https://example.com/")?
}
```

A test is shorter with the [`ChromeTest`](#chrometest) bundle.

## Bundles

A bundle is a set of layers under one name.

### ChromeTest

All that a test in Chrome needs. It uses the browser that `BLOODWRIGHT_ENDPOINT` names, or launches one.

Layers: `std.sys.Host`, `Wire.Usual`, `Browser.Live`, `Browser.InTest`, `Test.Live`, `Http.Live`.

```blood
provide { bloodwright.ChromeTest } {
    bloodwright.page_test("opens") { page => try { page.goto("https://example.com/")? } }?
}
```

### TestTools

`ChromeTest` without the connection, for a test that launches its browser with options.

Layers: `std.sys.Host`, `Browser.Live`, `Browser.InTest`, `Test.Live`, `Http.Live`.

```blood
provide { bloodwright.TestTools, bloodwright.Wire.Launch(bloodwright.LaunchOptions { channel: "chrome" }) } {
    bloodwright.page_test("opens in Chrome") { page => try { page.goto("https://example.com/")? } }?
}
```

### ApiTest

All that a test without a browser needs, such as one of an HTTP API.

Layers: `std.sys.Host`, `Browser.Nowhere`, `Browser.InTest`, `Test.Live`, `Http.Live`.

```blood
provide { bloodwright.ApiTest } {
    bloodwright.run_test("the API answers") { => try {
        let api = bloodwright.new_api_context()?
        api.get("https://example.com/")?.expect_ok()?
    } }?
}
```

## Connection layers

Provide one of these as the `Wire`.

### Wire.Auto

Connects to the browser that `BLOODWRIGHT_ENDPOINT` names when that is set, and launches one otherwise. The best default.

`Wire.Auto(options: LaunchOptions)`

```blood
provide { std.sys.Host, bloodwright.Wire.Auto(bloodwright.LaunchOptions {}), bloodwright.Browser.Live } { let v = bloodwright.version()? }
```

### Wire.Launch

Always starts a Chrome of its own, and stops it when the block ends.

`Wire.Launch(options: LaunchOptions)`

```blood
provide { std.sys.Host, bloodwright.Wire.Launch(bloodwright.LaunchOptions { headless: false }), bloodwright.Browser.Live } { let v = bloodwright.version()? }
```

### Wire.Connect

Connects to a Chrome that is already running on this machine. It keeps running afterwards.

`Wire.Connect(endpoint: str)`

```blood
provide { std.sys.Host, bloodwright.Wire.Connect("ws://127.0.0.1:9222/devtools/browser/abc"), bloodwright.Browser.Live } { let v = bloodwright.version()? }
```

### Wire.ConnectWith

Connects as `Wire.Connect` does, with options.

`Wire.ConnectWith(endpoint: str, options: ConnectOptions)`

```blood
provide { std.sys.Host, bloodwright.Wire.ConnectWith("ws://127.0.0.1:9222/devtools/browser/abc", bloodwright.ConnectOptions { timeout_ms: 2_000 }), bloodwright.Browser.Live } { let v = bloodwright.version()? }
```

### Wire.Remote

Connects to a browser on another machine, by its `wss://` address. The certificate of the server must be good. The browser keeps running afterwards.

`Wire.Remote(endpoint: str, options: RemoteOptions)`

```blood
provide { std.sys.Host, tls.Unaudited, bloodwright.Wire.Remote("wss://browsers.example.com/devtools/browser", bloodwright.RemoteOptions { headers: [("Authorization", "Bearer secret")] }), bloodwright.Browser.Live } { let v = bloodwright.version()? }
```

It needs a layer for `tls.Tls`, which does the encryption. `tls.Unaudited` is the one written in Blood. Nobody has audited it. For it, add `Dep { name: "tls", source: .Blood, caps: [.Fs] }` to the `deps` of your package, and take the `Grant` for `["bloodwright", "tls"]` out if you have it.

Files are not carried between the machines. `set_input_files` would name files on the disk of that browser, so use `set_input_file_data`. Downloads are saved there too, and `save_as` cannot reach them.

[Use Kitesurf](../guides/kitesurf.md) shows it with the browsers of Cloudflare.

### Wire.Usual

`Wire.Auto` without options, which is what `ChromeTest` has.

```blood
provide { bloodwright.TestTools, bloodwright.Wire.Usual } { let v = bloodwright.version()? }
```

### Wire.Fake

A scripted connection for unit tests: no browser, and with `std.sys.Clock.Test` no real time.

`Wire.Fake(script: Vec<Canned>)`

```blood
let script: Vec<bloodwright.Canned> = [bloodwright.Canned { method: "Browser.getVersion", events: [], result: r#"{"product":"Chrome/1"}"# }]
provide { std.sys.Clock.Test, bloodwright.Wire.Fake(move script), bloodwright.Browser.Live } {
    let v = bloodwright.version()?
    let sent = bloodwright.Wire.FakeControl.sent()
}
```

### Wire.FakeControl

Reads what the code under test sent to a `Wire.Fake`. Its one call, `sent()`, gives every frame, oldest first.

```blood
let script: Vec<bloodwright.Canned> = []
provide { std.sys.Clock.Test, bloodwright.Wire.Fake(move script), bloodwright.Browser.Live } {
    let sent = bloodwright.Wire.FakeControl.sent().len()
}
```

### Canned

One scripted answer of `Wire.Fake`, used by the first command with this `method`. `events` are whole frames that come before the reply. An empty `result` sends no reply.

| Field | Type | Meaning |
|---|---|---|
| `method` | `str` | The HTTP method. |
| `events` | `Vec<str>` | |
| `result` | `str` | |

```blood
let answer = bloodwright.Canned { method: "Page.enable", events: [], result: "{}" }
```

## Browser and test layers

### Browser.Live

Turns a `Wire` into the `Browser` service that every call of a page needs.

```blood
provide { std.sys.Host, bloodwright.Wire.Auto(bloodwright.LaunchOptions {}), bloodwright.Browser.Live } { let v = bloodwright.version()? }
```

### Browser.Answering

Lets a [`RouteHandler`](network.md#routehandler) answer the routes whose reply is `.Ask`. Put it after `Browser.Live`.

```blood
provide { std.sys.Host, bloodwright.Wire.Auto(bloodwright.LaunchOptions {}), Shop, bloodwright.Browser.Live, bloodwright.Browser.Answering } {
    bloodwright.new_context()?.route("**/api/*", .Ask)?
}
```

### Browser.InTest

Adds the time limits, recordings and project settings of the running test. Put it after `Browser.Live`. The bundles have it.

```blood
provide { std.sys.Host, bloodwright.Wire.Usual, bloodwright.Browser.Live, bloodwright.Browser.InTest, bloodwright.Test.Live, bloodwright.Http.Live } { let info = bloodwright.test_info() }
```

### Browser.Nowhere

Stands in for a browser in a test that needs none. Whatever asks the browser fails.

```blood
provide { std.sys.Host, bloodwright.Browser.Nowhere } { bloodwright.poll_equal("up") { "up" }? }
```

### Test.Live

The real `Test` service, which [`page_test`](testing.md#page_test) and its kin need. The bundles have it.

```blood
provide { std.sys.Host, bloodwright.Test.Live } { bloodwright.annotate("issue", "https://example.com/1") }
```

### Http.Live

HTTP for [`ApiContext`](api-requests.md): HTTP/1.1, over TLS 1.3 for https. The bundles have it.

```blood
provide { std.sys.Host, bloodwright.Http.Live } {
    let api = bloodwright.new_api_context()?
    api.get("https://example.com/")?.expect_ok()?
}
```

## Launch options

### LaunchOptions

How Chrome starts.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `executable` | `str` | `""` | Path of the Chrome binary. Empty: `$BLOODWRIGHT_CHROME`, then the usual install paths. |
| `headless` | `bool` | `true` | `false` opens a visible window. That needs a full Chrome, not `chrome-headless-shell`. |
| `profile_dir` | `str` | `""` | Empty: a fresh temporary profile that is deleted on close. |
| `args` | `Vec<str>` | `[]` | Extra command-line flags, added after Bloodwright's own. |
| `start_timeout_ms` | `u64` | `15_000` | How long Chrome may take to start. |
| `channel` | `str` | `""` | An installed Chrome by its name, when `executable` is empty: "chrome", "chrome-beta", "chrome-dev", "chrome-canary", "chromium" or "chromium-headless-shell". "blood-browser" is [Blood Browser](../guides/blood-browser.md), and with it `executable` can be a Blood Browser of any name. Empty: as for `executable`. |
| `ignore_default_args` | `Vec<str>` | `[]` | Flags of Bloodwright's own to leave out, such as "--disable-background-networking". Those that keep the browser to this machine, to its profile and off your keychain cannot be left out. |
| `env` | `Vec<(str, str)>` | `[]` | Environment variables for Chrome, added to those of this process. |
| `proxy` | `Option<Proxy>` | `.None` | Where all requests of the browser go. `ContextOptions.proxy` has one for a single context. |
| `slow_mo_ms` | `u64` | `0` | Waits so long before each mouse and key event and each navigation, to watch what a test does. |
| `devtools` | `bool` | `false` | Opens the developer tools with every tab. Needs a window: `headless: false`. |

```blood
let options = bloodwright.LaunchOptions { headless: false, slow_mo_ms: 200, args: ["--window-size=1280,720"] }
```

### ConnectOptions

How `Wire.ConnectWith` connects.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `timeout_ms` | `u64` | `10_000` | How long the browser may take to accept the connection. |
| `slow_mo_ms` | `u64` | `0` | As in `LaunchOptions`. |

```blood
let options = bloodwright.ConnectOptions { slow_mo_ms: 100 }
```

### RemoteOptions

How `Wire.Remote` connects. Printed, it shows the names of the headers and not their values.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `headers` | `Vec<(str, str)>` | `[]` | Sent when the connection is opened, such as `("Authorization", "Bearer ...")`. |
| `timeout_ms` | `u64` | `30_000` | How long the server may take to accept the connection. |
| `slow_mo_ms` | `u64` | `0` | As in `LaunchOptions`. |

```blood
let options = bloodwright.RemoteOptions { headers: [("Authorization", "Bearer secret")], timeout_ms: 60_000 }
```

### Proxy

A proxy for the whole browser, or for one context.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `server` | `str` | required | Such as "http://127.0.0.1:3128", "socks5://127.0.0.1:1080" or "127.0.0.1:3128". |
| `bypass` | `Vec<str>` | `[]` | The hosts to ask without it, such as "localhost" and ".shop.test". |
| `username` | `str` | `""` | What it is told when it asks for a name and a password. Empty: nothing. Chrome does this only with a proxy that speaks HTTP. |
| `password` | `str` | `""` | The password. |

```blood
let options = bloodwright.LaunchOptions { proxy: .Some(bloodwright.Proxy { server: "http://127.0.0.1:3128", bypass: ["localhost"] }) }
```

## The browser

### version

`version() -> str`

The version, such as `Chrome/159.0.8154.6`.

```blood
let version = bloodwright.version()?
```

### browser_name

`browser_name() -> str`

The browser that Bloodwright drives: `chromium`.

```blood
let name = bloodwright.browser_name()
```

### has_windows

`has_windows() -> bool`

Whether a person can see the pages. Chrome without a window, Blood Browser and Kitesurf have none.

```blood
let visible = bloodwright.has_windows()?
```

### chrome_path

`chrome_path(options: LaunchOptions?) -> str` needs `std.sys.Process`, `std.sys.Env`

The program that a launch with these options starts. Fails when there is none.

```blood
let path = bloodwright.chrome_path()?
```

### is_connected

`is_connected() -> bool`

Whether the connection to the browser is there.

```blood
let there = bloodwright.is_connected()?
```

### wait_for_disconnect

`wait_for_disconnect(timeout_ms: u64)`

Waits until the connection is lost, because the browser was closed or has crashed.

```blood
bloodwright.wait_for_disconnect(5_000)?
```

### contexts

`contexts() -> Vec<Context>`

The open contexts that this connection has made, oldest first.

```blood
let count = bloodwright.contexts().len()
```

### launch_server

`launch_server(options: LaunchOptions?, port: u16 = 0) -> BrowserServer`

Starts a Chrome that several `provide` blocks or programs can share. Whoever knows its address controls the browser.

```blood
provide { std.sys.Host } {
    let server = bloodwright.launch_server()?
    defer server.close()
    provide { bloodwright.Wire.Connect(server.ws_endpoint()), bloodwright.Browser.Live } { let v = bloodwright.version()? }
}
```

### BrowserServer.ws_endpoint

`BrowserServer.ws_endpoint() -> str`

The address to give to `Wire.Connect`.

```blood
let server = bloodwright.launch_server()?
let address = server.ws_endpoint()
server.close()
```

### BrowserServer.close

`BrowserServer.close()` needs `std.sys.Process`

Stops the browser and deletes its temporary profile. The compiler sees to it that you call it.

```blood
let server = bloodwright.launch_server(bloodwright.LaunchOptions {}, 9333)?
server.close()
```

### BrowserServer

A Chrome that runs until `close`.

```blood
let server: bloodwright.BrowserServer = bloodwright.launch_server()?
server.close()
```

`BrowserObject` and `BrowserType` offer the same as methods, for code that is moved over from Playwright.

### Context.browser

`Context.browser() -> BrowserObject`

The browser as a value.

```blood
let version = context.browser().version()?
```

### BrowserObject.new_context, BrowserObject.contexts

- `BrowserObject.new_context(options: ContextOptions?) -> Context`
- `BrowserObject.contexts() -> Vec<Context>`

Opens a context, or lists the open ones.

```blood
let browser = context.browser()
let second = browser.new_context()?
let count = browser.contexts().len()
```

### BrowserObject.version, BrowserObject.is_connected

- `BrowserObject.version() -> str`
- `BrowserObject.is_connected() -> bool`

As `version` and `is_connected`.

```blood
let version = context.browser().version()?
let there = context.browser().is_connected()?
```

### BrowserObject.browser_type, browser_type

- `BrowserObject.browser_type() -> BrowserType`
- `browser_type() -> BrowserType`

The kind of browser as a value.

```blood
let kind = context.browser().browser_type()
let same = bloodwright.browser_type()
```

### BrowserType.name, BrowserType.executable_path

- `BrowserType.name() -> str`
- `BrowserType.executable_path(options: LaunchOptions?) -> str`

As `browser_name` and `chrome_path`.

```blood
let name = bloodwright.browser_type().name()
let path = bloodwright.browser_type().executable_path()?
```

### BrowserObject

The browser as a value.

```blood
let browser: bloodwright.BrowserObject = context.browser()
```

### BrowserType

The kind of browser as a value.

```blood
let kind: bloodwright.BrowserType = bloodwright.browser_type()
```

## Errors

Every call fails with one type, `bloodwright.Error`.

### Error.message

`Error.message() -> str`

One sentence that says what happened and what was seen last.

```blood
if (try page.by_text("Sign up").with_timeout(200).click()) is .Err(e) { std.sys.Stdio.eprintln(e.message()) }
```

### expect_ok

`expect_ok<T>(r: Result<T, Error>) -> T` needs `std.r#test.Asserts`

Gives the value of a block, or ends the test with the message of its error. `blood test` prints only the type of an error that leaves a test, so use this in tests without `page_test`.

```blood
bloodwright.expect_ok(try { page.goto("https://example.com/")? })?
```

### Error

Every failure that Bloodwright reports.

| Variant | Meaning |
|---|---|
| `Launch { detail: str }` | Chrome could not be started or never announced its DevTools address. |
| `Connect { endpoint: str, detail: str }` | The WebSocket to the browser could not be opened. |
| `Closed { during: str }` | The browser or the connection went away while `during` was running. |
| `Timeout { action: str, target: str, waited_ms: u64, last: str }` | An action or wait ran out of time. `last` is the last observed state. |
| `Navigation { url: str, detail: str }` | The browser refused or failed a navigation. |
| `Selector { target: str, detail: str }` | A locator matched no usable element set: bad selector or more than one match. |
| `Script { detail: str }` | JavaScript run in the page threw. |
| `Decode { detail: str }` | A JavaScript result did not fit the requested Blood type. |
| `Protocol { method: str, detail: str }` | Chrome answered a command with an error, or sent something unreadable. |
| `Snapshot { name: str, detail: str }` | A snapshot differs from its baseline, or there was no usable baseline to compare it with. |
| `Check { detail: str }` | A check of a value does not hold, such as `expect_equal`, or a check of a test's own. |
| `Skipped { reason: str }` | `skip` has ended the test here. `run_test` and `page_test` make a skipped test of it. |

```blood
let r = try page.locator("li").click()
if r is .Err(.Selector { detail, .. }) { std.sys.Stdio.eprintln(detail) }
```
