# Use Kitesurf

[Kitesurf](https://kitesurf.dev) is Cloudflare's open source browser for agents. It has no window and runs on Cloudflare Workers, on your machine or at Cloudflare. Bloodwright connects to it in place of Chrome. It is young, so use it for pages that work in it, and keep Chrome for the rest.

## On your machine

Bloodwright does not start Kitesurf. With Docker:

```sh
docker run --rm -p 127.0.0.1:8787:8787 ghcr.io/cloudflare/kitesurf
```

Then connect to it:

```blood
provide { std.sys.Host, bloodwright.Wire.Connect("ws://127.0.0.1:8787/devtools/browser"), bloodwright.Browser.Live } {
    let page = bloodwright.new_context()?.new_page()?
    page.goto("https://example.com/")?
}
```

To run tests in it without a change, when they use `Wire.Auto`, name it in the environment:

```sh
BLOODWRIGHT_ENDPOINT=ws://127.0.0.1:8787/devtools/browser blood test
```

A Kitesurf in a container reaches a server on your machine as `host.docker.internal`, and not as `localhost`. On Linux that needs `--add-host=host.docker.internal:host-gateway` after `docker run`.

A local Kitesurf asks nobody for a password, and Cloudflare advises against opening sites with it that you do not trust. So keep its port to this machine, as above.

## At Cloudflare

Cloudflare runs Kitesurf as a part of [Browser Run](https://developers.cloudflare.com/browser-run/). You need the id of your account and an API token with the permission "Browser Rendering - Edit". `Wire.Remote` sends the token with the connection:

```blood
fn cloudflare(account: str, token: str) needs { std.sys.Net, std.sys.Dns, std.sys.Poll, std.sys.Clock, std.sys.Random, std.sys.TlsRoots } fails { bloodwright.Error } {
    let endpoint = "wss://api.cloudflare.com/client/v4/accounts/$account/browser-run/devtools/browser?browser=kitesurf"
    let options = bloodwright.RemoteOptions { headers: [("Authorization", "Bearer $token")] }
    provide { tls.Unaudited, bloodwright.Wire.Remote(endpoint, options), bloodwright.Browser.Live } {
        let page = bloodwright.new_context()?.new_page()?
        page.goto("https://example.com/")?
    }
}
```

`tls.Unaudited` is from Blood's package `tls`, which must be in the `deps` of your package: [Wire.Remote](../api/launching.md#wireremote) says how.

Read the token from the environment or a secret store, and not from the source. That browser cannot reach servers on your machine.

For a Kitesurf that you have deployed behind Cloudflare Access, send the headers `CF-Access-Client-Id` and `CF-Access-Client-Secret` in the same way.

## With the MCP server

```sh
bloodwright-mcp --cdp-endpoint http://127.0.0.1:8787
```

For the one at Cloudflare, give the `wss://` address and the token. Other users of the machine can see the arguments of a program, so do this only on a machine of your own:

```sh
bloodwright-mcp \
  --cdp-endpoint "wss://api.cloudflare.com/client/v4/accounts/$ACCOUNT_ID/browser-run/devtools/browser?browser=kitesurf" \
  --cdp-header "Authorization: Bearer $API_TOKEN"
```

## What is different

These calls fail with an error that names Kitesurf, because it would take them and do nothing:

- The mouse and the keys in a frame, so also `click`, `fill` and `press` there. Reading a frame works, and so do `dispatch_event` and `eval` in it.
- `tap` and other touches, and the browser's own drag and drop.
- `set_input_files`.
- `locale`, `timezone`, a geolocation, permissions, `set_offline`, `ignore_https_errors` and `bypass_csp`.
- Coverage of JavaScript and CSS, and screenshots with `omit_background`.

These have no error of their own, or a wait for them ends in a timeout:

- There are no pop ups. A link with `target="_blank"` opens in the same page, and `window.open` opens nothing.
- There are no dialogs. `alert` does nothing, and `confirm` and `prompt` throw in the page.
- There are no downloads and no file choosers.
- Keys that go to the page and not to an element, as with `page.press` and `page.type_text`, are lost while a field in a frame has the focus. So is a click on the `<iframe>` itself.
- Elements of some frames from the same site, above all of those without scripts, cannot be found by a locator. `eval` on its `Frame` works.
- The document of a frame can come after the `load` event of the page. Wait for something in it.
- A page that has no address is at `https://kitesurf.local/` and not at `about:blank`.
- Pages from files (`file://`) do not open. Serve them over HTTP.
- A console message that a timer writes can arrive only after the next call to the page, so `wait_for_console` can miss its time.
- `device_scale_factor` does not make screenshots larger.
- `set_http_credentials` answers no server. Send an `Authorization` header with `set_extra_http_headers`.
- `set_extra_http_headers` reaches documents, and not what the scripts of a page fetch.
- `document.cookie` does not show a cookie that a server or `add_cookies` has set until the page is loaded again. The requests of the page have it at once.
- There is no window, so `pause()` returns at once, and there is no inspector to record in.
- `browser_name()` is `"chromium"` and `version()` says `Chrome/...`, because Kitesurf gives itself out as Chrome.
- `default_context` is a new and empty context. Nothing in Kitesurf stays when the connection ends.
- Pages can look different from Chrome, so keep snapshots of pictures apart.

Of the 484 tests that Bloodwright runs in Chrome, about 185 pass in Kitesurf (version of December 2026, built from its source, with the pages served over HTTP). Most of the others need something from this list, and many check only one such thing among others that work. These pages were not tested with the Kitesurf that Cloudflare hosts.

Cloudflare has a list of [what Kitesurf supports](https://developers.cloudflare.com/browser-run/kitesurf/).
