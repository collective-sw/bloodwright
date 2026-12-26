# Handles

A handle is a value or an element that stays in the page. It is there until you call `dispose` or the page goes to another document.

For most tests a [`Locator`](locator.md) is better, because it finds its element again after the page has redrawn it. Use a handle when you need *this* element or a value that JSON cannot carry.

## JsHandle

[`Page.eval_handle`](page.md#eval_handle) makes one.

### JsHandle.json

`JsHandle.json<T>() -> T`

The value, decoded from JSON.

```blood
let user = page.eval_handle("window.user")?.json<Option<str>>()?
```

### JsHandle.eval

`JsHandle.eval<T>(function: str) -> T`

Calls a JavaScript function with the value, and decodes what it returns.

```blood
let name = page.eval_handle("window.user")?.eval<str>("user => user.name")?
```

### JsHandle.eval_handle

`JsHandle.eval_handle(function: str) -> JsHandle`

Calls a function with the value, and keeps what it returns in the page.

```blood
let address = page.eval_handle("window.user")?.eval_handle("user => user.address")?
```

### JsHandle.property, JsHandle.properties

- `JsHandle.property(name: str) -> JsHandle`
- `JsHandle.properties() -> Vec<(str, JsHandle)>`

One property of the value, or all that can be listed.

```blood
let user = page.eval_handle("window.user")?
let name = user.property("name")?
let count = user.properties()?.len()
```

### JsHandle.is_element, JsHandle.as_element

- `JsHandle.is_element() -> bool`
- `JsHandle.as_element() -> Option<ElementHandle>`

Whether the value is a node of the document, and a handle on that element.

```blood
let active = page.eval_handle("document.activeElement")?
if active.is_element() { let element = active.as_element()? }
```

### JsHandle.dispose

`JsHandle.dispose()`

Lets the page forget the value.

```blood
page.eval_handle("window.user")?.dispose()?
```

### JsHandle

A JavaScript value that lives in the page.

```blood
let user: bloodwright.JsHandle = page.eval_handle("window.user")?
```

## Get an ElementHandle

### Page.query, Page.query_all

- `Page.query(selector: str, options: StrictOptions?) -> Option<ElementHandle>`
- `Page.query_all(selector: str) -> Vec<ElementHandle>`

A handle on the first element, or on each, that a selector finds now. Does not wait.

```blood
let first = page.query("li")?
let all = page.query_all("li")?
```

### Page.wait_for_selector

`Page.wait_for_selector(selector: str, options: WaitSelectorOptions?) -> Option<ElementHandle>`

Waits until what a selector finds is in a state, and returns a handle on it.

```blood
let row = page.wait_for_selector("li.new")?
page.wait_for_selector("#spinner", state: .Hidden)?
```

[`Locator.element_handle`](locator.md#element_handle-element_handles) makes one from a locator.

### SelectorState

What `wait_for_selector` waits for.

| Variant | Meaning |
|---|---|
| `Attached` | It exists, visible or not. |
| `Detached` | It does not exist. |
| `Visible` | In the sense of `Locator.wait_for`. |
| `Hidden` | Not visible, or not there at all. |

```blood
page.wait_for_selector("#spinner", state: bloodwright.SelectorState.Detached)?
```

### WaitSelectorOptions

How `wait_for_selector` waits.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `state` | `SelectorState` | `.Visible` | What to wait for. |
| `strict` | `bool` | `false` | Several matches are an error. Without it, the first one is taken. |
| `timeout_ms` | `Option<u64>` | `.None` | `None`: the time of the page. |

```blood
page.wait_for_selector("li", bloodwright.WaitSelectorOptions { strict: true, timeout_ms: .Some(2_000) })?
```

## ElementHandle

One element that stays the same, however the page changes around it. Actions wait as those of a locator do. They fail at once when the element is taken out of the document.

### Look around

#### ElementHandle.query, ElementHandle.query_all

- `ElementHandle.query(selector: str, options: StrictOptions?) -> Option<ElementHandle>`
- `ElementHandle.query_all(selector: str) -> Vec<ElementHandle>`

Finds elements inside this one now.

```blood
let link = element.query("a")?
let links = element.query_all("a")?
```

#### ElementHandle.wait_for_selector

`ElementHandle.wait_for_selector(selector: str, options: WaitSelectorOptions?) -> Option<ElementHandle>`

Waits for an element inside this one.

```blood
let row = element.wait_for_selector("li.new")?
```

#### ElementHandle.content_frame, ElementHandle.owner_frame

- `ElementHandle.content_frame() -> Option<Frame>`
- `ElementHandle.owner_frame() -> Option<Frame>`

The frame that an `<iframe>` shows, and the frame that the element is in.

```blood
let inside = element.content_frame()?
let around = element.owner_frame()?
```

#### ElementHandle.page, ElementHandle.to_string

- `ElementHandle.page() -> Page`
- `ElementHandle.to_string() -> str`

The page of the element, and how the handle was made.

```blood
let page = element.page()
let made = element.to_string()
```

### JavaScript

#### ElementHandle.eval, ElementHandle.eval_handle, ElementHandle.run

- `ElementHandle.eval<T>(js: str) -> T`
- `ElementHandle.eval_handle(js: str) -> JsHandle`
- `ElementHandle.run(script: str)`

Runs JavaScript about the element, which is `el`.

```blood
let tag = element.eval<str>("el.tagName")?
let style = element.eval_handle("getComputedStyle(el)")?
element.run("el.scrollTop = 0")?
```

#### ElementHandle.eval_on, ElementHandle.eval_on_all

- `ElementHandle.eval_on<T>(selector: str, js: str, options: StrictOptions?) -> T`
- `ElementHandle.eval_on_all<T>(selector: str, js: str) -> T`

Runs JavaScript about the first match inside, `el`, or all matches, `els`.

```blood
let first = element.eval_on<str>("li", "el.textContent")?
let count = element.eval_on_all<u64>("li", "els.length")?
```

#### ElementHandle.as_js_handle

`ElementHandle.as_js_handle() -> JsHandle`

The element as a plain `JsHandle`.

```blood
let parent = element.as_js_handle()?.property("parentElement")?
```

### Wait and end

#### ElementHandle.wait_for_state

`ElementHandle.wait_for_state(state: ElementState)`

Waits until the element is in a state.

```blood
element.wait_for_state(.Stable)?
```

#### ElementHandle.with_timeout

`ElementHandle.with_timeout(ms: u64) -> ElementHandle`

Gives the same handle with another time to wait.

```blood
let slow = element.clone().with_timeout(20_000)
```

#### ElementHandle.dispose

`ElementHandle.dispose()`

Lets the page forget the element.

```blood
element.dispose()?
```

### Act and read

These work as the calls of the same name on a [`Locator`](locator.md).

| Call | What it does | Example |
|---|---|---|
| `ElementHandle.click(options: ClickOptions?)` | Clicks the element | `element.click()?` |
| `ElementHandle.dblclick(options: ClickOptions?)` | Clicks it twice | `element.dblclick()?` |
| `ElementHandle.tap(options: TapOptions?)` | Taps it with a finger | `element.tap()?` |
| `ElementHandle.hover(options: HoverOptions?)` | Moves the mouse over it | `element.hover()?` |
| `ElementHandle.fill(text: str, options: ForceOptions?)` | Replaces the text of a field | `element.fill("Ada")?` |
| `ElementHandle.clear(options: ForceOptions?)` | Empties a field | `element.clear()?` |
| `ElementHandle.press(key: str, options: PressOptions?)` | Focuses it and presses a key | `element.press("Enter")?` |
| `ElementHandle.press_sequentially(text: str, delay_ms: u64 = 0)` | Types key by key | `element.press_sequentially("1234")?` |
| `ElementHandle.check(options: CheckOptions?)` | Checks a checkbox or radio button | `element.check()?` |
| `ElementHandle.uncheck(options: CheckOptions?)` | Unchecks a checkbox | `element.uncheck()?` |
| `ElementHandle.set_checked(checked: bool, options: CheckOptions?)` | Checks or unchecks it | `element.set_checked(true)?` |
| `ElementHandle.select_option(value: str, options: ForceOptions?)` | Picks an option by value or label | `element.select_option("large")?` |
| `ElementHandle.select_options(choices: Vec<OptionChoice>, options: ForceOptions?) -> Vec<str>` | Picks several options | `element.select_options([.Value("red")])?` |
| `ElementHandle.select_text(options: ForceOptions?)` | Selects all its text | `element.select_text()?` |
| `ElementHandle.set_input_files(paths: Vec<str>)` | Chooses files in a file input | `element.set_input_files(["photo.jpg"])?` |
| `ElementHandle.set_input_file_data(files: Vec<FileData>)` | Chooses files that are not on the disk | `element.set_input_file_data([bloodwright.FileData { name: "a.txt", bytes: [104, 105] }])?` |
| `ElementHandle.focus()` | Gives it the focus | `element.focus()?` |
| `ElementHandle.scroll_into_view()` | Scrolls to it | `element.scroll_into_view()?` |
| `ElementHandle.dispatch_event(kind: str, init: str = "{}")` | Sends it an event made by a script | `element.dispatch_event("click")?` |
| `ElementHandle.screenshot(options: ShotOptions?) -> Png` | Takes a PNG of it | `element.screenshot()?.save("row.png")?` |
| `ElementHandle.screenshot_jpeg(quality: u64 = JPEG_QUALITY, options: ShotOptions?) -> Jpeg` | Takes a JPEG of it | `element.screenshot_jpeg()?.save("row.jpg")?` |
| `ElementHandle.text() -> str` | Reads the text a person sees | `let text = element.text()?` |
| `ElementHandle.text_content() -> str` | Reads all text in the document | `let text = element.text_content()?` |
| `ElementHandle.inner_html() -> str` | Reads the HTML inside | `let html = element.inner_html()?` |
| `ElementHandle.attr(name: str) -> Option<str>` | Reads an attribute | `let link = element.attr("href")?` |
| `ElementHandle.value() -> str` | Reads the value of a field | `let name = element.value()?` |
| `ElementHandle.bounding_box() -> Option<Rect>` | Where it is, or `None` when it is not displayed | `let area = element.bounding_box()?` |
| `ElementHandle.is_visible() -> bool` | Whether it is visible | `let shown = element.is_visible()?` |
| `ElementHandle.is_hidden() -> bool` | Whether it is hidden | `let hidden = element.is_hidden()?` |
| `ElementHandle.is_enabled() -> bool` | Whether it is enabled | `let on = element.is_enabled()?` |
| `ElementHandle.is_disabled() -> bool` | Whether it is disabled | `let off = element.is_disabled()?` |
| `ElementHandle.is_editable() -> bool` | Whether it can be edited | `let open = element.is_editable()?` |
| `ElementHandle.is_checked() -> bool` | Whether it is checked | `let yes = element.is_checked()?` |

### Types

#### ElementHandle

One element that stays in the page.

```blood
if page.query("li")? is .Some(first) { let same: bloodwright.ElementHandle = first }
```

#### ElementState

What `wait_for_state` waits for.

| Variant | Meaning |
|---|---|
| `Visible` | It has a box that is not empty, and is not hidden by `visibility`. |
| `Hidden` | Not visible, or not in the document any more. |
| `Stable` | Visible and at the same place from one frame to the next. |
| `Enabled` | Not `disabled`, and not inside something with `aria-disabled="true"`. |
| `Disabled` | The opposite of `Enabled`. |
| `Editable` | Enabled and not `readonly`. |

```blood
element.wait_for_state(bloodwright.ElementState.Enabled)?
```
