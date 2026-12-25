# Changelog

## After 0.1.0 (unreleased)

The aim of this work is to cover as much of Playwright's API for Chrome as Blood allows. `docs/playwright-coverage.md` lists all 530 members: 453 are done, 56 partly, and 21 are not built. `docs/coverage-test-api.md` compares the test helpers and the runner with Playwright Test, and `docs/gaps.md` lists what is still open.

### New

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
- **Element handles.** `page.query`, `query_all`, `eval_on`, `wait_for_selector` and `ElementHandle`. Waits that a closure decides, such as `wait_for_response_where`. `set_default_timeout` as a setting. Selector engines of your own. `locator.highlight()`. `launch_server`.

### Changed

- Text is matched as Playwright matches it: against the text in the document, shown or not. `by_text` can therefore find more than in 0.1. `filter_visible()` narrows it.
- `press` only needs the element to take the focus. It no longer waits until nothing covers it.
- `Locator.press` and `Page.press` take combinations such as `Control+A`.
- `hover` and the other pointer actions leave the mouse where it is for the raw mouse calls that follow.
- The calls on a page that take a selector use the first match, as in Playwright. `strict: true` makes several matches an error.
- Finders enter open shadow roots.
- A locator into a frame of another origin no longer fails. It goes on in that frame.
- `fill`, `clear`, `select_text`, `set_value` and `select_option` take a `<label>` for its field.
- A `webkitdirectory` input refuses plain files. Chrome used to ignore them without a word.
- Routes and response bodies work for requests made inside frames of other sites.
- `ContextOptions` is no longer `Copy`.
- Some calls need `std.sys.Fs`: snapshot baselines, saved logins, downloads and files for a file input. They say so in their `needs`.

### Not there

- Callbacks. Blood cannot keep a function for later, so events are read from a log and nothing is called back.
- Firefox and Safari.
- WebM video, UI mode, live terminal reports, `beforeAll` and serial mode. `docs/gaps.md` has the list.

## 0.1.0 (unreleased)

The first version. It is pinned to Blood 0.0.22.

### In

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

### Out

- Hover, drag, double click, the other mouse buttons and key combinations.
- Dates, times, colors, ranges and select menus in `fill`.
- Frames, shadow roots, windows that a page opens, uploads and downloads.
- Screenshots of a full page or of one element, and control over the window size.
- Browsers other than Chrome and Chromium.
- Downloading a browser.
- Windows.

### Known limits

- Tested only on macOS on Apple silicon. Linux is untested.
- In Blood 0.0.22 a dependency by path must be a real folder inside the same workspace, so a local install needs a copy of the library.
- No release is tagged yet. Installing from the repository follows the `main` branch.
- `confirm` always gives false and `prompt` always gives null.
- Your package has to pass on `.Fs` and `.Scheduler`, which only the `http` package of Blood asks for.
