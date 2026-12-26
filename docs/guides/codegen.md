# Record a test

`bloodwright-codegen` opens a browser, watches what you do and writes a test in Blood. Use it for a first version, or to find a good locator.

[Getting started](../getting-started.md#4-install-the-test-runner) says how to install it. It needs a computer with a screen.

## Record

```sh
bloodwright-codegen --package shop --name "a guest is added" -o guests_tests.blood http://127.0.0.1:3000
```

1. Click, type and choose in the page as a person would. The code grows as you go.
2. Use the toolbar to add checks: that something is visible, has a text or has a value.
3. Close the browser. The test is in `guests_tests.blood`.

Without `-o`, the code is printed at the end.

## Options

| Option | What it does |
|---|---|
| `-o`, `--output FILE` | Writes the test to a file |
| `--package NAME`, `--name TEXT` | Names the package and the test |
| `--device NAME` | Emulates a device, such as `"iPhone 13"` or `"Pixel 7 landscape"` |
| `--viewport-size "1280, 720"` | Sets the size of the page |
| `--color-scheme dark`, `--lang en-GB`, `--timezone Europe/Rome`, `--geolocation "37.8,-122.4"` | Set how the browser appears to the page |
| `--save-storage FILE` | Writes the cookies and the local storage at the end |
| `--load-storage FILE` | Starts with them, so you are signed in |
| `--test-id-attribute NAME` | Uses another attribute than `data-testid` |
| `--channel NAME`, `--executable PATH` | Choose the browser |

`bloodwright-codegen --help` lists all of them.

## Record behind a login

Sign in once and keep the state, then start from it:

```sh
bloodwright-codegen --save-storage ada.json http://127.0.0.1:3000/login
bloodwright-codegen --load-storage ada.json http://127.0.0.1:3000/inbox
```

`ada.json` lets anyone in who has it. Do not commit it.

## Then make it yours

- Add checks. A recording that only clicks proves little.
- Take out steps that do not matter to the test.
- Move steps that repeat into a [helper](writing-tests.md#write-helpers).

## Record from code

A test can record too, for a tool of your own:

```blood
let recorder = context.record()?
page.by_text("Buy").click()?
recorder.watch(100)?
recorder.stop()?
let steps = bloodwright.recorded_steps(recorder.actions())
```

## Next

- [Find elements and act on them](locators.md)
- [Recording reference](../api/recording.md)
