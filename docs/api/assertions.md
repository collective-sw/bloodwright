# Assertions

Checks of a page and its elements wait until they hold, for up to 5 seconds, so a test needs no sleep. When time is up, the error names the check, the element and what was there last.

Prefer these to `assert`. An `assert` ends the process at once, so [`page_test`](testing.md#page_test) cannot say what the page looked like.

## Locator checks

### Locator.expect

`Locator.expect(check: Check, options: ExpectOptions?)`

Waits until a [`Check`](#check) holds.

```blood
page.locator("#total").expect(.Text("12 EUR"))?
page.locator("li").expect(.Count(3))?
page.locator("h1").expect(.ContainsText("welcome"), ignore_case: true)?
```

### Locator.expect_not

`Locator.expect_not(check: Check, options: ExpectOptions?)`

Waits until a check does not hold. The element must exist, except for `Attached`, `Visible`, `InViewport` and `InViewportRatio`.

```blood
page.locator("#spinner").expect_not(.Visible)?
```

### property_is

`property_is<T>(name: str, want: T) -> Check`

The check that a JavaScript property has a value.

```blood
page.locator("video").expect(bloodwright.property_is("paused", true))?
```

### Check.to_string, PageCheck.to_string

- `Check.to_string() -> str`
- `PageCheck.to_string() -> str`

The check as messages show it.

```blood
let check = bloodwright.Check.Text("Sent")
let shown = check.to_string()
let title = bloodwright.PageCheck.Title("Inbox")
let titled = title.to_string()
```

### Check

What `Locator.expect` can wait for. The checks named `...Matching` take a [regular expression](README.md#patterns).

| Variant | Meaning |
|---|---|
| `Attached` | It exists, visible or not. |
| `Visible` | In the sense of `Locator.wait_for`. |
| `Hidden` | Not visible, or not there at all. |
| `Enabled` | A person can use it: not `disabled`, and not inside something with `aria-disabled="true"`. |
| `Disabled` | The opposite of `Enabled`. |
| `Editable` | Enabled and not `readonly`. |
| `Checked` | For a checkbox, a radio button or a switch. |
| `Unchecked` | The opposite of `Checked`. |
| `Indeterminate` | Neither checked nor unchecked. |
| `Focused` | It has the focus itself. |
| `Empty` | A field without a value, or an element without text. |
| `InViewport` | Any part of it is in the visible part of the page. |
| `InViewportRatio(f64)` | At least this part of its area is there, from 0 to 1. |
| `Text(str)` | The text is this and nothing more. |
| `ContainsText(str)` | The text contains this. |
| `TextMatching(str)` | The text fits this pattern. |
| `Value(str)` | The value of a form control is exactly this. |
| `ValueMatching(str)` | The value fits this pattern. |
| `Values(Vec<str>)` | The picked options of a `<select multiple>` have these values, in this order. |
| `ValuesMatching(Vec<str>)` | As `Values`, with patterns. |
| `Attr(str)` | It has this attribute, whatever the value. |
| `AttrIs(str, str)` | The attribute has exactly this value: `.AttrIs("href", "/")`. |
| `AttrMatching(str, str)` | The attribute fits this pattern: `.AttrMatching("href", "^/")`. |
| `Class(str)` | The whole `class` attribute is this: `.Class("row selected")`. |
| `ClassMatching(str)` | The whole `class` attribute fits this pattern. |
| `ContainsClass(str)` | It has each of these classes, and maybe more: `.ContainsClass("row selected")`. |
| `Css(str, str)` | The computed style has this value: `.Css("display", "flex")`. |
| `CssMatching(str, str)` | The computed style fits this pattern. |
| `Id(str)` | The `id` is exactly this. |
| `IdMatching(str)` | The `id` fits this pattern. |
| `PropertyJson(str, str)` | The JavaScript property is this JSON value. `property_is` writes the JSON for you. |
| `Role(str)` | The ARIA role, its own or that of the HTML element. |
| `Name(str)` | The accessible name. |
| `NameMatching(str)` | The accessible name fits this pattern. |
| `Description(str)` | The accessible description, from `aria-describedby`, `aria-description` or `title`. |
| `DescriptionMatching(str)` | The accessible description fits this pattern. |
| `ErrorMessage(str)` | The text of `aria-errormessage`. Only an element that is invalid has one. |
| `ErrorMessageMatching(str)` | The error message fits this pattern. |
| `AriaSnapshot(str)` | The tree of roles and names in it fits this one, which is written as `Locator.aria_snapshot` writes it. What the template leaves out does not matter: a name, a state, or an element among others. `/pattern/` can stand for a name or a text. |
| `Count(u64)` | Exactly this many elements match. |
| `Texts(Vec<str>)` | There are as many matches as texts, and each has its text, in order. |
| `TextsMatching(Vec<str>)` | As `Texts`, with patterns. |
| `ContainsTexts(Vec<str>)` | Among the matches are some that contain these texts, in this order. |
| `ContainsTextsMatching(Vec<str>)` | The same for texts that match these patterns. |
| `Classes(Vec<str>)` | As `Class` for each match. |
| `ClassesMatching(Vec<str>)` | As `Classes`, with patterns. |
| `ContainsClasses(Vec<str>)` | As `ContainsClass` for each match. |

```blood
page.by_role("button").named("Save").expect(bloodwright.Check.Enabled)?
```

### ExpectOptions

How a text is compared.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `ignore_case` | `bool` | `false` | Capital and small letters are the same. |
| `use_inner_text` | `bool` | `false` | For the checks of text: compare what the page shows (`innerText`, as `Locator.text` gives it), and not all the text in the element. Then `text-transform` counts, and hidden text does not. |

```blood
page.locator("h1").expect(.Text("WELCOME"), bloodwright.ExpectOptions { use_inner_text: true })?
```

## Page checks

### Page.expect, Page.expect_not

- `Page.expect(check: PageCheck, options: ExpectOptions?)`
- `Page.expect_not(check: PageCheck, options: ExpectOptions?)`

Waits until a [`PageCheck`](#pagecheck) holds for the page, or does not.

```blood
page.expect(.Title("Inbox"))?
page.expect_not(.UrlContains("/login"))?
```

### Page.expect_url_where, Page.expect_not_url_where

- `Page.expect_url_where(fits: str -> bool fails E)`
- `Page.expect_not_url_where(fits: str -> bool fails E)`

Waits until the address fits a closure, or does not.

```blood
page.expect_url_where() { url => url.contains("tab=orders") }?
page.expect_not_url_where() { url => url.contains("error") }?
```

### PageCheck

What `Page.expect` can wait for.

| Variant | Meaning |
|---|---|
| `Title(str)` | The title is this and nothing more. Space does not matter. |
| `TitleMatching(str)` | The title fits this pattern. |
| `Url(str)` | The address is this. One without a host, such as `/login`, is on the site of the page. |
| `UrlContains(str)` | The address contains this. |
| `UrlMatching(str)` | The address fits this pattern. |
| `UrlGlob(str)` | The address fits a glob: `**` is anything, `*` anything but `/`, and `{a,b}` is either. |

```blood
page.expect(bloodwright.PageCheck.UrlGlob("**/orders/*"))?
```

## Value checks

These compare plain values and do not wait. The first argument names the value in the message.

### expect_equal, expect_not_equal

- `expect_equal<T>(what: str, got: T, want: T)`
- `expect_not_equal<T>(what: str, got: T, unwanted: T)`

Fails unless the two are equal, or unless they differ.

```blood
bloodwright.expect_equal("the total", page.locator("#total").text()?, "12 EUR")?
bloodwright.expect_not_equal("the count", page.locator("li").count()?, 0)?
```

### expect_true

`expect_true(holds: bool, what: str)`

Fails unless a condition holds. `what` says what should be.

```blood
bloodwright.expect_true(page.url()?.starts_with("https://"), "the page is secure")?
```

### expect_contains

`expect_contains(what: str, text: str, part: str)`

Fails unless a text contains a part.

```blood
bloodwright.expect_contains("the address", page.url()?, "/orders")?
```

### expect_item

`expect_item<T>(what: str, list: Vec<T>, item: T)`

Fails unless a list has an item.

```blood
bloodwright.expect_item("the names", page.locator("li").all_texts()?, "Ada")?
```

### expect_length

`expect_length<T>(what: str, list: Vec<T>, want: u64)`

Fails unless a list has this many items.

```blood
bloodwright.expect_length("the names", page.locator("li").all_texts()?, 3)?
```

### expect_above, expect_at_least, expect_below, expect_at_most

- `expect_above<T>(what: str, got: T, limit: T)`
- `expect_at_least<T>(what: str, got: T, limit: T)`
- `expect_below<T>(what: str, got: T, limit: T)`
- `expect_at_most<T>(what: str, got: T, limit: T)`

Compares two values by their order.

```blood
let n = page.locator("li").count()?
bloodwright.expect_above("the count", n, 1)?
bloodwright.expect_at_least("the count", n, 2)?
bloodwright.expect_below("the count", n, 10)?
bloodwright.expect_at_most("the count", n, 9)?
```

### expect_close

`expect_close(what: str, got: f64, want: f64, within: f64 = 0.005)`

Fails unless two numbers are nearer than `within`, which is 0.005 by default.

```blood
bloodwright.expect_close("the total", 0.1 + 0.2, 0.3)?
```

### fail_check

`fail_check(detail: str)`

Fails with your message. Use it to write a check of your own.

```blood
if page.locator("li").count()? % 2 == 1 { bloodwright.fail_check("an odd number of items")? }
```

### must

`must<T, F>(what: str, r: Result<T, F>) -> T`

The value of a call that fails with another error type, whose failure becomes one of the test.

```blood
bloodwright.must("the note", try std.sys.Fs.write("note.txt", std.bytes.of_str("hello")))?
```

## Try again

### poll

`poll<T>(holds: T -> bool, options: PollOptions?, read: () -> T fails E) -> T`

Reads a value again and again until a closure says yes, and gives the value.

```blood
let count = bloodwright.poll({ n => n > 2 }) { page.eval<u64>("items.length")? }?
```

### poll_equal

`poll_equal<T>(want: T, options: PollOptions?, read: () -> T fails E)`

Reads a value until it equals `want`.

```blood
bloodwright.poll_equal(3) { page.eval<u64>("items.length")? }?
```

### to_pass

`to_pass<T>(options: PollOptions?, body: () -> Result<T, Error>) -> T`

Runs a whole block again until nothing in it fails, and gives its value. Without a `timeout_ms` it goes on until the test ends.

```blood
bloodwright.to_pass(timeout_ms: .Some(10_000)) { try {
    page.reload()?
    page.locator("#state").with_timeout(200).expect(.Text("done"))?
} }?
```

### PollOptions

How often and how long to try.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `timeout_ms` | `Option<u64>` | `.None` | `None`: what the project says in `expect.timeout` or `expect.toPass.timeout`. When it says nothing: 5 seconds for `poll` and `poll_equal`, and without an end for `to_pass`, which then ends with the test. 0: without an end. |
| `intervals_ms` | `Vec<u64>` | `[100, 250, 500, 1_000]` | The pauses between two tries. The last one is used again and again. `to_pass` takes those of `expect.toPass.intervals` in the project, unless these are others than here. |
| `message` | `str` | `""` | Goes before the message of a failure. |

```blood
bloodwright.poll_equal(3, bloodwright.PollOptions { timeout_ms: .Some(2_000), message: "the items" }) { page.eval<u64>("items.length")? }?
```

## Soft checks

A soft check that fails lets the test go on. The test then fails at its end, with all of them.

### soft

`soft(r: Result<(), Error>)` needs `Test`

Notes a failure and goes on. Takes any check.

```blood
bloodwright.soft(try page.expect(.Title("Inbox")))
```

### soft_value

`soft_value<T>(r: Result<T, Error>) -> Option<T>` needs `Test`

The same for a call that gives a value. `None` when it has failed.

```blood
let total = bloodwright.soft_value(try page.locator("#total").text())
```

### Checks.locator, Checks.not_locator

- `Checks.locator(l: Locator, check: Check)` needs `Test`
- `Checks.not_locator(l: Locator, check: Check)` needs `Test`

`Locator.expect` and `expect_not` with the rules of a `Checks`.

```blood
let quick = bloodwright.Checks { timeout_ms: .Some(500), soft: true }
quick.locator(page.locator("#total"), .Text("12 EUR"))?
quick.not_locator(page.locator("#spinner"), .Visible)?
```

### Checks.page, Checks.not_page

- `Checks.page(p: Page, check: PageCheck)` needs `Test`
- `Checks.not_page(p: Page, check: PageCheck)` needs `Test`

`Page.expect` and `expect_not` with these rules.

```blood
let quick = bloodwright.Checks { timeout_ms: .Some(500) }
quick.page(page, .Title("Inbox"))?
quick.not_page(page, .Title("Error"))?
```

### Checks.equal, Checks.that

- `Checks.equal<T>(what: str, got: T, want: T)` needs `Test`
- `Checks.that(holds: bool, what: str)` needs `Test`

`expect_equal` and `expect_true` with these rules.

```blood
let gentle = bloodwright.Checks { soft: true }
gentle.equal("the count", page.locator("li").count()?, 3)?
gentle.that(page.url()?.contains("/inbox"), "the inbox is open")?
```

### Checks.response_ok, Checks.response_not_ok

- `Checks.response_ok(r: ApiResponse)` needs `Test`
- `Checks.response_not_ok(r: ApiResponse)` needs `Test`

Checks the status of an [`ApiResponse`](api-requests.md#apiresponse) with these rules.

```blood
let gentle = bloodwright.Checks { soft: true }
gentle.response_ok(api.get("/health")?)?
gentle.response_not_ok(api.get("/missing")?)?
```

### Checks.outcome

`Checks.outcome(r: Result<(), Error>)` needs `Test`

Applies these rules to a check of your own.

```blood
let gentle = bloodwright.Checks { soft: true, message: "the bill" }
gentle.outcome(try bloodwright.expect_close("the total", 1.0, 1.001))?
```

### Checks

Rules for a group of checks.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `timeout_ms` | `Option<u64>` | `.None` | How long a check waits. `None`: as long as its locator or page does. |
| `soft` | `bool` | `false` | Whether the test goes on when a check fails, as with `soft`. |
| `message` | `str` | `""` | Goes before the message of a failure. |
| `options` | `ExpectOptions` | `ExpectOptions {}` | How a text is compared. |

```blood
let patient = bloodwright.Checks { timeout_ms: .Some(20_000), message: "after the import" }
```

## Snapshots

A snapshot check compares with a baseline file. Without a baseline it writes one and fails, so that you look at it. Set `BLOODWRIGHT_UPDATE_SNAPSHOTS=1`, or run [`bloodwright-test --update-snapshots`](../guides/test-runner.md), to accept new ones. See the [snapshot guide](../guides/writing-tests.md#compare-with-a-snapshot).

### Page.expect_screenshot, Page.expect_not_screenshot

- `Page.expect_screenshot(name: str, options: SnapshotOptions?)`
- `Page.expect_not_screenshot(name: str, options: SnapshotOptions?)`

Fails unless the page looks like the baseline `<name>.png`, or looks different from it. Takes screenshots until two in a row are the same.

```blood
page.expect_screenshot("home", bloodwright.test_snapshots())?
page.expect_not_screenshot("home-old", bloodwright.test_snapshots())?
```

### Locator.expect_screenshot, Locator.expect_not_screenshot

- `Locator.expect_screenshot(name: str, options: SnapshotOptions?, mask: Vec<Locator> = [])`
- `Locator.expect_not_screenshot(name: str, options: SnapshotOptions?)`

The same for one element.

```blood
page.locator("#chart").expect_screenshot("chart", bloodwright.test_snapshots(), [page.locator(".date")])?
page.locator("#chart").expect_not_screenshot("chart-old", bloodwright.test_snapshots())?
```

### Page.expect_own_screenshot, Locator.expect_own_screenshot

- `Page.expect_own_screenshot(options: SnapshotOptions?)`
- `Locator.expect_own_screenshot(options: SnapshotOptions?)`

The same with a name made from that of the test.

```blood
page.expect_own_screenshot()?
page.locator("#chart").expect_own_screenshot()?
```

### Png.expect_snapshot

`Png.expect_snapshot(name: str, options: SnapshotOptions?)`

Compares an image that you have with the baseline `<name>.png`.

```blood
page.screenshot()?.expect_snapshot("home", bloodwright.test_snapshots())?
```

### Page.aria_snapshot

`Page.aria_snapshot() -> str`

The page as a tree of roles and names, for `expect(.AriaSnapshot(..))` or a baseline.

```blood
let tree = page.aria_snapshot()?
```

### Page.snapshot_with_refs, RefSnapshot.locator

- `Page.snapshot_with_refs(options: RefSnapshotOptions?) -> RefSnapshot`
- `RefSnapshot.locator(ref: str) -> Option<Locator>`

The page and its frames as a tree for a reader that cannot see it, such as a language model. Each element that can be acted on has a ref such as `e12`, and `locator` finds the element again. It keeps its ref for as long as its document is there. A frame that does not answer within 2 seconds is left empty.

```blood
let seen = page.snapshot_with_refs()?
if seen.locator("e2") is .Some(found) { found.click()? }
```

### RefSnapshotOptions

| Field | Type | Default | Meaning |
|---|---|---|---|
| `of` | `Option<Locator>` | `.None` | Only this element and what is in it. |
| `depth` | `Option<u64>` | `.None` | How many levels of the tree to show. `None`: all. |
| `boxes` | `bool` | `false` | Whether each element says where it is, in CSS pixels: `[box=x,y,width,height]`. |

```blood
let top = page.snapshot_with_refs(bloodwright.RefSnapshotOptions { depth: .Some(2) })?.text.clone()
```

### RefSnapshot

| Field | Type | Meaning |
|---|---|---|
| `text` | `str` | The tree. |

```blood
let seen: bloodwright.RefSnapshot = page.snapshot_with_refs()?
```

### Locator.expect_aria_snapshot, Locator.expect_not_aria_snapshot

- `Locator.expect_aria_snapshot(name: str, options: SnapshotOptions?)`
- `Locator.expect_not_aria_snapshot(name: str, options: SnapshotOptions?)`

Compares the tree of roles and names with the baseline `<name>.aria.yml`, or fails when it still fits.

```blood
page.locator("nav").expect_aria_snapshot("nav", bloodwright.test_snapshots())?
page.locator("nav").expect_not_aria_snapshot("nav-old", bloodwright.test_snapshots())?
```

### Locator.expect_own_aria_snapshot

`Locator.expect_own_aria_snapshot(options: SnapshotOptions?)`

The same with a name made from that of the test.

```blood
page.locator("nav").expect_own_aria_snapshot()?
```

### expect_snapshot, expect_own_snapshot

- `expect_snapshot(name: str, text: str, options: SnapshotOptions?)`
- `expect_own_snapshot(text: str, options: SnapshotOptions?)`

Compares a text with the baseline `<name>.txt`, or with one named after the test.

```blood
bloodwright.expect_snapshot("menu", page.locator("nav").text()?, bloodwright.test_snapshots())?
bloodwright.expect_own_snapshot(page.locator("nav").text()?)?
```

### expect_bytes_snapshot

`expect_bytes_snapshot(name: str, bytes: [u8], options: SnapshotOptions?)`

Compares bytes with the baseline `<name>.bin`.

```blood
bloodwright.expect_bytes_snapshot("export", page.wait_for_download()?.read()?, bloodwright.test_snapshots())?
```

### test_snapshots

`test_snapshots() -> SnapshotOptions` needs `Test`

Where the running test keeps its snapshots, for the calls that take a name.

```blood
let options = bloodwright.test_snapshots()
```

### snapshot_path, snapshot_path_of

- `snapshot_path(name: str) -> str` needs `Test`
- `snapshot_path_of(kind: SnapshotKind, name: str) -> str` needs `Test`

The path of a baseline. The second follows the project's `snapshotPathTemplate`.

```blood
let path = bloodwright.snapshot_path("menu.png")
let same = bloodwright.snapshot_path_of(.Screenshot, "menu")?
```

### SnapshotOptions

Where baselines are, how much may differ, and how the picture is taken.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `dir` | `str` | `""` | The folder of the baselines. Empty: `$BLOODWRIGHT_SNAPSHOT_DIR`. |
| `results_dir` | `str` | `""` | Where a mismatch leaves its files. Empty: the folder `failures` in the baselines' folder. |
| `compare` | `CompareOptions` | `CompareOptions {}` | How much images may differ. Text and bytes must be equal. |
| `allow_motion` | `bool` | `false` | Let animations run while `expect_screenshot` takes its screenshots. |
| `show_caret` | `bool` | `false` | Show the blinking text cursor on the screenshots of `expect_screenshot`. |
| `mask` | `Vec<Locator>` | `[]` | Covers every match of these with a plain box. |
| `mask_color` | `str` | `"#ff00ff"` | The color of the boxes, as CSS writes it. |
| `style` | `str` | `""` | CSS that holds only for the picture. |
| `omit_background` | `bool` | `false` | Leave out the white background that a page without one of its own gets. |
| `scale` | `ShotScale` | `.Device` | The pixels of the picture: those of the screen, or one for each CSS pixel. |
| `clip` | `Option<Rect>` | `.None` | Only this part of the page. |
| `full_page` | `bool` | `false` | All of the page, as far as it can be scrolled. |
| `style_path` | `Vec<str>` | `[]` | Files with more CSS that holds only for the picture, from the folder on that the program runs in. `style` comes after them. |
| `project_rules` | `bool` | `true` | Whether what these options leave as it is comes from the project, `BLOODWRIGHT_PROJECT_OPTIONS`. `false`: from here, such as a `scale` of `.Device` where the project has `css`. |
| `owner` | `SnapshotOwner` | `SnapshotOwner {}` | The test that the snapshot belongs to. `test_snapshots()` and the calls on a page fill it in. |

```blood
let options = bloodwright.SnapshotOptions { full_page: true, compare: bloodwright.CompareOptions { max_diff_pixels: .Some(20) }, ..bloodwright.test_snapshots() }
```

### SnapshotKind

What kind of snapshot a file is.

| Variant | Meaning |
|---|---|
| `Snapshot` | Of a text, bytes or a `Png`. |
| `Screenshot` | Of `expect_screenshot`. |
| `Aria` | Of `expect_aria_snapshot`. |

```blood
let path = bloodwright.snapshot_path_of(bloodwright.SnapshotKind.Aria, "nav")?
```

## Images

### compare

`compare(expected: Image, actual: Image, options: CompareOptions?) -> Comparison`

Compares two images pixel by pixel.

```blood
let before = page.screenshot()?.decode()?
page.by_role("button").click()?
let after = page.screenshot()?.decode()?
let changed = !bloodwright.compare(before, after).equal
```

### Image.from_rgba

`Image.from_rgba(width: u64, height: u64, rgba: Vec<u8>) -> Image`

An image from its pixels, four bytes each.

```blood
let red = bloodwright.Image.from_rgba(1, 1, [255, 0, 0, 255])?
```

### Image.width, Image.height, Image.rgba

- `Image.width() -> u64`
- `Image.height() -> u64`
- `Image.rgba() -> [u8]`

The size and the pixels.

```blood
let image = page.screenshot()?.decode()?
let size = image.width() * image.height()
let bytes = image.rgba().len()
```

### Image.encode

`Image.encode() -> Png`

The image as a PNG.

```blood
let png = bloodwright.Image.from_rgba(1, 1, [255, 0, 0, 255])?.encode()?
```

### Image

A picture as pixels.

```blood
let image: bloodwright.Image = page.screenshot()?.decode()?
```

### CompareOptions

How much two images may differ and still count as equal.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `threshold` | `f64` | `0.2` | How different two colors may look before the pixel counts, from 0 (any difference counts) to 1 (none does). |
| `max_diff_pixels` | `Option<u64>` | `.None` | How many pixels may differ. Without this and `max_diff_pixel_ratio`: none. |
| `max_diff_pixel_ratio` | `Option<f64>` | `.None` | Which share of all pixels may differ, from 0 to 1. When both limits are set, both must hold. |

```blood
let loose = bloodwright.CompareOptions { threshold: 0.3, max_diff_pixel_ratio: .Some(0.01) }
```

### Comparison

What `compare` has found.

| Field | Type | Meaning |
|---|---|---|
| `equal` | `bool` | Whether the images have one size and differ within the limits. |
| `size_differs` | `bool` | Images of two sizes are never equal, whatever the limits. |
| `different_pixels` | `u64` | How many pixels differ. When the sizes differ, both images lie on one canvas that holds both, in its top left corner, and every pixel that is not in both counts. |
| `ratio` | `f64` | `different_pixels` as a share of all pixels, from 0 to 1. |
| `diff` | `Option<Image>` | The expected image, pale and gray, with the differing pixels in red. `None` when no pixel differs. |

```blood
let image = page.screenshot()?.decode()?
let result = bloodwright.compare(image, image)
let share = result.ratio
```
