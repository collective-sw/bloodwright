# Page

One tab. A `Page` is a plain value: you can clone it, and dropping it does not close the tab. [`Context.new_page`](context.md#new_page) opens one.

This page covers what a page does as a whole. Related calls have their own pages:

- Finding elements: [Locator](locator.md)
- Requests, routes and WebSockets: [Network](network.md)
- The console, dialogs, pop ups and workers: [Events](events.md)
- Checks and screenshots compared with a baseline: [Assertions](assertions.md)

## Navigation

### goto

`Page.goto(url: str)`

Opens `url` and waits for its `load` event, for up to 30 seconds. A relative URL starts from `ContextOptions.base_url`.

```blood
page.goto("https://example.com/")?
```

### goto_with

`Page.goto_with(url: str, options: NavigationOptions) -> Option<Response>`

Opens `url` with a choice of how long to wait, and returns the server's answer after all redirects. `None` when no server was asked, as for `file:` and `data:` URLs.

```blood
let answer = page.goto_with("https://example.com/", bloodwright.NavigationOptions { until: .DomContentLoaded })?
```

### goto_response

`Page.goto_response(url: str) -> Option<Response>`

Opens `url` as `goto` does and returns the server's answer. `None` when no server was asked.

```blood
if page.goto_response("https://example.com/")? is .Some(answer) {
    bloodwright.expect_equal("the status", answer.status, 200)?
}
```

### goto_status

`Page.goto_status(url: str) -> u64`

Opens `url` as `goto` does and returns the HTTP status, or 0 when no server was asked.

```blood
let status = page.goto_status("https://example.com/missing")?
```

### reload

`Page.reload()`

Loads the page again and waits for `load`.

```blood
page.reload()?
```

### reload_with

`Page.reload_with(options: NavigationOptions) -> Option<Response>`

Reloads with a choice of how long to wait, and returns the server's answer.

```blood
let answer = page.reload_with(bloodwright.NavigationOptions { until: .NetworkIdle })?
```

### go_back, go_forward

- `Page.go_back()`
- `Page.go_forward()`

Goes one step through the history and waits until it is there. Fails with `Error.Protocol` when there is no such step.

```blood
page.go_back()?
page.go_forward()?
```

### go_back_with, go_forward_with

- `Page.go_back_with(options: NavigationOptions) -> Option<Response>`
- `Page.go_forward_with(options: NavigationOptions) -> Option<Response>`

The same with a choice of how long to wait. Returns the server's answer, or `None` for a step inside one document.

```blood
let answer = page.go_back_with(bloodwright.NavigationOptions { until: .Commit })?
let next = page.go_forward_with(bloodwright.NavigationOptions { timeout_ms: .Some(5_000) })?
```

### set_content

`Page.set_content(html: str)`

Replaces the document with `html` and waits for `load`. The page keeps its URL and its global variables, so go to `about:blank` first when you need a clean start.

```blood
page.set_content("<h1>Hello</h1>")?
```

### set_content_with

`Page.set_content_with(html: str, until: WaitUntil)`

Replaces the document and waits until it has come as far as `until` says.

```blood
page.set_content_with("<h1>Hello</h1>", .DomContentLoaded)?
```

### url, title, content

- `Page.url() -> str`
- `Page.title() -> str`
- `Page.content() -> str`

Reads the address, the title, or the HTML of the page as it is now.

```blood
let address = page.url()?
let title = page.title()?
let html = page.content()?
```

### NavigationOptions

How a navigation waits.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `until` | `WaitUntil` | `.Load` | What to wait for. |
| `referer` | `Option<str>` | `.None` | The `Referer` header of the request. Only for `goto_with`. `None`: that of the page. |
| `timeout_ms` | `Option<u64>` | `.None` | `None`: the time that `Page.with_navigation_timeout` sets. |

```blood
page.goto_with("https://example.com/", bloodwright.NavigationOptions { until: .Commit, referer: .Some("https://search.test/") })?
```

### WaitUntil

How far a navigation must have come before its call returns.

| Variant | Meaning |
|---|---|
| `Commit` | The new document has begun to arrive. |
| `DomContentLoaded` | It is there in full. Images and other late parts may be missing. |
| `Load` | So are its images and other parts. |
| `NetworkIdle` | And no request is running, and none was for 500 ms. |

```blood
page.set_content_with("<p>Hi</p>", bloodwright.WaitUntil.Load)?
```

## Waiting

A wait returns as soon as its condition holds. To wait for an element, use a [locator](locator.md#wait).

### wait_for_url

`Page.wait_for_url(part: str)`

Waits until the URL contains `part` and the document is parsed.

```blood
page.wait_for_url("/dashboard")?
```

### wait_for_url_glob

`Page.wait_for_url_glob(glob: str, options: UrlOptions?)`

Waits until the whole URL fits a [glob](README.md#patterns) and the document has loaded.

```blood
page.wait_for_url_glob("**/orders/*", until: .DomContentLoaded)?
```

### wait_for_url_matching

`Page.wait_for_url_matching(pattern: str)`

Waits until a part of the URL matches a [regular expression](README.md#patterns).

```blood
page.wait_for_url_matching("/orders/[0-9]+$")?
```

### wait_for_url_where

`Page.wait_for_url_where(options: UrlOptions?, fits: str -> bool fails E)`

Waits until the URL fits a closure and the document has loaded.

```blood
page.wait_for_url_where() { url => url.ends_with("/done") }?
```

### wait_for_title_matching

`Page.wait_for_title_matching(pattern: str)`

Waits until a part of the title matches a regular expression.

```blood
page.wait_for_title_matching("(?i)^inbox")?
```

### wait_for_load_state

`Page.wait_for_load_state(state: LoadState)`

Waits until the page has come this far. Returns at once if it already has.

```blood
page.wait_for_load_state(.NetworkIdle)?
```

### wait_for_function

`Page.wait_for_function(js: str)`

Waits until a JavaScript expression is truthy. A promise is awaited.

```blood
page.wait_for_function("window.appReady === true")?
```

### wait_for_function_with

`Page.wait_for_function_with(js: str, options: FunctionOptions)`

The same, with a choice of how often to look and for how long.

```blood
page.wait_for_function_with("window.items.length > 3", bloodwright.FunctionOptions { polling: .EveryMs(200) })?
```

### wait_ms

`Page.wait_ms(ms: u64)`

Waits this long and does nothing else. Use it only to check that something does *not* happen.

```blood
page.wait_ms(200)?
```

### with_timeout

`Page.with_timeout(ms: u64) -> Page`

Gives the same page with another time for actions and waits. The default is 5000 ms.

```blood
let slow = page.clone().with_timeout(20_000)
```

### with_navigation_timeout

`Page.with_navigation_timeout(ms: u64) -> Page`

Gives the same page with another time for navigations. The default is 30000 ms.

```blood
let slow = page.clone().with_navigation_timeout(60_000)
```

### set_default_timeout, set_default_navigation_timeout

- `Page.set_default_timeout(ms: u64)`
- `Page.set_default_navigation_timeout(ms: u64)`

Sets those times for every handle on the page, also for the ones you already have. 0 means no limit.

```blood
page.set_default_timeout(10_000)
page.set_default_navigation_timeout(60_000)
```

### LoadState

What `wait_for_load_state` waits for.

| Variant | Meaning |
|---|---|
| `DomContentLoaded` | The document is there in full. Images and other late parts may be missing. |
| `Load` | So are its images and other parts: the `load` event has fired. |
| `NetworkIdle` | No request is running, and none was for 500 ms. |

```blood
page.wait_for_load_state(bloodwright.LoadState.DomContentLoaded)?
```

### UrlOptions

How `wait_for_url_glob` and `wait_for_url_where` wait.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `until` | `WaitUntil` | `.Load` | How far the document must have come. `.Commit` does not look at that. |
| `timeout_ms` | `Option<u64>` | `.None` | `None`: the time that `Page.with_navigation_timeout` sets. |

```blood
page.wait_for_url_glob("**/done", bloodwright.UrlOptions { until: .Commit, timeout_ms: .Some(2_000) })?
```

### FunctionOptions

How `wait_for_function_with` waits.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `polling` | `Polling` | `.EveryFrame` | When to look again. |
| `timeout_ms` | `Option<u64>` | `.None` | `None`: the time of the page. |

```blood
page.wait_for_function_with("window.done", bloodwright.FunctionOptions { timeout_ms: .Some(2_000) })?
```

### Polling

How often `wait_for_function_with` looks.

| Variant | Meaning |
|---|---|
| `EveryFrame` | Each time that the page draws. It looks in the page, so no moment is missed. |
| `EveryMs(u64)` | After this many milliseconds. |

```blood
page.wait_for_function_with("window.done", bloodwright.FunctionOptions { polling: .EveryFrame })?
```

## JavaScript

### eval

`Page.eval<T>(expression: str) -> T`

Runs a JavaScript expression, awaits a promise, and decodes the value into any type with `@derive(std.Json)`. `undefined` and `null` decode as `None`. Write an object as `({ a: 1 })`.

```blood
let width = page.eval<u64>("window.innerWidth")?
let user = page.eval<Option<str>>("localStorage.getItem('user')")?
```

### run

`Page.run(script: str)`

Runs JavaScript statements and ignores the value.

```blood
page.run("localStorage.setItem('user', 'ada')")?
```

### eval_handle

`Page.eval_handle(expression: str) -> JsHandle`

Runs an expression and keeps its value in the page, as a [`JsHandle`](handles.md#jshandle).

```blood
let settings = page.eval_handle("window.settings")?
```

### eval_on

`Page.eval_on<T>(selector: str, js: str, options: StrictOptions?) -> T`

Runs an expression about the first element that a selector finds now, which is `el` in it. Does not wait.

```blood
let name = page.eval_on<str>("#name", "el.value")?
```

### eval_on_all

`Page.eval_on_all<T>(selector: str, js: str) -> T`

Runs an expression about all elements that a selector finds now, which are the array `els`.

```blood
let count = page.eval_on_all<u64>("li", "els.length")?
```

### add_init_script

`Page.add_init_script(script: str)`

Runs a script before any script of the page, in every document it opens from now on, frames too.

```blood
page.add_init_script("window.isTest = true")?
```

### add_init_script_file

`Page.add_init_script_file(path: str)` needs `std.sys.Fs`

The same with the JavaScript of a file.

```blood
page.add_init_script_file("e2e/mocks.js")?
```

### add_script_tag, insert_script_tag

- `Page.add_script_tag(tag: ScriptTag)`
- `Page.insert_script_tag(tag: ScriptTag) -> JsHandle`

Adds a `<script>` and waits until it has run. `insert_script_tag` also returns the element.

```blood
page.add_script_tag(.Content("window.answer = 42"))?
let script = page.insert_script_tag(.Url("https://cdn.test/lib.js"))?
```

### add_script_file

`Page.add_script_file(path: str, module: bool = false) -> JsHandle` needs `std.sys.Fs`

Runs the JavaScript of a file in the page and returns its `<script>`.

```blood
let script = page.add_script_file("e2e/helpers.js")?
```

### add_style_tag, insert_style_tag

- `Page.add_style_tag(tag: StyleTag)`
- `Page.insert_style_tag(tag: StyleTag) -> JsHandle`

Adds a style sheet and waits until it applies. `insert_style_tag` also returns the element.

```blood
page.add_style_tag(.Content("* { transition: none !important }"))?
let style = page.insert_style_tag(.Url("https://cdn.test/print.css"))?
```

### add_style_file

`Page.add_style_file(path: str) -> JsHandle` needs `std.sys.Fs`

Adds the CSS of a file and returns its `<style>`.

```blood
let style = page.add_style_file("e2e/plain.css")?
```

### request_gc

`Page.request_gc()`

Asks the page to give back the memory of objects that nothing uses.

```blood
page.request_gc()?
```

### ScriptTag

Where a script to add comes from.

| Variant | Meaning |
|---|---|
| `Url(str)` | The address of a file. |
| `Content(str)` | The code itself. |
| `ModuleUrl(str)` | As `Url` and `Content`, as a module. |
| `ModuleContent(str)` | The code of a JavaScript module. |

```blood
page.add_script_tag(bloodwright.ScriptTag.ModuleUrl("https://cdn.test/lib.mjs"))?
```

### StyleTag

Where a style sheet to add comes from.

One of `Url(str)`, `Content(str)`.

```blood
page.add_style_tag(bloodwright.StyleTag.Url("https://cdn.test/print.css"))?
```

## Keyboard

These calls work on whatever has the focus. To type into a certain element, prefer [`Locator.fill`](locator.md#fill) and [`Locator.press`](locator.md#press).

### press

`Page.press(key: str, delay_ms: u64 = 0)`

Presses one key, or several together. See [key names](README.md#key-names).

```blood
page.press("Enter")?
page.press("Control+Shift+K")?
```

### type_text

`Page.type_text(text: str, delay_ms: u64 = 0)`

Types a text key by key, with an optional pause after each character.

```blood
page.type_text("hello", 50)?
```

### insert_text

`Page.insert_text(text: str)`

Puts a text in at once, as when it is pasted. The page sees one `input` event and no keys.

```blood
page.insert_text("pasted text")?
```

### key_down, key_up

- `Page.key_down(key: str)`
- `Page.key_up(key: str)`

Holds a key and lets it go. A held modifier counts for every key and mouse event in between.

```blood
page.key_down("Shift")?
page.by_text("Row 5").click()?
page.key_up("Shift")?
```

## Mouse and touch

Coordinates are CSS pixels from the top left of the visible part of the page. Prefer [`Locator.click`](locator.md#click), which waits for its element.

### mouse_move, mouse_move_steps

- `Page.mouse_move(x: f64, y: f64)`
- `Page.mouse_move_steps(x: f64, y: f64, steps: u64)`

Moves the mouse to a place, at once or in equal steps.

```blood
page.mouse_move(100.0, 200.0)?
page.mouse_move_steps(300.0, 200.0, 10)?
```

### mouse_down, mouse_up

- `Page.mouse_down(options: MouseOptions?)`
- `Page.mouse_up(options: MouseOptions?)`

Presses and releases a button where the mouse is.

```blood
page.mouse_down()?
page.mouse_up()?
```

### mouse_click, mouse_dblclick

- `Page.mouse_click(x: f64, y: f64, options: MouseOptions?)`
- `Page.mouse_dblclick(x: f64, y: f64, options: MouseOptions?)`

Clicks at a place, whatever is there.

```blood
page.mouse_click(100.0, 200.0, button: .Right)?
page.mouse_dblclick(100.0, 200.0)?
```

### mouse_wheel

`Page.mouse_wheel(dx: f64, dy: f64)`

Turns the wheel: to the right by `dx` and down by `dy`. The page scrolls a moment after this returns.

```blood
page.mouse_wheel(0.0, 400.0)?
```

### set_touch

`Page.set_touch(on: bool)`

Gives the page a touch screen, or takes it away. Call it before `goto`.

```blood
page.set_touch(true)?
```

### touch_tap

`Page.touch_tap(x: f64, y: f64)`

Taps at a place. The page must have a touch screen.

```blood
page.touch_tap(100.0, 200.0)?
```

### MouseOptions

Which button, how often and how long.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `button` | `MouseButton` | `.Left` | Which mouse button. |
| `click_count` | `u64` | `1` | How many clicks `mouse_click` makes. For `mouse_down` and `mouse_up`: which click of a row it is, as in `detail` of the event. The second one makes a `dblclick`. |
| `delay_ms` | `u64` | `0` | How long `mouse_click` keeps the button down. |

```blood
page.mouse_click(10.0, 10.0, bloodwright.MouseOptions { click_count: 3 })?
```

### MouseButton

A button of the mouse.

One of `Left`, `Right`, `Middle`.

```blood
page.mouse_down(button: bloodwright.MouseButton.Middle)?
```

## Window, media and tab

### set_viewport, viewport

- `Page.set_viewport(width: u64, height: u64)`
- `Page.viewport() -> Viewport`

Sets or reads the size of the visible part of the page.

```blood
page.set_viewport(1280, 720)?
let width = page.viewport()?.width
```

### emulate_media

`Page.emulate_media(media: Media)`

Tells the page about the wishes of its reader, such as dark colors or reduced motion. `Media {}` takes them back.

```blood
page.emulate_media(bloodwright.Media { color_scheme: .Some(.Dark), reduced_motion: .Some(true) })?
```

### Page.id

`Page.id() -> str`

Chrome's id of the page. Two values are of the same page when their ids are equal.

```blood
let same = page.id() == context.pages()?[0].id()
```

### bring_to_front

`Page.bring_to_front()`

Makes this the page in front, as a click on its tab does.

```blood
page.bring_to_front()?
```

### context

`Page.context() -> Context`

The context that the page is in.

```blood
let cookies = page.context().cookies()?
```

### opener

`Page.opener() -> Option<Page>`

The page that opened this one, or `None`.

```blood
if page.opener()? is .Some(parent) { parent.bring_to_front()? }
```

### close

`Page.close()`

Closes the page.

```blood
page.close()?
```

### is_closed

`Page.is_closed() -> bool`

Whether the page is closed, by the test or by itself.

```blood
let gone = page.is_closed()?
```

### condition

`Page.condition() -> PageCondition`

Asks the page for an answer, and waits for it as long as for an action. After `Hangs` no call waits long for the page, until you ask again and it answers. So one page that hangs does not hold up the work with the others.

```blood
if page.condition()? is .Crashed { page.clone().close()? }
```

### PageCondition

- `Ready`: the page answers, or an open dialog holds it.
- `Hangs`: it has not answered in time. A script does not end, or takes long.
- `Crashed`
- `Closed`

```blood
let gone = page.condition()? == bloodwright.PageCondition.Closed
```

### wait_for_close

`Page.wait_for_close()`

Waits until the page is closed.

```blood
page.by_role("button").named("Close window").click()?
page.wait_for_close()?
```

### Media

What the page is told about its reader. `None` leaves what the machine says.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `reduced_motion` | `Option<bool>` | `.None` | `prefers-reduced-motion`: `reduce` for `true`, `no-preference` for `false`. |
| `color_scheme` | `Option<ColorScheme>` | `.None` | `prefers-color-scheme`. |
| `media_type` | `Option<MediaType>` | `.None` | Which `@media` rules hold: those for a screen or those for paper. |
| `forced_colors` | `Option<bool>` | `.None` | `forced-colors`: `active` for `true`, `none` for `false`. |
| `more_contrast` | `Option<bool>` | `.None` | `prefers-contrast`: `more` for `true`, `no-preference` for `false`. Playwright has no other values. |

```blood
page.emulate_media(bloodwright.Media { media_type: .Some(.Print) })?
```

### ColorScheme

The value of `prefers-color-scheme`.

One of `Light`, `Dark`.

```blood
page.emulate_media(bloodwright.Media { color_scheme: .Some(bloodwright.ColorScheme.Light) })?
```

### MediaType

Which `@media` rules hold.

One of `Screen`, `Print`.

```blood
page.emulate_media(bloodwright.Media { media_type: .Some(bloodwright.MediaType.Screen) })?
```

## Screenshots and PDF

To compare a screenshot with a stored one, see [snapshots](assertions.md#snapshots).

### screenshot

`Page.screenshot(options: ShotOptions?) -> Png`

Takes a PNG of the visible part of the page, or of what the options say.

```blood
page.screenshot(full_page: true)?.save("page.png")?
```

### screenshot_full

`Page.screenshot_full() -> Png`

Takes a PNG of the whole page.

```blood
page.screenshot_full()?.save("page.png")?
```

### screenshot_jpeg

`Page.screenshot_jpeg(quality: u64 = JPEG_QUALITY, options: ShotOptions?) -> Jpeg`

Takes a JPEG with a quality from 0 to 100.

```blood
page.screenshot_jpeg(80)?.save("page.jpg")?
```

### pdf

`Page.pdf() -> Pdf`

Prints the page on Letter paper without margins. Needs a headless browser.

```blood
std.sys.Fs.write("page.pdf", page.pdf()?.bytes)?
```

### pdf_with

`Page.pdf_with(options: PdfOptions) -> Pdf`

Prints the page with options for the paper, margins, header and footer.

```blood
let pdf = page.pdf_with(bloodwright.PdfOptions { paper: .A4, background: true })?
```

### Png.save, Jpeg.save

- `Png.save(path: str)` needs `std.sys.Fs`
- `Jpeg.save(path: str)` needs `std.sys.Fs`

Writes the image to a file, and makes the folders above it.

```blood
page.screenshot()?.save("shots/home.png")?
page.screenshot_jpeg()?.save("shots/home.jpg")?
```

### Png.decode

`Png.decode() -> Image`

Reads the pixels of a PNG, as an [`Image`](assertions.md#images).

```blood
let image = page.screenshot()?.decode()?
```

### Png

A PNG image.

| Field | Type |
|---|---|
| `bytes` | `Vec<u8>` |

```blood
let size = page.screenshot()?.bytes.len()
```

### Jpeg

A JPEG image.

| Field | Type |
|---|---|
| `bytes` | `Vec<u8>` |

```blood
let size = page.screenshot_jpeg()?.bytes.len()
```

### Pdf

A printed page.

| Field | Type |
|---|---|
| `bytes` | `Vec<u8>` |

```blood
let size = page.pdf()?.bytes.len()
```

### ShotOptions

How a screenshot is taken.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `hold_still` | `bool` | `false` | Stop animations and hide the text cursor, as `expect_screenshot` does. Both of the next two. |
| `mask` | `Vec<Locator>` | `[]` | Covers every match of these with a plain box, for what is different each time. |
| `stop_motion` | `bool` | `false` | Finite animations and transitions jump to their end, and endless ones back to how the page looks without them. Those go on afterwards. |
| `hide_caret` | `bool` | `false` | Hide the blinking text cursor. |
| `mask_color` | `str` | `"#ff00ff"` | The color of the boxes of `mask`, as CSS writes it. |
| `style` | `str` | `""` | CSS that holds only for the picture, in frames and open shadow trees too. |
| `omit_background` | `bool` | `false` | Leave out the white background that a page without one of its own gets. |
| `scale` | `ShotScale` | `.Device` | The pixels of the picture: those of the screen, or one for each CSS pixel. |
| `clip` | `Option<Rect>` | `.None` | Only this part, for a picture of a page. It counts from the top left corner of what the picture would show without it, and what is outside of that is cut off. |
| `full_page` | `bool` | `false` | All of the page, as far as it can be scrolled, for a picture of a page. |

```blood
page.screenshot(bloodwright.ShotOptions { full_page: true, hold_still: true, mask: [page.locator(".clock")] })?
```

### ShotScale

The pixels that a screenshot has.

| Variant | Meaning |
|---|---|
| `Device` | Those of the screen: with a `device_scale_factor` of 2, two for each CSS pixel. |
| `Css` | One for each CSS pixel. |

```blood
page.screenshot(scale: bloodwright.ShotScale.Css)?
```

### PdfOptions

How a page is printed.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `paper` | `Paper` | `.Letter` | The size of the paper. |
| `landscape` | `bool` | `false` | Print across the long side. |
| `margins` | `Margins` | `Margins {}` | The margins, in inches. |
| `scale` | `f64` | `1.0` | From 0.1 to 2. |
| `background` | `bool` | `false` | Colors and pictures behind the text. |
| `pages` | `str` | `""` | Such as "1-5, 8". Empty: all pages. |
| `header` | `Option<str>` | `.None` | HTML for the top of every page. Elements of the classes `date`, `title`, `url`, `pageNumber` and `totalPages` are filled in. It needs a margin to be seen, and a font size of its own. |
| `footer` | `Option<str>` | `.None` | As `header`, for the bottom. |
| `prefer_page_size` | `bool` | `false` | Whether a size that the page asks for in `@page` counts more than `paper`. |
| `outline` | `bool` | `false` | Whether the headings become an outline. |
| `tagged` | `bool` | `false` | Whether the structure of the page goes along, for screen readers. |

```blood
page.pdf_with(bloodwright.PdfOptions { landscape: true, pages: "1-3" })?
```

### Paper

A sheet of paper.

One of `Letter`, `Legal`, `Tabloid`, `Ledger`, `A0`, `A1`, `A2`, `A3`, `A4`, `A5`, `A6`, `Inches { width: f64, height: f64 }`.

```blood
page.pdf_with(bloodwright.PdfOptions { paper: bloodwright.Paper.Inches { width: 4.0, height: 6.0 } })?
```

### Margins

The margins of a printed page, in inches.

| Field | Type | Default |
|---|---|---|
| `top` | `f64` | `0.0` |
| `right` | `f64` | `0.0` |
| `bottom` | `f64` | `0.0` |
| `left` | `f64` | `0.0` |

```blood
page.pdf_with(bloodwright.PdfOptions { margins: bloodwright.Margins { top: 0.5, bottom: 0.5 } })?
```

## Files

The page of a context with `accept_downloads: true` can download files. To choose files in an `<input type="file">`, use [`Locator.set_input_files`](locator.md#set_input_files).

### wait_for_download

`Page.wait_for_download() -> Download`

Waits for the next file that the page downloads, until all of it is there. Call it after the action that starts it.

```blood
page.by_role("link").named("Export").click()?
let file = page.wait_for_download()?
file.save_as("exports/${file.suggested_name}")?
```

### wait_for_download_start

`Page.wait_for_download_start() -> Downloading`

Waits for the next download to begin, however long the rest takes.

```blood
let coming = page.wait_for_download_start()?
let file = coming.finish()?
```

### take_download_start

`Page.take_download_start() -> Option<Downloading>`

As `wait_for_download_start`, without the wait. `None` when no other download has begun.

```blood
if page.take_download_start()? is .Some(coming) { coming.cancel()? }
```

### wait_for_download_where

`Page.wait_for_download_where(fits: Download -> bool fails E) -> Download`

Waits for the next finished download that fits a closure.

```blood
let file = page.wait_for_download_where() { d => d.suggested_name.ends_with(".csv") }?
```

### Download.save_as

`Download.save_as(path: str)` needs `std.sys.Fs`

Copies the file to a path, and makes the folders it needs.

```blood
page.wait_for_download()?.save_as("exports/list.csv")?
```

### Download.read, Download.read_part

- `Download.read() -> Vec<u8>` needs `std.sys.Fs`
- `Download.read_part(at: u64, count: u64) -> Vec<u8>` needs `std.sys.Fs`

Reads the whole file, or at most `count` bytes from the byte `at` on.

```blood
let file = page.wait_for_download()?
let all = file.read()?
let start = file.read_part(0, 100)?
```

### Download.page

`Download.page() -> Page`

The page that the file came from.

```blood
let from = page.wait_for_download()?.page()?
```

### Download.delete

`Download.delete()` needs `std.sys.Fs`

Deletes the file before the browser does. Copies stay.

```blood
page.wait_for_download()?.delete()?
```

### Downloading.finish

`Downloading.finish() -> Download`

Waits until all of the file is there. Fails when the download was broken off.

```blood
let file = page.wait_for_download_start()?.finish()?
```

### Downloading.is_over

`Downloading.is_over() -> bool`

Whether `finish` and `failure` have an answer at once.

```blood
let over = page.wait_for_download_start()?.is_over()
```

### Downloading.failure

`Downloading.failure() -> Option<str>`

Waits until the download is over. `None` when it went well.

```blood
let why = page.wait_for_download_start()?.failure()?
```

### Downloading.cancel

`Downloading.cancel()`

Breaks the download off.

```blood
page.wait_for_download_start()?.cancel()?
```

### Downloading.page

`Downloading.page() -> Page`

The page that downloads the file.

```blood
let from = page.wait_for_download_start()?.page()
```

### catch_file_choosers, ignore_file_choosers

- `Page.catch_file_choosers()`
- `Page.ignore_file_choosers()`

Gives the page's requests for files to the test, or stops doing so. Call it before the action that opens the dialog.

```blood
page.catch_file_choosers()?
page.by_text("Upload").click()?
page.wait_for_file_chooser()?.set_files(["photo.jpg"])?
page.ignore_file_choosers()?
```

### wait_for_file_chooser

`Page.wait_for_file_chooser() -> FileChooser`

Waits until the page asks for files. Needs `catch_file_choosers` first.

```blood
let chooser = page.wait_for_file_chooser()?
```

### FileChooser.set_files

`FileChooser.set_files(paths: Vec<str>)` needs `std.sys.Fs`

Chooses these files, or one folder.

```blood
page.wait_for_file_chooser()?.set_files(["a.txt", "b.txt"])?
```

### FileChooser.set_file_data

`FileChooser.set_file_data(files: Vec<FileData>)`

Chooses files that are not on the disk.

```blood
page.wait_for_file_chooser()?.set_file_data([bloodwright.FileData { name: "a.txt", bytes: std.bytes.of_str("hello") }])?
```

### FileChooser.is_multiple

`FileChooser.is_multiple() -> bool`

Whether the page takes several files.

```blood
let many = page.wait_for_file_chooser()?.is_multiple()
```

### FileChooser.element, FileChooser.page

- `FileChooser.element() -> JsHandle`
- `FileChooser.page() -> Page`

The `<input type="file">` and the page that asks.

```blood
let chooser = page.wait_for_file_chooser()?
let input = chooser.element()?
let from = chooser.page()
```

### Download

A file that a page has downloaded.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `suggested_name` | `str` | required | The name that the page or the server gave it. It is their text: do not use it as a path. |
| `path` | `str` | required | Where the file is, under a name that Chrome made up. It is deleted with the browser's profile when the browser is closed. |
| `url` | `str` | `""` | Where it came from. Empty when Chrome does not say. |
| `from` | `Option<Page>` | `.None` | Leave it out of a `Download` of your own. |

```blood
let name = page.wait_for_download()?.suggested_name.clone()
```

### Downloading

A download that has begun.

| Field | Type | Meaning |
|---|---|---|
| `suggested_name` | `str` | |
| `url` | `str` | The address. |

```blood
let url = page.wait_for_download_start()?.url.clone()
```

### FileChooser

A page has asked for files, and waits for them.

```blood
let chooser: bloodwright.FileChooser = page.wait_for_file_chooser()?
```

### FileData

A file that exists only in the test.

| Field | Type | Default |
|---|---|---|
| `name` | `str` | required |
| `mime_type` | `str` | `"application/octet-stream"` |
| `bytes` | `Vec<u8>` | required |

```blood
let file = bloodwright.FileData { name: "a.csv", mime_type: "text/csv", bytes: std.bytes.of_str("a,b") }
```

## Overlays

### add_locator_handler

`Page.add_locator_handler(overlay: Locator, action: OverlayAction, options: HandlerOptions?)`

Does an action whenever `overlay` is visible and a locator is about to act, for things that show up at any time, such as a cookie banner.

```blood
page.add_locator_handler(page.by_text("We use cookies"), .Click(page.by_role("button").named("Accept")))?
```

### remove_locator_handler

`Page.remove_locator_handler(overlay: Locator)`

Ends the handlers of a locator that was made by the same calls.

```blood
page.remove_locator_handler(page.by_text("We use cookies"))
```

### OverlayAction

What a handler does about an overlay.

| Variant | Meaning |
|---|---|
| `Click(Locator)` | Click this element, which can be the overlay itself. |
| `Press(str)` | Press a key, as `Page.press`. |
| `Run(str)` | Run JavaScript in the page, as `Page.run`. |

```blood
page.add_locator_handler(page.locator("#promo"), bloodwright.OverlayAction.Press("Escape"))?
```

### HandlerOptions

How often a handler runs and what it waits for.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `no_wait_after` | `bool` | `false` | Go on when the action is done, and do not wait until the overlay is hidden. |
| `times` | `Option<u64>` | `.None` | How many times the handler may run. Without it, any number of times. |

```blood
page.add_locator_handler(page.locator("#promo"), .Press("Escape"), times: .Some(1))?
```

## Selector shortcuts

Each of these is the [`Locator`](locator.md) call of the same name on `page.locator(selector)`. With several matches it takes the first one, unless you pass `strict: true`. A locator is the better choice for tests.

| Call | What it does | Example |
|---|---|---|
| `Page.click(selector: str, options: ClickOptions?)` | Clicks the element | `page.click("#save")?` |
| `Page.dblclick(selector: str, options: ClickOptions?)` | Clicks it twice | `page.dblclick(".cell")?` |
| `Page.tap(selector: str, options: TapOptions?)` | Taps it with a finger | `page.tap("#menu")?` |
| `Page.hover(selector: str, options: HoverOptions?)` | Moves the mouse over it | `page.hover("#menu")?` |
| `Page.fill(selector: str, text: str, options: ForceOptions?)` | Replaces the text of a field | `page.fill("#name", "Ada")?` |
| `Page.clear(selector: str, options: ForceOptions?)` | Empties a field | `page.clear("#name")?` |
| `Page.press_on(selector: str, key: str, options: PressOptions?)` | Focuses it and presses a key | `page.press_on("#name", "Enter")?` |
| `Page.focus(selector: str, options: StrictOptions?)` | Gives it the focus | `page.focus("#name")?` |
| `Page.check(selector: str, options: CheckOptions?)` | Checks a checkbox or radio button | `page.check("#terms")?` |
| `Page.uncheck(selector: str, options: CheckOptions?)` | Unchecks a checkbox | `page.uncheck("#news")?` |
| `Page.set_checked(selector: str, checked: bool, options: CheckOptions?)` | Checks or unchecks it | `page.set_checked("#news", false)?` |
| `Page.select_option(selector: str, value: str, options: ForceOptions?)` | Picks an option by value or label | `page.select_option("#size", "large")?` |
| `Page.select_options(selector: str, choices: Vec<OptionChoice>, options: ForceOptions?) -> Vec<str>` | Picks several options and returns their values | `page.select_options("#colors", [.Value("red"), .Index(2)])?` |
| `Page.set_input_files(selector: str, paths: Vec<str>, options: StrictOptions?)` | Chooses files in a file input | `page.set_input_files("#photo", ["photo.jpg"])?` |
| `Page.drag_and_drop(source: str, target: str, options: DragOptions?)` | Drags one element onto another | `page.drag_and_drop("#card", "#done")?` |
| `Page.dispatch_event(selector: str, kind: str, init: str = "{}", options: StrictOptions?)` | Sends it an event made by a script | `page.dispatch_event("#save", "click")?` |
| `Page.text(selector: str, options: StrictOptions?) -> str` | Reads the text a person sees | `let text = page.text("h1", strict: true)?` |
| `Page.text_content(selector: str, options: StrictOptions?) -> str` | Reads all text in the document | `let text = page.text_content("h1")?` |
| `Page.inner_html(selector: str, options: StrictOptions?) -> str` | Reads the HTML inside | `let html = page.inner_html("#list")?` |
| `Page.attr(selector: str, name: str, options: StrictOptions?) -> Option<str>` | Reads an attribute | `let link = page.attr("a.next", "href")?` |
| `Page.value(selector: str, options: StrictOptions?) -> str` | Reads the value of a field | `let name = page.value("#name")?` |
| `Page.count(selector: str) -> u64` | Counts the matches | `let rows = page.count("tr")?` |
| `Page.is_visible(selector: str, options: StrictOptions?) -> bool` | Whether it is visible now | `let shown = page.is_visible("#menu")?` |
| `Page.is_hidden(selector: str, options: StrictOptions?) -> bool` | Whether it is hidden or missing | `let hidden = page.is_hidden("#menu")?` |
| `Page.is_enabled(selector: str, options: StrictOptions?) -> bool` | Whether it is enabled | `let on = page.is_enabled("#save")?` |
| `Page.is_disabled(selector: str, options: StrictOptions?) -> bool` | Whether it is disabled | `let off = page.is_disabled("#save")?` |
| `Page.is_editable(selector: str, options: StrictOptions?) -> bool` | Whether it can be edited | `let open = page.is_editable("#name")?` |
| `Page.is_checked(selector: str, options: StrictOptions?) -> bool` | Whether it is checked | `let yes = page.is_checked("#terms")?` |

### StrictOptions

For the shortcuts that have no other option.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `strict` | `bool` | `false` | Several matches are an error. Without it, the first one is taken. |

```blood
page.text("h1", bloodwright.StrictOptions { strict: true })?
```
