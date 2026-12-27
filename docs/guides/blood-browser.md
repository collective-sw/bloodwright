# Use Blood Browser

[Blood Browser](https://bloodbrowser.context.dev) is a headless browser written in Blood. It is one program of about 26 MB, and Bloodwright can start it in place of Chrome. It is young, so use it for pages that work in it, and keep Chrome for the rest.

## Install it

Bloodwright does not download it. With Node 20 or later:

```sh
npm install -g @context-dot-dev/blood-browser
```

Its [install guide](https://bloodbrowser.context.dev/docs/install) has the ways without npm. There are programs for Linux and for macOS on Apple silicon. These pages were tested with version 0.1.3 on Linux.

## Start it

Name it as the `channel`:

```blood
provide { std.sys.Host, bloodwright.Wire.Launch(bloodwright.LaunchOptions { channel: "blood-browser" }), bloodwright.Browser.Live } {
    let page = bloodwright.new_context()?.new_page()?
    page.goto("https://example.com/")?
}
```

Bloodwright looks for `blood-browser` on the `PATH`, in `~/.local/bin` and in `/usr/local/bin`. For another place, set `executable` as well.

To run tests in it without a change, name the program in the environment. Its file name must be `blood-browser`:

```sh
BLOODWRIGHT_CHROME="$(command -v blood-browser)" blood test
```

For `bloodwright-test`, set `"channel": "blood-browser"` in `use`, for all tests or for one project.

`args` takes the [flags of Blood Browser](https://bloodbrowser.context.dev/docs/flags) and not those of Chrome. Bloodwright starts it with `serve --cdp`, which refuses a flag that it does not know.

## What is different

- There is no window, so `headless: false`, `--headed` and `--debug` do not work.
- `browser_name()` is `"chromium"` and `version()` says `Chrome/...`, because Blood Browser gives itself out as Chrome.
- `goto` of a frame to an address that nobody answers ends with a timeout, and not at once with the reason. `goto` of a page says the reason.
- `goto` can return before a page that sends the browser on from a script has done so. Wait for the page that you expect.
- `route.fetch()` ends with a timeout. `fulfill`, `continue_with`, `abort` and `fallback` work.
- `wait_for_popup` does not see a window that a form opens by name (`target="name"`). It sees those of `target="_blank"` and `window.open`.
- A WebSocket that breaks gives no `SocketError`.
- With `--site-per-process` in `args`, frames of other sites are not found by their name. Without it they are.
- It makes no WebM videos. Record with `VideoFormat.MotionJpeg`.
- Pages from files (`file://`) have no `localStorage`.
- A recording can lack the body of an answer that the browser no longer has.
- `accept_downloads` needs a browser that this connection has started, or a `downloads_dir`.
- Pages can look different from Chrome, so keep snapshots of pictures apart.

Of the 474 tests that Bloodwright runs in Chrome, about 385 pass in Blood Browser 0.1.3. Some of the others check what only Chrome has, such as its flags and exact messages. The rest are gaps: those above, code coverage, the inspector, frames in a process of their own, and small differences.

Blood Browser has a list of its own [limits](https://bloodbrowser.context.dev/docs/about/limitations).
