# Changelog

## Unreleased

## 0.1.2

Bloodwright has an MCP server, with which a language model drives a browser, and it can use Kitesurf in place of Chrome.

**To update from 0.1.1,** change your `package.blood`. This version is pinned to Blood 0.0.28, so it needs `toolchain: "0.0.28"` and `source: .Blood` in each `Grant`. The README has the whole file.

### New

- **An MCP server.** With `bloodwright-mcp` a language model drives a browser, from Claude Code, Cursor and other clients of the Model Context Protocol. It has 69 of the 71 tools of Playwright's MCP server, with the same names and arguments: [the guide](https://github.com/collective-sw/bloodwright/blob/main/docs/guides/mcp.md) says how to add it, and what is different. It comes with the other programs of the release. It was tried on Linux x64 only.
- **Where the MCP server can write.** The model can write any file in the folder that the server runs in, also `.git/hooks`. Start the server in a folder of its own if nobody watches the model.
- **Kitesurf.** Bloodwright works with [Kitesurf](https://kitesurf.dev), Cloudflare's browser for agents, on your machine or at Cloudflare. It lacks much of what Chrome has: about 185 of the 484 tests for Chrome pass in it. There are no pop ups, dialogs, downloads or file choosers, and the mouse and the keys do not work in frames. Many calls that Kitesurf would silently leave out fail with an error, and [the guide](https://github.com/collective-sw/bloodwright/blob/main/docs/guides/kitesurf.md) lists those that do not. It was tried with a Kitesurf on the same machine, and not with the one at Cloudflare.
- `Wire.Remote` connects to a browser on another machine, over TLS and with headers such as a token. It needs a layer for `tls.Tls`, such as `tls.Unaudited`, which nobody has audited. `bloodwright-mcp` does so with `--cdp-endpoint wss://...` and `--cdp-header`.
- `page.snapshot_with_refs` writes the page and its frames as a tree with a ref for each element, and finds an element by its ref.
- `page.on_dialog(.Ask)` leaves dialogs open until `page.answer_dialog`. `page.open_dialog` gives the one that is open.
- `context.attach_pages` takes in the tabs that a browser has already.
- `locator.highlight` takes a style and can leave other highlights in place, and `locator.hide_highlight` takes away its own.
- `context.set_storage_state`, `page.events_since_navigation`, `page.take_download_start`, `page.condition`, `downloading.is_over`, `request.number`, `page.id` and `bloodwright.has_windows`.

### Changed

- A file input without a label has the name "Choose File", as in Playwright.
- A download of a new window that shows nothing is one of the page that has opened the window, as in Playwright. A download goes on when its page is closed.
- With `with_timeout`, a call such as `page.events` waits for a page that hangs no longer than that time, and at least 5 seconds. It waited 30.

### Fixed

- A response from `page.events(.Response)` and from `goto_with` knows its request, its headers and its body. It had only its address and status.

## 0.1.1

Bloodwright can start Blood Browser in place of Chrome. It is pinned to Blood 0.0.23, as 0.1.0 is.

### New

- **Blood Browser.** `LaunchOptions { channel: "blood-browser" }` starts [Blood Browser](https://bloodbrowser.context.dev), and so does a `BLOODWRIGHT_CHROME` that names it. Chrome stays the default, and you install Blood Browser yourself. Not everything that works in Chrome works in it: [the guide](https://github.com/collective-sw/bloodwright/blob/main/docs/guides/blood-browser.md) lists what does not. It was tried on Linux x64 only.
- **Documentation.** [Getting started, guides and a reference](https://github.com/collective-sw/bloodwright/blob/main/docs/README.md) of all public functions.

### Changed

- `clear` and `fill` with an empty text press Delete, as in Playwright. The page now also gets `keydown` and `keyup`, and one that cancels `keydown` keeps its text.
- `goto` goes along when a script sends the page on before it has loaded. `goto` of a frame says at once why its document could not be loaded.
- `response.headers()` leaves out `set-cookie`, as documented.
- `page.pause()` returns at once in a browser without a window. It waited forever.

### Fixed

- `pdf_with` refuses a paper size or a margin that is not a number, infinite or negative.
- An error of a WebSocket route says its cause. It always said that the page had gone to another document.
- `tracing.stop_chunk` names itself in its error, and not `tracing.stop`.
- An HTML report that is made again from attachments in its own `data` folder no longer deletes them first.
- The same folder can be chosen twice in a file input.

## 0.1.0

The first release. It is pinned to Blood 0.0.23.

The aim of this work is to cover as much of Playwright's API for Chrome as Blood allows. Of its 530 members, 473 are done, 37 partly, and 20 are not built.

### The base

- Starts Chrome or `chrome-headless-shell`, and stops it and deletes its temporary profile however the program ends: normally, with a failure, with a trap or with `kill -9`.
- Connects to a browser that is already running on the same machine, so that a whole test run can share one.
- Contexts with their own cookies and storage, and pages in them.
- `goto`, `set_content`, `url`, `title`, `wait_for_url` and PNG screenshots of the visible part of a page.
- `eval` with results decoded into Blood types, and `run` for JavaScript statements.
- Locators by CSS selector, by visible text and by `data-testid`. They are strict: several matches are an error unless `nth` picks one.
- `click`, `fill` and `press`, which wait until the element is ready, and `text`, `attr`, `value`, `count`, `all_texts`, `is_visible`, `wait_for` and `wait_for_text`.
- One error type. A timeout says what the last look at the page saw.
- Dialogs are answered at once, so they cannot hang a test.
- `Wire.Fake`, a scripted connection for tests without a browser.
- Examples: a login test and a scraper.
- Tools: leak check, soak test, benchmark with budgets, shared browser for a test run, and a timing comparison with Playwright.

### More

- **An example with a real app.** `examples/shadcn-admin` has 38 tests of shadcn-admin, a React dashboard built with shadcn/ui. A script fetches and builds the app, and the tests run against it on this machine.
- **Assertions.** `expect` and `expect_not` on locators and pages, with about 45 checks: state, text, value, attributes, classes, CSS, role, accessible name, count, viewport, URL and title.
- **Locators.** By role and accessible name, label, placeholder, alt text, title and XPath. Chained locators, `first`, `last`, `filter_*`, `and`, `or`, patterns, and frames. Open shadow roots are searched.
- **Actions.** Hover, double click, right and middle click, modifiers, positions, `force` and `trial`, `check`, `select_option`, `press_sequentially`, key combinations, files for a file input, drag and drop, touch `tap`, `dispatch_event`.
- **Snapshots.** Pictures of a page or an element and texts, compared with a stored baseline, with a PNG decoder and encoder. Aria snapshots.
- **Pages.** Viewport, media, history, init scripts, full page screenshots, PDF, content helpers, script and style tags, navigation options.
- **Events.** A log of events for pages and contexts: console messages, page errors, dialogs, pop ups, downloads, requests, workers, WebSockets.
- **Pop ups and frames.** Pop ups are full pages. Frames of any site can be read, clicked and typed in.
- **Network.** Full requests and responses, routes for a page or a context that fulfill, abort, change, fall back, are held for the test or ask a `RouteHandler`, extra headers, offline, HTTP passwords, HAR replay, WebSocket routes, and an API client without a page.
- **Contexts.** Device, scale, touch, user agent, language, time zone, place, permissions, base address, proxy, saved logins in Playwright's file format, cookies, and a clock for tests.
- **Launching.** Channel, environment, proxy, slow motion, a folder for downloads, a kept profile.
- **Chrome features.** JavaScript and CSS coverage, a session for raw protocol commands, Chrome's trace.
- **Workers, handles and bindings.** Workers and service workers, `JsHandle`, and functions that the page calls and the test answers.
- **Frames of any site.** Locators, actions, checks and element pictures go through frames of other sites at any depth. Every selector call of a page is also on `Frame`. `Request.frame`, `Response.frame`, `Request.service_worker`, `Context.add_init_script`, and init scripts from a file.
- **File choosers.** `page.catch_file_choosers()`, `wait_for_file_chooser()`, and folders for `webkitdirectory` inputs.
- **Overlays.** `page.add_locator_handler(overlay, action)` clears what gets in the way before an action or a check.
- **Pictures.** JPEG, clip, full page, scale, mask color, style, clear background, and `expect_not_screenshot`. Aria snapshots from files.
- **HAR recording.** `ContextOptions.record_har`, `context.close_and_save()`, and `update` for `route_from_har`.
- **Storage.** IndexedDB in a saved login, on request.
- `bloodwright.expect_ok(try { ... })?` prints the message of an error that ends a test.
- **Helpers for writing tests.** `page_test(name) { page => .. }` gives a page in a context of its own, prints why a test failed and what its pages showed, and keeps a picture and the HTML. `step`, soft checks, `poll`, `to_pass`, `skip`, `fixme`, `slow`, attachments, annotations, `test_info`, snapshots named after the test, and the settings of a project.
- **A runner.** `bloodwright-test` runs tests through `blood test` and adds retries, projects with dependencies, shards, `--grep`, `--last-failed`, a web server, set up and tear down commands, a config file, a shared browser, and the reports list, line, dot, json, junit, github, html and blob.
- **Trace files and videos.** `context.tracing()` writes a `trace.zip` that Playwright's trace viewer opens. `ContextOptions.record_video` and `page.video()` record pages. `page_test` keeps both as `TestOptions.trace` and `.video` or the project say, and `bloodwright-test --trace on` asks for them. HAR files can be a `.zip`.
- **A code recorder.** `bloodwright-codegen` records clicks, typing and navigations into a Blood test, with a locator for each element. An inspector window shows the code, picks locators and adds checks. `page.pause()` opens it with Resume and Step. `locator.suggest()` gives the locator that the recorder would write.
- **The runner's core.** Results are told while the tests run. `--workers`, serial groups, `only`, `skip` and `fixme` for groups by tags, `once` and `start_helper` for work that a group shares, and `test_info()` with the file, line, tags, id, worker, config and project of a test.
- **Reports and UI mode.** A reporter can be a program that reads the events of a run as JSON lines. `show-report` serves the html report, which compares pictures and shows traces and videos. `--ui` opens a page on this machine with the tests, buttons to run them, live results and a watch mode. `captureGitInfo`.
- **Settings of a project for the tests.** `snapshotPathTemplate`, `ignoreSnapshots`, `updateSnapshots` with four modes, and the `expect` section. `--headed` gives the browser a window and `--debug` or `PWDEBUG` pauses each test with the inspector. A step is a group in a trace. More checks of values, such as `expect_contains` and `expect_above`.
- **More of the library.** API requests through a proxy, with client certificates or with `ignore_https_errors`. Context settings as options, `persistent_context`, `BrowserObject` and `BrowserType`, cookie patterns, `Download.read_part`, a test id attribute of your own. Traces name the calls of element handles, closure waits, dialog answers and CDP sessions.
- **Element handles.** `page.query`, `query_all`, `eval_on`, `wait_for_selector` and `ElementHandle`. Waits that a closure decides, such as `wait_for_response_where`. `set_default_timeout` as a setting. Selector engines of your own. `locator.highlight()`. `launch_server`.

### Changed since the first development version

- `click` and the other actions of the mouse or a finger watch their element from one frame to the next, and no longer for two frames. A click on a ready button takes about 17 ms where it took 33. A page that holds a frame of another site keeps the two frames, because there Chrome decides by what it has drawn which of them gets the mouse. `ElementState.Stable` and `scroll_into_view_if_needed` watch in the same way.
- Between two looks of a wait the page watches its own document and looks again as soon as something in it changes. An action goes on about 3 ms after its element is ready, where it was 10 ms or more. The looks every 20 or 50 ms stay for what this cannot see: a change inside a frame or a shadow root, a typed value, a hidden page. A wait with a polling time of its own and a wait that clears overlays keep their pace.
- A document keeps the script that looks need, and each look only calls it. Before, every look sent its 27 KB (41 KB for a look by role, name or label), and Chrome compiled them again whenever the look asked for something new. Such a look now takes 0.13 ms where it took 0.8 ms, and one by role 0.2 ms where it took 1.9 ms. The first look in a new document brings the script and takes up to a millisecond longer.
- Chrome starts without a tab of its own (`--no-startup-window`), which makes a launch and a stop about 5 ms shorter each and takes a quarter less processor time. On macOS the first page of a browser now takes as long as every later one, about 9 ms more than with the blank tab. On Linux it takes the same as before. `ignore_default_args: ["--no-startup-window"]` brings the blank tab back. `tools/start-browser.sh` starts the shared browser in the same way.
- Text is matched as Playwright matches it: against the text in the document, shown or not. `by_text` can therefore find more than in 0.1. `filter_visible()` narrows it.
- `press` only needs the element to take the focus. It no longer waits until nothing covers it.
- `focus` waits for an element that was just turned off. Before, it could return at once when that element still had the focus.
- A video leaves out a picture that shows the page as it was before it got its size. Chrome can send one on a slow machine, and the video then had a size that no page had.
- `bloodwright-test` stops its tests on Linux too when the run is stopped. `blood test` leaves them running there when it gets TERM, so the runner now stops them itself.
- The length of a video is counted from the moment of its last picture. Before, a picture that came late made the video shorter than the time that went by.
- `Locator.press` and `Page.press` take combinations such as `Control+A`.
- `hover` and the other pointer actions leave the mouse where it is for the raw mouse calls that follow.
- The calls on a page that take a selector use the first match, as in Playwright. `strict: true` makes several matches an error.
- Finders enter open shadow roots.
- A locator into a frame of another origin no longer fails. It goes on in that frame.
- `fill`, `clear`, `select_text`, `set_value` and `select_option` take a `<label>` for its field.
- A `webkitdirectory` input refuses plain files. Chrome used to ignore them without a word.
- Routes and response bodies work for requests made inside frames of other sites.
- Videos are WebM, encoded by the browser of the test. `VideoRecording { format: .MotionJpeg }` gives the `.mov` file of before. A picture that came within 0.04 s of the one before is no longer lost when the page then stands still.
- `trace` and `video` of a test record every context that the test opens, also in `run_test`. A test that starts its own trace on such a context is told that it is recorded already.
- `context.request()` and `page.request()` follow the proxy, the HTTP password and the `ignore_https_errors` setting of their context. Before, they went direct and always checked certificates.
- `-u` alone writes the baselines that differ (`changed`). Before, it wrote all.
- With the runner, `test_info().title_path` begins with the file.
- `tls` is a dependency of the library itself. A project that fetches the library grants `["bloodwright", "tls"]` in place of `["bloodwright", "http", "tls"]`, and a workspace that holds it needs no grant for `tls`. The README has both forms.
- `Browser.InTest` needs `std.sys.Fs`.
- `ContextOptions` is no longer `Copy`.
- Some calls need `std.sys.Fs`: snapshot baselines, saved logins, downloads and files for a file input. They say so in their `needs`.

### Not there

- Callbacks. Blood cannot keep a function for later, so events are read from a log and nothing is called back.
- Firefox and Safari.
- Picking of locators and source code in UI mode, reporters as a class in the language of the tests, `beforeAll` that shares a variable or a page.
- Downloading a browser.
- Windows.

### Known limits

- In Blood 0.0.23 a dependency by path must be a real folder inside the same workspace, so a local install needs a copy of the library.
- Your package has to pass on `.Fs` and `.Scheduler`, which only the `http` package of Blood asks for.
