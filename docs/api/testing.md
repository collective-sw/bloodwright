# Testing

Helpers for tests: a page for each test, steps, skips, time limits, attachments and work shared by several tests. The [writing tests](../guides/writing-tests.md) guide shows them together.

All of them need the `Test` service, which the [`ChromeTest`, `TestTools` and `ApiTest`](launching.md#bundles) bundles have.

## Run a test

The body gives its outcome as a value, so write it as `{ page => try { ... } }`.

### page_test

`page_test(name: str, options: TestOptions?, body: Page -> Result<(), Error>)`

Runs the body as a test with a page in a context of its own. A failure says the error, the step, and what every page shows.

```blood
provide { bloodwright.ChromeTest } {
    bloodwright.page_test("the menu opens") { page => try {
        page.goto("https://example.com/")?
        page.by_role("button").named("Menu").click()?
        page.by_role("menu").expect(.Visible)?
    } }?
}
```

### run_test

`run_test(name: str, options: TestOptions?, body: () -> Result<(), Error>)`

The same without a page, for a test that opens its contexts itself or needs no browser.

```blood
bloodwright.run_test("two users chat") { => try {
    let ada = bloodwright.new_test_context()?.new_page()?
    let bob = bloodwright.new_test_context()?.new_page()?
} }?
```

### attempt_page_test, attempt_test

- `attempt_page_test(name: str, options: TestOptions?, body: Page -> Result<(), Error>) -> TestResult`
- `attempt_test(name: str, options: TestOptions?, body: () -> Result<(), Error>) -> TestResult`

As `page_test` and `run_test`, but gives a [`TestResult`](#testresult) and lets the caller go on.

```blood
let result = bloodwright.attempt_page_test("opens") { page => try { page.goto("https://example.com/")? } }
let other = bloodwright.attempt_test("opens") { => try { bloodwright.expect_equal("the title", "Shop", "Shop")? } }
```

### TestOptions

How a test runs. What you leave out is as the project says.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `context` | `ContextOptions` | `ContextOptions {}` | How the context of `page_test` is set up. It goes before what the project says, field by field. A field that is as in `ContextOptions {}` counts as not set. |
| `timeout_ms` | `Option<u64>` | `.None` | How long the test may take, without the start of the browser. 0: as long as it likes. `None`: five sixths of `BLOOD_TEST_TIMEOUT_MS`, so 25 seconds. A test cannot see `blood test --timeout`. When `blood test` itself ends a test, there is no time left to say what the page looked like. |
| `action_timeout_ms` | `Option<u64>` | `.None` | How long each action and wait of the page may take. `None`: 5 seconds. |
| `expect_timeout_ms` | `Option<u64>` | `.None` | How long each check of a page or a locator waits, and `poll` and `poll_equal`. `None`: what `expect.timeout` of the project says, or else as long as an action. |
| `screenshot` | `Option<ArtifactMode>` | `.None` | When to keep a picture of every page. `None`: after a failure if `BLOODWRIGHT_OUTPUT` is set, and else never. |
| `picture` | `ShotOptions` | `ShotOptions {}` | How that picture is taken, such as `full_page` and `omit_background`. |
| `page_files` | `Option<ArtifactMode>` | `.None` | When to keep the HTML of every page, its address, its console and its errors. `None`: as above. |
| `trace` | `Option<RecordingMode>` | `.None` | When to record a trace for the trace viewer of Playwright, as "trace.zip" in the folder of the test. `None`: what the project says, or else never. Every context that the test opens gets one, and the second is "trace-2.zip". `Context.keep_recordings` is for a single context. |
| `video` | `Option<RecordingMode>` | `.None` | The same for a video of every page of those contexts, as "video.webm". |
| `video_size` | `Option<Viewport>` | `.None` | How large the pictures of a video may be. See `VideoRecording.size`. |
| `snapshot_dir` | `str` | `""` | The folder of the snapshots. Empty: `$BLOODWRIGHT_SNAPSHOT_DIR`, or else "snapshots". |
| `annotations` | `Vec<Annotation>` | `[]` | Notes for the report. |
| `file` | `str` | `""` | The source of the test, such as "e2e/shop_tests.blood". Blood does not tell it. Only a `snapshotPathTemplate` that asks for the file needs it. |
| `debug` | `Option<bool>` | `.None` | Pauses `page_test` at its start and after a failure, with the inspector of `Page.pause`, and takes away all limits but those of the checks. `None`: as `debug` of the project or `PWDEBUG` says. Those also give the browser of `ChromeTest` a window, for which it is too late here. |
| `pause` | `PauseOptions` | `PauseOptions {}` | How it pauses then. |

```blood
bloodwright.page_test("on a phone", bloodwright.TestOptions { context: bloodwright.devices.iphone_13(), timeout_ms: .Some(60_000) }) { page => try {
    page.goto("https://example.com/")?
} }?
```

### TestResult

What came of a test.

| Field | Type | Meaning |
|---|---|---|
| `name` | `str` | The name of the test. |
| `status` | `TestStatus` | `Passed` also for a test that was expected to fail and did. |
| `message` | `str` | All there is to say about a failure: what failed, in which step, and what the pages showed. |
| `error` | `str` | What ended the body of the test. Empty when nothing did. |
| `soft_failures` | `Vec<str>` | The messages of the soft checks that failed. |
| `duration_ms` | `u64` | How long it took. |
| `annotations` | `Vec<Annotation>` | Notes for the report. |
| `attachments` | `Vec<Attachment>` | Files and texts for the report. |
| `folder` | `str` | Where its files are. Empty when it has none. |

```blood
let result: bloodwright.TestResult = bloodwright.attempt_test("opens") { => try { bloodwright.expect_true(true, "all is well")? } }
```

### TestStatus

What came of a test, or is expected of it.

One of `Passed`, `Failed`, `Skipped`.

```blood
let result = bloodwright.attempt_test("opens") { => try { bloodwright.skip("later")? } }
let skipped = result.status == bloodwright.TestStatus.Skipped
```

### ArtifactMode

When to keep the picture or the files of a page.

| Variant | Meaning |
|---|---|
| `Off` | Never. |
| `On` | Always. |
| `OnlyOnFailure` | After a test that has failed. One that was expected to fail and did has not. |
| `OnFirstFailure` | The same, but not when the test is tried again. |

```blood
let options = bloodwright.TestOptions { screenshot: .Some(bloodwright.ArtifactMode.OnlyOnFailure) }
```

## Steps

### step

`step<T>(name: str, options: StepOptions?, body: () -> T fails E) -> T` needs `Test`

Runs a block as a step, which the report shows with its time and its failure. Gives what the block gives.

```blood
let total = bloodwright.step("read the total") { page.locator("#total").text()? }?
```

### step_if

`step_if(condition: bool, name: str, options: StepOptions?, body: () -> () fails E)` needs `Test`

Runs the block only if a condition holds. Otherwise the report shows a skipped step.

```blood
bloodwright.step_if(page.by_text("Accept cookies").is_visible()?, "accept cookies") {
    page.by_text("Accept cookies").click()?
}?
```

### skippable_step, skip_step

- `skippable_step(name: str, options: StepOptions?, body: () -> Result<(), Error>)` needs `Test`
- `skip_step(reason: str = "")` needs `Test`

A step that `skip_step` can end from inside.

```blood
bloodwright.skippable_step("pay by card") { => try {
    if !page.by_label("Card").is_visible()? { bloodwright.skip_step("no cards here")? }
    page.by_label("Card").check()?
} }?
```

### step_info

`step_info() -> Option<StepInfo>` needs `Test`

The innermost step that is under way, or `None`.

```blood
if bloodwright.step_info() is .Some(info) { std.sys.Stdio.eprintln(info.title) }
```

### StepOptions

How a step runs and is reported.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `boxed` | `bool` | `false` | Reports a failure as that of this step, and leaves the steps inside it out of the report. |
| `timeout_ms` | `u64` | `0` | How long the step may take. 0: as long as the test. The browser keeps to it, so a step that asks nothing of the browser is not cut off. |
| `place` | `Option<SourcePlace>` | `.None` | Where the step is in the source of the test. The trace viewer shows the text there. |

```blood
bloodwright.step("sign in", bloodwright.StepOptions { boxed: true, timeout_ms: 5_000 }) { page.by_role("button").click()? }?
```

### StepInfo

What is known of a step.

| Field | Type | Meaning |
|---|---|---|
| `title` | `str` | The name of the step. |
| `title_path` | `Vec<str>` | The parts of the name of the test, then the steps around this one, then this one. |

```blood
let path = bloodwright.step_info().map({ move info => info.title_path.clone() })
```

## Skip, fail and time

### skip

`skip(reason: str = "")` needs `Test`

Ends the test here and counts it as skipped.

```blood
if page.viewport()?.width < 600 { bloodwright.skip("no menu on a phone")? }
```

### fixme

`fixme(reason: str = "")` needs `Test`

As `skip`, for a test that is broken and will be mended.

```blood
bloodwright.fixme("the import is broken")?
```

### expect_failure

`expect_failure(reason: str = "")` needs `Test`

From now on the test must fail, and it is an error if it passes. Use `expect_true` and its kin in such a test, not `assert`.

```blood
bloodwright.expect_failure("bug 17")
```

### slow

`slow(reason: str = "")` needs `Test`

Gives the test three times its time. `BLOOD_TEST_TIMEOUT_MS` must allow that too.

```blood
bloodwright.slow("a large import")
```

### set_test_timeout

`set_test_timeout(ms: u64)` needs `Test`

Gives the test this long, counted from its start. 0 means no limit.

```blood
bloodwright.set_test_timeout(60_000)
```

### test_duration_ms

`test_duration_ms() -> u64` needs `Test`

How long the test has run so far.

```blood
bloodwright.expect_below("the time in ms", bloodwright.test_duration_ms(), 5_000)?
```

## Reports and files

### attach, attach_text, attach_file

- `attach(name: str, body: Vec<u8>, content_type: str = "application/octet-stream")` needs `Test`, `std.sys.Fs`
- `attach_text(name: str, text: str, content_type: str = "text/plain")` needs `Test`, `std.sys.Fs`
- `attach_file(name: str, path: str, content_type: str = "")` needs `Test`, `std.sys.Fs`

Attaches bytes, a text or a copy of a file to the test, for its report.

```blood
bloodwright.attach("chart", page.screenshot()?.bytes, "image/png")?
bloodwright.attach_text("the log", "all good")?
bloodwright.attach_file("the export", "exports/list.csv")?
```

### annotate

`annotate(kind: str, description: str = "")` needs `Test`

Adds a note to the report.

```blood
bloodwright.annotate("issue", "https://example.com/issues/17")
```

### output_path

`output_path(path: str) -> str` needs `Test`, `std.sys.Fs`

A path in the folder of the test, for a file of its own.

```blood
page.screenshot()?.save(bloodwright.output_path("home.png")?)?
```

### test_info

`test_info() -> TestInfo` needs `Test`

What there is to know about the running test: its name, its retry, its folders and its project.

```blood
let retry = bloodwright.test_info().retry
```

### TestInfo

What there is to know about the running test.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `name` | `str` | required | The whole name of the test. |
| `title` | `str` | required | The last part of the name: `sorts by name` in `guests > the list > sorts by name`. |
| `title_path` | `Vec<str>` | required | All parts of the name. With the runner, the file comes first. |
| `project` | `str` | required | The name of the project. Empty without one. |
| `retry` | `u64` | required | 0 for the first time, 1 for the first try after that. |
| `timeout_ms` | `u64` | required | 0: as long as it likes. |
| `expected_status` | `TestStatus` | required | `Failed` after `expect_failure`. |
| `output_dir` | `str` | required | The folder for the files of the test. It may not be there yet: `output_path` makes it. |
| `snapshot_dir` | `str` | required | The folder of the snapshots. |
| `annotations` | `Vec<Annotation>` | required | Notes for the report. |
| `attachments` | `Vec<Attachment>` | required | Files and texts for the report. |
| `soft_failures` | `Vec<str>` | required | The messages of the soft checks that failed. |
| `file` | `str` | `""` | The source of the test, as an absolute path. Empty without the runner. |
| `line` | `u64` | `0` | The line where the test begins, from 1. |
| `column` | `u64` | `0` | The column where it begins, from 1. |
| `tags` | `Vec<str>` | `[]` | Without the "@". |
| `test_id` | `str` | `""` | The same in every run, and the one that the reports have. |
| `worker_index` | `u64` | `0` | The number of the worker. A new one starts after a failure, for a retry and for another project. |
| `parallel_index` | `u64` | `0` | Which of the workers that work at the same time: from 0 to one less than there are. For what two tests must not share, such as a user or a database. |
| `repeat_each_index` | `u64` | `0` | From 0 on with `--repeat-each`. |
| `config` | `RunConfig` | `RunConfig {}` | The settings of the run. |
| `project_config` | `RunProject` | `RunProject {}` | The settings of the project. `project` is its name. |

```blood
let info: bloodwright.TestInfo = bloodwright.test_info()
```

### RunConfig

The settings of the run, from `bloodwright-test`.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `root_dir` | `str` | `""` | The folder of the config. Empty without the runner. |
| `config_file` | `str` | `""` | Empty when there is none. |
| `workers` | `u64` | `0` | How many tests run at the same time. |
| `fully_parallel` | `bool` | `false` | Whether the tests of a file run side by side. |
| `forbid_only` | `bool` | `false` | Whether the tag `only` fails the run. |
| `quiet` | `bool` | `false` | Whether the output of the tests is hidden. |
| `global_timeout_ms` | `u64` | `0` | 0: no limit. |
| `max_failures` | `u64` | `0` | After how many failures the run stops. 0: never. |
| `preserve_output` | `str` | `""` | Which output folders are kept. |
| `update_snapshots` | `str` | `""` | `all`, `changed`, `missing` or `none`. Empty when nobody has said. |
| `grep` | `Vec<str>` | `[]` | Only tests that fit one of these patterns. |
| `grep_invert` | `Vec<str>` | `[]` | Only tests that fit none of these patterns. |
| `shard_current` | `u64` | `0` | Which part of the tests this is. 0 without shards. |
| `shard_total` | `u64` | `0` | How many parts there are. 0 without shards. |
| `tags` | `Vec<str>` | `[]` | The tags of the run. |
| `metadata` | `str` | `"{}"` | Any JSON that the config has under `metadata`. |
| `projects` | `Vec<str>` | `[]` | The projects of this run, by name. |
| `version` | `str` | `""` | The version of the runner. |

```blood
let config: bloodwright.RunConfig = bloodwright.test_info().config
```

### RunProject

The settings of the project that the test runs in.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `name` | `str` | `""` | The name of the project. |
| `test_dir` | `str` | `""` | The folder of the tests. |
| `output_dir` | `str` | `""` | The folder for the files of the tests. |
| `snapshot_dir` | `str` | `""` | The folder of the snapshots. |
| `retries` | `u64` | `0` | How often a failed test runs again. |
| `repeat_each` | `u64` | `0` | How often each test runs. |
| `timeout_ms` | `u64` | `0` | How long a test may take. |
| `grep` | `Vec<str>` | `[]` | Only tests that fit one of these patterns. |
| `grep_invert` | `Vec<str>` | `[]` | Only tests that fit none of these patterns. |
| `test_match` | `Vec<str>` | `[]` | Only files that fit one of these. |
| `test_ignore` | `Vec<str>` | `[]` | Only files that fit none of these. |
| `dependencies` | `Vec<str>` | `[]` | The projects that run before. |
| `teardown` | `str` | `""` | The project that cleans up after this one. |
| `options` | `str` | `"{}"` | The options under `use`, as JSON. |
| `metadata` | `str` | `"{}"` | Any JSON that the project has under `metadata`. |

```blood
let project: bloodwright.RunProject = bloodwright.test_info().project_config
```

### Annotation

A note about a test.

| Field | Type | Default |
|---|---|---|
| `kind` | `str` | required |
| `description` | `str` | `""` |

```blood
let options = bloodwright.TestOptions { annotations: [bloodwright.Annotation { kind: "issue", description: "17" }] }
```

### Attachment

A file that belongs to a test.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `name` | `str` | required | The name in the report. |
| `path` | `str` | required | From the folder of the test on. Empty when the test run keeps no files. |
| `content_type` | `str` | required | Its media type, such as `image/png`. |
| `steps` | `Vec<str>` | `[]` | The steps that it was attached in, the outermost first. |

```blood
let names = [a.name.clone() for a in bloodwright.test_info().attachments]
```

## Share work between tests

These need the runner, [`bloodwright-test`](../guides/test-runner.md). Each test is a process of its own, so tests share a text or a program, not a page.

### once

`once(name: str, share: OnceFor = .Group, body: () -> Result<str, Error>) -> str` needs `Test`, `std.sys.Fs`

Gives the value of a block that runs once for all tests that share it.

```blood
let login = bloodwright.once("sign in", .Run) { try {
    page.goto("https://example.com/login")?
    page.context().storage_state()?.to_json()
} }?
```

### made_once

`made_once(name: str, share: OnceFor = .Group) -> Vec<str>` needs `Test`, `std.sys.Fs`

The values that `once` has made under a name, for a test that cleans up.

```blood
for login in bloodwright.made_once("sign in") { std.sys.Stdio.eprintln(login) }
```

### start_helper

`start_helper(name: str, command: str)` needs `Test`, `std.sys.Fs`

Starts a program that lives as long as the group of the test, such as a mail server. Wait for it with [`to_pass`](assertions.md#to_pass).

```blood
bloodwright.start_helper("mail", "python3 -m http.server 8025")?
```

### OnceFor

Which tests share a value.

| Variant | Meaning |
|---|---|
| `Group` | The tests around this one: the group in the name of the test, or its file. A retry makes a new value, as Playwright does after a failure. |
| `Worker` | The tests of the group that have the same `worker_index`. |
| `Project` | All tests of the project. |
| `Run` | All tests of the run. |

```blood
let token = bloodwright.once("token", bloodwright.OnceFor.Worker) { .Ok("abc") }?
```
