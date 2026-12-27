# Frame

The document of a page or of an `<iframe>` in it. A `Frame` is a plain value that stays good over navigations of the frame. After the frame is taken out of the page, its calls fail.

To act inside an iframe, [`Page.frame_locator`](locator.md#frame_locator) is usually simpler. Use a `Frame` to navigate one, run JavaScript in it, or walk the tree of frames.

## Get a frame

### Page.main_frame

`Page.main_frame() -> Frame`

The frame that shows the page itself.

```blood
let top = page.main_frame()
```

### Page.frames

`Page.frames() -> Vec<Frame>`

All frames of the page, the main frame first.

```blood
for f in page.frames()? { std.sys.Stdio.write_out("${f.url()?}\n")? }
```

### Page.frame

`Page.frame(name: str) -> Option<Frame>`

The first frame with this `name` attribute, or `None`.

```blood
if page.frame("payment")? is .Some(f) { f.by_role("button").click()? }
```

### Page.frame_by_url

`Page.frame_by_url(pattern: str) -> Option<Frame>`

The first frame whose URL fits a [glob](README.md#patterns), or `None`.

```blood
let pay = page.frame_by_url("**/pay/**")?
```

## The frame itself

### name, url, title, content

- `Frame.name() -> str`
- `Frame.url() -> str`
- `Frame.title() -> str`
- `Frame.content() -> str`

Reads its name, its address, its title or its HTML.

```blood
let name = frame.name()?
let url = frame.url()?
let title = frame.title()?
let html = frame.content()?
```

### page

`Frame.page() -> Page`

The page that the frame is in.

```blood
frame.page().bring_to_front()?
```

### parent, children

- `Frame.parent() -> Option<Frame>`
- `Frame.children() -> Vec<Frame>`

The frame around this one, and the frames in it.

```blood
let above = frame.parent()?
let inside = frame.children()?
```

### frame_element

`Frame.frame_element() -> ElementHandle`

A handle on the `<iframe>` that shows the frame.

```blood
let iframe = frame.frame_element()?
```

### is_detached

`Frame.is_detached() -> bool`

Whether the frame was taken out of the page.

```blood
let gone = frame.is_detached()?
```

### document

`Frame.document() -> Page`

The document of the frame as a `Page`, for calls that `Frame` does not have. What is about a whole page, such as its size, stays about the page.

```blood
let rows = frame.document().locator("tr").count()?
```

### with_timeout

`Frame.with_timeout(ms: u64) -> Frame`

Gives the same frame with another time to wait.

```blood
let slow = frame.clone().with_timeout(20_000)
```

## Navigate and wait

### goto

`Frame.goto(url: str)`

Sends the frame to `url` and waits for `load`.

```blood
frame.goto("https://example.com/")?
```

### goto_with

`Frame.goto_with(url: str, options: NavigationOptions) -> Option<Response>`

The same with a choice of how long to wait. Returns the server's answer.

```blood
let answer = frame.goto_with("https://example.com/", bloodwright.NavigationOptions { until: .Commit })?
```

### set_content

`Frame.set_content(html: str)`

Replaces the document of the frame and waits until it has loaded.

```blood
frame.set_content("<h1>Hello</h1>")?
```

### wait_for_load_state

`Frame.wait_for_load_state(state: LoadState)`

Waits until the frame has come this far.

```blood
frame.wait_for_load_state(.Load)?
```

### wait_for_url, wait_for_url_glob, wait_for_url_matching, wait_for_url_where

- `Frame.wait_for_url(part: str)`
- `Frame.wait_for_url_glob(glob: str, options: UrlOptions?)`
- `Frame.wait_for_url_matching(pattern: str)`
- `Frame.wait_for_url_where(options: UrlOptions?, fits: str -> bool fails E)`

Waits for its URL, as the calls of [`Page`](page.md#waiting).

```blood
frame.wait_for_url("/done")?
frame.wait_for_url_glob("**/done")?
frame.wait_for_url_matching("done$")?
frame.wait_for_url_where() { url => url.ends_with("/done") }?
```

### wait_for_function, wait_for_function_with

- `Frame.wait_for_function(js: str)`
- `Frame.wait_for_function_with(js: str, options: FunctionOptions)`

Waits until a JavaScript expression in the frame is truthy.

```blood
frame.wait_for_function("window.ready")?
frame.wait_for_function_with("window.ready", bloodwright.FunctionOptions { polling: .EveryMs(100) })?
```

## JavaScript

### eval, run, eval_handle

- `Frame.eval<T>(expression: str) -> T`
- `Frame.run(script: str)`
- `Frame.eval_handle(expression: str) -> JsHandle`

Runs JavaScript in the frame, as [`Page.eval`](page.md#eval) and its kin.

```blood
let count = frame.eval<u64>("document.links.length")?
frame.run("window.scrollTo(0, 0)")?
let settings = frame.eval_handle("window.settings")?
```

### eval_on, eval_on_all

- `Frame.eval_on<T>(selector: str, js: str, options: StrictOptions?) -> T`
- `Frame.eval_on_all<T>(selector: str, js: str) -> T`

Runs an expression about the first element, `el`, or all elements, `els`, that a selector finds.

```blood
let name = frame.eval_on<str>("#name", "el.value")?
let count = frame.eval_on_all<u64>("li", "els.length")?
```

### add_script_tag, add_style_tag

- `Frame.add_script_tag(tag: ScriptTag)`
- `Frame.add_style_tag(tag: StyleTag)`

Adds a script or a style sheet to the frame.

```blood
frame.add_script_tag(.Content("window.answer = 42"))?
frame.add_style_tag(.Content("body { color: black }"))?
```

### query, query_all

- `Frame.query(selector: str, options: StrictOptions?) -> Option<ElementHandle>`
- `Frame.query_all(selector: str) -> Vec<ElementHandle>`

An [`ElementHandle`](handles.md#elementhandle) on the first element, or on each, that a selector finds now.

```blood
let first = frame.query("li")?
let all = frame.query_all("li")?
```

### wait_for_selector

`Frame.wait_for_selector(selector: str, options: WaitSelectorOptions?) -> Option<ElementHandle>`

Waits until what a selector finds is in a state, and returns a handle on it.

```blood
let item = frame.wait_for_selector("li", state: .Attached)?
```

## Find elements

These give a [`Locator`](locator.md) in the frame. They work as the calls of the same name on a page.

| Call | What it does | Example |
|---|---|---|
| `Frame.locator(css: str) -> Locator` | By CSS selector | `frame.locator("#pay").click()?` |
| `Frame.locator_xpath(path: str) -> Locator` | By XPath | `frame.locator_xpath("//button").click()?` |
| `Frame.frame_locator(css: str) -> Locator` | The document of a frame inside | `frame.frame_locator("iframe").by_role("button").click()?` |
| `Frame.by_role(role: str) -> Locator` | By ARIA role | `frame.by_role("button").named("Pay").click()?` |
| `Frame.by_role_or_hidden(role: str) -> Locator` | By role, hidden or not | `let n = frame.by_role_or_hidden("menu").count()?` |
| `Frame.by_test_id(id: str) -> Locator` | By `data-testid` | `frame.by_test_id("pay").click()?` |
| `Frame.by_label(text: str) -> Locator` | By a part of the label | `frame.by_label("card").fill("4242")?` |
| `Frame.by_label_exact(text: str) -> Locator` | By the whole label | `frame.by_label_exact("Card number").fill("4242")?` |
| `Frame.by_label_matching(pattern: str) -> Locator` | By a pattern for the label | `frame.by_label_matching("^Card").fill("4242")?` |
| `Frame.by_text(text: str) -> Locator` | By a part of the text | `frame.by_text("pay").click()?` |
| `Frame.by_text_exact(text: str) -> Locator` | By the whole text | `frame.by_text_exact("Pay now").click()?` |
| `Frame.by_text_matching(pattern: str) -> Locator` | By a pattern for the text | `frame.by_text_matching("^Pay").click()?` |
| `Frame.by_placeholder(text: str) -> Locator` | By a part of the placeholder | `frame.by_placeholder("name").fill("Ada")?` |
| `Frame.by_placeholder_exact(text: str) -> Locator` | By the whole placeholder | `frame.by_placeholder_exact("Your name").fill("Ada")?` |
| `Frame.by_placeholder_matching(pattern: str) -> Locator` | By a pattern for the placeholder | `frame.by_placeholder_matching("name$").fill("Ada")?` |
| `Frame.by_alt_text(text: str) -> Locator` | By a part of the alternative text | `frame.by_alt_text("logo").click()?` |
| `Frame.by_alt_text_exact(text: str) -> Locator` | By the whole alternative text | `frame.by_alt_text_exact("Bank logo").click()?` |
| `Frame.by_alt_text_matching(pattern: str) -> Locator` | By a pattern for the alternative text | `frame.by_alt_text_matching("logo$").click()?` |
| `Frame.by_title(text: str) -> Locator` | By a part of the title | `frame.by_title("help").click()?` |
| `Frame.by_title_exact(text: str) -> Locator` | By the whole title | `frame.by_title_exact("Help me pay").click()?` |
| `Frame.by_title_matching(pattern: str) -> Locator` | By a pattern for the title | `frame.by_title_matching("^Help").click()?` |

## Selector shortcuts

As the [shortcuts of a page](page.md#selector-shortcuts), inside the frame.

| Call | What it does | Example |
|---|---|---|
| `Frame.click(selector: str, options: ClickOptions?)` | Clicks the element | `frame.click("#pay")?` |
| `Frame.dblclick(selector: str, options: ClickOptions?)` | Clicks it twice | `frame.dblclick(".cell")?` |
| `Frame.tap(selector: str, options: TapOptions?)` | Taps it with a finger | `frame.tap("#pay")?` |
| `Frame.hover(selector: str, options: HoverOptions?)` | Moves the mouse over it | `frame.hover("#help")?` |
| `Frame.fill(selector: str, text: str, options: ForceOptions?)` | Replaces the text of a field | `frame.fill("#name", "Ada")?` |
| `Frame.clear(selector: str, options: ForceOptions?)` | Empties a field | `frame.clear("#name")?` |
| `Frame.press_on(selector: str, key: str, options: PressOptions?)` | Focuses it and presses a key | `frame.press_on("#name", "Enter")?` |
| `Frame.focus(selector: str, options: StrictOptions?)` | Gives it the focus | `frame.focus("#name")?` |
| `Frame.check(selector: str, options: CheckOptions?)` | Checks a checkbox or radio button | `frame.check("#terms")?` |
| `Frame.uncheck(selector: str, options: CheckOptions?)` | Unchecks a checkbox | `frame.uncheck("#news")?` |
| `Frame.set_checked(selector: str, checked: bool, options: CheckOptions?)` | Checks or unchecks it | `frame.set_checked("#news", true)?` |
| `Frame.select_option(selector: str, value: str, options: ForceOptions?)` | Picks an option by value or label | `frame.select_option("#size", "large")?` |
| `Frame.select_options(selector: str, choices: Vec<OptionChoice>, options: ForceOptions?) -> Vec<str>` | Picks several options | `frame.select_options("#colors", [.Value("red")])?` |
| `Frame.set_input_files(selector: str, paths: Vec<str>, options: StrictOptions?)` | Chooses files in a file input | `frame.set_input_files("#photo", ["photo.jpg"])?` |
| `Frame.drag_and_drop(source: str, target: str, options: DragOptions?)` | Drags one element onto another | `frame.drag_and_drop("#card", "#done")?` |
| `Frame.dispatch_event(selector: str, kind: str, init: str = "{}", options: StrictOptions?)` | Sends it an event made by a script | `frame.dispatch_event("#pay", "click")?` |
| `Frame.text(selector: str, options: StrictOptions?) -> str` | Reads the text a person sees | `let text = frame.text("h1")?` |
| `Frame.text_content(selector: str, options: StrictOptions?) -> str` | Reads all text in the document | `let text = frame.text_content("h1")?` |
| `Frame.inner_html(selector: str, options: StrictOptions?) -> str` | Reads the HTML inside | `let html = frame.inner_html("#list")?` |
| `Frame.attr(selector: str, name: str, options: StrictOptions?) -> Option<str>` | Reads an attribute | `let link = frame.attr("a", "href")?` |
| `Frame.value(selector: str, options: StrictOptions?) -> str` | Reads the value of a field | `let name = frame.value("#name")?` |
| `Frame.count(selector: str) -> u64` | Counts the matches | `let rows = frame.count("tr")?` |
| `Frame.is_visible(selector: str, options: StrictOptions?) -> bool` | Whether it is visible now | `let shown = frame.is_visible("#pay")?` |
| `Frame.is_hidden(selector: str, options: StrictOptions?) -> bool` | Whether it is hidden or missing | `let hidden = frame.is_hidden("#pay")?` |
| `Frame.is_enabled(selector: str, options: StrictOptions?) -> bool` | Whether it is enabled | `let on = frame.is_enabled("#pay")?` |
| `Frame.is_disabled(selector: str, options: StrictOptions?) -> bool` | Whether it is disabled | `let off = frame.is_disabled("#pay")?` |
| `Frame.is_editable(selector: str, options: StrictOptions?) -> bool` | Whether it can be edited | `let open = frame.is_editable("#name")?` |
| `Frame.is_checked(selector: str, options: StrictOptions?) -> bool` | Whether it is checked | `let yes = frame.is_checked("#terms")?` |

## Types

### Frame

The document of a page or of an `<iframe>`.

```blood
let top: bloodwright.Frame = page.main_frame()
```
