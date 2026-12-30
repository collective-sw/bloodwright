# Events

Blood cannot store a function that captures variables, so Bloodwright has no `page.on("console", ...)`. Instead every page keeps a log. Do the action first, then ask for the event:

- `events(kind)` gives everything so far, without waiting.
- `wait_for_event(kind)` gives the next one that was not returned before, and waits for it if it has not happened yet.

The last 1000 events of a page are kept.

## Any event

### Page.wait_for_event, Context.wait_for_event

- `Page.wait_for_event(kind: EventKind) -> Event`
- `Context.wait_for_event(kind: EventKind) -> Event`

The next event of a kind, on the page or on any page of the context.

```blood
let event = page.wait_for_event(.FrameNavigated)?
let any = context.wait_for_event(.Console)?
```

### Page.wait_for_event_where, Context.wait_for_event_where

- `Page.wait_for_event_where(kind: EventKind, fits: Event -> bool fails E) -> Event`
- `Context.wait_for_event_where(kind: EventKind, fits: Event -> bool fails E) -> Event`

The next event of a kind that fits a closure. What does not fit stays for the next wait.

```blood
let error = page.wait_for_event_where(.Console) { e => e is .Console(said) && said.kind == "error" }?
let opened = context.wait_for_event_where(.Page) { e => e is .Page(_) }?
```

### Page.events, Context.events

- `Page.events(kind: EventKind) -> Vec<Event>`
- `Context.events(kind: EventKind) -> Vec<Event>`

Everything of a kind so far, oldest first.

```blood
let loads = page.events(.Load)?.len()
let pages = context.events(.Page)?.len()
```

### Page.events_since_navigation

`Page.events_since_navigation(kind: EventKind) -> Vec<Event>`

As `events`, only those since the page last went to another document.

```blood
let errors = page.events_since_navigation(.PageError)?.len()
```

### Page.forget_events

`Page.forget_events(kind: EventKind)`

Forgets the events of a kind so far.

```blood
page.forget_events(.Console)?
```

### EventKind

A kind of event.

| Variant | Meaning |
|---|---|
| `Console` | The page wrote to the console. |
| `PageError` | The page, one of its frames or a worker has thrown, and nothing has caught it. |
| `Popup` | The page opened another page. |
| `Page` | A page was opened in the context, by the test or by another page. |
| `Dialog` | The page showed an alert, a question or a prompt. |
| `Request` | A request was sent. |
| `Response` | The headers of an answer came. |
| `Download` | The page started a download. |
| `FrameAttached` | A frame was added. |
| `FrameNavigated` | A frame shows another document, or went to another place in the same one. |
| `FrameDetached` | A frame was removed. |
| `DomContentLoaded` | The document of the page is there in full. |
| `Load` | So are its images and other parts. |
| `Worker` | The page started a worker. |
| `ServiceWorker` | A service worker started. |
| `WorkerClose` | A worker ended. |
| `WebSocket` | The page opened a WebSocket. |
| `FrameSent` | The page sent a message on a WebSocket. |
| `FrameReceived` | A message came on a WebSocket. |
| `SocketError` | A WebSocket failed. |
| `SocketClose` | A WebSocket was closed. |
| `BindingCall` | The page has called a function that `expose_function` gave it. |
| `RoutedSocket` | What `WebSocketRoute` reads. It is no event of its own. |
| `Crash` | The process of the page died. |
| `Close` | The page was closed. |
| `FileChooser` | The page has asked for files, after `catch_file_choosers`. |
| `RequestFinished` | A request is over, and all of its answer is there. |
| `RequestFailed` | A request got no answer, or it broke off. |
| `Recorded` | What the recorder reads. It is no event of its own. |

```blood
page.wait_for_event(bloodwright.EventKind.DomContentLoaded)?
```

### Event

An event, with what belongs to it.

