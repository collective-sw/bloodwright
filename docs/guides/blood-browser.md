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

- There is no window, so `headless: false`, `--headed` and `--debug` do not work, `pause()` returns at once, and there is no inspector to record in.
- `browser_name()` is `"chromium"` and `version()` says `Chrome/...`, because Blood Browser gives itself out as Chrome.
- `wait_for_popup` does not see a window that a form opens by name (`target="name"`): the form opens in the same page. It sees those of `target="_blank"` and `window.open`. In a browser that you connect to, the new page can still be at `about:blank`, so wait for its address.
- A WebSocket that breaks gives no `SocketError`.
- After a `route.fetch()` that got no answer, the request has failed, and `fulfill` comes too late.
- Pages are not asked whether they may be left, so there is no `beforeunload` dialog.
- A mouse move to the point where the mouse already is gives no event.
- It makes no WebM videos. Record with `VideoFormat.MotionJpeg`.
- `start_tracing` works for one page, and not for the whole browser.
- Coverage says which functions ran, and not how often.
- Pages from files (`file://`) have no `localStorage`.
- An IndexedDB database that holds a `RegExp` is not seen by other pages, so a storage state lacks it.
- A locale that does not exist, and some cookies that Chrome refuses, are accepted.
- A recording lacks the bodies of a page that closed by itself.
- `accept_downloads` needs a browser that this connection has started, or a `downloads_dir`.
- Pages can look different from Chrome, so keep snapshots of pictures apart.

Of the 474 tests that Bloodwright runs in Chrome, about 415 pass in Blood Browser 0.1.3. The others check what only Chrome has, such as its process and exact messages, need a window, or meet the differences above and smaller ones.

Blood Browser has a list of its own [limits](https://bloodbrowser.context.dev/docs/about/limitations).
