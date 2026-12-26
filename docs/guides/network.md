# Mock the network

This guide shows how to answer the requests of a page yourself, look at what it sent, and call an HTTP API from a test.

## Answer a request

Set a route before the page asks:

```blood
page.route("**/api/guests", .Json("[{\"name\": \"Ada\"}]"))?
page.goto("http://127.0.0.1:3000/guests")?
page.locator("li").expect(.Text("Ada"))?
```

The pattern is a [glob](../api/README.md#patterns): `**` is anything, `*` anything but `/`. It can begin with a method, as in `"POST **/api/guests"`. `context.route` does the same for every page of a context.

Other answers:

```blood
page.route("**/*.png", .Abort)?
page.route("**/api/orders", .Fulfill { status: 503, content_type: "text/plain", body: "closed" })?
page.route("**/api/pay", .AbortWith(.ConnectionReset), times: .Some(1))?
page.route("**/api/**", .ContinueWith(bloodwright.Overrides { set_headers: [("X-Test", "1")] }))?
```

When several routes fit a request, the last one that you set counts.

## Change the answer of the server

Hold the request, ask the server, and pass on what you like:

```blood
page.route_manual("**/api/guests")?
page.by_role("button").named("Reload").click()?

let held = page.next_route()?
let answer = held.fetch()?
answer.status = 500
held.fulfill(answer)?
```

Held requests also let you check what a page shows while it waits.

To decide in code for each request, write a [`RouteHandler`](../api/network.md#routehandler).

## Look at what was sent

Do the action first, then ask for the request:

```blood
page.by_role("button").named("Save").click()?
let sent = page.wait_for_request("POST **/api/guests")?
bloodwright.expect_equal("the form", sent.form(), [("name", "Ada")])?

let answer = page.wait_for_response("**/api/guests")?
bloodwright.expect_equal("the status", answer.status, 201)?
```

## Record once, replay always

A HAR file holds requests with their answers. Record it against the real server:

```blood
let context = bloodwright.new_context_with(record_har: .Some(bloodwright.HarRecording { path: "tests/shop.har", url: "**/api/**" }))?
let page = context.new_page()?
page.goto("http://127.0.0.1:3000/")?
context.close_and_save()?
```

Then answer from it, without the server:

```blood
context.route_from_har("tests/shop.har", url: "**/api/**")?
```

A HAR file can hold cookies and tokens. Look at it before you commit it.

## Call an API

An API client needs no page. Use it to prepare data, or to test the API itself:

```blood
let api = bloodwright.new_api_context(base_url: "http://127.0.0.1:3000")?
api.post("/api/guests", body: .Form([("name", "Ada")]))?.expect_ok()?
```

`context.request()` gives a client that shares the cookies of a context, so it is signed in when the page is.

The client speaks HTTP/1.1 over IPv4.

## Next

- [Network reference](../api/network.md), with WebSockets
- [API requests reference](../api/api-requests.md)