| Variant | Meaning |
|---|---|
| `Console(ConsoleMessage)` | The page wrote to the console. |
| `PageError(PageError)` | An error that nothing caught. |
| `Popup(Page)` | The page that was opened by this one. |
| `Page(Page)` | The page that was opened. |
| `Dialog(AskedDialog)` | The page showed an alert, a question or a prompt. |
| `Request(Request)` | A request was sent. |
| `Response(Response)` | The headers of an answer came. |
| `Download(Download)` | The page started a download. |
| `FrameAttached(Frame)` | A frame was added. |
| `FrameNavigated(Frame)` | A frame shows another document or place. |
| `FrameDetached(Frame)` | A frame was removed. |
| `DomContentLoaded` | The document is there in full. |
| `Load` | So are its images and other parts. |
| `Worker(Worker)` | The page started a worker. |
| `ServiceWorker(Worker)` | A service worker started. |
| `WorkerClose` | A worker ended. |
| `WebSocket(WebSocket)` | The page opened a WebSocket. |
| `FrameSent(SocketData)` | The page sent a message on a WebSocket. |
| `FrameReceived(SocketData)` | A message came on a WebSocket. |
| `SocketError(str)` | The reason, in the words of Chrome. |
| `SocketClose` | A WebSocket was closed. |
| `BindingCall(BindingCall)` | The page called a function of the test. |
| `Crash` | The process of the page died. |
| `Close` | The page was closed. |
| `FileChooser(FileChooser)` | The page asked for files. |
| `RequestFinished(Request)` | A request is over. |
| `RequestFailed(Request)` | A request got no answer. |

```blood
if page.wait_for_event(.Popup)? is bloodwright.Event.Popup(popup) { popup.close()? }
```

## Console and errors

### Page.wait_for_console

`Page.wait_for_console(part: str) -> ConsoleMessage`

The next console message whose text contains `part`.

```blood
let said = page.wait_for_console("saved")?
```

### Page.console_messages, Context.console_messages

- `Page.console_messages() -> Vec<ConsoleMessage>`
- `Context.console_messages() -> Vec<ConsoleMessage>`

Every console message so far.

```blood
let count = page.console_messages()?.len()
let all = context.console_messages()?.len()
```

### Page.wait_for_page_error

`Page.wait_for_page_error(part: str) -> PageError`

The next uncaught error whose message contains `part`.

```blood
let error = page.wait_for_page_error("is not defined")?
```

### Page.page_errors, Context.page_errors

- `Page.page_errors() -> Vec<PageError>`
- `Context.page_errors() -> Vec<PageError>`

Every uncaught error so far. Check at the end of a test that there are none.

```blood
bloodwright.expect_true(page.page_errors()?.is_empty(), "the page has no errors")?
let all = context.page_errors()?.len()
```

### ConsoleMessage.args, ConsoleMessage.arg_handles

- `ConsoleMessage.args() -> Vec<str>`
- `ConsoleMessage.arg_handles() -> Vec<JsHandle>`

The arguments of the call, as JSON or as [handles](handles.md) in the page.

```blood
let said = page.wait_for_console("order")?
let json = said.args()?
let values = said.arg_handles().len()
```

### ConsoleMessage.page, ConsoleMessage.worker, PageError.page

- `ConsoleMessage.page() -> Option<Page>`
- `ConsoleMessage.worker() -> Option<Worker>`
- `PageError.page() -> Option<Page>`

Where it came from.

```blood
let said = page.wait_for_console("order")?
let from = said.page()
let worker = said.worker()
let origin = page.wait_for_page_error("")?.page()
```

### ConsoleMessage

A message on the console.

| Field | Type | Meaning |
|---|---|---|
| `kind` | `str` | "log", "debug", "info", "warning", "error", "dir", "table", "trace", "assert" and the other kinds of `console`. What Chrome itself reports, such as a request that failed, is one too. |
| `text` | `str` | All arguments in one line. An object is shown as `{a: 1}`, cut to its first members. |
| `location` | `Location` | Where in the source it was written. |

