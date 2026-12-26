# DevTools

Direct access to Chrome: its DevTools protocol, code coverage and performance traces.

## DevTools protocol

A `CdpSession` is a connection of its own beside the one that Bloodwright uses. Commands and results are JSON text. The [protocol reference](https://chromedevtools.github.io/devtools-protocol/) lists them.

### Page.new_cdp_session, new_browser_cdp_session

- `Page.new_cdp_session() -> CdpSession`
- `new_browser_cdp_session() -> CdpSession`

Opens a session with the page, or with the whole browser.

```blood
let session = page.new_cdp_session()?
let browser = bloodwright.new_browser_cdp_session()?
```

### Frame.new_cdp_session

`Frame.new_cdp_session() -> CdpSession`

Opens a session with a frame of another site. The other frames belong to the session of the page.

```blood
let session = frame.new_cdp_session()?
```

### CdpSession.send

`CdpSession.send(method: str, params: str = "{}") -> str`

Sends a command and returns its result.

```blood
let session = page.new_cdp_session()?
let result = session.send("Runtime.evaluate", r#"{"expression":"1 + 1"}"#)?
```

### CdpSession.events

`CdpSession.events() -> Vec<CdpEvent>`

The events since the last call, oldest first.

```blood
let session = page.new_cdp_session()?
session.send("Network.enable")?
page.reload()?
let events = session.events()
```

### CdpSession.wait_for_event

`CdpSession.wait_for_event(method: str) -> CdpEvent`

The next event with this name.

```blood
let session = page.new_cdp_session()?
session.send("Page.enable")?
page.reload()?
let loaded = session.wait_for_event("Page.loadEventFired")?
```

### CdpSession.with_timeout

`CdpSession.with_timeout(ms: u64) -> CdpSession`

Gives the same session with another time to wait.

```blood
let session = page.new_cdp_session()?.with_timeout(20_000)
```

### CdpSession.detach

`CdpSession.detach()`

Closes the session, and ends what it has turned on.

```blood
page.new_cdp_session()?.detach()?
```

### CdpSession

A connection to a page or to the browser.

```blood
let session: bloodwright.CdpSession = page.new_cdp_session()?
```

### CdpEvent

One event of a session.

| Field | Type | Meaning |
|---|---|---|
| `method` | `str` | The HTTP method. |
| `params` | `str` | |

```blood
let event = bloodwright.CdpEvent { method: "Page.loadEventFired", params: "{}" }
```

## Code coverage

### Page.start_js_coverage, Page.stop_js_coverage

- `Page.start_js_coverage(options: JsCoverageOptions?)`
- `Page.stop_js_coverage() -> Vec<JsCoverage>`

Counts which JavaScript runs, and gives the use of each script.

```blood
page.start_js_coverage()?
page.goto("https://example.com/")?
for script in page.stop_js_coverage()? { std.sys.Stdio.eprintln(script.url) }
```

### Page.start_css_coverage, Page.stop_css_coverage

- `Page.start_css_coverage(options: CssCoverageOptions?)`
- `Page.stop_css_coverage() -> Vec<CssCoverage>`

Notes which CSS rules are used, and gives the use of each style sheet.

```blood
page.start_css_coverage()?
page.goto("https://example.com/")?
for sheet in page.stop_css_coverage()? { std.sys.Stdio.eprintln("${sheet.url}: ${sheet.used.len()} rules used") }
```

### JsCoverageOptions

What JavaScript coverage counts.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `report_anonymous` | `bool` | `false` | Whether scripts without an address count too, such as those that `eval` runs. |
| `reset_on_navigation` | `bool` | `true` | `false` also returns the documents that the page has left. Each stands still for a moment when it is left, while its counts are read. |

```blood
page.start_js_coverage(bloodwright.JsCoverageOptions { report_anonymous: true })?
```

### CssCoverageOptions

What CSS coverage notes.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `reset_on_navigation` | `bool` | `true` | As in `JsCoverageOptions`. |

```blood
page.start_css_coverage(bloodwright.CssCoverageOptions { reset_on_navigation: false })?
```

### JsCoverage

The use of one script.

| Field | Type | Meaning |
|---|---|---|
| `url` | `str` | Empty for a script without an address. |
| `source` | `str` | The code of the script. |
| `functions` | `Vec<CoveredFunction>` | Its functions, with what ran of them. |

```blood
let scripts: Vec<bloodwright.JsCoverage> = page.stop_js_coverage()?
```

### CoveredFunction

The use of one function.

| Field | Type |
|---|---|
| `name` | `str` |
| `ranges` | `Vec<CoveredRange>` |

```blood
for script in page.stop_js_coverage()? { for f in script.functions { let own: bloodwright.CoveredFunction = f.clone() } }
```

### CoveredRange

A part of a source, and how often it has run.

| Field | Type |
|---|---|
| `start` | `u64` |
| `end` | `u64` |
| `count` | `u64` |

```blood
let range = bloodwright.CoveredRange { start: 0, end: 120, count: 1 }
```

### CssCoverage

The use of one style sheet.

| Field | Type | Meaning |
|---|---|---|
| `url` | `str` | That of the page, for a sheet inside it. |
| `text` | `str` | The text of the style sheet. |
| `used` | `Vec<(u64, u64)>` | The rules that something on the page has matched, as bytes from and to before. |

```blood
let sheets: Vec<bloodwright.CssCoverage> = page.stop_css_coverage()?
```

## Performance traces

This is Chrome's own trace, for its Performance panel. For Playwright's trace viewer, see [traces](recording.md#traces-for-playwrights-trace-viewer).

### start_tracing

`start_tracing(options: TracingOptions?) -> Trace`

Starts to record what the whole browser does. Only one trace can run in a browser.

```blood
let trace = bloodwright.start_tracing()?
page.goto("https://example.com/")?
std.sys.write_text("performance.json", trace.stop()?)?
```

### Trace.stop

`Trace.stop() -> str`

Ends the trace and returns its JSON.

```blood
let json = bloodwright.start_tracing()?.stop()?
```

### Trace

A trace that is under way.

```blood
let trace: bloodwright.Trace = bloodwright.start_tracing()?
```

### TracingOptions

What the trace records.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `screenshots` | `bool` | `false` | Whether pictures of the pages are in it. |
| `categories` | `Vec<str>` | `[]` | Chrome's names for what is recorded. Empty: what the Performance panel shows. |
| `page` | `Option<Page>` | `.None` | The page that the trace is about: the panel opens with it, and pictures are of it. Chrome still records the other pages. `None`: the whole browser. |

```blood
let trace = bloodwright.start_tracing(bloodwright.TracingOptions { screenshots: true, page: .Some(page) })?
```
