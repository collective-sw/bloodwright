# Recording and debugging

Record what a test did, look at it later, and turn what you do by hand into code. The [debugging guide](../guides/debugging.md) says when to use which.

Traces, videos and HAR files hold what a test types, passwords included. Look at them before you share them.

## Traces for Playwright's trace viewer

### Context.tracing

`Context.tracing() -> Tracing`

The recorder of a context.

```blood
let tracing = context.tracing()
```

### Tracing.start, Tracing.stop

- `Tracing.start(options: TraceRecording?)`
- `Tracing.stop(path: str = "")` needs `std.sys.Fs`

Records every step in the pages of the context, and writes the recording to a `.zip` file.

```blood
context.tracing().start(snapshots: true, screenshots: true)?
page.goto("https://example.com/")?
context.tracing().stop("trace.zip")?
```

### Tracing.start_chunk, Tracing.stop_chunk

- `Tracing.start_chunk(title: str = "", name: str = "")`
- `Tracing.stop_chunk(path: str = "")` needs `std.sys.Fs`

Cuts a long recording into files of its own.

```blood
context.tracing().start()?
context.tracing().stop_chunk("first.zip")?
context.tracing().start_chunk("the second part")?
context.tracing().stop("second.zip")?
```

### Tracing.group, Tracing.group_end

- `Tracing.group(name: str, place: Option<SourcePlace> = .None)`
- `Tracing.group_end()`

Puts the steps in between into a group with a name.

```blood
context.tracing().group("sign in")?
page.by_role("button").named("Sign in").click()?
context.tracing().group_end()?
```

### Tracing

The recorder of a context.

```blood
let tracing: bloodwright.Tracing = context.tracing()
```

### TraceRecording

What a trace records beside the steps.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `screenshots` | `bool` | `false` | Pictures of the pages while they change, for the film strip. |
| `snapshots` | `bool` | `false` | How the page looks before and after each step, as a document that can be inspected. |
| `sources` | `bool` | `false` | The files that `Tracing.group` names, with their text. |
| `title` | `str` | `""` | Shown by the viewer as the name of the recording. |
| `name` | `str` | `""` | The name of the parts in the file, for several recordings that are put into one. Empty: "trace". |

```blood
context.tracing().start(bloodwright.TraceRecording { snapshots: true, title: "checkout" })?
```

### SourcePlace

A line in the source of a test.

| Field | Type | Default |
|---|---|---|
| `file` | `str` | required |
| `line` | `u64` | required |
| `column` | `u64` | `1` |

```blood
context.tracing().group("sign in", .Some(bloodwright.SourcePlace { file: "e2e/shop_tests.blood", line: 12 }))?
```

## Videos

### Page.video

`Page.video() -> Option<Video>`

The video of the page, or `None` when its context records none.

```blood
let options = bloodwright.ContextOptions { record_video: .Some(bloodwright.VideoRecording { dir: "videos" }) }
let context = bloodwright.new_context_with(options)?
let video = context.new_page()?.video()
context.close_and_save()?
```

### Video.path

`Video.path() -> str`

Where `close_and_save` writes the video.

```blood
if page.video() is .Some(video) { std.sys.Stdio.eprintln(video.path()) }
```

### Video.save_as

`Video.save_as(path: str)` needs `std.sys.Fs`

Writes the video to a path at any time.

```blood
if page.video() is .Some(video) { video.save_as("checkout.webm")? }
```

### Video.delete

`Video.delete()` needs `std.sys.Fs`

Deletes the video.

```blood
if page.video() is .Some(video) { video.delete()? }
```

### Video

The video of a page.

```blood
let video: Option<bloodwright.Video> = page.video()
```

### VideoRecording

Records every page of a context.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `dir` | `str` | required | The folder for the files, one for each page. It is made when it is not there. |
| `size` | `Option<Viewport>` | `.None` | How large the pictures may be. They keep the shape of the page. `None`: 800 by 800. |
| `format` | `VideoFormat` | `.WebM` | The format of the video. |