```blood
let text = page.wait_for_console("")?.text.clone()
```

### PageError

An error that nothing in the page has caught.

| Field | Type | Meaning |
|---|---|---|
| `message` | `str` | Without the name of the error. For a value that is not an `Error`, the value. |
| `name` | `str` | Such as "TypeError". Empty for a value that is not an `Error`. |
| `stack` | `str` | Empty for a value that is not an `Error`. |

```blood
let stack = page.wait_for_page_error("")?.stack.clone()
```

### Location

A place in a script.

| Field | Type | Meaning |
|---|---|---|
| `url` | `str` | The address. |
| `line` | `u64` | |
| `column` | `u64` | |

```blood
let line = page.wait_for_console("")?.location.line
```

## Dialogs

A dialog never blocks a test. `alert`, `confirm` and `prompt` are dismissed unless you say otherwise.

### Page.on_dialog

`Page.on_dialog(answer: DialogAnswer)`

How every dialog of the page is answered from now on. Call it before the action.

```blood
page.on_dialog(.Accept)?
page.by_role("button").named("Delete").click()?
```

### Page.wait_for_dialog

`Page.wait_for_dialog() -> Dialog`

The next dialog. It has been answered when this returns.

```blood
let question = page.wait_for_dialog()?.message.clone()
```

### Page.dialogs

`Page.dialogs() -> Vec<Dialog>`

Every dialog so far.

```blood
let count = page.dialogs()?.len()
```

### Page.open_dialog, Page.answer_dialog

- `Page.open_dialog() -> Option<Dialog>`
- `Page.answer_dialog(answer: DialogAnswer)`

The dialog that waits for an answer after `on_dialog(.Ask)`, and the answer to it. Nothing else can be done with the page until then.

```blood
page.on_dialog(.Ask)?
page.by_role("button").named("Delete").click()?
if page.open_dialog()? is .Some(dialog) { page.answer_dialog(if dialog.kind == "confirm" { .Accept } else { .Dismiss })? }
```

### AskedDialog.page

`AskedDialog.page() -> Page`

The page of a dialog that `wait_for_event(.Dialog)` gave.

```blood
if context.wait_for_event(.Dialog)? is .Dialog(asked) { asked.page().bring_to_front()? }
```

### DialogAnswer

How dialogs are answered.

| Variant | Meaning |
|---|---|
| `Dismiss` | `confirm` gives `false` and `prompt` gives `null`. This is how every page starts. |
| `Accept` | `confirm` gives `true` and `prompt` gives an empty text. |
| `AcceptWith(str)` | `confirm` gives `true` and `prompt` gives this text. |
| `Ask` | The dialog stays open until `Page.answer_dialog`. |

```blood
page.on_dialog(bloodwright.DialogAnswer.AcceptWith("Ada"))?
```

### Dialog

A dialog that a page has opened.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `kind` | `str` | required | `alert`, `confirm`, `prompt` or `beforeunload`. |
| `message` | `str` | required | The text of the dialog. |
| `default_value` | `str` | `""` | What a `prompt` had in its field to start with. |

```blood
let dialog: bloodwright.Dialog = page.wait_for_dialog()?
```

### AskedDialog

A dialog as an event gives it.

| Field | Type | Meaning |
|---|---|---|
| `kind` | `str` | "alert", "confirm", "prompt" or "beforeunload". |
| `message` | `str` | The text of the dialog. |
| `default_value` | `str` | What a `prompt` had in its field to start with. |

```blood
if page.wait_for_event(.Dialog)? is .Dialog(asked) { std.sys.Stdio.eprintln(asked.default_value) }
```

## Pop ups and new pages

### Page.wait_for_popup

`Page.wait_for_popup() -> Page`

The next page that this one has opened.

```blood
page.by_role("link").named("Terms").click()?
let terms = page.wait_for_popup()?
terms.expect(.Title("Terms"))?
```

