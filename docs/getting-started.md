# Getting started

In this guide you install Bloodwright, write a test of a small page and run it in Chrome.

## Before you start

You need:

- **Blood 0.0.23.** The release 0.1.1 is pinned to exactly this version. With a newer Blood, run `blood toolchain install 0.0.23` and `export BLOOD_TOOLCHAIN=0.0.23` first.
- **Chrome or `chrome-headless-shell`.** The second starts faster. Bloodwright does not download a browser. You can also use [Blood Browser](guides/blood-browser.md) or [Kitesurf](guides/kitesurf.md).
- **Linux, or macOS on Apple silicon.** Windows is not supported.

On Linux, run the tests as an ordinary user. Chrome refuses to start as root.

## 1. Create a package

Make a folder `shop` with this `package.blood`:

```blood
Package {
    name: "shop"
    toolchain: "0.0.23"
    caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler]
    deps: [
        Dep { name: "bloodwright", source: .Git { url: "https://github.com/collective-sw/bloodwright.git", tag: "v0.1.1", path: "bloodwright" }, caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler] }
    ]
    grants: [
        Grant { via: ["bloodwright", "http"], caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
        Grant { via: ["bloodwright", "http", "schedule"], caps: [.Clock] }
        Grant { via: ["bloodwright", "http", "tls.io"], caps: [.Fs, .Net] }
        Grant { via: ["bloodwright", "tls"], caps: [.Fs] }
    ]
}
```

`caps` is what your package may do, and `grants` passes a part of it on to the packages that Bloodwright uses. The [README](../README.md#what-the-capabilities-are-for) says what each one is for.

Then fetch everything:

```sh
cd shop
blood pkg lock
```

The development version needs Blood 0.0.28. To follow it, write `branch: "main"` in place of the `tag`, `toolchain: "0.0.28"`, and `source: .Blood` in each `Grant`, as in `Grant { via: ["bloodwright", "http"], source: .Blood, caps: [...] }`. The [releases page](https://github.com/collective-sw/bloodwright/releases) lists the tags.

## 2. Write a test

Save this as `shop/cart_tests.blood`:

```blood
namespace shop

const CART: str = r#"<title>Cart</title>
<h1>Your cart</h1>
<label>Item <input id="item"></label> <button onclick="add()">Add</button>
<ul id="items"></ul>
<script>
    function add() {
        const row = document.createElement("li")
        row.textContent = item.value
        items.append(row)
    }
</script>"#

@tag("chrome")
test "an item goes into the cart" {
    provide { bloodwright.ChromeTest } {
        bloodwright.page_test("an item goes into the cart") { page => try {
            page.set_content(CART)?
            page.by_label("Item").fill("Tea")?
            page.by_role("button").named("Add").click()?
            page.locator("#items li").expect(.Text("Tea"))?
        } }?
    }
}
```

- `provide { bloodwright.ChromeTest }` starts Chrome, and stops it when the block ends.
- `page_test` opens a page with cookies and storage of its own. When the test fails, it says what the page showed.
- `by_label` and `by_role` find elements as a person does. `fill` and `click` wait until the element is ready.
- `expect` waits until the check holds, so the test never sleeps.
- `?` passes an error on, which ends the test.

The test sets the content itself, so it needs no server. For your own app, use `page.goto("http://127.0.0.1:3000/")?`.

## 3. Run it

Say where Chrome is, unless it is in one of the usual places, and run the tests:

```sh
export BLOODWRIGHT_CHROME=/path/to/chrome-headless-shell
blood test
```

It ends with `passed=1 failed=0`.

To see a failure, change `"Tea"` in the last check to `"Coffee"` and run it again. The message names the check, the element, and the text that was there.

## 4. Install the test runner

`blood test` is enough to run tests. `bloodwright-test` adds retries, projects, a web server for your app, reports and a UI mode. Download it from a release:

```sh
version=0.1.1 target=linux-x64    # or macos-arm64
curl -fsSLO "https://github.com/collective-sw/bloodwright/releases/download/v$version/bloodwright-$version-$target.tar.gz"
tar -xzf "bloodwright-$version-$target.tar.gz"
export PATH="$PWD/bloodwright-$version-$target/bin:$PATH"
```

Or build it in a copy of the Bloodwright repository:

```sh
blood build runner.main --release -o bloodwright-test
blood build codegen.main --release -o bloodwright-codegen
blood build mcp_server.main --release -o bloodwright-mcp
```

Then run it in `shop`:

```sh
bloodwright-test
```

## When something goes wrong

| Message | What to do |
|---|---|
| `could not start Chrome: no executable found` | Set `BLOODWRIGHT_CHROME` to the full path of the program |
| Chrome ends at once on Linux | Do not run as root. Start the program by hand once to see which system library is missing |
| `matched 3 elements` | A locator means one element. Narrow it, or add `.first()` or `.nth(i)`. See [locators](guides/locators.md) |
| `timed out after 5000ms; element was missing` | The element is not there, or the locator is wrong. See [Debug tests](guides/debugging.md) |

## Next steps

- [Write tests](guides/writing-tests.md)
- [Find elements and act on them](guides/locators.md)
- [Run tests](guides/test-runner.md)
- [API reference](api/README.md)
