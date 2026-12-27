# API reference

Every public call and type of the library, with what it does and an example.

New here? Start with [Getting started](../getting-started.md). The guides in [docs](../README.md) show how the calls fit together.

| Page | What is there |
|---|---|
| [Page](page.md) | Open a URL, read and change a page, keyboard, mouse, screenshots, clock |
| [Locator](locator.md) | Find elements, click, fill, read |
| [Frame](frame.md) | Work inside an iframe |
| [Assertions](assertions.md) | Checks that wait, snapshots, image comparison |
| [Network](network.md) | Requests, responses, mocking, HAR files, WebSockets |
| [API requests](api-requests.md) | Call an HTTP API without a page |
| [Events](events.md) | Console messages, dialogs, pop ups, downloads, file choosers, workers |
| [Testing](testing.md) | `page_test`, steps, attachments, devices |
| [Contexts](context.md) | Isolated sessions, cookies, saved logins, permissions |
| [Launching](launching.md) | Start Chrome or connect to one, and test without a browser |
| [Recording](recording.md) | Traces and videos |
| [Handles](handles.md) | References to elements and JavaScript values |
| [Developer tools](devtools.md) | DevTools protocol sessions, coverage, metrics |

## How to read an entry

An entry shows the call without its receiver. `Page.goto(url: str)` is called on a page:

```blood
page.goto("https://example.com/")?
```

- **Errors.** Every call that talks to the browser can fail with [`bloodwright.Error`](launching.md#error). The `?` passes the error on, which fails the test.
- **Services.** Every such call needs the service `bloodwright.Browser`. An entry says "needs" only when a call wants something more, such as `std.sys.Fs` for a file. A function that uses the call must list these services after `needs`.
- **Optional arguments.** A type with a `?`, such as `options: ClickOptions?`, may be left out. The fields of an options type can also be passed by name:

  ```blood
  page.get_by_text("Report").click(button: .Right, modifiers: [.Shift])?
  ```

- **Time limits.** Actions, reads and checks wait up to 5 seconds, and `goto` up to 30, unless you set another limit. Limits are in milliseconds.
- **Prefix.** Free functions and types need the `bloodwright.` prefix in your code, such as `bloodwright.expect_equal`.
- **Names in the examples.** `page` is a `Page`, `context` a `Context`, `frame` a `Frame`, `element` an `ElementHandle` and `api` an `ApiContext`.

## Patterns

Calls whose name ends in `_glob`, and the routes, take a glob:

| In a glob | Matches |
|---|---|
| `*` | any characters except `/` |
| `**` | any characters |
| `{png,jpg}` | one of the choices |
| `\` | the next character as it is |

Calls whose name ends in `_matching` take a JavaScript regular expression without the slashes. Start it with `(?i)` to ignore case.

## Key names

`press`, `key_down` and `key_up` take the character that a US keyboard types, or one of these names:

- `Enter`, `Tab`, `Escape`, `Backspace`, `Delete`, `Space`
- `ArrowLeft`, `ArrowUp`, `ArrowRight`, `ArrowDown`, `Home`, `End`, `PageUp`, `PageDown`
- `F1` to `F12`
- `Shift`, `Control`, `Alt`, `Meta`

Join keys with `+`, as in `Control+A`. `Locator.press` also takes `ControlOrMeta`, which is Command on macOS and Control elsewhere.

## Internal types

These types are public because other parts of bloodwright use them. They can change at any time, so do not name them in your tests, except for the service names `Browser` and `Test` in a list of services:

`Browser`, `ContextLife`, `EventQuery`, `EventSource`, `FrameState`, `LifeChange`, `Times`, `By`, `Words`, `Step`, `RoleState`, `KeptElement`, `RemoteValue`, `Exchange`, `TrafficNews`, `TrafficQuery`, `Record`, `Overlay`, `PageState`, `PageChange`, `RequestPattern`, `SnapshotOwner`, `StepNews`, `StepOutcome`, `Test`, `TestChange`, `TestRules`, `TestStart`, `TestState`, `TimeLimit`, `TraceNote`, `Whereabouts`, `Wire`
