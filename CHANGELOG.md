# Changelog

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
