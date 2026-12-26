# API requests

Send HTTP requests without a page, to test an API or to prepare data for a test. These calls need the `Http` layer, which [`ChromeTest` and `ApiTest`](launching.md#bundles) have.

An answer with a status such as 404 is not an error, unless you set `fail_on_status`.

## A client of its own

### new_api_context

`new_api_context(options: ApiOptions?) -> ApiContext`

A client with its own cookies. It has nothing to do with the browser.

```blood
let api = bloodwright.new_api_context(base_url: "http://127.0.0.1:8080/", headers: [("X-Key", "secret")])?
```

### ApiContext.get, ApiContext.head, ApiContext.delete

- `ApiContext.get(url: str, call: ApiCall?) -> ApiResponse` needs `Http`
- `ApiContext.head(url: str, call: ApiCall?) -> ApiResponse` needs `Http`
- `ApiContext.delete(url: str, call: ApiCall?) -> ApiResponse` needs `Http`

Sends a request without a body.

```blood
let orders = api.get("/orders", params: [("page", "2")])?
let there = api.head("/orders/1")?.ok()
api.delete("/orders/1")?.expect_ok()?
```

### ApiContext.post, ApiContext.put, ApiContext.patch

- `ApiContext.post(url: str, call: ApiCall?) -> ApiResponse` needs `Http`
- `ApiContext.put(url: str, call: ApiCall?) -> ApiResponse` needs `Http`
- `ApiContext.patch(url: str, call: ApiCall?) -> ApiResponse` needs `Http`

Sends a request with a [body](#apibody).

```blood
let order: Vec<str> = ["tea"]
api.post("/orders", body: bloodwright.ApiBody.json(order))?.expect_ok()?
api.put("/orders/1", body: .Text("tea"))?.expect_ok()?
api.patch("/orders/1", body: .Form([("count", "2")]))?.expect_ok()?
```

### ApiContext.fetch

`ApiContext.fetch(method: str, url: str, call: ApiCall?) -> ApiResponse`

Sends a request with any method.

```blood
let answer = api.fetch("OPTIONS", "/orders")?
```

### ApiContext.fetch_request

`ApiContext.fetch_request(request: Request, call: ApiCall?) -> ApiResponse`

Sends a request again that a page has sent.

```blood
let sent = page.wait_for_request("POST **/api/orders")?
let again = api.fetch_request(sent)?
```

### ApiContext.cookies

`ApiContext.cookies() -> Vec<Cookie>`

The cookies of the client.

```blood
let count = api.cookies().len()
```

### ApiContext.storage_state, ApiContext.save_storage_state

- `ApiContext.storage_state() -> str`
- `ApiContext.save_storage_state(path: str)` needs `std.sys.Fs`

The cookies as JSON text, or in a file that only its owner can read. A [context](context.md#saved-logins) can start with them.

```blood
let json = api.storage_state()
api.save_storage_state("ada.json")?
```

### ApiContext.dispose

`ApiContext.dispose()`

Ends the client.

```blood
api.dispose()
```

### ApiContext

A client for the API of a server.

```blood
let api: bloodwright.ApiContext = bloodwright.new_api_context()?
```

## A client that shares cookies with the browser

What a page has got goes along, and what the server sets is there for the pages. Routes do not see these requests.

### Context.request, Page.request

- `Context.request(options: ApiOptions?) -> ContextRequest`
- `Page.request(options: ApiOptions?) -> ContextRequest`

The client of a context.

```blood
let answer = context.request().get("https://shop.test/api/me")?
let same = page.request().get("https://shop.test/api/me")?
```

It has the calls of `ApiContext`:

| Call | What it does | Example |
|---|---|---|
| `ContextRequest.get(url: str, call: ApiCall?) -> ApiResponse` | Sends a `GET` request | `context.request().get("/orders")?.expect_ok()?` |
| `ContextRequest.head(url: str, call: ApiCall?) -> ApiResponse` | Sends a `HEAD` request | `let there = context.request().head("/orders/1")?.ok()` |
| `ContextRequest.post(url: str, call: ApiCall?) -> ApiResponse` | Sends a `POST` request | `context.request().post("/orders", body: .Json("{}"))?.expect_ok()?` |
| `ContextRequest.put(url: str, call: ApiCall?) -> ApiResponse` | Sends a `PUT` request | `context.request().put("/orders/1", body: .Text("tea"))?.expect_ok()?` |
| `ContextRequest.patch(url: str, call: ApiCall?) -> ApiResponse` | Sends a `PATCH` request | `context.request().patch("/orders/1", body: .Json("{}"))?.expect_ok()?` |
| `ContextRequest.delete(url: str, call: ApiCall?) -> ApiResponse` | Sends a `DELETE` request | `context.request().delete("/orders/1")?.expect_ok()?` |
| `ContextRequest.fetch(method: str, url: str, call: ApiCall?) -> ApiResponse` | Sends any method | `let answer = context.request().fetch("OPTIONS", "/orders")?` |
| `ContextRequest.fetch_request(request: Request, call: ApiCall?) -> ApiResponse` | Sends a request of a page again | `let again = context.request().fetch_request(page.wait_for_request("**/api/*")?)?` |

### ContextRequest

The client of a context.

```blood
let client: bloodwright.ContextRequest = page.request()
```

## Read the answer

### ApiResponse.ok, ApiResponse.status_text

- `ApiResponse.ok() -> bool`
- `ApiResponse.status_text() -> str`

Whether the status is from 200 to 299, and the words beside it. The number is in the field `status`.

```blood
let answer = api.get("/orders")?
let good = answer.ok()
let words = answer.status_text()
```

### ApiResponse.expect_ok, ApiResponse.expect_not_ok

- `ApiResponse.expect_ok()`
- `ApiResponse.expect_not_ok()`

Fails unless the status is from 200 to 299, or unless it is not.

```blood
api.get("/orders")?.expect_ok()?
api.get("/missing")?.expect_not_ok()?
```

### ApiResponse.json, ApiResponse.text, ApiResponse.body

- `ApiResponse.json<T>() -> T`
- `ApiResponse.text() -> str`
- `ApiResponse.body() -> Vec<u8>`

The body as a value, as text or as bytes.

```blood
let answer = api.get("/names")?
let names = answer.json<Vec<str>>()?
let text = answer.text()?
let bytes = answer.body()
```

### ApiResponse.headers, ApiResponse.headers_array

- `ApiResponse.headers() -> Vec<(str, str)>`
- `ApiResponse.headers_array() -> Vec<(str, str)>`

The headers with names in small letters, each once, or as the server has sent them.

```blood
let answer = api.get("/orders")?
let headers = answer.headers()
let raw = answer.headers_array()
```

### ApiResponse.header_value, ApiResponse.header_values

- `ApiResponse.header_value(name: str) -> Option<str>`
- `ApiResponse.header_values(name: str) -> Vec<str>`

One header, or every value of one that is there several times.

```blood
let answer = api.get("/login")?
let kind = answer.header_value("Content-Type")
let cookies = answer.header_values("set-cookie")
```

### ApiResponse.dispose

`ApiResponse.dispose()`

Forgets the answer.

```blood
api.get("/orders")?.dispose()
```

### ApiResponse

The answer to an API request.

| Field | Type | Meaning |
|---|---|---|
| `url` | `str` | Where it came from, after all redirects. |
| `status` | `u64` | The HTTP status. |

```blood
let status = api.get("/orders")?.status
```

## Types

### ApiBody.json

`ApiBody.json<T>(value: T) -> ApiBody`

A JSON body from any value with `@derive(std.Json)`.

```blood
let names: Vec<str> = ["Ada", "Bob"]
api.post("/names", body: bloodwright.ApiBody.json(names))?.expect_ok()?
```

### ApiPart.text, ApiPart.file

- `ApiPart.text(name: str, value: str) -> ApiPart`
- `ApiPart.file(name: str, path: str) -> ApiPart` needs `std.sys.Fs`

A field or a file of a multipart form.

```blood
let form: Vec<bloodwright.ApiPart> = [bloodwright.ApiPart.text("title", "Us"), bloodwright.ApiPart.file("photo", "photo.jpg")?]
api.post("/photos", body: .Multipart(form))?.expect_ok()?
```

### ApiOptions

The settings of a client.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `base_url` | `str` | `""` | What a relative URL is taken from, by the rules for links: from "http://127.0.0.1:8080/api/", the URL "events" is "/api/events" and "/events" is "/events". |
| `headers` | `Vec<(str, str)>` | `[]` | Headers for every request. |
| `credentials` | `Option<HttpCredentials>` | `.None` | The user name and the password for HTTP authentication. |
| `timeout_ms` | `u64` | `30_000` | For a whole call, with its redirects. Unlike in Playwright, 0 is no time at all, and not no limit. |
| `max_redirects` | `u64` | `20` | How many redirects a call follows. |
| `fail_on_status` | `bool` | `false` | Whether an answer with a status of 400 and more fails the call. |
| `cookies` | `Vec<Cookie>` | `[]` | The cookies to start with. A client that shares those of a context has no use for them. |
| `storage_state` | `str` | `""` | More cookies, in the JSON text that `ApiContext.storage_state` and Playwright write. The local storage in it is kept for the next `storage_state`. |
| `user_agent` | `str` | `""` | The `User-Agent` header. Empty: "Bloodwright", and in a client of a context that of its browser. |
| `ignore_https_errors` | `Option<bool>` | `.None` | Takes any certificate of a server, such as one that a test server has made itself. `None`: no, and in a client of a context what `Context.set_ignore_https_errors` says. |
| `proxy` | `Option<Proxy>` | `.None` | A proxy with http:// or socks5:// that all requests go through. `None`: none, and in a client of a context that of the context. |
| `client_certificates` | `Vec<ClientCertificate>` | `[]` | Certificates to show to servers that ask for one. |

```blood
let api = bloodwright.new_api_context(bloodwright.ApiOptions { base_url: "http://127.0.0.1:8080/", fail_on_status: true })?
```

### ApiCall

The settings of one request.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `headers` | `Vec<(str, str)>` | `[]` | On top of those of the client. One with the same name takes its place. |
| `params` | `Vec<(str, str)>` | `[]` | The query of the URL, by name and value. |
| `body` | `ApiBody` | `ApiBody.Empty` | What to send. |
| `timeout_ms` | `Option<u64>` | `.None` | How long the call may take. `None`: as the client says. |
| `max_redirects` | `Option<u64>` | `.None` | With 0, a redirect is the answer. |
| `max_retries` | `u64` | `0` | How often it is sent again when the connection breaks. Not for an answer of any status. |
| `fail_on_status` | `Option<bool>` | `.None` | Whether a status of 400 and more fails the call. `None`: as the client says. |

```blood
let answer = api.get("/orders", bloodwright.ApiCall { timeout_ms: .Some(2_000), max_retries: 2 })?
```

### ApiBody

The body of a request.

| Variant | Meaning |
|---|---|
| `Empty` | Nothing. |
| `Json(str)` | JSON text. `ApiBody.json` makes it from a value. |
| `Text(str)` | A plain text. |
| `Bytes(Vec<u8>)` | Any bytes. |
| `Form(Vec<(str, str)>)` | As a form without files sends it. |
| `Multipart(Vec<ApiPart>)` | As a form with files sends it. |

```blood
api.post("/notes", body: bloodwright.ApiBody.Text("hello"))?.expect_ok()?
```

### ApiPart

One part of a multipart form.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `name` | `str` | required | |
| `value` | `Vec<u8>` | required | |
| `file_name` | `str` | `""` | |
| `content_type` | `str` | `""` | Its media type, such as `image/png`. |

```blood
let part = bloodwright.ApiPart { name: "data", value: [1, 2, 3], file_name: "data.bin" }
```

### ClientCertificate

A certificate to show to a server that asks for one.

| Field | Type | Meaning |
|---|---|---|
| `origin` | `str` | The site that gets it, such as "https://127.0.0.1:8443". |
| `cert` | `str` | The certificate, and those that lead to its authority. |
| `key` | `str` | Its private key, without a passphrase. |

```blood
let certificate = bloodwright.ClientCertificate { origin: "https://127.0.0.1:8443", cert: std.sys.Fs.read_text("cert.pem")?, key: std.sys.Fs.read_text("key.pem")? }
let api = bloodwright.new_api_context(client_certificates: [certificate])?
```

### ClientCertificate.from_files

`ClientCertificate.from_files(origin: str, cert_path: str, key_path: str) -> ClientCertificate` needs `std.sys.Fs`

Reads a certificate and its key from PEM files. The key must have no passphrase.

```blood
let certificate = bloodwright.ClientCertificate.from_files("https://127.0.0.1:8443", "cert.pem", "key.pem")?
```

## Test without a server

### Http

The service behind these calls. It sends one request and gives the answer.

```blood
let now = bloodwright.Http.now_ms()
```

### Http.Fake

Answers each request with the next entry of a script. No sockets.

`Http.Fake(script: Vec<Result<HttpAnswer, HttpFailure>>)`

```blood
let script: Vec<Result<bloodwright.HttpAnswer, bloodwright.HttpFailure>> = [.Ok(bloodwright.HttpAnswer { status: 200, body: std.bytes.of_str("[]") })]
provide { std.sys.Clock.Test, bloodwright.Http.Fake(move script) } {
    let api = bloodwright.new_api_context()?
    api.get("http://shop.test/orders")?.expect_ok()?
    let sent = bloodwright.Http.FakeControl.requests()
}
```

### Http.FakeControl

Reads what the code under test sent to an `Http.Fake`. Its one call, `requests()`, gives every request, oldest first.

```blood
let script: Vec<Result<bloodwright.HttpAnswer, bloodwright.HttpFailure>> = []
provide { std.sys.Clock.Test, bloodwright.Http.Fake(move script) } { let count = bloodwright.Http.FakeControl.requests().len() }
```

### HttpRequest

A request as the `Http` service gets it.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `method` | `str` | required | The HTTP method. |
| `url` | `str` | required | The address. |
| `headers` | `Vec<(str, str)>` | required | Headers by name and value. |
| `body` | `Vec<u8>` | required | |
| `timeout_ms` | `u64` | required | |
| `way` | `HttpWay` | `HttpWay {}` | |

```blood
let request = bloodwright.HttpRequest { method: "GET", url: "http://127.0.0.1:8080/", headers: [], body: [], timeout_ms: 1_000 }
```

### HttpAnswer

An answer as the `Http` service gives it.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `status` | `u64` | required | The HTTP status. |
| `headers` | `Vec<(str, str)>` | `[]` | Headers by name and value. |
| `body` | `Vec<u8>` | `[]` | The bytes of the answer. |
| `words` | `Option<str>` | `.None` | What the server says beside the status, such as "Not Found". `None`: the usual words. |

```blood
let answer = bloodwright.HttpAnswer { status: 404 }
```

### HttpFailure

Why no answer came.

One of `TimedOut`, `Broken { detail: str }`, `Refused { detail: str }`.

```blood
let failure = bloodwright.HttpFailure.Refused { detail: "connection refused" }
```

### HttpWay

How a request gets to the server.

| Field | Type | Default |
|---|---|---|
| `proxy` | `Option<Proxy>` | `.None` |
| `any_certificate` | `bool` | `false` |
| `certificate` | `Option<ClientCertificate>` | `.None` |

```blood
let way = bloodwright.HttpWay { any_certificate: true }
```
