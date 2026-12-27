# Find elements and act on them

This guide helps you choose locators that survive a redesign, and explains what each action waits for.

## Choose a locator

A locator says how to find an element. Take the first of these that fits:

| Locator | Finds | Use it for |
|---|---|---|
| `page.by_role("button").named("Save")` | By role and accessible name | Buttons, links, headings, dialogs, table rows |
| `page.by_label("Email")` | A form field by its label | Forms |
| `page.by_placeholder("Search")` | A field by its placeholder | Fields without a label |
| `page.by_text("Order sent")` | The smallest element with this text | Messages |
| `page.by_alt_text("Logo")`, `page.by_title("Close")` | By `alt` or `title` | Images, icons |
| `page.by_test_id("total")` | By `data-testid` | What has no name for a person |
| `page.locator("#total")` | By CSS selector | The rest |

These names match a part of the text, in any case. The calls that end in `_exact` want the whole text, and those that end in `_matching` take a [regular expression](../api/README.md#patterns).

## Narrow it down

A locator means **one** element. When several match, an action fails at once and says how many there were. Only `count`, `all` and the calls that name all matches accept more.

```blood
let row = page.by_role("row").filter_text("Tea")
row.by_role("button").named("Delete").click()?

page.locator("li").first().click()?
page.locator("li").nth(2).click()?
page.by_role("listitem").filter_has(page.by_role("checkbox")).expect(.Count(3))?
```

Prefer a filter to `nth`: a number breaks as soon as the order changes.

A locator is a plain value. It looks for its element each time you use it, so you can make it early and it still works after the page has drawn the element anew.

## Act

```blood
page.by_label("Name").fill("Ada")?
page.by_label("I agree").check()?
page.by_label("Size").select_option("L")?
page.by_label("Photo").set_input_files(["us.jpg"])?
page.by_role("button").named("Save").click()?
page.by_label("Search").press("Enter")?
page.locator("#card").drag_to(page.locator("#done"))?
```

`fill` replaces the text in one go. Use `press_sequentially` only when the page reacts to single keys.

[Locator](../api/locator.md#act) lists all actions and their options.

## How actions wait

Each action looks for its element and checks that it is ready, again and again, for up to 5 seconds. You never need to sleep.

| Action | Waits until the element is there and |
|---|---|
| `click` | visible, enabled, at rest, and not covered by another element. It scrolls there when it has to |
| `fill` | visible, enabled and not `readonly` |
| `press` | able to take the focus |
| `text`, `attr`, `value` | nothing more |
| `count`, `all_texts`, `is_visible` | they do not wait at all |

- **Enabled** means not `disabled`, and not inside something with `aria-disabled="true"`.
- **At rest** means at the same place from one frame to the next.
- **After a click that leads to another page**, `click` returns at once. The next call waits by itself.
- **What waiting cannot mend fails at once:** several matches, a selector that is not valid, or a `fill` of something that takes no text.

`count` and `is_visible` answer at once, so do not build a check from them. Write `expect(.Count(3))` or `expect(.Visible)`, which wait.

Change the limit for one element or for a page:

```blood
page.by_text("Report ready").with_timeout(30_000).wait_for()?
let patient = page.with_timeout(20_000)
patient.by_role("button").named("Export").click()?
```

## Frames and shadow roots

Open shadow roots are searched without any help. For an iframe, go through its element:

```blood
page.frame_locator("#payment").by_label("Card number").fill("4242 4242 4242 4242")?
```

## Pop ups, downloads and dialogs

Do the action first, then ask for what came of it:

```blood
page.by_text("Open the map").click()?
let map = page.wait_for_popup()?
map.expect(.Title("Map"))?
```

Downloads are refused unless the context allows them:

```blood
let context = bloodwright.new_context_with(accept_downloads: true)?
let page = context.new_page()?
page.goto("http://127.0.0.1:3000/guests")?
page.by_text("Export").click()?
page.wait_for_download()?.save_as("export.csv")?
```

In a `page_test`, pass `context: bloodwright.ContextOptions { accept_downloads: true }`, or set `acceptDownloads` in the [config file](test-runner.md#options-under-use).

Dialogs are dismissed at once, so none can hang a test. To accept one, say so before the action that opens it:

```blood
page.on_dialog(.Accept)?
page.by_role("button").named("Delete").click()?
```

## Next

- [Locator reference](../api/locator.md)
- [Events reference](../api/events.md)
- [Record a test](codegen.md), which finds locators for you
