# Locator

A way to find one element. A `Locator` is a plain value that makes no call to the browser until you use it, and it looks for its element again each time. So it still works after the page has redrawn the element.

- **Actions and reads wait.** A locator waits up to 5 seconds for its element. Change that with [`with_timeout`](#with_timeout).
- **One element.** When several match, a call that needs one fails at once with `Error.Selector`. Narrow the locator, or pick one with [`first`, `last` or `nth`](#first-last-nth).

## Find

Every finder exists on [`Page`](page.md), on `Locator`, where it looks inside the element, and on [`Frame`](frame.md). Prefer them in this order: role, label, text, test id, CSS.

### by_role

- `Page.by_role(role: str) -> Locator`
- `Locator.by_role(role: str) -> Locator`

By ARIA role. Most HTML elements have one by themselves. Elements hidden from assistive technology are not found.

```blood
page.by_role("button").named("Save").click()?
page.locator("nav").by_role("link").first().click()?
```

### by_role_or_hidden

- `Page.by_role_or_hidden(role: str) -> Locator`
- `Locator.by_role_or_hidden(role: str) -> Locator`

By ARIA role, whether or not the element is hidden.

```blood
let menus = page.by_role_or_hidden("menu").count()?
let items = page.locator("nav").by_role_or_hidden("menuitem").count()?
```

### by_label, by_label_exact, by_label_matching

- `Page.by_label(text: str) -> Locator`
- `Page.by_label_exact(text: str) -> Locator`
- `Page.by_label_matching(pattern: str) -> Locator`
- `Locator.by_label(text: str) -> Locator`
- `Locator.by_label_exact(text: str) -> Locator`
- `Locator.by_label_matching(pattern: str) -> Locator`

A form field by its `<label>`, `aria-label` or `aria-labelledby`.

```blood
page.by_label("Email").fill("ada@example.com")?
page.by_label_exact("Name").fill("Ada")?
page.by_label_matching("^Phone").fill("123")?
let form = page.locator("form")
form.by_label("Street").fill("Main Street 1")?
form.by_label_exact("City").fill("London")?
form.by_label_matching("(?i)zip").fill("12345")?
```

### by_text, by_text_exact, by_text_matching

- `Page.by_text(text: str) -> Locator`
- `Page.by_text_exact(text: str) -> Locator`
- `Page.by_text_matching(pattern: str) -> Locator`
- `Locator.by_text(text: str) -> Locator`
- `Locator.by_text_exact(text: str) -> Locator`
- `Locator.by_text_matching(pattern: str) -> Locator`

The smallest element with a text. Plain `by_text` ignores case and finds a part. `_exact` needs all of it in the same case. `_matching` takes a regular expression.

```blood
page.by_text("welcome").wait_for()?
page.by_text_exact("Welcome, Ada").wait_for()?
page.by_text_matching("^Total: [0-9]+$").wait_for()?
let list = page.locator("ul")
list.by_text("tea").click()?
list.by_text_exact("Green tea").click()?
list.by_text_matching("tea$").first().click()?
```

### by_placeholder, by_placeholder_exact, by_placeholder_matching

- `Page.by_placeholder(text: str) -> Locator`
- `Page.by_placeholder_exact(text: str) -> Locator`
- `Page.by_placeholder_matching(pattern: str) -> Locator`
- `Locator.by_placeholder(text: str) -> Locator`
- `Locator.by_placeholder_exact(text: str) -> Locator`
- `Locator.by_placeholder_matching(pattern: str) -> Locator`

A field by its `placeholder`.

```blood
page.by_placeholder("search").fill("lamp")?
page.by_placeholder_exact("Search orders").fill("lamp")?
page.by_placeholder_matching("^Search").fill("lamp")?
let form = page.locator("form")
form.by_placeholder("name").fill("Ada")?
form.by_placeholder_exact("Your name").fill("Ada")?
form.by_placeholder_matching("name$").fill("Ada")?
```

### by_alt_text, by_alt_text_exact, by_alt_text_matching

- `Page.by_alt_text(text: str) -> Locator`
- `Page.by_alt_text_exact(text: str) -> Locator`
- `Page.by_alt_text_matching(pattern: str) -> Locator`
- `Locator.by_alt_text(text: str) -> Locator`
- `Locator.by_alt_text_exact(text: str) -> Locator`
- `Locator.by_alt_text_matching(pattern: str) -> Locator`

An image by its `alt` text.

```blood
page.by_alt_text("logo").click()?
page.by_alt_text_exact("Company logo").click()?
page.by_alt_text_matching("logo$").click()?
let card = page.locator(".card").first()
card.by_alt_text("photo").click()?
card.by_alt_text_exact("Photo of Ada").click()?
card.by_alt_text_matching("^Photo").click()?
```

### by_title, by_title_exact, by_title_matching

- `Page.by_title(text: str) -> Locator`
- `Page.by_title_exact(text: str) -> Locator`
- `Page.by_title_matching(pattern: str) -> Locator`
- `Locator.by_title(text: str) -> Locator`
- `Locator.by_title_exact(text: str) -> Locator`
- `Locator.by_title_matching(pattern: str) -> Locator`

An element by its `title`.

```blood
page.by_title("delete").click()?
page.by_title_exact("Delete order").click()?
page.by_title_matching("^Delete").click()?
let row = page.locator("tr").nth(1)
row.by_title("edit").click()?
row.by_title_exact("Edit order").click()?
row.by_title_matching("^Edit").click()?
```

### by_test_id

- `Page.by_test_id(id: str) -> Locator`
- `Locator.by_test_id(id: str) -> Locator`

By its `data-testid` attribute. [`set_test_id_attribute`](#set_test_id_attribute) changes which attribute that is.

```blood
page.by_test_id("username").fill("ada")?
page.locator("form").by_test_id("password").fill("secret")?
```

### locator

- `Page.locator(css: str) -> Locator`
- `Locator.locator(css: str) -> Locator`

By CSS selector. Also takes XPath and the prefixes `css=` and `text=`. Open shadow roots are searched too.

```blood
page.locator("#save").click()?
page.locator("table").locator("tr.new").click()?
```

### locator_xpath

- `Page.locator_xpath(path: str) -> Locator`
- `Locator.locator_xpath(path: str) -> Locator`

By XPath. It does not go into shadow roots.

```blood
page.locator_xpath("//button[@type='submit']").click()?
page.locator("form").locator_xpath(".//input[1]").fill("Ada")?
```

### frame_locator

- `Page.frame_locator(css: str) -> Locator`
- `Locator.frame_locator(css: str) -> Locator`

The document inside an `<iframe>`, to find elements in. The frame can be of any site.

```blood
page.frame_locator("#payment").by_label("Card number").fill("4242")?
page.locator(".checkout").frame_locator("iframe").by_role("button").click()?
```

### locator_from_code

`Page.locator_from_code(code: str) -> Locator`

The locator that a text of code writes, as [`suggest`](#suggest) gives it.

```blood
page.locator_from_code("by_role(\"button\").named(\"Save\")")?.click()?
```

## Narrow down

### first, last, nth

- `Locator.first() -> Locator`
- `Locator.last() -> Locator`
- `Locator.nth(i: u64) -> Locator`

Picks one of several matches. `nth` counts from 0.

```blood
let rows = page.locator("tr")
rows.clone().first().click()?
rows.clone().last().click()?
rows.nth(2).click()?
```

### named, named_exact, named_matching

- `Locator.named(name: str) -> Locator`
- `Locator.named_exact(name: str) -> Locator`
- `Locator.named_matching(pattern: str) -> Locator`

Keeps the matches with this accessible name, such as the text of a button.

```blood
page.by_role("button").named("save").click()?
page.by_role("button").named_exact("Save").click()?
page.by_role("button").named_matching("^Save( all)?$").click()?
```

### level

`Locator.level(level: u64) -> Locator`

Keeps the headings of this level.

```blood
let title = page.by_role("heading").level(1).text()?
```

### filter_text, filter_text_exact, filter_text_matching

- `Locator.filter_text(text: str) -> Locator`
- `Locator.filter_text_exact(text: str) -> Locator`
- `Locator.filter_text_matching(pattern: str) -> Locator`

Keeps the matches with this text.

```blood
let rows = page.locator("tr")
rows.filter_text("paid").first().click()?
rows.filter_text_exact("Paid").first().click()?
rows.filter_text_matching("[0-9]+ EUR").first().click()?
```

### filter_not_text, filter_not_text_exact, filter_not_text_matching

- `Locator.filter_not_text(text: str) -> Locator`
- `Locator.filter_not_text_exact(text: str) -> Locator`
- `Locator.filter_not_text_matching(pattern: str) -> Locator`

Keeps the matches without this text.

```blood
let rows = page.locator("tr")
let open = rows.filter_not_text("paid").count()?
let other = rows.filter_not_text_exact("Paid").count()?
let words = rows.filter_not_text_matching("[0-9]").count()?
```

### filter_has, filter_has_not

- `Locator.filter_has(inner: Locator) -> Locator`
- `Locator.filter_has_not(inner: Locator) -> Locator`

Keeps the matches that have, or do not have, a match of another locator inside.

```blood
let rows = page.locator("tr")
rows.filter_has(page.by_role("button").named("Pay")).first().click()?
let done = rows.filter_has_not(page.by_role("button")).count()?
```

### filter_visible, filter_hidden

- `Locator.filter_visible() -> Locator`
- `Locator.filter_hidden() -> Locator`

Keeps the matches that are visible, or hidden.

```blood
page.locator(".menu").filter_visible().click()?
let hidden = page.locator(".menu").filter_hidden().count()?
```

### checked, disabled, expanded, pressed, selected

- `Locator.checked(want: bool) -> Locator`
- `Locator.disabled(want: bool) -> Locator`
- `Locator.expanded(want: bool) -> Locator`
- `Locator.pressed(want: bool) -> Locator`
- `Locator.selected(want: bool) -> Locator`

Keeps the matches in this state, or with `false` those that are not.

```blood
let done = page.by_role("checkbox").checked(true).count()?
let usable = page.by_role("button").disabled(false).count()?
page.by_role("button").expanded(false).first().click()?
let bold = page.by_role("button").pressed(true).count()?
let tab = page.by_role("tab").selected(true).text()?
```

### and

`Locator.and(other: Locator) -> Locator`

Keeps the elements that both locators match.

```blood
page.by_role("button").and(page.by_title("Save")).click()?
```

### or

`Locator.or(other: Locator) -> Locator`

Matches what either locator finds. Add `first` when both can be there.

```blood
page.by_text("Welcome").or(page.by_text("Sign in")).first().wait_for()?
```

### parent

`Locator.parent() -> Locator`

The element that each match is directly in.

```blood
page.by_text("Total").parent().click()?
```

### all

`Locator.all() -> Vec<Locator>`

A locator for each match right now. Does not wait.

```blood
for row in page.locator("tr").all()? { row.click()? }
```

### content_frame

`Locator.content_frame() -> Locator`

The document inside the `<iframe>` that this locator matches.

```blood
page.locator("#payment").content_frame().by_role("button").click()?
```

### owner

`Locator.owner() -> Locator`

The `<iframe>` element that a frame locator goes into.

```blood
page.frame_locator("#payment").owner().scroll_into_view()?
```

### page

`Locator.page() -> Page`

The page of the locator.

```blood
let page_again = page.locator("#a").page()
```

### with_timeout

`Locator.with_timeout(ms: u64) -> Locator`

Gives the same locator with another time to wait, in milliseconds.

```blood
page.by_text("Report ready").with_timeout(30_000).wait_for()?
```

## Act

An action waits until its element is ready, and scrolls to it. See [how actions wait](../guides/locators.md#how-actions-wait).

### click

`Locator.click(options: ClickOptions?)`

Clicks the element. Waits until it is visible, enabled, at rest and not covered.

```blood
page.by_role("button").named("Save").click()?
page.by_text("photo.jpg").click(button: .Right)?
```

### dblclick

`Locator.dblclick(options: ClickOptions?)`

Clicks twice, so that the page gets two clicks and a `dblclick`.

```blood
page.by_text("photo.jpg").dblclick()?
```

### tap

`Locator.tap(options: TapOptions?)`

Taps with a finger. The page needs a touch screen, from `ContextOptions.has_touch` or [`Page.set_touch`](page.md#set_touch).

```blood
page.by_role("button").named("Menu").tap()?
```

### hover

`Locator.hover(options: HoverOptions?)`

Moves the mouse over the element and leaves it there.

```blood
page.by_text("Products").hover()?
```

### drag_to

`Locator.drag_to(target: Locator, options: DragOptions?)`

Drags this element and drops it on another. Works with mouse and HTML drag and drop.

```blood
page.by_text("Write docs").drag_to(page.locator("#done"))?
```

### fill

`Locator.fill(text: str, options: ForceOptions?)`

Replaces the text of an input, a textarea or an editable element. An empty text clears it with the key Delete.

```blood
page.by_label("Name").fill("Ada")?
```

### clear

`Locator.clear(options: ForceOptions?)`

Empties the field with the key Delete.

```blood
page.by_label("Name").clear()?
```

### set_value

`Locator.set_value(value: str)`

Sets a date, a time, a color or a range, written as HTML has it.

```blood
page.by_label("Arrival").set_value("2026-12-24")?
```

### press

`Locator.press(key: str, options: PressOptions?)`

Focuses the element and presses one key, or several together.

```blood
page.by_label("Search").press("Enter")?
page.by_label("Search").press("ControlOrMeta+a")?
```

### press_sequentially

`Locator.press_sequentially(text: str, delay_ms: u64 = 0)`

Focuses the element and types with one key press for each character. Use it when the page reacts to single keys, and `fill` otherwise.

```blood
page.by_label("Code").press_sequentially("1234", 50)?
```

### check, uncheck

- `Locator.check(options: CheckOptions?)`
- `Locator.uncheck(options: CheckOptions?)`

Makes sure that a checkbox, a radio button or a switch is checked, or is not.

```blood
page.by_label("I agree").check()?
page.by_label("Newsletter").uncheck()?
```

### set_checked

`Locator.set_checked(checked: bool, options: CheckOptions?)`

Checks or unchecks, as `checked` says.

```blood
page.by_label("Newsletter").set_checked(true)?
```

### select_option

`Locator.select_option(value: str, options: ForceOptions?)`

Picks an option of a `<select>` by its value, or by its label when no value fits.

```blood
page.by_label("Size").select_option("Large")?
```

### select_options

`Locator.select_options(choices: Vec<OptionChoice>, options: ForceOptions?) -> Vec<str>`

Picks exactly these options, and returns the values of what is picked now.

```blood
let picked = page.by_label("Colors").select_options([.Label("Red"), .Index(2)])?
```

### set_input_files

`Locator.set_input_files(paths: Vec<str>)` needs `std.sys.Fs`

Chooses files, or one folder, in an `<input type="file">`. An empty list takes the choice away.

```blood
page.by_label("Photo").set_input_files(["photo.jpg"])?
```

### set_input_file_data

`Locator.set_input_file_data(files: Vec<FileData>)`

Chooses files that are not on the disk.

```blood
page.by_label("Notes").set_input_file_data([bloodwright.FileData { name: "a.txt", bytes: std.bytes.of_str("hello") }])?
```

### select_text

`Locator.select_text(options: ForceOptions?)`

Selects all the text in the element.

```blood
page.locator("#quote").select_text()?
```

### focus, blur

- `Locator.focus()`
- `Locator.blur()`

Gives the element the focus, or takes it away.

```blood
page.by_label("Name").focus()?
page.by_label("Name").blur()?
```

### scroll_into_view

`Locator.scroll_into_view()`

Scrolls until the element is in the visible part of the page.

```blood
page.locator("#footer").scroll_into_view()?
```

### dispatch_event

`Locator.dispatch_event(kind: str, init: str = "{}")`

Sends the element an event that a script makes, visible or not. `init` is a JavaScript object.

```blood
page.locator("#drop").dispatch_event("keydown", "{ key: 'a' }")?
```

## Read

These wait until the element exists, unless the text says otherwise. To *check* a value, use [`expect`](assertions.md#locator-checks), which waits until it is right.

### text

`Locator.text() -> str`

The text a person sees, trimmed.

```blood
let total = page.locator("#total").text()?
```

### text_content

`Locator.text_content() -> str`

All text in the element, also what is not displayed, and not trimmed.

```blood
let raw = page.locator("#total").text_content()?
```

### all_texts, all_text_contents

- `Locator.all_texts() -> Vec<str>`
- `Locator.all_text_contents() -> Vec<str>`

The text of every match right now. Does not wait.

```blood
let names = page.locator("li").all_texts()?
let raw = page.locator("li").all_text_contents()?
```

### inner_html

`Locator.inner_html() -> str`

The HTML in the element.

```blood
let html = page.locator("#list").inner_html()?
```

### attr

`Locator.attr(name: str) -> Option<str>`

An attribute, or `None` when the element does not have it.

```blood
let link = page.by_text("Next").attr("href")? ?? "none"
```

### value

`Locator.value() -> str`

The current value of a form control.

```blood
let name = page.by_label("Name").value()?
```

### count

`Locator.count() -> u64`

How many elements match right now. Does not wait.

```blood
let rows = page.locator("tr").count()?
```

### bounding_box

`Locator.bounding_box() -> Rect`

Where the element is and how big, in CSS pixels.

```blood
let box = page.locator("#chart").bounding_box()?
```

### is_visible, is_hidden

- `Locator.is_visible() -> bool`
- `Locator.is_hidden() -> bool`

Whether the element is visible right now. A missing element is hidden. Does not wait.

```blood
if page.by_text("Accept cookies").is_visible()? { page.by_text("Accept cookies").click()? }
let gone = page.locator("#spinner").is_hidden()?
```

### is_in_viewport

`Locator.is_in_viewport() -> bool`

Whether any part of the element is in the visible part of the page. Does not wait.

```blood
let seen = page.locator("#footer").is_in_viewport()?
```

### is_enabled, is_disabled, is_editable, is_checked

- `Locator.is_enabled() -> bool`
- `Locator.is_disabled() -> bool`
- `Locator.is_editable() -> bool`
- `Locator.is_checked() -> bool`

The state of a form control.

```blood
let on = page.by_role("button").named("Save").is_enabled()?
let off = page.by_role("button").named("Save").is_disabled()?
let open = page.by_label("Name").is_editable()?
let yes = page.by_label("I agree").is_checked()?
```

### aria_snapshot

`Locator.aria_snapshot() -> str`

The element and what is in it as a tree of roles and names.

```blood
let tree = page.locator("main").aria_snapshot()?
```

### screenshot, screenshot_jpeg

- `Locator.screenshot(options: ShotOptions?) -> Png`
- `Locator.screenshot_jpeg(quality: u64 = JPEG_QUALITY, options: ShotOptions?) -> Jpeg`

A picture of the element.

```blood
page.locator("#chart").screenshot()?.save("chart.png")?
page.locator("#chart").screenshot_jpeg(80)?.save("chart.jpg")?
```

## Wait

Prefer [`expect`](assertions.md#locator-checks) in tests: it covers all of these and more, and its messages say what was checked.

### wait_for

`Locator.wait_for()`

Waits until the element is visible.

```blood
page.by_text("Welcome").wait_for()?
```

### wait_for_hidden

`Locator.wait_for_hidden()`

Waits until the element is hidden or gone.

```blood
page.locator("#spinner").wait_for_hidden()?
```

### wait_for_attached, wait_for_detached

- `Locator.wait_for_attached()`
- `Locator.wait_for_detached()`

Waits until the element exists, visible or not, or until it does not.

```blood
page.locator("#data").wait_for_attached()?
page.locator("#modal").wait_for_detached()?
```

### wait_for_text, wait_for_text_exact, wait_for_text_matching

- `Locator.wait_for_text(want: str)`
- `Locator.wait_for_text_exact(want: str)`
- `Locator.wait_for_text_matching(pattern: str)`

Waits until the text contains `want`, is exactly `want`, or matches a regular expression.

```blood
page.locator("#status").wait_for_text("Ready")?
page.locator("#status").wait_for_text_exact("Ready to ship")?
page.locator("#status").wait_for_text_matching("^Ready")?
```

### wait_for_value

`Locator.wait_for_value(want: str)`

Waits until the value of a form control is exactly `want`.

```blood
page.by_label("Total").wait_for_value("12")?
```

### wait_for_attr

`Locator.wait_for_attr(name: str, value: str)`

Waits until an attribute has exactly this value.

```blood
page.locator("#menu").wait_for_attr("aria-expanded", "true")?
```

### wait_for_property

`Locator.wait_for_property<T>(name: str, want: T)`

Waits until a JavaScript property has this value.

```blood
page.locator("video").wait_for_property("paused", true)?
```

### wait_for_count

`Locator.wait_for_count(n: u64)`

Waits until exactly `n` elements match.

```blood
page.locator("tr").wait_for_count(3)?
```

### wait_for_function

`Locator.wait_for_function(js: str)`

Waits until a JavaScript expression about the element, `el`, is truthy.

```blood
page.locator("video").wait_for_function("el.currentTime > 1")?
```

### wait_in_viewport, wait_outside_viewport

- `Locator.wait_in_viewport()`
- `Locator.wait_outside_viewport()`

Waits until a part of the element is in the visible part of the page, or none is.

```blood
page.locator("#footer").wait_in_viewport()?
page.locator("#header").wait_outside_viewport()?
```

### wait_in_viewport_ratio

`Locator.wait_in_viewport_ratio(least: f64)`

Waits until at least this share of its area is visible, from 0 to 1.

```blood
page.locator("#ad").wait_in_viewport_ratio(0.5)?
```

## JavaScript

### eval

`Locator.eval<T>(js: str) -> T`

Runs an expression about the element, which is `el`, and decodes its value.

```blood
let color = page.locator("#total").eval<str>("getComputedStyle(el).color")?
```

### eval_all

`Locator.eval_all<T>(js: str) -> T`

Runs an expression about all matches, which are the array `els`. Does not wait.

```blood
let ids = page.locator("li").eval_all<Vec<str>>("els.map(el => el.id)")?
```

### run

`Locator.run(script: str)`

Runs statements about the element and ignores the value.

```blood
page.locator("#list").run("el.scrollTop = 0")?
```

### eval_handle

`Locator.eval_handle(js: str) -> JsHandle`

Runs an expression about the element and keeps its value in the page.

```blood
let style = page.locator("#total").eval_handle("getComputedStyle(el)")?
```

### element_handle, element_handles

- `Locator.element_handle() -> ElementHandle`
- `Locator.element_handles() -> Vec<ElementHandle>`

An [`ElementHandle`](handles.md#elementhandle) on the element, or on each match now.

```blood
let row = page.locator("tr").first().element_handle()?
let rows = page.locator("tr").element_handles()?
```

## Names and custom selectors

### describe, description

- `Locator.describe(description: str) -> Locator`
- `Locator.description() -> Option<str>`

Gives the locator a name that messages and traces show, and reads it.

```blood
let total = page.locator("#t-17").describe("the total")
let name = total.description()
```

### to_string

`Locator.to_string() -> str`

The calls that made the locator, as messages show them.

```blood
let shown = page.by_role("button").named("Save").to_string()
```

### suggest

`Locator.suggest() -> str`

The best locator that matches only this element, as code.

```blood
let code = page.locator("#t-17").suggest()?
```

### highlight, hide_highlight

- `Locator.highlight(options: HighlightOptions?)`
- `Locator.hide_highlight()`
- `Page.hide_highlight()`

Draws a frame around every match, and takes the frames away: those of one locator, or all. For work on a test.

```blood
page.locator("li").highlight()?
page.locator("h1").highlight(add: true, style: "outline: 2px dashed red")?
page.locator("li").hide_highlight()?
page.hide_highlight()?
```

### register_selector

`register_selector(name: str, script: str)`

Adds a selector engine of your own for this browser connection. `script` gives an object with `queryAll(root, selector)`.

```blood
bloodwright.register_selector("tag", "({ queryAll: (root, name) => root.querySelectorAll(name) })")?
page.locator("tag=button").first().click()?
```

### register_selector_file

`register_selector_file(name: str, path: str)` needs `std.sys.Fs`

The same with the JavaScript of a file.

```blood
bloodwright.register_selector_file("tag", "e2e/tag_engine.js")?
```

### set_test_id_attribute

`set_test_id_attribute(name: str)`

The attribute that `by_test_id` looks for from now on.

```blood
bloodwright.set_test_id_attribute("data-qa")?
```

## Types

You can pass the fields of an options struct by name: `button.click(delay_ms: 100)?`.

### ClickOptions

How a click goes.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `button` | `MouseButton` | `.Left` | Which mouse button. |
| `click_count` | `u64` | `1` | How many clicks follow each other. `dblclick` always makes two. |
| `modifiers` | `Vec<Modifier>` | `[]` | Keys to hold meanwhile. Without any, those that `Page.key_down` holds count. |
| `position` | `Option<Point>` | `.None` | Where to click. Without it, the middle of the element. |
| `force` | `bool` | `false` | Click without waiting for the element to be enabled, at rest and not covered. What is on top of it gets the click. It must still be visible. |
| `trial` | `bool` | `false` | Wait until the element is ready, press and release `modifiers`, and do not click. |
| `delay_ms` | `u64` | `0` | How long the button stays down. |
| `steps` | `u64` | `1` | In how many moves the mouse goes there, from where it is. |
| `strict` | `bool` | `false` | For the call with a selector on a page: several matches are an error, and not the first one taken. A locator always does that. |

```blood
page.locator("#map").click(position: .Some(bloodwright.Point { x: 10.0, y: 20.0 }), modifiers: [.Shift])?
```

### HighlightOptions

How `highlight` draws.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `style` | `str` | `""` | CSS for the frames, such as `"outline: 2px dashed red"`. |
| `add` | `bool` | `false` | Leaves the frames of other locators where they are. |

```blood
page.locator("li").highlight(bloodwright.HighlightOptions { add: true })?
```

### HoverOptions

How `hover` goes. The fields mean the same as in `ClickOptions`.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `modifiers` | `Vec<Modifier>` | `[]` | Keys to hold meanwhile. |
| `position` | `Option<Point>` | `.None` | Where on the element. `None`: its middle. |
| `force` | `bool` | `false` | Act without waiting for the element to be ready. |
| `trial` | `bool` | `false` | Do all the waiting, and then do not act. |
| `steps` | `u64` | `1` | In how many moves the mouse goes there. |
| `strict` | `bool` | `false` | For the call with a selector on a page: several matches are an error, and not the first one taken. A locator always does that. |

```blood
page.locator("#map").hover(bloodwright.HoverOptions { steps: 5 })?
```

### TapOptions

How `tap` goes. The fields mean the same as in `ClickOptions`.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `modifiers` | `Vec<Modifier>` | `[]` | Keys to hold meanwhile. |
| `position` | `Option<Point>` | `.None` | Where on the element. `None`: its middle. |
| `force` | `bool` | `false` | Act without waiting for the element to be ready. |
| `trial` | `bool` | `false` | Do all the waiting, and then do not act. |
| `strict` | `bool` | `false` | For the call with a selector on a page: several matches are an error, and not the first one taken. A locator always does that. |

```blood
page.locator("#map").tap(bloodwright.TapOptions { force: true })?
```

### CheckOptions

How `check` and `uncheck` go. The fields mean the same as in `ClickOptions`.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `position` | `Option<Point>` | `.None` | Where on the element. `None`: its middle. |
| `force` | `bool` | `false` | Act without waiting for the element to be ready. |
| `trial` | `bool` | `false` | Do all the waiting, and then do not act. |
| `strict` | `bool` | `false` | For the call with a selector on a page: several matches are an error, and not the first one taken. A locator always does that. |

```blood
page.by_label("I agree").check(bloodwright.CheckOptions { force: true })?
```

### ForceOptions

Skips the checks before an action.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `force` | `bool` | `false` | Do not wait for the element to be visible, enabled or editable, whichever the action asks for. |
| `strict` | `bool` | `false` | For the call with a selector on a page: several matches are an error, and not the first one taken. A locator always does that. |

```blood
page.by_label("Name").fill("Ada", bloodwright.ForceOptions { force: true })?
```

### PressOptions

How `press` goes.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `modifiers` | `Vec<Modifier>` | `[]` | Keys to hold meanwhile, besides those in the name of the key. |
| `delay_ms` | `u64` | `0` | How long the key stays down. |
| `strict` | `bool` | `false` | For the call with a selector on a page: several matches are an error, and not the first one taken. A locator always does that. |

```blood
page.by_label("Name").press("a", bloodwright.PressOptions { modifiers: [.Control], delay_ms: 50 })?
```

### DragOptions

How `drag_to` goes.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `source_position` | `Option<Point>` | `.None` | Where to take hold of the element. Without it, its middle. |
| `target_position` | `Option<Point>` | `.None` | Where to let go of it on the other one. Without it, the middle of that. |
| `force` | `bool` | `false` | Do not wait for the elements to be at rest and not covered. |
| `trial` | `bool` | `false` | Wait until both are ready, and do not drag. |
| `steps` | `u64` | `5` | In how many moves the mouse goes from one to the other. |
| `strict` | `bool` | `false` | For the call with a selector on a page: several matches are an error, and not the first one taken. A locator always does that. |

```blood
page.locator("#card").drag_to(page.locator("#done"), bloodwright.DragOptions { steps: 20 })?
```

### OptionChoice

An option of a `<select>`.

| Variant | Meaning |
|---|---|
| `Value(str)` | The option with this `value`. |
| `Label(str)` | The option with this label. Space does not matter. |
| `Index(u64)` | The option at this place, counted from 0. |
| `Either(str)` | The option with this `value`, or else with this label. |

```blood
page.by_label("Size").select_options([bloodwright.OptionChoice.Value("L")])?
```

### Modifier

A key held during an action.

One of `Alt`, `Control`, `Meta`, `Shift`, `ControlOrMeta`.

```blood
page.by_text("Row 3").click(modifiers: [bloodwright.Modifier.ControlOrMeta])?
```

### Point

A place in an element.

| Field | Type |
|---|---|
| `x` | `f64` |
| `y` | `f64` |

```blood
page.locator("#map").click(position: .Some(bloodwright.Point { x: 5.0, y: 5.0 }))?
```

### Rect

A box in the window.

| Field | Type |
|---|---|
| `x` | `f64` |
| `y` | `f64` |
| `width` | `f64` |
| `height` | `f64` |

```blood
let area = bloodwright.Rect { x: 0.0, y: 0.0, width: 200.0, height: 100.0 }
page.screenshot(clip: .Some(area))?
```