### Context.wait_for_page

`Context.wait_for_page() -> Page`

The next page opened in the context, by the test or by another page.

```blood
let opened = context.wait_for_page()?
```

## Workers

### Page.workers, Context.service_workers

- `Page.workers() -> Vec<Worker>`
- `Context.service_workers() -> Vec<Worker>`

The web workers of a page, or the service workers of a context, that run now.

```blood
let workers = page.workers()?.len()
let service = context.service_workers()?.len()
```

### Page.wait_for_worker

`Page.wait_for_worker() -> Worker`

The next worker that the page has started.

```blood
let worker = page.wait_for_worker()?
```

### Worker.url

`Worker.url() -> str`

The address of its script.

```blood
let url = page.wait_for_worker()?.url()
```

### Worker.eval, Worker.run, Worker.eval_handle

- `Worker.eval<T>(expression: str) -> T`
- `Worker.run(script: str)`
- `Worker.eval_handle(expression: str) -> JsHandle`

Runs JavaScript in the worker, as [`Page.eval`](page.md#eval) and its kin.

```blood
let worker = page.wait_for_worker()?
let ready = worker.eval<bool>("self.ready === true")?
worker.run("self.speed = 2")?
let state = worker.eval_handle("self.state")?
```

### Worker.events, Worker.wait_for_event, Worker.wait_for_event_where

- `Worker.events(kind: EventKind) -> Vec<Event>`
- `Worker.wait_for_event(kind: EventKind) -> Event`
- `Worker.wait_for_event_where(kind: EventKind, fits: Event -> bool fails E) -> Event`

Its events: `.Console`, `.PageError` and `.WorkerClose`.

```blood
let worker = page.wait_for_worker()?
let said = worker.events(.Console)?.len()
let next = worker.wait_for_event(.Console)?
let error = worker.wait_for_event_where(.PageError) { e => e is .PageError(_) }?
```

### Worker.is_closed, Worker.wait_for_close

- `Worker.is_closed() -> bool`
- `Worker.wait_for_close()`

Whether the worker has ended, or waits until it has.

```blood
let worker = page.wait_for_worker()?
let over = worker.is_closed()?
worker.wait_for_close()?
```

### Worker

A web worker or a service worker.

```blood
let worker: bloodwright.Worker = page.wait_for_worker()?
```

## Functions that the test answers

### Page.expose_function, Context.expose_function

- `Page.expose_function(name: str)`
- `Context.expose_function(name: str)`

Gives the page, or all pages of the context, a function `name` that returns a promise.

```blood
page.expose_function("price")?
context.expose_function("user")?
```

### Page.next_binding_call

`Page.next_binding_call(name: str) -> BindingCall`

The next call that the page has made of the function.

```blood
page.expose_function("price")?
page.locator("#total").click()?
page.next_binding_call("price")?.resolve("12.5")?
```

### BindingCall.arg

`BindingCall.arg<T>(i: u64) -> T`

One argument, counted from 0 and decoded.

```blood
let item = page.next_binding_call("price")?.arg<str>(0)?
```

### BindingCall.resolve, BindingCall.reject

- `BindingCall.resolve(json: str)`
- `BindingCall.reject(message: str)`

Answers the call with a value as JSON text, or with an error.

```blood
page.next_binding_call("price")?.resolve("\"free\"")?
page.next_binding_call("price")?.reject("unknown item")?
```

### BindingCall.page, BindingCall.frame

- `BindingCall.page() -> Page`
- `BindingCall.frame() -> Option<Frame>`

Who made the call.

```blood
let call = page.next_binding_call("price")?
let from = call.page()
let inside = call.frame()?
```

### BindingCall

A call that waits for its answer.

| Field | Type | Meaning |
|---|---|---|
| `name` | `str` | The name of the function. |
| `args` | `Vec<str>` | The arguments, each as JSON. |

```blood
let call: bloodwright.BindingCall = page.next_binding_call("price")?
```
