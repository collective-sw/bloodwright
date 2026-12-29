# Context

An isolated set of cookies and storage, like a fresh browser profile. Give each test its own, and tests cannot see each other's logins.

## Open and close

### new_context

`new_context() -> Context`

Opens a context. It lasts until you close it or the connection ends.

```blood
let context = bloodwright.new_context()?
```

### new_context_with

`new_context_with(options: ContextOptions) -> Context`

Opens a context with [options](#contextoptions), such as a size, a language or a device.

```blood
let context = bloodwright.new_context_with(bloodwright.ContextOptions { locale: "de-DE", timezone: "Europe/Berlin" })?
```

### new_test_context

`new_test_context(options: ContextOptions?) -> Context` needs `Test`, `std.sys.Fs`

Opens a context with the settings of the project and then your options. For [`run_test`](testing.md#run_test), which opens none itself.

```blood
let context = bloodwright.new_test_context()?
```

### default_context

`default_context(options: ContextOptions?) -> Context`

The context that the browser came with. With `LaunchOptions.profile_dir` its data is that of the profile.

```blood
let context = bloodwright.default_context()?
```

### persistent_context

`persistent_context(options: ContextOptions?) -> Context`

The default context of a browser that is there for it alone: closing it closes the browser. Needs `Wire.Launch`.

```blood
let context = bloodwright.persistent_context()?
```

### new_page

`new_page() -> Page`

Opens a page in the default context. A test is better off with a context of its own.

```blood
let page = bloodwright.new_page()?
```

### Context.new_page

`Context.new_page() -> Page`

Opens a page in this context.

```blood
let page = context.new_page()?
```

### Context.pages

`Context.pages() -> Vec<Page>`

The open pages, oldest first, with the pop ups among them.

```blood
let count = context.pages()?.len()
```

### Context.attach_pages

`Context.attach_pages()`

Takes in the tabs that the context has already, such as those that a person has opened in a browser that `Wire.Connect` joined. From then on they are among `pages`, and `close` closes them too. What happened in them before is not known.

```blood
let context = bloodwright.default_context()?
context.attach_pages()?
let count = context.pages()?.len()
```

### Context.close

`Context.close()`

Closes every page and forgets the cookies and the storage.

```blood
context.close()?
```

### Context.close_and_save

`Context.close_and_save()` needs `std.sys.Fs`

Closes the context and writes the HAR file and videos that it has [recorded](recording.md).

```blood
context.close_and_save()?
```

### Context

An isolated set of cookies and storage.

```blood
let context: bloodwright.Context = bloodwright.new_context()?
```

### ContextOptions

How a context is set up.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `viewport` | `Option<Viewport>` | `.None` | The size that every page of the context starts with. `None`: whatever the browser gives it. |
| `accept_downloads` | `bool` | `false` | Whether pages may download files, which `Page.wait_for_download` then gives. They are kept in the browser's temporary profile. `false`: every download is refused. |
| `device_scale_factor` | `Option<f64>` | `.None` | How many pixels of the screen make one CSS pixel. Needs a `viewport`. |
| `screen` | `Option<Viewport>` | `.None` | The screen that the window is on. `None`: as large as `viewport`, which it needs. |
| `is_mobile` | `bool` | `false` | Whether the `viewport`, which it needs, is that of a phone or tablet: `<meta name="viewport">` counts, and scroll bars take no room. |
| `has_touch` | `bool` | `false` | Whether the page has a touch screen. |
| `user_agent` | `str` | `""` | Empty: that of the browser. |
| `locale` | `str` | `""` | The language of the reader, such as "de-DE": of numbers and dates, and what servers are asked for. Empty: that of the machine. |
| `timezone` | `str` | `""` | The time zone, such as "Europe/Berlin". Empty: that of the machine. |
| `geolocation` | `Option<Geolocation>` | `.None` | Where the pages are, once `permissions` has `.Geolocation`. `Context.set_geolocation` moves them. |
| `permissions` | `Vec<Permission>` | `[]` | What every site may do without asking, as in `Context.grant_permissions`. |
| `media` | `Media` | `Media {}` | The wishes of the reader, as in `Page.emulate_media`. |
| `java_script` | `bool` | `true` | `false`: the pages run no script of their own. `eval` and the locators still work, but not what waits for a frame or a timer, such as `click`. |
| `base_url` | `str` | `""` | What a relative address given to `Page.goto` is relative to, such as "http://localhost:3000". |
| `storage_state` | `Option<StorageState>` | `.None` | Cookies and local storage to start with, from `Context.storage_state` or `load_storage_state`. |
| `proxy` | `Option<Proxy>` | `.None` | Where the requests of the context go, instead of `LaunchOptions.proxy`. |
| `test_id_attribute` | `str` | `""` | The attribute that `by_test_id` looks for. Empty: `data-testid`. |
| `downloads_dir` | `str` | `""` | The folder for the files of `accept_downloads`, from the root on. They stay there, under the names that `Download.path` has. Empty: the browser's temporary profile. |
| `navigation_timeout_ms` | `u64` | `30_000` | How long `goto` and the other navigations may take. |
| `extra_http_headers` | `Vec<(str, str)>` | `[]` | As `Context.set_extra_http_headers`. |
| `http_credentials` | `Option<HttpCredentials>` | `.None` | As `Context.set_http_credentials`. |
| `ignore_https_errors` | `bool` | `false` | As `Context.set_ignore_https_errors`. |
| `offline` | `bool` | `false` | As `Context.set_offline`. |
| `bypass_csp` | `bool` | `false` | As `Context.set_bypass_csp`. |
| `block_service_workers` | `bool` | `false` | As `Context.block_service_workers`. |
| `strict_selectors` | `bool` | `false` | Whether the calls of a page and of a frame with a selector, such as `page.click("button")`, fail when more than one element fits, as those of a `Locator` always do. No single call can take it back. |
| `record_har` | `Option<HarRecording>` | `.None` | Records what the pages load into a HAR file, which `Context.close_and_save` writes. |
| `record_video` | `Option<VideoRecording>` | `.None` | Records each page as a video, which `Context.close_and_save` writes. |

```blood
let options = bloodwright.ContextOptions { base_url: "http://127.0.0.1:3000", viewport: .Some(bloodwright.Viewport { width: 1280, height: 720 }) }
```

### Viewport

The size of the visible part of a page, in CSS pixels.

| Field | Type |
|---|---|
| `width` | `u64` |
| `height` | `u64` |

```blood
let options = bloodwright.ContextOptions { viewport: .Some(bloodwright.Viewport { width: 800, height: 600 }) }
```

## Devices

Ready `ContextOptions` for some devices are in `bloodwright.devices`.

### devices.desktop_chrome, devices.iphone_13, devices.ipad_10, devices.pixel_7

- `devices.desktop_chrome() -> bloodwright.ContextOptions`
- `devices.iphone_13() -> bloodwright.ContextOptions`
- `devices.ipad_10() -> bloodwright.ContextOptions`
- `devices.pixel_7() -> bloodwright.ContextOptions`

The options of one device.

```blood
let desktop = bloodwright.new_context_with(bloodwright.devices.desktop_chrome())?
let phone = bloodwright.new_context_with(bloodwright.devices.iphone_13())?
let tablet = bloodwright.new_context_with(bloodwright.devices.ipad_10())?
let android = bloodwright.new_context_with(bloodwright.devices.pixel_7())?
```

### devices.landscape

`devices.landscape(options: bloodwright.ContextOptions) -> bloodwright.ContextOptions`

The same device held sideways.

```blood
let options = bloodwright.devices.landscape(bloodwright.devices.iphone_13())
```

### device_named, device_names

- `device_named(name: str) -> Option<ContextOptions>`
- `device_names() -> Vec<str>`

The options of a device by its name, and the names there are. Add ` landscape` to a name to turn the device.

```blood
let options = bloodwright.device_named("iPhone 13 landscape") ?? bloodwright.ContextOptions {}
let names = bloodwright.device_names()
```

## Cookies

### Context.cookies, Context.cookies_for

- `Context.cookies() -> Vec<Cookie>`
- `Context.cookies_for(urls: Vec<str>) -> Vec<Cookie>`

Every cookie of the context, or those that a request to one of these URLs would take along.

```blood
let all = context.cookies()?
let shop = context.cookies_for(["https://shop.test/"])?
```

### Context.add_cookies

`Context.add_cookies(cookies: Vec<Cookie>)`

Puts cookies into the context. Call it before the first `goto` to arrive signed in.

```blood
context.add_cookies([bloodwright.Cookie { name: "session", value: "abc", domain: "shop.test" }])?
```

### Context.clear_cookies, Context.clear_cookies_where

- `Context.clear_cookies()`
- `Context.clear_cookies_where(filter: CookieFilter)`

Deletes every cookie, or those that fit a filter.

```blood
context.clear_cookies()?
context.clear_cookies_where(bloodwright.CookieFilter { name: .Some("session") })?
```

### Cookie.for_url

`Cookie.for_url(url: str, name: str, value: str) -> Cookie`

A cookie for the server and the folder of a URL.

```blood
context.add_cookies([bloodwright.Cookie.for_url("https://shop.test/", "session", "abc")?])?
```

### Cookie

One cookie.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `name` | `str` | required | The name. |
| `value` | `str` | required | The value. |
| `domain` | `str` | required | The host that gets the cookie, without a port: "localhost". With a leading dot, its subdomains get it too: ".example.com". |
| `path` | `str` | `"/"` | The paths of the site that get it. |
| `http_only` | `bool` | `false` | Hidden from the JavaScript of the page. |
| `secure` | `bool` | `false` | Sent over https only. Chrome also sends it to localhost over http. |
| `same_site` | `Option<SameSite>` | `.None` | `None`: Chrome's own rule, which is much like `Lax`. |
| `expires` | `Option<u64>` | `.None` | The end of its life, in seconds since 1970. `None`: it lasts as long as the context. |

```blood
let cookie = bloodwright.Cookie { name: "theme", value: "dark", domain: ".shop.test", same_site: .Some(.Lax) }
```

### CookieFilter

Which cookies to delete: those that fit every field that is set.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `name` | `Option<str>` | `.None` | Exactly this name. |
| `domain` | `Option<str>` | `.None` | As `Context.cookies` tells it, with the leading dot if it has one. |
| `path` | `Option<str>` | `.None` | Exactly this path. |
| `name_pattern` | `str` | `""` | Regular expressions that fit when they are found anywhere in the text, as with those of JavaScript: "^session" or "\\.shop\\.test$". Those of `regex.compile_pcre`. Empty: any. |
| `domain_pattern` | `str` | `""` | A regular expression for the domain. Empty: any. |
| `path_pattern` | `str` | `""` | A regular expression for the path. Empty: any. |

```blood
context.clear_cookies_where(bloodwright.CookieFilter { name_pattern: "^visit_" })?
```

### SameSite

Which requests from other sites a cookie goes along with.

One of `Strict`, `Lax`, `None`.

```blood
let cookie = bloodwright.Cookie { name: "a", value: "b", domain: "shop.test", same_site: .Some(bloodwright.SameSite.Strict) }
```

## Saved logins

Whoever has a saved state is signed in, so keep its file out of your repository.

### Context.storage_state

`Context.storage_state(options: StorageOptions?) -> StorageState`

The cookies and the local storage of every site that the pages have visited. Session storage is never in it.

```blood
let state = context.storage_state()?
```

### Context.set_storage_state

`Context.set_storage_state(state: StorageState)`

Puts a state in the place of the cookies and the local storage that the context has. Pages that are open see it when they look again.

```blood
context.set_storage_state(bloodwright.load_storage_state("ada.json")?)?
```

### StorageState.save

`StorageState.save(path: str)` needs `std.sys.Fs`

Writes the state to a file that only its owner can read. Playwright can read it too.

```blood
context.storage_state()?.save("ada.json")?
```

### load_storage_state

`load_storage_state(path: str) -> StorageState` needs `std.sys.Fs`

Reads such a file, for `ContextOptions.storage_state`.

```blood
let state = bloodwright.load_storage_state("ada.json")?
let context = bloodwright.new_context_with(bloodwright.ContextOptions { storage_state: .Some(state) })?
```

### StorageState.to_json, read_storage_state

- `StorageState.to_json() -> str`
- `read_storage_state(json: str) -> StorageState`

The state as JSON text, and back.

```blood
let json = context.storage_state()?.to_json()
let state = bloodwright.read_storage_state(json)?
```

### StorageState

Cookies and local storage, usually a login.

| Field | Type | Default |
|---|---|---|
| `cookies` | `Vec<Cookie>` | `[]` |
| `origins` | `Vec<OriginStorage>` | `[]` |

```blood
let empty = bloodwright.StorageState {}
```

### OriginStorage

The local storage of one site.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `origin` | `str` | required | The site, such as `https://shop.test`. |
| `local_storage` | `Vec<(str, str)>` | `[]` | Its local storage, by key and value. |
| `indexed_db` | `str` | `""` | Its IndexedDB databases, as the JSON list that Playwright writes. Empty: none, or not asked for. |

```blood
let shop = bloodwright.OriginStorage { origin: "https://shop.test", local_storage: [("user", "ada")] }
```

### StorageOptions

What `storage_state` reads.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `indexed_db` | `bool` | `false` | Whether the IndexedDB databases of the sites are part of it. Some logins are kept there, such as those of Firebase. |

```blood
let state = context.storage_state(bloodwright.StorageOptions { indexed_db: true })?
```

## Permissions and place

### Context.grant_permissions, Context.clear_permissions

- `Context.grant_permissions(permissions: Vec<Permission>, origin: str = "")`
- `Context.clear_permissions()`

Lets sites do something without asking, for one site or for all, and takes everything back.

```blood
context.grant_permissions([.Clipboard, .Notifications], "https://shop.test")?
context.clear_permissions()?
```

### Context.set_geolocation

`Context.set_geolocation(place: Option<Geolocation>)`

Tells the pages where they are. They also need `Permission.Geolocation`. `None` makes the place unknown.

```blood
context.grant_permissions([.Geolocation])?
context.set_geolocation(.Some(bloodwright.Geolocation { latitude: 52.52, longitude: 13.4 }))?
```

### Permission

What a site may do without asking.

| Variant | Meaning |
|---|---|
| `Geolocation` | Ask where the browser is. |
| `Notifications` | Show notifications. |
| `Camera` | Use the camera. |
| `Microphone` | Use the microphone. |
| `Clipboard` | Read the clipboard, and write to it without a click before. Chrome has one permission for both. |
| `Midi` | Use MIDI devices. |
| `MidiSysex` | MIDI with messages that can change the device. |
| `BackgroundSync` | Send data later, when the page is closed. |
| `Sensors` | Accelerometer, gyroscope, magnetometer and light sensor. Chrome has one permission for all. |
| `LocalFonts` | List the fonts of the computer. |
| `PaymentHandler` | Handle payments. |
| `StorageAccess` | Use its cookies inside a page of another site. |
| `LocalNetwork` | Ask servers in the local network, and on this machine. |

```blood
let options = bloodwright.ContextOptions { permissions: [bloodwright.Permission.Camera, bloodwright.Permission.Microphone] }
```

### Geolocation

A place on Earth.

| Field | Type | Default |
|---|---|---|
| `latitude` | `f64` | required |
| `longitude` | `f64` | required |
| `accuracy` | `f64` | `0.0` |

```blood
let berlin = bloodwright.Geolocation { latitude: 52.52, longitude: 13.4, accuracy: 10.0 }
```

## Network settings

Routes, HAR files and WebSockets of a context are on the [network](network.md) page.

### Context.set_extra_http_headers, Page.set_extra_http_headers

- `Context.set_extra_http_headers(headers: Vec<(str, str)>)`
- `Page.set_extra_http_headers(headers: Vec<(str, str)>)`

Sends these headers with every request of the context, or of one page. An empty list ends that.

```blood
context.set_extra_http_headers([("X-Test", "1")])?
page.set_extra_http_headers([("X-Test", "2")])?
```

### Context.set_http_credentials

`Context.set_http_credentials(credentials: Option<HttpCredentials>)`

Answers every server that asks for a name and a password.

```blood
context.set_http_credentials(.Some(bloodwright.HttpCredentials { username: "ada", password: "secret" }))?
```

### Context.set_offline

`Context.set_offline(offline: bool)`

Cuts the pages off from the network, or connects them again. Routes still answer.

```blood
context.set_offline(true)?
```

### Context.set_ignore_https_errors

`Context.set_ignore_https_errors(ignore: bool)`

Opens https sites whose certificate is not good.

```blood
context.set_ignore_https_errors(true)?
```

### Context.set_bypass_csp

`Context.set_bypass_csp(bypass: bool)`

Runs scripts that a page's `Content-Security-Policy` forbids. For documents opened after the call.

```blood
context.set_bypass_csp(true)?
```

### Context.block_service_workers

`Context.block_service_workers()`

Keeps pages from registering service workers, whose requests no route sees. It cannot be taken back.

```blood
context.block_service_workers()?
```

### HttpCredentials

A name and a password that servers ask for.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `username` | `str` | required | The user name. |
| `password` | `str` | required | The password. |
| `origin` | `Option<str>` | `.None` | The only site that gets them, such as "http://127.0.0.1:8080". `None`: every site that asks. |
| `always` | `bool` | `false` | Whether requests of `Context.request` and `new_api_context` send them before a server asks. |

```blood
let login = bloodwright.HttpCredentials { username: "ada", password: "secret", origin: .Some("http://127.0.0.1:8080") }
```

## Scripts

### Context.add_init_script

`Context.add_init_script(script: str)`

Runs a script before any script of the page, in every document that the pages open from now on.

```blood
context.add_init_script("window.isTest = true")?
```

### Context.add_init_script_file

`Context.add_init_script_file(path: str)` needs `std.sys.Fs`

The same with the JavaScript of a file.

```blood
context.add_init_script_file("e2e/mocks.js")?
```

## Timeouts

### Context.set_default_timeout, Context.set_default_navigation_timeout

- `Context.set_default_timeout(ms: u64)`
- `Context.set_default_navigation_timeout(ms: u64)`

Sets the times of all its pages, those that are open and those to come. 0 means no limit.

```blood
context.set_default_timeout(10_000)
context.set_default_navigation_timeout(60_000)
```

### Context.with_timeout, Context.with_navigation_timeout

- `Context.with_timeout(ms: u64) -> Context`
- `Context.with_navigation_timeout(ms: u64) -> Context`

Gives the same context with other times for its own waits and the pages it opens from now on.

```blood
let slow = context.clone().with_timeout(20_000)
let slower = context.clone().with_navigation_timeout(60_000)
```

## Clock

The clock of a context lets a test set the time that its pages see. All pages of a context share it. Bloodwright's own waits go by real time.

### Context.clock, Page.clock

- `Context.clock() -> Clock`
- `Page.clock() -> Clock`

The clock.

```blood
let clock = context.clock()
let same = page.clock()
```

### Clock.install

`Clock.install(time: Option<i64> = .None)`

Puts the clock in place, starting from a time or from now. Call it before the page loads.

```blood
context.clock().install(.Some(bloodwright.epoch_ms("2026-12-24T18:00:00Z")?))?
```

### Clock.pause_at

`Clock.pause_at(time: i64)`

Moves on to a time and stops there.

```blood
context.clock().pause_at(bloodwright.epoch_ms("2026-12-24T20:00:00Z")?)?
```

### Clock.resume

`Clock.resume()`

Lets the clock go on.

```blood
context.clock().resume()?
```

### Clock.run_for

`Clock.run_for(ms: u64)`

Moves on and fires every timer on the way.

```blood
context.clock().run_for(5_000)?
```

### Clock.fast_forward

`Clock.fast_forward(ms: u64)`

Moves on at once, as when a laptop is closed and opened again. A timer that was due fires once.

```blood
context.clock().fast_forward(60_000)?
```

### Clock.set_fixed_time

`Clock.set_fixed_time(time: i64)`

Makes `Date` always say this time. Timers go on.

```blood
context.clock().set_fixed_time(bloodwright.epoch_ms("2026-12-24")?)?
```

### Clock.set_system_time

`Clock.set_system_time(time: i64)`

Makes `Date` say this time now, and go on from there. No timer fires for it.

```blood
context.clock().set_system_time(bloodwright.epoch_ms("2026-12-24")?)?
```

### epoch_ms

`epoch_ms(time: str) -> i64`

The milliseconds since 1970 of a date or time.

```blood
let evening = bloodwright.epoch_ms("2026-12-24T18:30:00+01:00")?
```

### duration_ms

`duration_ms(text: str) -> u64`

The milliseconds of a duration, written as seconds, `minutes:seconds` or `hours:minutes:seconds`.

```blood
context.clock().run_for(bloodwright.duration_ms("01:30")?)?
```

### Clock

The clock of a context.

```blood
let clock: bloodwright.Clock = context.clock()
```