```blood
let recording = bloodwright.VideoRecording { dir: "videos", size: .Some(bloodwright.Viewport { width: 640, height: 480 }) }
```

### VideoFormat

The kind of file.

| Variant | Meaning |
|---|---|
| `WebM` | What Playwright writes, and what browsers play. The browser of the test encodes it, as VP9, when the file is written. |
| `MotionJpeg` | Every picture as Chrome has sent it, in a QuickTime file (`.mov`). It is written at once, is much larger, and plays in ffmpeg, VLC and QuickTime Player, but not in a browser. |

```blood
let recording = bloodwright.VideoRecording { dir: "videos", format: bloodwright.VideoFormat.MotionJpeg }
```

## Recordings that depend on the outcome

[`TestOptions.trace` and `TestOptions.video`](testing.md#testoptions) do this for a whole test. These calls are for a single context, or for a test wrapper of your own.

### Context.keep_recordings

`Context.keep_recordings(trace: RecordingMode = .On, video: RecordingMode = .Off)`

Records this context of a test, whatever the options of the test say.

```blood
context.keep_recordings(.On, .RetainOnFailure)?
```

### Context.start_recordings, TestRecordings.finish

- `Context.start_recordings(plan: RecordingPlan) -> TestRecordings`
- `TestRecordings.finish(end: RecordingEnd) -> Vec<RecordedFile>` needs `std.sys.Fs`

Starts the recordings of a plan, and at the end keeps or drops them. Gives the files that were written.

```blood
let recordings = context.start_recordings(bloodwright.RecordingPlan { trace: .RetainOnFailure, title: "checkout" })?
let files = recordings.finish(.Failed { folder: "results" })?
```

### RecordingMode

When a recording is made and kept.

| Variant | Meaning |
|---|---|
| `Off` | Never. |
| `On` | For every test. |
| `RetainOnFailure` | For every test, and kept when it fails. |
| `OnFirstRetry` | Only when a test is tried for the second time, and kept however that goes. |
| `OnAllRetries` | Whenever a test is tried again, and kept however that goes. |
| `RetainOnFirstFailure` | Only for the first try of a test, and kept when that fails. |

```blood
let options = bloodwright.TestOptions { trace: .Some(bloodwright.RecordingMode.OnFirstRetry) }
```

### RecordingPlan

What to record of a context.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `trace` | `RecordingMode` | `.Off` | When to keep a trace. |
| `video` | `RecordingMode` | `.Off` | When to keep a video. |
| `retry` | `u64` | `0` | Which try this is: 0 for the first. The runner tells it in `BLOODWRIGHT_RETRY`. |
| `title` | `str` | `""` | The name of the test, for the trace viewer. |
| `video_size` | `Option<Viewport>` | `.None` | How large the pictures of a video may be. See `VideoRecording.size`. |
| `video_format` | `VideoFormat` | `.WebM` | The format of the video. |

```blood
let plan = bloodwright.RecordingPlan { trace: .On, video: .RetainOnFailure }
```

### RecordingEnd

How a test went.

| Variant | Meaning |
|---|---|
| `Passed { folder: str }` | Writes what the modes keep of a test that passed into this folder. |
| `Failed { folder: str }` | The same for a test that failed. |
| `Drop` | Writes nothing. |

```blood
let end = bloodwright.RecordingEnd.Passed { folder: "results" }
```

### RecordedFile

A file that was kept.

| Field | Type | Meaning |
|---|---|---|
| `name` | `str` | |
| `path` | `str` | |
| `content_type` | `str` | Its media type, such as `image/png`. |

```blood
let file = bloodwright.RecordedFile { name: "trace", path: "results/trace.zip", content_type: "application/zip" }
```

### TestRecordings

Recordings that are under way.

```blood
let recordings: bloodwright.TestRecordings = context.start_recordings(bloodwright.RecordingPlan { trace: .On })?
recordings.finish(.Drop)?
```

## Pause and inspect

### Page.pause

`Page.pause(options: PauseOptions?)`

Stops the test and opens the inspector, until you press Resume. Needs a browser with a window, and returns at once without one.

```blood
page.pause()?
```

### PauseOptions

How a pause goes.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `headless` | `bool` | `false` | Pauses also when the browser has no window, where nobody can press a button. |
| `script` | `str` | `""` | JavaScript to run in the inspector when it opens. A test of a pause can press the buttons with it. |

```blood
page.pause(bloodwright.PauseOptions { headless: true, script: "document.title" })?
```

## Record actions as code

The program [`bloodwright-codegen`](../guides/codegen.md) does this for you. Use these calls to build a recorder of your own.

### Context.record

`Context.record(options: RecorderOptions?) -> CodeRecorder`

Records what a person does in the pages of the context.

```blood
let recorder = context.record()?
```

### CodeRecorder.poll, CodeRecorder.watch

- `CodeRecorder.poll()`
- `CodeRecorder.watch(ms: u64)`

Reads what has happened, at once or while waiting this long.

```blood
let recorder = context.record()?
recorder.poll()?
recorder.watch(500)?
```

### CodeRecorder.actions, CodeRecorder.clear

- `CodeRecorder.actions() -> Vec<RecordedAction>`
- `CodeRecorder.clear()`

The recorded actions, and forgetting them.

```blood
let recorder = context.record()?
let count = recorder.actions().len()
recorder.clear()
```

### CodeRecorder.goto

`CodeRecorder.goto(page: Page, url: str)`

Goes to a URL and records that.

```blood
let recorder = context.record()?
recorder.goto(page, "https://example.com/")?
```

### CodeRecorder.pages

`CodeRecorder.pages() -> Vec<Page>`

The open pages of the recording.

```blood
let count = context.record()?.pages().len()
```

### CodeRecorder.use_tool, CodeRecorder.tool

- `CodeRecorder.use_tool(tool: RecorderTool)`
- `CodeRecorder.tool() -> RecorderTool`

Changes or reads what the mouse does.

```blood
let recorder = context.record()?
recorder.use_tool(.Pick)?
let now = recorder.tool()
```

### CodeRecorder.picked

`CodeRecorder.picked() -> str`

The locator that `RecorderTool.Pick` was last used on, as code.

```blood
let code = context.record()?.picked()
```

### CodeRecorder.stop

`CodeRecorder.stop()`

Ends the recording. The actions can still be read.

```blood
let recorder = context.record()?
recorder.stop()?
```

### recorded_steps, recorded_test

- `recorded_steps(actions: Vec<RecordedAction>) -> Vec<str>`
- `recorded_test(actions: Vec<RecordedAction>, options: CodeOptions?) -> str`

The actions as lines of code, or as a whole test file.

```blood
let recorder = context.record()?
let lines = bloodwright.recorded_steps(recorder.actions())
let file = bloodwright.recorded_test(recorder.actions(), name: "buys tea")
```

### CodeRecorder.inspect

`CodeRecorder.inspect(options: CodeOptions?) -> Inspector`

Opens the inspector on this recording.

```blood
let recorder = context.record()?
let inspector = recorder.inspect()?
```

### Inspector.update, Inspector.close

- `Inspector.update() -> bool`
- `Inspector.close()`

Reads what has happened and shows it, until the window is closed.

```blood
let recorder = context.record()?
let inspector = recorder.inspect()?
while inspector.update()? { page.wait_ms(100)? }
inspector.close()?
```

### Inspector.code, Inspector.page

- `Inspector.code() -> str`
- `Inspector.page() -> Page`

The code so far, and the page of the inspector itself.

```blood
let recorder = context.record()?
let inspector = recorder.inspect()?
let code = inspector.code()
let window = inspector.page()
```

### CodeRecorder

The recording of a context.

```blood
let recorder: bloodwright.CodeRecorder = context.record()?
```

### RecorderOptions

How a recording starts.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `tool` | `RecorderTool` | `.Record` | What the mouse does to start with. |
| `follow_tabs` | `bool` | `false` | Whether tabs that the person opens in the window belong to the recording. `Context.new_page` must not be called then. |

```blood
let recorder = context.record(bloodwright.RecorderOptions { follow_tabs: true })?
```

### RecorderTool

What the mouse does in the recorded pages.

| Variant | Meaning |
|---|---|
| `Record` | Whatever the person wants, and it is recorded. |
| `Off` | The same, and nothing is recorded. |
| `Pick` | The next click picks an element, for `CodeRecorder.picked`. The page does not get it. |
| `ExpectVisible` | The next click records that the element is visible. |
| `ExpectText` | The next click records the text of the element. |
| `ExpectValue` | The next click records the value of a field, or whether a box is checked. |

```blood
let recorder = context.record(tool: bloodwright.RecorderTool.ExpectText)?
```

### RecordedAction

Something that a person did.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `page` | `u64` | required | Which page: 0 for the first, then in the order in which they came. |
| `kind` | `RecordedKind` | required | What the person did. |
| `target` | `str` | `""` | The element, as the calls that make its locator. Empty for the page itself. |

```blood
let recorder = context.record()?
for action in recorder.actions() { std.sys.Stdio.eprintln("${action.page}: ${action.target}") }
```

### RecordedKind

What a person did.

| Variant | Meaning |
|---|---|
| `Open` | The context has a new page that no page has opened. |
| `Goto(str)` | The person has gone to this address, and not by a click in the page. |
| `Reload` | Loaded the page again. |
| `Back` | Went back in the history. |
| `Forward` | Went forward in the history. |
| `Click(RecordedClick)` | Clicked an element. |
| `Fill(str)` | All the text that is in the field after the typing. |
| `SetValue(str)` | A date, a time, a color or a range. |
| `Press(str)` | A key as `press` takes it, such as "Control+K". |
| `Select(Vec<OptionChoice>, bool)` | The options that are picked now. `true` for a `<select multiple>`. |
| `Check` | Checked a box. |
| `Uncheck` | Unchecked a box. |
| `Files(Vec<str>)` | The names of the files. A page is not told where they are. |
| `Popup(u64)` | The page has opened this one. |
| `Download` | Started a download. |
| `Dialog { kind: str, message: str }` | The page showed a dialog. |
| `Close` | Closed the page. |
| `ExpectVisible` | Picked an element to check that it is visible. |
| `ExpectText(str)` | Picked an element to check its text. |
| `ExpectValue(str)` | Picked a field to check its value. |
| `ExpectChecked(bool)` | Picked a box to check its state. |

```blood
let kind = bloodwright.RecordedKind.Fill("Ada")
```

### RecordedClick

How a recorded click went.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `button` | `MouseButton` | `.Left` | Which mouse button. |
| `count` | `u64` | `1` | 2 for a double click. |
| `modifiers` | `Vec<Modifier>` | `[]` | Keys to hold meanwhile. |
| `position` | `Option<Point>` | `.None` | Where on the element. Only for a `<canvas>`. |

```blood
let click = bloodwright.RecordedClick { count: 2 }
```

### CodeOptions

How the code is written.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `name` | `str` | `"recorded"` | The name of the test. |
| `package` | `str` | `"recorded"` | The package that the file is for. |
| `device` | `str` | `""` | A device by its name in `device_names`. What `context` has in common with it is not written again. |
| `context` | `ContextOptions` | `ContextOptions {}` | The options of the context that was recorded. |
| `storage_path` | `str` | `""` | The file that the storage of the context comes from. |
| `channel` | `str` | `""` | The browser to run the test in, as in `LaunchOptions.channel`. |

```blood
let file = bloodwright.recorded_test([], bloodwright.CodeOptions { package: "e2e", device: "iPhone 13" })
```

### Inspector

The window of a recording.

| Field | Type |
|---|---|
| `recorder` | `CodeRecorder` |

```blood
let recorder = context.record()?
let inspector: bloodwright.Inspector = recorder.inspect()?
```
