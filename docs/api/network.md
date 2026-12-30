# Network

Watch what a page sends, answer its requests yourself, and replay recorded traffic. URL patterns are [globs](README.md#patterns), with a method in front when only that one counts: `**/api/*` or `POST **/api/orders`.

To call an HTTP API without a page, see [API requests](api-requests.md).

## Watch requests

Call a wait after the action that causes the request. Each call returns the oldest one that was not returned before.

### Page.wait_for_request

`Page.wait_for_request(pattern: str) -> Request`

The next request that fits.

```blood
page.by_role("button").named("Save").click()?
let sent = page.wait_for_request("POST **/api/orders")?
```

### Page.wait_for_response

`Page.wait_for_response(pattern: str) -> Response`

The answer to the next request that fits, once its status is known.

```blood
let answer = page.wait_for_response("**/api/orders")?
```

### Page.wait_for_request_finished

`Page.wait_for_request_finished(pattern: str) -> Request`

The next request that fits and is over, with all of its answer there.

```blood
let done = page.wait_for_request_finished("**/api/orders")?
```

### Page.wait_for_request_failed

`Page.wait_for_request_failed(pattern: str) -> Request`

The next request that fits and got no answer.

```blood
let lost = page.wait_for_request_failed("**/api/orders")?
```

### Page.wait_for_request_where, Page.wait_for_response_where

- `Page.wait_for_request_where(fits: Request -> bool fails E) -> Request`
- `Page.wait_for_response_where(fits: Response -> bool fails E) -> Response`

The next request or answer that fits a closure.

```blood
let sent = page.wait_for_request_where() { r => r.method == "POST" && r.url.ends_with("/save") }?
let bad = page.wait_for_response_where() { r => r.status >= 400 }?
```

### Page.requests, Page.responses, Page.failed_requests

- `Page.requests(pattern: str) -> Vec<Request>`
- `Page.responses(pattern: str) -> Vec<Response>`
- `Page.failed_requests(pattern: str) -> Vec<Request>`

All requests, answers or failed requests so far, oldest first. Does not wait.

```blood
let calls = page.requests("**/api/**")?.len()
let answers = page.responses("**/api/**")?.len()
let failures = page.failed_requests("**")?.len()
```

### Page.forget_requests

`Page.forget_requests()`

Forgets all requests so far, so that the waits see only those to come.

```blood
page.forget_requests()?
```

### Context.service_worker_requests

`Context.service_worker_requests(pattern: str) -> Vec<Request>`

The requests that the context's service workers have sent.

```blood
let calls = context.service_worker_requests("**/api/**")?.len()
```

## Request

### Request.headers, Request.all_headers, Request.headers_array

- `Request.headers() -> Vec<(str, str)>`
- `Request.all_headers() -> Vec<(str, str)>`
- `Request.headers_array() -> Vec<(str, str)>`

The headers the page has set, every header as it went over the network, or those with their spelling and repeats.

```blood
let request = page.wait_for_request("**/api/*")?
let own = request.headers()
let all = request.all_headers()?
let raw = request.headers_array()?
```

### Request.header_value

`Request.header_value(name: str) -> Option<str>`

One header, in any case.

```blood
let kind = page.wait_for_request("**/api/*")?.header_value("Content-Type")?
```

### Request.json, Request.form, Request.post_data_bytes

- `Request.json<T>() -> T`
- `Request.form() -> Vec<(str, str)>`
- `Request.post_data_bytes() -> Option<Vec<u8>>`

The body as JSON, as the fields of a form, or as bytes. As text it is in the field `post_data`.

```blood
let request = page.wait_for_request("POST **/api/*")?
let names = request.json<Vec<str>>()?
let fields = request.form()
let bytes = request.post_data_bytes()?
```

### Request.response

`Request.response() -> Option<Response>`

Waits for the answer. `None` when the request failed without one.

```blood
let answer = page.wait_for_request("**/api/*")?.response()?
```

### Request.failure

`Request.failure() -> Option<str>`

Why the request has failed, such as `net::ERR_CONNECTION_REFUSED`.

```blood
let why = page.wait_for_request_failed("**")?.failure()?
```

### Request.resource_type, Request.is_navigation

- `Request.resource_type() -> str`
- `Request.is_navigation() -> bool`

What the page wants it for, such as `script` or `fetch`, and whether it asks for a document.

```blood
let request = page.wait_for_request("**")?
let kind = request.resource_type()
let opens = request.is_navigation()
```

### Request.number

`Request.number() -> u64`

Its place among all requests of the page, from 1.

```blood
let place = page.wait_for_request("**")?.number()
```

### Request.redirected_from, Request.redirected_to

- `Request.redirected_from() -> Option<Request>`
- `Request.redirected_to() -> Option<Request>`

The request before or after a redirect.

```blood
let request = page.wait_for_request("**/new")?
let before = request.redirected_from()?
let after = request.redirected_to()?
```

### Request.timing, Request.sizes

- `Request.timing() -> Timing`
- `Request.sizes() -> Sizes`

How long the parts took, and how many bytes went over the network.

```blood
let request = page.wait_for_request_finished("**/api/*")?
let first_byte = request.timing()?.response_start
let size = request.sizes()?.response_body
```

### Request.frame, Request.frame_id, Request.service_worker

- `Request.frame() -> Frame`
- `Request.frame_id() -> str`
- `Request.service_worker() -> Option<Worker>`

Who sent it: a frame, Chrome's id of that frame, or a service worker.

```blood
let request = page.wait_for_request("**/api/*")?
let url = request.frame()?.url()?
let id = request.frame_id()
let worker = request.service_worker()
```

### Request

A request that a page has sent.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `url` | `str` | required | The address. |
| `method` | `str` | required | The HTTP method. |
| `post_data` | `Option<str>` | required | The body as text. `None` when there is none, and also when it is larger than 1 MiB or was sent as a file or blob, which Chrome does not tell. |
| `record` | `Record` | `Record {}` | Where the browser connection has the rest. Leave it out of a `Request` of your own. |

```blood
let method = page.wait_for_request("**")?.method.clone()
```

### Timing

When the parts of a request happened, in milliseconds after `start_ms`. -1 where there was no such part.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `start_ms` | `f64` | `-1.0` | When it began, in milliseconds since 1970. |
| `domain_lookup_start` | `f64` | `-1.0` | The look for the address of the server begins. |
| `domain_lookup_end` | `f64` | `-1.0` | The address is known. |
| `connect_start` | `f64` | `-1.0` | The connection begins. |
| `secure_connection_start` | `f64` | `-1.0` | TLS begins on it. |
| `connect_end` | `f64` | `-1.0` | The connection is there. |
| `request_start` | `f64` | `-1.0` | The request is sent. |
| `response_start` | `f64` | `-1.0` | The first byte of the answer comes. |
| `response_end` | `f64` | `-1.0` | Known once the request is over. |

```blood
let time: bloodwright.Timing = page.wait_for_request_finished("**")?.timing()?
```

### Sizes

How many bytes went over the network.

| Field | Type |
|---|---|
| `request_body` | `u64` |
| `request_headers` | `u64` |
| `response_body` | `u64` |
| `response_headers` | `u64` |

```blood
let sizes: bloodwright.Sizes = page.wait_for_request_finished("**")?.sizes()?
```

## Response

### Response.ok, Response.status_text

- `Response.ok() -> bool`
- `Response.status_text() -> str`

Whether the status is from 200 to 299, and the words after it. The number is in the field `status`.

```blood
let response = page.wait_for_response("**/api/*")?
let good = response.ok()
let words = response.status_text()
```

### Response.json, Response.text, Response.body

- `Response.json<T>() -> T`
- `Response.text() -> str`
- `Response.body() -> Vec<u8>`

The body as a value, as text or as bytes. Waits until all of it is there.

```blood
let response = page.wait_for_response("**/api/names")?
let names = response.json<Vec<str>>()?
let text = response.text()?
let bytes = response.body()?
```

### Response.headers, Response.all_headers, Response.headers_array

- `Response.headers() -> Vec<(str, str)>`
- `Response.all_headers() -> Vec<(str, str)>`
- `Response.headers_array() -> Vec<(str, str)>`

The headers without those about cookies, all of them, or those with their spelling and repeats.

```blood
let response = page.wait_for_response("**/api/*")?
let some = response.headers()
let all = response.all_headers()?
let raw = response.headers_array()?
```

### Response.header_value, Response.header_values

- `Response.header_value(name: str) -> Option<str>`
- `Response.header_values(name: str) -> Vec<str>`

One header, or every value of one that is there several times.

```blood
let response = page.wait_for_response("**/login")?
let kind = response.header_value("content-type")?
let cookies = response.header_values("set-cookie")?
```

### Response.finished

`Response.finished() -> Option<str>`

Waits until all of the answer is there. `None`, or why it broke off.

```blood
let broken = page.wait_for_response("**/big.csv")?.finished()?
```

### Response.request, Response.frame, Response.frame_id

- `Response.request() -> Request`
- `Response.frame() -> Frame`
- `Response.frame_id() -> str`

The request it answers, and the frame that asked.

```blood
let response = page.wait_for_response("**/api/*")?
let method = response.request().method.clone()
let url = response.frame()?.url()?
let id = response.frame_id()
```

### Response.from_service_worker

`Response.from_service_worker() -> bool`

Whether a service worker gave the answer.

```blood
let cached = page.wait_for_response("**/app.js")?.from_service_worker()
```

### Response.server_addr, Response.security_details

- `Response.server_addr() -> Option<ServerAddr>`
- `Response.security_details() -> Option<SecurityDetails>`

The address of the server, and its certificate.

```blood
let response = page.wait_for_response("**")?
let server = response.server_addr()
let certificate = response.security_details()
```

### Response

The answer to a request, from the server or from a route.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `url` | `str` | required | The address. |
| `status` | `u64` | required | The HTTP status. |
| `record` | `Record` | `Record {}` | Where the browser connection has the rest. Leave it out of a `Response` of your own. |

```blood
let status = page.wait_for_response("**")?.status
```

### ServerAddr

Where an answer came from.

| Field | Type |
|---|---|
| `ip` | `str` |
| `port` | `u64` |

```blood
if page.wait_for_response("**")?.server_addr() is .Some(bloodwright.ServerAddr { ip, port }) { std.sys.Stdio.eprintln("$ip:$port") }
```

### SecurityDetails

The certificate of an https answer.

| Field | Type |
|---|---|
| `protocol` | `str` |
| `subject_name` | `str` |
| `issuer` | `str` |
| `valid_from` | `u64` |
| `valid_to` | `u64` |

```blood
if page.wait_for_response("**")?.security_details() is .Some(d) { bloodwright.expect_equal("the protocol", d.protocol.clone(), "TLS 1.3")? }
```

## Answer requests with a route

A route answers every request that fits its pattern, from now on. When several fit, the last one that was set counts, and those of a page come before those of its context.

### Page.route, Context.route

- `Page.route(pattern: str, reply: Reply, options: RouteOptions?)`
- `Context.route(pattern: str, reply: Reply, options: RouteOptions?)`

Answers with a fixed [`Reply`](#reply), on one page or on all pages of a context.

```blood
page.route("**/api/names", .Json("[\"Ada\"]"))?
page.route("**/*.png", .Abort)?
context.route("**/api/orders", .Fulfill { status: 503, content_type: "text/plain", body: "closed" })?
```

### Page.route_manual, Context.route_manual

- `Page.route_manual(pattern: str, options: RouteOptions?)`
- `Context.route_manual(pattern: str, options: RouteOptions?)`

Holds every request that fits until the test answers it with [`next_route`](#pagenext_route).

```blood
page.route_manual("**/api/names")?
context.route_manual("**/api/orders", times: .Some(1))?
```

### Page.next_route

`Page.next_route() -> PausedRoute`

The next request that a route holds. Call it after the action that causes the request, which must not itself wait for the answer.

```blood
page.route_manual("**/api/names")?
page.by_role("button").named("Load").click()?
page.next_route()?.fulfill(bloodwright.Fulfillment.text("Ada"))?
```

### Page.unroute, Context.unroute

- `Page.unroute(pattern: str)`
- `Context.unroute(pattern: str)`

Takes back the route with this pattern, written the same.

```blood
page.unroute("**/api/names")?
context.unroute("**/api/orders")?
```

### Page.unroute_all, Context.unroute_all

- `Page.unroute_all()`
- `Context.unroute_all()`

Takes back every route of the page, or of the context.

```blood
page.unroute_all()?
context.unroute_all()?
```

### Page.unroute_all_with, Context.unroute_all_with

- `Page.unroute_all_with(behavior: UnrouteBehavior)`
- `Context.unroute_all_with(behavior: UnrouteBehavior)`

The same, and says what becomes of held requests.

```blood
page.unroute_all_with(.Wait)?
context.unroute_all_with(.IgnoreErrors)?
```

### Reply

What a page gets for a request.

| Variant | Meaning |
|---|---|
| `Json(str)` | Status 200 with this JSON text. |
| `Fulfill { status: u64, content_type: str, body: str }` | Exactly this answer. |
| `Abort` | No answer: the request fails, as when the network is down. |
| `Continue` | The answer of the server, as if there was no route. |
| `Respond(Fulfillment)` | This answer, with headers of its own and a body of any bytes. |
| `AbortWith(AbortReason)` | No answer, for this reason. |
| `ContinueWith(Overrides)` | The answer of the server to the request with these changes. No other route sees it. |
| `Fallback` | What the route before this one says, as if this one was not there. `route` puts it on top of one with the same pattern, and does not replace that. |
| `FallbackWith(Overrides)` | The same, for the request with these changes. |
| `Hold` | The request waits for the test, which gets it from `next_route`. |
| `Ask` | What the `RouteHandler` says. Needs the layer `Browser.Answering`. |

```blood
page.route("**/api/**", bloodwright.Reply.AbortWith(.InternetDisconnected))?
```

### RouteOptions

How many requests a route is for.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `times` | `Option<u64>` | `.None` | For how many requests it is. After that, the page is as if it was not there. `None`: for all. |

```blood
page.route("**/api/names", .Abort, bloodwright.RouteOptions { times: .Some(1) })?
```

### AbortReason

Why a request fails.

One of `Failed`, `Aborted`, `TimedOut`, `AccessDenied`, `ConnectionClosed`, `ConnectionReset`, `ConnectionRefused`, `ConnectionAborted`, `ConnectionFailed`, `NameNotResolved`, `InternetDisconnected`, `AddressUnreachable`, `BlockedByClient`, `BlockedByResponse`.

```blood
page.route("**", .AbortWith(bloodwright.AbortReason.TimedOut))?
```

### UnrouteBehavior

What `unroute_all_with` does about held requests that nobody has answered.

| Variant | Meaning |
|---|---|
| `Default` | They go to the server with their route, when no other route is left. Whoever answers one after that gets an error. As `unroute_all`. |
| `Wait` | Waits until each has its answer, from another task or because its time is over, and then takes the routes away. |
| `IgnoreErrors` | As `Default`, and an answer that comes too late does nothing and is no error. |

```blood
page.unroute_all_with(bloodwright.UnrouteBehavior.Default)?
```

## Decide in code

### RouteHandler

A service that decides about each request whose route says `.Ask`. Write a layer for it and provide it before [`Browser.Answering`](launching.md#browseranswering). It cannot call the browser itself.

```blood
layer Shop: bloodwright.RouteHandler {
    fn answer(request: bloodwright.Request) -> bloodwright.Reply {
        if request.method == "DELETE" { return .Fulfill { status: 403, content_type: "text/plain", body: "no" } }
        .Continue
    }
}

test "the shop answers" {
    provide { std.sys.Host, bloodwright.Wire.Auto(bloodwright.LaunchOptions {}), Shop, bloodwright.Browser.Live, bloodwright.Browser.Answering } {
        let page = bloodwright.new_context()?.new_page()?
        page.route("**/api/**", .Ask)?
    }
}
```

## Held requests

### PausedRoute.fulfill

`PausedRoute.fulfill(answer: Fulfillment)`

Answers the request. The server is not asked.

```blood
page.next_route()?.fulfill(bloodwright.Fulfillment { status: 404 })?
```

### PausedRoute.abort

`PausedRoute.abort(reason: AbortReason = AbortReason.Failed)`

Lets the request fail.

```blood
page.next_route()?.abort(.ConnectionReset)?
```

### PausedRoute.continue_with

`PausedRoute.continue_with(changes: Overrides?)`

Sends it to the server, with changes if you like.

```blood
page.next_route()?.continue_with(bloodwright.Overrides { set_headers: [("X-Test", "1")] })?
```

### PausedRoute.fallback

`PausedRoute.fallback(changes: Overrides?)`

Leaves it to the routes set before this one, and to the server in the end.

```blood
page.next_route()?.fallback()?
```

### PausedRoute.fetch

`PausedRoute.fetch(changes: Overrides?) -> Fulfillment`

Asks the server and returns its answer, which you can change and pass on.

```blood
let held = page.next_route()?
let answer = held.fetch()?
answer.status = 500
held.fulfill(answer)?
```

### PausedRoute.fetch_with

`PausedRoute.fetch_with(options: FetchOptions?, changes: Overrides?) -> Fulfillment`

The same from this process instead of the browser, so it can follow redirects and try again. Needs the `Http` layer.

```blood
let held = page.next_route()?
held.fulfill(held.fetch_with(bloodwright.FetchOptions { max_retries: 2 })?)?
```

### Fulfillment.json, Fulfillment.text, Fulfillment.html

- `Fulfillment.json<T>(value: T) -> Fulfillment`
- `Fulfillment.text(text: str) -> Fulfillment`
- `Fulfillment.html(html: str) -> Fulfillment`

An answer with status 200 and this body.

```blood
let names: Vec<str> = ["Ada", "Bob"]
let data = bloodwright.Fulfillment.json(names)
let text = bloodwright.Fulfillment.text("Ada")
let html = bloodwright.Fulfillment.html("<h1>Ada</h1>")
```

### Fulfillment.file

`Fulfillment.file(path: str) -> Fulfillment` needs `std.sys.Fs`

An answer with the bytes of a file, and the content type that its name stands for.

```blood
page.route("**/logo.png", .Respond(bloodwright.Fulfillment.file("e2e/logo.png")?))?
```

### Fulfillment.body_json, Fulfillment.body_text

- `Fulfillment.body_json<T>() -> T`
- `Fulfillment.body_text() -> str`

The body of an answer from `fetch`.

```blood
let answer = page.next_route()?.fetch()?
let names = answer.body_json<Vec<str>>()?
let text = answer.body_text()?
```

### PausedRoute

A request that waits for the test. The field `request` has what the page sent.

| Field | Type | Meaning |
|---|---|---|
| `request` | `Request` | As the page has sent it, with the changes of the routes that it fell through. |

```blood
let url = page.next_route()?.request.url.clone()
```

### Fulfillment

An answer.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `status` | `u64` | `200` | The HTTP status. |
| `headers` | `Vec<(str, str)>` | `[]` | Headers by name and value. |
| `content_type` | `str` | `""` | Takes the place of a `Content-Type` in `headers`, unless it is empty. |
| `body` | `Vec<u8>` | `[]` | The bytes of the answer. |

```blood
let teapot = bloodwright.Fulfillment { status: 418, headers: [("X-Kind", "pot")], content_type: "text/plain" }
```

### Overrides

Changes to a request on its way to the server.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `url` | `Option<str>` | `.None` | The page does not get to know. The scheme must stay the same, or the request fails. |
| `method` | `Option<str>` | `.None` | Another HTTP method. |
| `headers` | `Option<Vec<(str, str)>>` | `.None` | All headers, in place of those that the page has set. Those that belong to the connection, such as `Host` and `Content-Length`, are the browser's own and are left out. |
| `set_headers` | `Vec<(str, str)>` | `[]` | Headers that are added, or that replace those with the same name. |
| `post_data` | `Option<Vec<u8>>` | `.None` | Another body. |

```blood
page.route("**/api/**", .ContinueWith(bloodwright.Overrides { method: .Some("GET") }))?
```

### FetchOptions

How `fetch_with` asks the server.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `max_redirects` | `u64` | `20` | How many redirects to follow. With 0, a redirect is the answer. |
| `max_retries` | `u64` | `0` | How often to ask again when the connection breaks. Not for an answer of any status. |
| `timeout_ms` | `Option<u64>` | `.None` | For all of it, with its redirects. 0 is no limit. `None` is the time of the route. |

```blood
let options = bloodwright.FetchOptions { max_redirects: 0, timeout_ms: .Some(2_000) }
```

## Fetch from the page

### Page.fetch

`Page.fetch(request: Fetch) -> Fetched`

Sends a request as a script of the page would, with its cookies, and returns the answer whatever its status. The page must be on a site.

```blood
let answer = page.fetch(bloodwright.Fetch { url: "/api/orders", method: "POST", body: .Some("{}") })?
```

### Fetch

A request to send from a page.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `url` | `str` | required | Taken from the URL of the page if it is relative, such as "/api/events". |
| `method` | `str` | `"GET"` | The HTTP method. |
| `headers` | `Vec<(str, str)>` | `[]` | Headers by name and value. |
| `body` | `Option<str>` | `.None` | What to send. |

```blood
let request = bloodwright.Fetch { url: "/api/names", headers: [("Accept", "application/json")] }
```

### Fetched

The answer to a `Fetch`.

| Field | Type | Meaning |
|---|---|---|
| `status` | `u64` | The HTTP status. |
| `url` | `str` | The address. |
| `body` | `str` | |

```blood
let body = page.fetch(bloodwright.Fetch { url: "/api/names" })?.body.clone()
```

## HAR files

### Page.route_from_har, Context.route_from_har

- `Page.route_from_har(path: str, options: HarOptions?)` needs `std.sys.Fs`
- `Context.route_from_har(path: str, options: HarOptions?)` needs `std.sys.Fs`

Answers requests from a recorded HAR file, or from a `.zip` that holds one.

```blood
page.route_from_har("e2e/shop.har")?
context.route_from_har("e2e/shop.har.zip", url: "**/api/**", not_found: .Fallback)?
```

To record a HAR file, set [`ContextOptions.record_har`](context.md#contextoptions) and end with [`close_and_save`](context.md#contextclose_and_save).

### HarOptions

Which requests a HAR file answers, and what happens to the others.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `url` | `str` | `"**"` | The requests that it is for, as in `route`. `unroute` takes the same text. |
| `not_found` | `WhenMissing` | `.Abort` | What becomes of a request that is not in the file. |
| `update` | `bool` | `false` | Answers nothing from the file. The servers answer, and `Context.close_and_save` writes the file anew with what they said. |
| `update_content` | `HarContent` | `.Attach` | Where `update` puts the bodies. |
| `update_minimal` | `bool` | `true` | Whether `update` leaves out what is not needed to answer. See `HarRecording.minimal`. |

```blood
context.route_from_har("e2e/shop.har", bloodwright.HarOptions { update: true })?
```

### WhenMissing

What becomes of a request that is not in the file.

| Variant | Meaning |
|---|---|
| `Abort` | It fails. |
| `Fallback` | The routes before have the say, and the server in the end. |

```blood
context.route_from_har("e2e/shop.har", not_found: bloodwright.WhenMissing.Abort)?
```

### HarRecording

What to record into a HAR file.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `path` | `str` | required | The file that `Context.close_and_save` writes, in place of one that is there. One that ends in ".zip" has the HAR file and the bodies in it, each as a file, and `Embed` is the same as `Attach`. |
| `url` | `str` | `"**"` | The requests to record, as in `route`. |
| `content` | `HarContent` | `.Embed` | Where the bodies go. |
| `minimal` | `bool` | `false` | Only what it takes to answer from the file: no cookies, times, sizes, addresses and pages. |

```blood
let options = bloodwright.ContextOptions { record_har: .Some(bloodwright.HarRecording { path: "e2e/shop.har", url: "**/api/**" }) }
```

### HarContent

Where the bodies of a recording go.

| Variant | Meaning |
|---|---|
| `Embed` | Into the HAR file, those that are not text as base64. |
| `Attach` | Into files beside the HAR file, named after what is in them. |
| `Omit` | Nowhere. |

```blood
let har = bloodwright.HarRecording { path: "e2e/shop.har", content: bloodwright.HarContent.Omit }
```

## Watch WebSockets

### Page.wait_for_websocket, Page.websockets

- `Page.wait_for_websocket() -> WebSocket`
- `Page.websockets() -> Vec<WebSocket>`

The next WebSocket that the page opens, or all so far.

```blood
let live = page.wait_for_websocket()?
let count = page.websockets()?.len()
```

### WebSocket.url, WebSocket.is_closed

- `WebSocket.url() -> str`
- `WebSocket.is_closed() -> bool`

Its address, and whether it is closed.

```blood
let live = page.wait_for_websocket()?
let url = live.url()
let over = live.is_closed()?
```

### WebSocket.wait_for_sent, WebSocket.wait_for_received

- `WebSocket.wait_for_sent() -> SocketData`
- `WebSocket.wait_for_received() -> SocketData`

The next message that the page has sent or received.

```blood
let live = page.wait_for_websocket()?
let question = live.wait_for_sent()?
let answer = live.wait_for_received()?
```

### WebSocket.sent, WebSocket.received

- `WebSocket.sent() -> Vec<SocketData>`
- `WebSocket.received() -> Vec<SocketData>`

All messages so far.

```blood
let live = page.wait_for_websocket()?
let questions = live.sent()?.len()
let answers = live.received()?.len()
```

### WebSocket.wait_for_close

`WebSocket.wait_for_close()`

Waits until the WebSocket is closed.

```blood
page.wait_for_websocket()?.wait_for_close()?
```

### WebSocket.events, WebSocket.wait_for_event, WebSocket.wait_for_event_where

- `WebSocket.events(kind: EventKind) -> Vec<Event>`
- `WebSocket.wait_for_event(kind: EventKind) -> Event`
- `WebSocket.wait_for_event_where(kind: EventKind, fits: Event -> bool fails E) -> Event`

Its events: `.FrameSent`, `.FrameReceived`, `.SocketError` and `.SocketClose`.

```blood
let live = page.wait_for_websocket()?
let errors = live.events(.SocketError)?.len()
let next = live.wait_for_event(.FrameReceived)?
let end = live.wait_for_event_where(.FrameReceived) { e => e is .FrameReceived(.Text(text)) && text == "end" }?
```

### WebSocket

A WebSocket that a page has opened.

```blood
let live: bloodwright.WebSocket = page.wait_for_websocket()?
```

### SocketData

One message.

One of `Text(str)`, `Binary(Vec<u8>)`.

```blood
if page.wait_for_websocket()?.wait_for_sent()? is bloodwright.SocketData.Text(text) { std.sys.Stdio.eprintln(text) }
```

## Answer WebSockets

### Page.route_websocket, Context.route_websocket

- `Page.route_websocket(pattern: str, reply: SocketReply)`
- `Context.route_websocket(pattern: str, reply: SocketReply)`

Handles the WebSockets whose URL fits, from now on. Those that are open already stay as they are.

```blood
page.route_websocket("**/live", .Mock)?
context.route_websocket("**/live", .PassThrough)?
```

### Page.wait_for_websocket_route

`Page.wait_for_websocket_route() -> WebSocketRoute`

The next WebSocket that a route is for.

```blood
page.route_websocket("**/live", .Mock)?
let live = page.wait_for_websocket_route()?
```

### WebSocketRoute.wait_for_message, WebSocketRoute.send

- `WebSocketRoute.wait_for_message() -> SocketData`
- `WebSocketRoute.send(data: SocketData)`

The next message that the page has sent, and a message to the page.

```blood
let live = page.wait_for_websocket_route()?
let question = live.wait_for_message()?
live.send(.Text("news"))?
```

### WebSocketRoute.wait_for_server_message, WebSocketRoute.send_to_server

- `WebSocketRoute.wait_for_server_message() -> SocketData`
- `WebSocketRoute.send_to_server(data: SocketData)`

The next message from the server, and a message to it. A `.Mock` has no server.

```blood
let live = page.wait_for_websocket_route()?
live.send_to_server(.Text("subscribe"))?
let news = live.wait_for_server_message()?
```

### WebSocketRoute.mock, WebSocketRoute.connect_to_server

- `WebSocketRoute.mock()`
- `WebSocketRoute.connect_to_server(pass: SocketPass?)`

Decides about a WebSocket of a route with `.Ask`: the test is the server, or the real server is asked.

```blood
page.route_websocket("**/live", .Ask)?
page.wait_for_websocket_route()?.mock()?
page.wait_for_websocket_route()?.connect_to_server(messages: false)?
```

### WebSocketRoute.close, WebSocketRoute.close_page, WebSocketRoute.close_server

- `WebSocketRoute.close(code: u64, reason: str)`
- `WebSocketRoute.close_page(code: u64, reason: str)`
- `WebSocketRoute.close_server(code: u64, reason: str)`

Closes both sides, or one. Use the code 1000, or one from 3000 to 4999.

```blood
let live = page.wait_for_websocket_route()?
live.close_page(3001, "too slow")?
live.close_server(1000, "done")?
live.close(1000, "done")?
```

### WebSocketRoute.wait_for_close, WebSocketRoute.wait_for_server_close

- `WebSocketRoute.wait_for_close() -> SocketClosed`
- `WebSocketRoute.wait_for_server_close() -> SocketClosed`

Waits until a side has closed it.

```blood
let live = page.wait_for_websocket_route()?
let code = live.wait_for_close()?.code
let reason = live.wait_for_server_close()?.reason.clone()
```

### WebSocketRoute.url

`WebSocketRoute.url() -> str`

Its address.

```blood
let url = page.wait_for_websocket_route()?.url()
```

### WebSocketRoute

A WebSocket that a route is for.

```blood
let live: bloodwright.WebSocketRoute = page.wait_for_websocket_route()?
```

### SocketReply

What becomes of the WebSockets of a route.

| Variant | Meaning |
|---|---|
| `Mock` | No server is asked. The WebSocket opens at once, and the test is the server. |
| `PassThrough` | Everything goes to the server and back. The test sees it, and can send messages of its own. |
| `Intercept` | The server is connected, but no message goes on by itself. The test takes each one and sends on what it likes. |
| `Ask` | The WebSocket stays closed until the test says what becomes of it, with `WebSocketRoute.mock` or `connect_to_server`. |

```blood
page.route_websocket("**/live", bloodwright.SocketReply.Intercept)?
```

### SocketPass

What goes on by itself between the page and the server.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `messages` | `bool` | `true` | Without this, the test takes each message, and sends on what it likes. |
| `closes` | `bool` | `true` | Without this, a side that closes is only told to the test. `close_page` and `close_server` pass it on. |

```blood
page.wait_for_websocket_route()?.connect_to_server(bloodwright.SocketPass { closes: false })?
```

### SocketClosed

How a WebSocket was closed.

| Field | Type |
|---|---|
| `code` | `u64` |
| `reason` | `str` |

```blood
let end: bloodwright.SocketClosed = page.wait_for_websocket_route()?.wait_for_close()?
```
