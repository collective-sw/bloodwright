# Coverage of Playwright

What Playwright has, and what Bloodwright has built for it. Compared with Playwright 1.58.2, from its type files `playwright/types/test.d.ts` and `playwright-core/types/types.d.ts`, without the members marked deprecated. Chrome only: Firefox and WebKit are out of scope.

| Part of Playwright | Total | Done | Partly | Not built |
|---|---|---|---|---|
| [Writing tests](#writing-tests-test-expect-testinfo) (`test`, `expect`, `TestInfo`) | 71 | 61 (86%) | 9 | 1 |
| [The runner](#the-runner-config-command-line-reporters) (config, command line, reporters) | 96 | 83 (86%) | 7 | 6 |
| [The library](#part-2-the-library) (`Page`, `Locator`, `BrowserContext` and the rest) | 530 | 473 (89%) | 37 | 20 |
| All of it | 697 | 617 (89%) | 53 | 27 |

The status of a row is one of these:

| Status | Meaning |
|---|---|
| done | It is there. The Bloodwright column gives the call |
| partly | A part is there. The note says what is missing |
| Blood | The language or `blood test` does it, in the way that the note says. Counted as done above |
| none | It is not there. The note gives the reason |

## Part 1: Playwright Test

### Writing tests: `test`, `expect`, `TestInfo`

#### `test`

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `test(title, body)` | done | `test ".." { provide { ChromeTest } { page_test(title) { page => try { .. } }? } }` | The title is given twice, since Blood does not tell a test its name |
| `test(title, { tag, annotation }, body)` | done | `@tag("slow") test ..`, `TestOptions.annotations` | |
| `test.only` | done | `@tag("only")` | With the runner. `blood test -k` chooses too |
| `test.skip(title, body)` | done | `@skip("reason")`, `skip(reason)?` as the first line | With `@skip` no browser starts |
| `test.skip(condition, description)` | done | `if condition { skip(description)? }` | `blood test` shows it as passed, `result.json` as skipped |
| `test.fixme` | done | `fixme(reason)?` | As `skip` |
| `test.fail` | partly | `expect_failure(reason)` | Not with a failed `assert`, which ends the process |
| `test.fail.only` | done | `@tag("only")` with `expect_failure(reason)` | With the runner |
| `test.slow` | done | `slow(reason)` | `BLOOD_TEST_TIMEOUT_MS` must allow it |
| `test.setTimeout` | done | `set_test_timeout(ms)`, `TestOptions.timeout_ms` | As above |
| `test.describe` | partly | A file, and names such as `"guests > sorts"` | Order, retries, time, `only` and `skip` are set by tags. Options for a page are a shared `TestOptions` |
| `test.describe.only`, `.skip`, `.fixme` | done | `@tag("describe-only")`, `@tag("describe-skip")`, `@tag("describe-fixme")` | On any test of the group. With the runner |
| `test.describe.configure`, `.parallel`, `.serial` | done | `@tag("describe-serial")`, `describe-default`, `describe-parallel`, `describe-retries-2`, `describe-timeout-5000` | With the runner. Each step of a serial group is a call of `blood test`, which takes a second or more |
| `test.beforeEach`, `test.afterEach` | Blood | A function that the tests call, and `defer` | |
| `test.beforeAll`, `test.afterAll` | partly | `once(name) { .. }?`, `start_helper(name, command)?`, `@tag("describe-after")` with `made_once(name)` | With the runner. Tests share a text or a program, not a variable or a page. A test asks for the set-up itself |
| `test.use` | partly | `TestOptions.context`, the project | For each test, not for a file |
| `test.extend` (fixtures) | Blood | Layers, bundles, and functions that take a body | Nothing is made for a test that does not ask for it |
| `test.step` | done | `step(name, StepOptions) { .. }?` with `boxed`, `timeout_ms` and `place` | A group in every trace that runs |
| `test.step.skip` | done | `step_if(false, name) { .. }?` | |
| `test.info` | done | `test_info()` | |
| `test.expect` | done | See below | |
| `mergeTests` | Blood | `pub bundle` | |

#### `expect`

The checks of locators, pages, answers and snapshots are in the second part: [LocatorAssertions](#locatorassertions), [PageAssertions](#pageassertions), [APIResponseAssertions](#apiresponseassertions) and [SnapshotAssertions](#snapshotassertions).

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `expect(value, message)` | done | `expect_equal(what, got, want)?`, `expect_true(holds, what)?`, and the checks of values below | The message comes first, and is needed |
| `expect(locator, message)` | done | `Checks { message }.locator(l, check)?` | |
| `expect.soft` | done | `soft(try ..)`, `soft_value(try ..)`, `Checks { soft: true }` | For every check, also your own |
| `expect.poll` | done | `poll({ v => .. }, PollOptions) { .. }?`, `poll_equal(want, PollOptions) { .. }?` | `timeout`, `intervals`, `message` |
| `expect(fn).toPass` | done | `to_pass(PollOptions) { try { .. } }?` | `timeout`, `intervals`, and it gives the value |
| `expect.configure` | done | `Checks { timeout_ms, soft, message, options }` | |
| `expect.extend` (custom matchers) | Blood | A function that ends in `fail_check(message)?` | It works with `soft`, `to_pass` and `Checks.outcome`. |
| `expect.getState`, `ExpectMatcherUtils` | none | | A function needs no state of a matcher |
| `mergeExpects` | Blood | Functions of several packages need no merging | |
| `expect(value).not` | done | `expect_true(!holds, what)?` | |
| `expect(promise).resolves`, `.rejects` | Blood | `call()?`, `expect_true((try call()).is_err(), what)?` | There are no promises |
| `toBe`, `toEqual`, `toStrictEqual` | done | `expect_equal` | By `std.Eq` |
| Other checks of values, such as `toContain`, `toBeCloseTo`, `toBeGreaterThan`, `toHaveLength`, `toMatchObject` | done | `expect_contains`, `expect_item`, `expect_close`, `expect_above`, `expect_at_least`, `expect_below`, `expect_at_most`, `expect_length`, `expect_not_equal` | `toMatchObject` is `expect_equal(what, bill, Bill { total: 3, ..bill.clone() })?` |
| `toThrow` | Blood | `(try call()).err()` | |
| `toMatchSnapshot` | done | `expect_own_snapshot(text)?`, `expect_snapshot(name, text)?` | |
| Matchers inside others, such as `expect.any`, `expect.objectContaining` | Blood | `expect_true(value is .Some(Bill { total: 3, .. }), what)?` | Patterns and types |

#### `TestInfo`

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `annotations` | done | `test_info().annotations`, `annotate(kind, description)` | |
| `attach` | done | `attach(name, bytes, type)?`, `attach_text`, `attach_file` | |
| `attachments` | done | `test_info().attachments` | |
| `column`, `file`, `line`, `fn` | partly | `test_info().file`, `.line`, `.column` | With the runner. A test cannot be handed its own function |
| `config` | done | `test_info().config` | With the runner. What it knows of `FullConfig` |
| `duration` | done | `test_duration_ms()`, `TestResult.duration_ms`, `result.json` | |
| `error`, `errors` | partly | `TestResult.error`, `test_info().soft_failures` | The error that ends the test is known after it |
| `expectedStatus` | done | `test_info().expected_status` | |
| `fail` | done | `expect_failure(reason)` | |
| `fixme` | done | `fixme(reason)?` | |
| `outputDir` | done | `test_info().output_dir` | |
| `outputPath` | done | `output_path(path)?` | One path, not its parts |
| `parallelIndex`, `workerIndex` | done | `test_info().parallel_index`, `.worker_index` | With the runner. A worker is a seat that one test after the other takes |
| `project` | done | `test_info().project`, `.project_config` | With the runner. The options under `use` are JSON |
| `repeatEachIndex` | done | `test_info().repeat_each_index` | |
| `retry` | done | `test_info().retry` | From `BLOODWRIGHT_RETRY` |
| `setTimeout` | done | `set_test_timeout(ms)` | |
| `skip` | done | `skip(reason)?` | |
| `slow` | done | `slow(reason)` | |
| `snapshotDir` | done | `test_info().snapshot_dir` | |
| `snapshotPath` | done | `snapshot_path_of(kind, name)?`, `snapshot_path(name)` | The first follows `snapshotPathTemplate` |
| `snapshotSuffix` | partly | `{snapshotSuffix}` in `snapshotPathTemplate` | It cannot be changed. Deprecated in Playwright |
| `status` | partly | `TestResult.status` | After the test |
| `tags` | done | `test_info().tags` | With the runner. Without the "@" |
| `testId` | done | `test_info().test_id` | With the runner. That of the reports |
| `timeout` | done | `test_info().timeout_ms` | |
| `title`, `titlePath` | done | `test_info().title`, `.title_path` | From the name, split at `>`. With the runner the file comes first |

#### `TestStepInfo` and the files of a test

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `TestStepInfo.attach` | done | `attach(..)?` in a step | `Attachment.steps` and `result.json` say in which |
| `TestStepInfo.skip` | done | `skip_step(reason)?` in a `skippable_step`, `step_if(condition, ..)` | |
| `TestStepInfo.titlePath` | done | `step_info()` | |
| `screenshot: off, on, only-on-failure, on-first-failure` | done | `TestOptions.screenshot`, `TestOptions.picture`, the project | With `fullPage` and `omitBackground` |
| `trace`, `video` | partly | `TestOptions.trace`, `TestOptions.video`, `Context.keep_recordings`, the project | `off`, `on`, `retain-on-failure`, `on-first-retry`, `on-all-retries`, `retain-on-first-failure`, for every context. A trace has no options of its own. The video is WebM |
| Page snapshot on failure (`error-context`) | done | `page-1.html`, `page-1.txt`, and lines in the message | HTML, console and errors, not an aria snapshot |

### The runner: config, command line, reporters

The runner is `bloodwright-test`, and its config file is `bloodwright.config.json`. The config is JSON, so options that take functions or regular expressions in Playwright take texts here.

#### `TestConfig`

| Playwright | Status | Note |
|---|---|---|
| `build` | none | It is about JavaScript modules |
| `captureGitInfo` | done | `commit` and `diff`. A pull request is compared with its base only when the base has been fetched |
| `expect` | done | `timeout`, `toHaveScreenshot`, `toMatchSnapshot`, `toMatchAriaSnapshot` and `toPass` |
| `failOnFlakyTests` | done | |
| `forbidOnly` | done | For the tag `only`, which stands for `test.only` |
| `fullyParallel` | done | True unless you say otherwise. With false, each test of a file is a call of `blood test`, which takes a second or more |
| `globalSetup`, `globalTeardown` | partly | Shell commands and not functions. A command hands variables to the tests through `BLOODWRIGHT_ENV_FILE` |
| `globalTimeout` | done | |
| `grep`, `grepInvert` | done | Texts that are regular expressions |
| `ignoreSnapshots` | done | Every snapshot check passes and writes nothing |
| `maxFailures` | done | Tests that run at that moment are stopped and have no result |
| `metadata` | done | In the json and the html report |
| `name` | done | |
| `outputDir` | done | |
| `preserveOutput` | done | |
| `projects` | done | See `TestProject` |
| `quiet` | done | |
| `repeatEach` | done | |
| `reporter` | done | The reporters below, and a program as a reporter of your own |
| `reportSlowTests` | partly | Names slow tests and not slow files |
| `respectGitIgnore` | done | False unless you say otherwise, since `blood test` finds the tests |
| `retries` | done | |
| `shard` | done | |
| `snapshotDir` | done | As `BLOODWRIGHT_SNAPSHOT_DIR` |
| `snapshotPathTemplate` | done | With the words of Playwright. `{testFilePath}` and its kin need `TestOptions.file` or the runner |
| `tag` | done | A tag of every test |
| `testDir`, `testMatch`, `testIgnore` | done | Globs over the paths that Blood has found tests in |
| `timeout` | done | `@timeout` on a test wins |
| `tsconfig` | none | It is about TypeScript |
| `updateSnapshots` | done | `all`, `changed`, `missing` and `none` |
| `updateSourceMethod` | none | There are no snapshots in the source |
| `use` | done | Given to the tests as JSON. What each option does is the work of the test helpers |
| `webServer` | partly | All but `wait`. An https address is asked with `curl` |
| `workers` | done | A number or a part of the cores |

#### `TestProject`

| Playwright | Status | Note |
|---|---|---|
| `dependencies` | done | |
| `expect` | done | As in `TestConfig` |
| `fullyParallel` | done | As in `TestConfig` |
| `grep`, `grepInvert` | done | |
| `ignoreSnapshots` | done | As in `TestConfig` |
| `metadata` | done | |
| `name` | done | |
| `outputDir` | done | |
| `repeatEach` | done | |
| `respectGitIgnore` | done | As in `TestConfig` |
| `retries` | done | |
| `snapshotDir` | done | |
| `snapshotPathTemplate` | done | As in `TestConfig` |
| `teardown` | done | |
| `testDir`, `testMatch`, `testIgnore` | done | |
| `timeout` | done | |
| `use` | done | Goes over that of the config, name by name |
| `workers` | done | Projects run one after the other, not side by side |

#### `npx playwright test`

| Playwright | Status | Note |
|---|---|---|
| Filters | done | A part of a path or a regular expression for it, `path:line`, `path:line:column`, or a part of a name |
| `--browser` | none | Chrome only |
| `-c`, `--config` | done | |
| `--debug`, `PWDEBUG` | done | A test with `page_test` pauses at its start and after a failure, with the inspector of `page.pause()`. `--debug` is also `--headed --timeout 0 --workers 1 --max-failures 1`. With `PWDEBUG` alone, give `--timeout 0` yourself |
| `--fail-on-flaky-tests` | done | |
| `--forbid-only` | done | |
| `--fully-parallel` | done | Over `fullyParallel: false` in the config |
| `--global-timeout` | done | |
| `-g`, `--grep`, `--grep-invert` | done | |
| `--headed` | done | The browser of `ChromeTest` gets a window. The shared browser is not started then |
| `--ignore-snapshots` | done | As in `TestConfig` |
| `--last-failed` | done | |
| `--list` | done | |
| `--max-failures`, `-x` | done | As `maxFailures` |
| `--no-deps` | done | |
| `--only-changed` | done | Also tests that use a changed file, as `blood test` knows them |
| `--output` | done | |
| `--pass-with-no-tests` | done | |
| `--project` | done | With `*` |
| `--quiet` | done | |
| `--repeat-each` | done | |
| `--reporter` | done | |
| `--retries` | done | |
| `--shard` | done | |
| `--test-list`, `--test-list-invert` | done | |
| `--timeout` | done | |
| `--trace` | done | Passed on as the option `trace`: `off`, `on`, `retain-on-failure`, `on-first-retry`, `on-all-retries`, `retain-on-first-failure` |
| `--tsconfig` | none | It is about TypeScript |
| `--ui`, `--ui-host`, `--ui-port` | partly | A page with the tests, filters, runs, watch, steps, output, attachments and the trace. A test with the test helpers shows its result when it ends, others when their call of `blood test` ends. Only on this machine. No picking of locators and no source code |
| `-u`, `--update-snapshots` | done | As `updateSnapshots` |
| `--update-source-method` | none | There are no snapshots in the source |
| `-j`, `--workers` | done | |
| `merge-reports` | done | |
| `show-report` | done | Only on this machine |

#### Reporters

| Playwright | Status | Note |
|---|---|---|
| `list` | partly | Live for tests with the test helpers, and at the end of a call for others. `printSteps` shows the steps |
| `line` | done | Live as `list` |
| `dot` | done | Live as `list` |
| `json` | partly | The same shape, with the config. `workerIndex` is -1 for a test without the test helpers, and the columns of steps and errors are 0 |
| `junit` | done | `outputFile`, `stripANSIControlSequences`, `includeProjectInTestName`, and the id and name of the suites as variables |
| `github` | done | |
| `html` | done | One page with a filter and a search, the comparison of snapshots with a slider, videos that the browser can play, and a view of the trace. `open` is `never` unless it is set. No code snippets |
| `blob` | done | A folder of files and not one zip |
| `null` | done | |
| A reporter of your own | partly | A program that gets the events of Playwright's `Reporter` as JSON lines while the tests run. A test without the test helpers begins and ends when its call of `blood test` ends. Not a class in the language of the tests |

#### More than Playwright has

| Bloodwright | Meaning |
|---|---|
| `--shared-browser`, `sharedBrowser` | One headless browser for all tests |
| `BLOODWRIGHT_ENV_FILE` | Variables from a set-up command to the tests |

## Part 2: The library

Of 530 members, 473 are done, 37 partly, and 20 are not built. The 20 are the calls that remove or reorder event listeners (`off`, `removeListener`, `removeAllListeners`, `prependListener`). Bloodwright reads events from a log and has no listeners to remove.

| Class | Members | Done | Partly | Not built |
|---|---|---|---|---|
| [Page](#page) | 104 | 93 | 7 | 4 |
| [Frame](#frame) | 58 | 58 | 0 | 0 |
| [Locator](#locator) | 64 | 64 | 0 | 0 |
| [FrameLocator](#framelocator) | 10 | 10 | 0 | 0 |
| [BrowserContext](#browsercontext) | 36 | 25 | 7 | 4 |
| [Browser](#browser) | 17 | 9 | 4 | 4 |
| [Mouse](#mouse) | 6 | 6 | 0 | 0 |
| [Keyboard](#keyboard) | 5 | 5 | 0 | 0 |
| [Touchscreen](#touchscreen) | 1 | 1 | 0 | 0 |
| [Dialog](#dialog) | 6 | 6 | 0 | 0 |
| [Download](#download) | 9 | 9 | 0 | 0 |
| [FileChooser](#filechooser) | 4 | 4 | 0 | 0 |
| [ConsoleMessage](#consolemessage) | 6 | 6 | 0 | 0 |
| [Request](#request) | 19 | 19 | 0 | 0 |
| [Response](#response) | 18 | 18 | 0 | 0 |
| [Route](#route) | 6 | 6 | 0 | 0 |
| [WebSocket](#websocket) | 9 | 3 | 3 | 3 |
| [WebSocketRoute](#websocketroute) | 6 | 4 | 2 | 0 |
| [Worker](#worker) | 10 | 4 | 3 | 3 |
| [JSHandle](#jshandle) | 7 | 7 | 0 | 0 |
| [ElementHandle](#elementhandle) | 36 | 36 | 0 | 0 |
| [APIRequestContext](#apirequestcontext) | 9 | 9 | 0 | 0 |
| [APIRequest](#apirequest) | 1 | 0 | 1 | 0 |
| [APIResponse](#apiresponse) | 10 | 10 | 0 | 0 |
| [Clock](#clock) | 7 | 7 | 0 | 0 |
| [Tracing](#tracing) | 6 | 5 | 1 | 0 |
| [Video](#video) | 3 | 3 | 0 | 0 |
| [Coverage](#coverage) | 4 | 4 | 0 | 0 |
| [CDPSession](#cdpsession) | 7 | 2 | 3 | 2 |
| [Selectors](#selectors) | 2 | 1 | 1 | 0 |
| [WebError](#weberror) | 2 | 2 | 0 | 0 |
| [LocatorAssertions](#locatorassertions) | 28 | 28 | 0 | 0 |
| [PageAssertions](#pageassertions) | 4 | 4 | 0 | 0 |
| [APIResponseAssertions](#apiresponseassertions) | 2 | 2 | 0 | 0 |
| [SnapshotAssertions](#snapshotassertions) | 1 | 1 | 0 | 0 |
| [BrowserType](#browsertype) | 7 | 2 | 5 | 0 |

### Page

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `evaluate` | done | `page.eval<T>(js), page.run(js)` |  |
| `evaluateHandle` | done | `page.eval_handle(js)` |  |
| `addInitScript` | done | `page.add_init_script(js), page.add_init_script_file(path)` | an argument is written into the text as JSON |
| `$` | done | `page.query(selector)` |  |
| `$$` | done | `page.query_all(selector)` |  |
| `$eval` | done | `page.eval_on<T>(selector, js)` |  |
| `$$eval` | done | `page.eval_on_all<T>(selector, js)` |  |
| `waitForFunction` | done | `page.wait_for_function(js), wait_for_function_with(js, FunctionOptions)` |  |
| `waitForSelector` | done | `page.wait_for_selector(selector, options)` |  |
| `exposeBinding` | partly | `page.expose_function(name), call.page(), call.frame()` | the test takes each call and answers it; no callback |
| `removeAllListeners` | none |  | there are no listeners: events are read from a log |
| `on` | partly | `page.events(kind), page.wait_for_event(kind)` | events are read from a log, there is no callback |
| `once` | partly | `page.events(kind), page.wait_for_event(kind)` | events are read from a log, there is no callback |
| `addListener` | partly | `page.events(kind), page.wait_for_event(kind)` | events are read from a log, there is no callback |
| `removeListener` | none |  | there are no listeners: events are read from a log |
| `off` | none |  | there are no listeners: events are read from a log |
| `prependListener` | none |  | there are no listeners: events are read from a log |
| `addLocatorHandler` | done | `page.add_locator_handler(overlay, action, HandlerOptions)` | the action is a click, a key or a script, there is no callback |
| `addScriptTag` | done | `page.insert_script_tag(ScriptTag), page.add_script_file(path, module)` | add_script_tag is the same without the element |
| `addStyleTag` | done | `page.insert_style_tag(StyleTag), page.add_style_file(path)` | add_style_tag is the same without the element |
| `bringToFront` | done | `page.bring_to_front()` |  |
| `check` | done | `page.check(selector)` |  |
| `click` | done | `page.click(selector, ClickOptions)` |  |
| `close` | done | `page.close()` |  |
| `consoleMessages` | done | `page.console_messages()` | the last 1000 events of a page are kept |
| `content` | done | `page.content()` |  |
| `context` | done | `page.context()` |  |
| `dblclick` | done | `page.dblclick(selector, ClickOptions)` |  |
| `dispatchEvent` | done | `page.dispatch_event(selector, kind, init)` |  |
| `dragAndDrop` | done | `page.drag_and_drop(source, target, DragOptions)` |  |
| `emulateMedia` | done | `page.emulate_media(Media)` |  |
| `exposeFunction` | partly | `page.expose_function(name), page.next_binding_call(name)` | the test takes each call and answers it; no callback |
| `fill` | done | `page.fill(selector, text)` |  |
| `focus` | done | `page.focus(selector)` |  |
| `frame` | done | `page.frame(name), page.frame_by_url(pattern)` |  |
| `frameLocator` | done | `page.frame_locator(css)` | frames of any site, at any depth |
| `frames` | done | `page.frames()` |  |
| `getAttribute` | done | `page.attr(selector, name)` |  |
| `getByAltText` | done | `page.by_alt_text(text), by_alt_text_exact, by_alt_text_matching` |  |
| `getByLabel` | done | `page.by_label(text), by_label_exact, by_label_matching` |  |
| `getByPlaceholder` | done | `page.by_placeholder(text), by_placeholder_exact, by_placeholder_matching` |  |
| `getByRole` | done | `page.by_role(role).named(name), by_role_or_hidden(role)` | checked, disabled, expanded, pressed, selected, level and named_exact are calls on the locator |
| `getByTestId` | done | `page.by_test_id(id)` |  |
| `getByText` | done | `page.by_text(text), by_text_exact, by_text_matching` |  |
| `getByTitle` | done | `page.by_title(text), by_title_exact, by_title_matching` |  |
| `goBack` | done | `page.go_back(), page.go_back_with(NavigationOptions)` | an error when there is no such page |
| `goForward` | done | `page.go_forward(), page.go_forward_with(NavigationOptions)` | an error when there is no such page |
| `goto` | done | `page.goto(url), page.goto_with(url, NavigationOptions)` | goto_with returns the response |
| `hover` | done | `page.hover(selector, HoverOptions)` |  |
| `innerHTML` | done | `page.inner_html(selector)` |  |
| `innerText` | done | `page.text(selector)` |  |
| `inputValue` | done | `page.value(selector)` |  |
| `isChecked` | done | `page.is_checked(selector)` |  |
| `isClosed` | done | `page.is_closed(), page.wait_for_close()` |  |
| `isDisabled` | done | `page.is_disabled(selector)` |  |
| `isEditable` | done | `page.is_editable(selector)` |  |
| `isEnabled` | done | `page.is_enabled(selector)` |  |
| `isHidden` | done | `page.is_hidden(selector)` |  |
| `isVisible` | done | `page.is_visible(selector)` |  |
| `locator` | done | `page.locator(selector), page.locator_xpath(path)` | CSS, XPath, css=, xpath= and text=; the has options are filter calls |
| `mainFrame` | done | `page.main_frame()` |  |
| `opener` | done | `page.opener()` |  |
| `pageErrors` | done | `page.page_errors(), page.wait_for_page_error(part)` |  |
| `pause` | partly | `page.pause()` | with Resume and Step in the inspector; no playwright.resume() in the console |
| `pdf` | done | `page.pdf(), page.pdf_with(PdfOptions)` | bytes; sizes in inches |
| `press` | done | `page.press(key)` | on the focused element; combinations allowed |
| `reload` | done | `page.reload(), page.reload_with(NavigationOptions)` |  |
| `removeLocatorHandler` | done | `page.remove_locator_handler(overlay)` |  |
| `requestGC` | done | `page.request_gc()` |  |
| `requests` | done | `page.requests(pattern)` |  |
| `route` | done | `page.route(pattern, reply, RouteOptions), page.route_manual(pattern)` | code decides in a RouteHandler or after next_route |
| `routeFromHAR` | done | `page.route_from_har(path, HarOptions)` | .zip too; update is written by context.close_and_save() |
| `routeWebSocket` | partly | `page.route_websocket(pattern, SocketReply), page.wait_for_websocket_route()` | the test takes each message; not in workers |
| `screenshot` | done | `page.screenshot(ShotOptions), page.screenshot_jpeg(quality, ShotOptions), png.save(path)` | the text cursor is hidden only with hide_caret |
| `selectOption` | done | `page.select_option(selector, value), select_options(selector, choices)` |  |
| `setChecked` | done | `page.set_checked(selector, bool)` |  |
| `setContent` | done | `page.set_content(html), page.set_content_with(html, until)` | the timeout is that of with_timeout |
| `setDefaultNavigationTimeout` | done | `page.set_default_navigation_timeout(ms)` |  |
| `setDefaultTimeout` | done | `page.set_default_timeout(ms)` |  |
| `setExtraHTTPHeaders` | done | `page.set_extra_http_headers(headers)` |  |
| `setInputFiles` | done | `page.set_input_files(selector, paths)` | files from memory with page.locator(selector).set_input_file_data(files) |
| `setViewportSize` | done | `page.set_viewport(width, height)` |  |
| `tap` | done | `page.tap(selector, TapOptions)` |  |
| `textContent` | done | `page.text_content(selector)` |  |
| `title` | done | `page.title()` |  |
| `uncheck` | done | `page.uncheck(selector)` |  |
| `unroute` | done | `page.unroute(pattern)` |  |
| `unrouteAll` | done | `page.unroute_all(), unroute_all_with(behavior)` |  |
| `url` | done | `page.url()` |  |
| `video` | done | `page.video()` | WebM |
| `viewportSize` | done | `page.viewport()` |  |
| `waitForEvent` | done | `page.wait_for_event(kind), wait_for_event_where(kind, closure)` | the log is there from the start, so call it after the action |
| `waitForLoadState` | done | `page.wait_for_load_state(LoadState)` |  |
| `waitForRequest` | done | `page.wait_for_request(pattern), wait_for_request_where(closure)` |  |
| `waitForResponse` | done | `page.wait_for_response(pattern), wait_for_response_where(closure)` |  |
| `waitForTimeout` | done | `page.wait_ms(ms)` |  |
| `waitForURL` | done | `page.wait_for_url_glob(glob, UrlOptions), wait_for_url_where(closure), wait_for_url_matching(pattern)` |  |
| `workers` | done | `page.workers(), page.wait_for_worker()` |  |
| `clock` | done | `page.clock()` |  |
| `coverage` | done | `page.start_js_coverage(), page.start_css_coverage()` |  |
| `keyboard` | done | `page.press, key_down, key_up, type_text` |  |
| `mouse` | done | `page.mouse_move and the other mouse calls` |  |
| `request` | done | `page.request(ApiOptions)` | goes through the proxy of the context and takes the certificates that it takes |
| `touchscreen` | done | `page.touch_tap(x, y), page.set_touch(bool)` |  |

### Frame

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `evaluate` | done | `frame.eval<T>(js), frame.run(js)` |  |
| `evaluateHandle` | done | `frame.eval_handle(js)` |  |
| `$` | done | `frame.query(selector)` |  |
| `$$` | done | `frame.query_all(selector)` |  |
| `$eval` | done | `frame.eval_on<T>(selector, js)` |  |
| `$$eval` | done | `frame.eval_on_all<T>(selector, js)` |  |
| `waitForFunction` | done | `frame.wait_for_function(js), wait_for_function_with(js, FunctionOptions)` |  |
| `waitForSelector` | done | `frame.wait_for_selector(selector, options)` |  |
| `addScriptTag` | done | `frame.document().insert_script_tag(ScriptTag), add_script_file(path, module)` |  |
| `addStyleTag` | done | `frame.document().insert_style_tag(StyleTag), add_style_file(path)` |  |
| `check` | done | `frame.check(selector, CheckOptions)` |  |
| `childFrames` | done | `frame.children()` |  |
| `click` | done | `frame.click(selector, ClickOptions)` |  |
| `content` | done | `frame.content()` |  |
| `dblclick` | done | `frame.dblclick(selector, ClickOptions)` |  |
| `dispatchEvent` | done | `frame.dispatch_event(selector, kind, init, StrictOptions)` |  |
| `dragAndDrop` | done | `frame.drag_and_drop(source, target, DragOptions)` |  |
| `fill` | done | `frame.fill(selector, text, ForceOptions)` |  |
| `focus` | done | `frame.focus(selector, StrictOptions)` |  |
| `frameElement` | done | `frame.frame_element()` |  |
| `frameLocator` | done | `frame.frame_locator(css), frame.locator(selector).content_frame()` |  |
| `getAttribute` | done | `frame.attr(selector, name, StrictOptions)` |  |
| `getByAltText` | done | `frame.by_alt_text(text), by_alt_text_exact, by_alt_text_matching` |  |
| `getByLabel` | done | `frame.by_label(text), by_label_exact, by_label_matching` |  |
| `getByPlaceholder` | done | `frame.by_placeholder(text), by_placeholder_exact, by_placeholder_matching` |  |
| `getByRole` | done | `frame.by_role(role).named(name), by_role_or_hidden(role)` | checked, disabled, expanded, pressed, selected, level and named_exact are calls on the locator |
| `getByTestId` | done | `frame.by_test_id(id)` |  |
| `getByText` | done | `frame.by_text(text), by_text_exact, by_text_matching` |  |
| `getByTitle` | done | `frame.by_title(text), by_title_exact, by_title_matching` |  |
| `goto` | done | `frame.goto(url), frame.goto_with(url, NavigationOptions)` |  |
| `hover` | done | `frame.hover(selector, HoverOptions)` |  |
| `innerHTML` | done | `frame.inner_html(selector, StrictOptions)` |  |
| `innerText` | done | `frame.text(selector, StrictOptions)` |  |
| `inputValue` | done | `frame.value(selector, StrictOptions)` |  |
| `isChecked` | done | `frame.is_checked(selector, StrictOptions)` |  |
| `isDetached` | done | `frame.is_detached()` |  |
| `isDisabled` | done | `frame.is_disabled(selector, StrictOptions)` |  |
| `isEditable` | done | `frame.is_editable(selector, StrictOptions)` |  |
| `isEnabled` | done | `frame.is_enabled(selector, StrictOptions)` |  |
| `isHidden` | done | `frame.is_hidden(selector, StrictOptions)` |  |
| `isVisible` | done | `frame.is_visible(selector, StrictOptions)` |  |
| `locator` | done | `frame.locator(selector), frame.locator_xpath(path)` | filters are calls on the locator |
| `name` | done | `frame.name()` |  |
| `page` | done | `frame.page()` |  |
| `parentFrame` | done | `frame.parent()` |  |
| `press` | done | `frame.press_on(selector, key, PressOptions)` | combinations such as Shift+Tab |
| `selectOption` | done | `frame.locator(css).select_option(value), select_options(choices)` |  |
| `setChecked` | done | `frame.set_checked(selector, checked, CheckOptions)` |  |
| `setContent` | done | `frame.set_content(html)` |  |
| `setInputFiles` | done | `frame.set_input_files(selector, paths)` | one folder for an input with webkitdirectory |
| `tap` | done | `frame.tap(selector, TapOptions)` |  |
| `textContent` | done | `frame.text_content(selector, StrictOptions)` |  |
| `title` | done | `frame.title()` |  |
| `uncheck` | done | `frame.uncheck(selector, CheckOptions)` |  |
| `url` | done | `frame.url()` |  |
| `waitForLoadState` | done | `frame.wait_for_load_state(LoadState)` | network idle is that of the whole page |
| `waitForTimeout` | done | `frame.page().wait_ms(ms)` |  |
| `waitForURL` | done | `frame.wait_for_url_glob(glob, UrlOptions), wait_for_url_where(closure), wait_for_url_matching(pattern)` |  |

### Locator

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `evaluate` | done | `locator.eval<T>(js), locator.run(js)` | the element is `el` |
| `evaluateHandle` | done | `locator.eval_handle(js)` |  |
| `evaluateAll` | done | `locator.eval_all<T>(js)` |  |
| `elementHandle` | done | `locator.element_handle()` |  |
| `toString` | done | `locator.to_string()` |  |
| `all` | done | `locator.all()` |  |
| `allInnerTexts` | done | `locator.all_texts()` |  |
| `allTextContents` | done | `locator.all_text_contents()` |  |
| `and` | done | `locator.and(other)` |  |
| `ariaSnapshot` | done | `locator.aria_snapshot()` |  |
| `blur` | done | `locator.blur()` |  |
| `boundingBox` | done | `locator.bounding_box()` |  |
| `check` | done | `locator.check(CheckOptions)` |  |
| `clear` | done | `locator.clear(ForceOptions)` | a label stands for its field |
| `click` | done | `locator.click(ClickOptions)` |  |
| `contentFrame` | done | `locator.content_frame()` | frames of any site |
| `count` | done | `locator.count()` |  |
| `dblclick` | done | `locator.dblclick(ClickOptions)` |  |
| `describe` | done | `locator.describe(text)` |  |
| `description` | done | `locator.description()` |  |
| `dispatchEvent` | done | `locator.dispatch_event(kind, init)` | init is JavaScript |
| `dragTo` | done | `locator.drag_to(target, DragOptions)` |  |
| `elementHandles` | done | `locator.element_handles()` |  |
| `fill` | done | `locator.fill(text, ForceOptions)` | dates, times, colors and ranges with set_value; a label stands for its field |
| `filter` | done | `locator.filter_text, filter_not_text, filter_has, filter_has_not, filter_visible, filter_hidden` |  |
| `first` | done | `locator.first()` |  |
| `focus` | done | `locator.focus()` |  |
| `frameLocator` | done | `locator.frame_locator(css)` | frames of any site, at any depth |
| `getAttribute` | done | `locator.attr(name)` |  |
| `getByAltText` | done | `locator.by_alt_text(text), by_alt_text_exact, by_alt_text_matching` |  |
| `getByLabel` | done | `locator.by_label(text), by_label_exact, by_label_matching` |  |
| `getByPlaceholder` | done | `locator.by_placeholder(text), by_placeholder_exact, by_placeholder_matching` |  |
| `getByRole` | done | `locator.by_role(role).named(name), by_role_or_hidden(role)` | checked, disabled, expanded, pressed, selected, level and named_exact are calls on the locator |
| `getByTestId` | done | `locator.by_test_id(id)` |  |
| `getByText` | done | `locator.by_text(text), by_text_exact, by_text_matching` |  |
| `getByTitle` | done | `locator.by_title(text), by_title_exact, by_title_matching` |  |
| `highlight` | done | `locator.highlight(), page.hide_highlight()` |  |
| `hover` | done | `locator.hover(HoverOptions)` |  |
| `innerHTML` | done | `locator.inner_html()` |  |
| `innerText` | done | `locator.text()` | without space at the ends |
| `inputValue` | done | `locator.value()` |  |
| `isChecked` | done | `locator.is_checked()` |  |
| `isDisabled` | done | `locator.is_disabled()` |  |
| `isEditable` | done | `locator.is_editable()` |  |
| `isEnabled` | done | `locator.is_enabled()` |  |
| `isHidden` | done | `locator.is_hidden()` |  |
| `isVisible` | done | `locator.is_visible()` |  |
| `last` | done | `locator.last()` |  |
| `locator` | done | `locator.locator(selector), locator.locator_xpath(path)` | CSS, XPath, css=, xpath= and text=; the has options are filter calls |
| `nth` | done | `locator.nth(i)` |  |
| `or` | done | `locator.or(other)` |  |
| `page` | done | `locator.page()` |  |
| `press` | done | `locator.press(key, PressOptions)` | combinations such as Shift+Tab |
| `pressSequentially` | done | `locator.press_sequentially(text, delay_ms)` |  |
| `screenshot` | done | `locator.screenshot(ShotOptions), locator.screenshot_jpeg(quality, ShotOptions), png.save(path)` | the text cursor is hidden only with hide_caret |
| `scrollIntoViewIfNeeded` | done | `locator.scroll_into_view()` |  |
| `selectOption` | done | `locator.select_option(value), select_options(choices)` | by value, label or index; a label element stands for its list |
| `selectText` | done | `locator.select_text(ForceOptions)` | a label stands for its field |
| `setChecked` | done | `locator.set_checked(bool, CheckOptions)` |  |
| `setInputFiles` | done | `locator.set_input_files(paths), set_input_file_data(files)` | one folder for webkitdirectory |
| `tap` | done | `locator.tap(TapOptions)` | after page.set_touch(true) |
| `textContent` | done | `locator.text_content()` |  |
| `uncheck` | done | `locator.uncheck(CheckOptions)` |  |
| `waitFor` | done | `locator.wait_for(), wait_for_hidden(), wait_for_attached(), wait_for_detached()` |  |

### FrameLocator

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `frameLocator` | done | `frame.frame_locator(css)` |  |
| `getByAltText` | done | `frame.by_alt_text(text), by_alt_text_exact, by_alt_text_matching` |  |
| `getByLabel` | done | `frame.by_label(text), by_label_exact, by_label_matching` |  |
| `getByPlaceholder` | done | `frame.by_placeholder(text), by_placeholder_exact, by_placeholder_matching` |  |
| `getByRole` | done | `frame.by_role(role).named(name), by_role_or_hidden(role)` | checked, disabled, expanded, pressed, selected, level and named_exact are calls on the locator |
| `getByTestId` | done | `frame.by_test_id(id)` |  |
| `getByText` | done | `frame.by_text(text), by_text_exact, by_text_matching` |  |
| `getByTitle` | done | `frame.by_title(text), by_title_exact, by_title_matching` |  |
| `locator` | done | `frame.locator(css)` |  |
| `owner` | done | `frame.owner()` |  |

### BrowserContext

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `exposeBinding` | partly | `context.expose_function(name), call.page(), call.frame()` | the test takes each call and answers it; no callback |
| `addInitScript` | done | `context.add_init_script(js), context.add_init_script_file(path)` | an argument is written into the text as JSON |
| `removeAllListeners` | none |  | there are no listeners: events are read from a log |
| `on` | partly | `context.events(kind), context.wait_for_event(kind)` | events are read from a log, there is no callback |
| `once` | partly | `context.events(kind), context.wait_for_event(kind)` | events are read from a log, there is no callback |
| `addListener` | partly | `context.events(kind), context.wait_for_event(kind)` | events are read from a log, there is no callback |
| `removeListener` | none |  | there are no listeners: events are read from a log |
| `off` | none |  | there are no listeners: events are read from a log |
| `prependListener` | none |  | there are no listeners: events are read from a log |
| `addCookies` | done | `context.add_cookies(cookies), Cookie.for_url(url, name, value)` |  |
| `browser` | done | `context.browser()` | a value with version, contexts, is_connected, new_context and browser_type |
| `clearCookies` | done | `context.clear_cookies(), context.clear_cookies_where(CookieFilter)` | whole texts, or patterns with name_pattern, domain_pattern and path_pattern |
| `clearPermissions` | done | `context.clear_permissions()` |  |
| `close` | done | `context.close(), context.close_and_save()` | close_and_save when the context records a HAR file or videos |
| `cookies` | done | `context.cookies(), context.cookies_for(urls)` |  |
| `exposeFunction` | partly | `context.expose_function(name)` | the test takes each call and answers it; no callback |
| `grantPermissions` | partly | `context.grant_permissions(permissions, origin)` | accessibility-events and top-level-storage-access are refused by Chrome |
| `newCDPSession` | done | `page.new_cdp_session(), frame.new_cdp_session()` |  |
| `newPage` | done | `context.new_page()` |  |
| `pages` | done | `context.pages(), context.wait_for_page()` |  |
| `route` | done | `context.route(pattern, reply, RouteOptions)` |  |
| `routeFromHAR` | done | `context.route_from_har(path, HarOptions)` | .zip too; update is written by context.close_and_save() |
| `routeWebSocket` | partly | `context.route_websocket(pattern, SocketReply)` | the test takes each message; not in workers |
| `serviceWorkers` | done | `context.service_workers()` |  |
| `setDefaultNavigationTimeout` | done | `context.set_default_navigation_timeout(ms)` |  |
| `setDefaultTimeout` | done | `context.set_default_timeout(ms)` |  |
| `setExtraHTTPHeaders` | done | `context.set_extra_http_headers(headers)` |  |
| `setGeolocation` | done | `context.set_geolocation(place)` |  |
| `setOffline` | done | `context.set_offline(offline)` |  |
| `storageState` | done | `context.storage_state(StorageOptions), state.save(path)` |  |
| `unroute` | done | `context.unroute(pattern)` |  |
| `unrouteAll` | done | `context.unroute_all(), unroute_all_with(behavior)` |  |
| `waitForEvent` | done | `context.wait_for_event(kind), wait_for_event_where(kind, closure)` | call it after the action |
| `clock` | done | `context.clock()` |  |
| `request` | done | `context.request(ApiOptions)` | goes through the proxy of the context and takes the certificates that it takes |
| `tracing` | done | `context.tracing()` |  |

### Browser

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `removeAllListeners` | none |  | there are no listeners: events are read from a log |
| `on` | partly | `bloodwright.wait_for_disconnect(ms), context.events(kind)` | events are read from a log, there is no callback |
| `once` | partly | `bloodwright.wait_for_disconnect(ms), context.events(kind)` | events are read from a log, there is no callback |
| `addListener` | partly | `bloodwright.wait_for_disconnect(ms), context.events(kind)` | events are read from a log, there is no callback |
| `removeListener` | none |  | there are no listeners: events are read from a log |
| `off` | none |  | there are no listeners: events are read from a log |
| `prependListener` | none |  | there are no listeners: events are read from a log |
| `browserType` | done | `context.browser().browser_type(), bloodwright.browser_type()` | name and executable_path; a browser is launched with Wire.Launch |
| `close` | done | `the end of the provide block` |  |
| `contexts` | done | `bloodwright.contexts()` |  |
| `isConnected` | done | `bloodwright.is_connected(), wait_for_disconnect(ms)` |  |
| `newBrowserCDPSession` | done | `bloodwright.new_browser_cdp_session()` |  |
| `newContext` | partly | `bloodwright.new_context_with(ContextOptions)` | no clientCertificates, which only API requests have; strictSelectors cannot be taken back by one call |
| `newPage` | done | `bloodwright.new_page()` |  |
| `startTracing` | done | `bloodwright.start_tracing(TracingOptions { page })` | as in Playwright, Chrome still records the other pages |
| `stopTracing` | done | `trace.stop()` |  |
| `version` | done | `bloodwright.version()` |  |

### Mouse

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `click` | done | `page.mouse_click(x, y, MouseOptions)` |  |
| `dblclick` | done | `page.mouse_dblclick(x, y, MouseOptions)` |  |
| `down` | done | `page.mouse_down(MouseOptions)` |  |
| `move` | done | `page.mouse_move(x, y), mouse_move_steps(x, y, steps)` |  |
| `up` | done | `page.mouse_up(MouseOptions)` |  |
| `wheel` | done | `page.mouse_wheel(dx, dy)` |  |

### Keyboard

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `down` | done | `page.key_down(key)` |  |
| `insertText` | done | `page.insert_text(text)` |  |
| `press` | done | `page.press(key, delay_ms)` | with combinations such as Shift+Tab |
| `type` | done | `page.type_text(text, delay_ms)` |  |
| `up` | done | `page.key_up(key)` |  |

### Touchscreen

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `tap` | done | `page.touch_tap(x, y)` | after page.set_touch(true) |

### Dialog

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `accept` | done | `page.on_dialog(.Accept), .AcceptWith(text)` | set before the dialog opens |
| `defaultValue` | done | `dialog.default_value, AskedDialog.default_value` |  |
| `dismiss` | done | `page.on_dialog(.Dismiss)` |  |
| `message` | done | `page.dialogs(), page.wait_for_dialog()` |  |
| `page` | done | `dialog.page()` | from wait_for_event(.Dialog) |
| `type` | done | `Dialog.kind` |  |

### Download

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `cancel` | done | `running.cancel()` |  |
| `createReadStream` | done | `download.read_part(at, count)` | part after part; there are no streams |
| `delete` | done | `download.delete()` |  |
| `failure` | done | `running.failure()` |  |
| `page` | done | `download.page()` |  |
| `path` | done | `Download.path` |  |
| `saveAs` | done | `download.save_as(path)` |  |
| `suggestedFilename` | done | `Download.suggested_name` |  |
| `url` | done | `download.url` |  |

### FileChooser

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `element` | done | `chooser.element()` |  |
| `isMultiple` | done | `chooser.is_multiple()` |  |
| `page` | done | `chooser.page()` |  |
| `setFiles` | done | `chooser.set_files(paths), chooser.set_file_data(files)` |  |

### ConsoleMessage

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `args` | done | `message.arg_handles(), message.args()` | as handles or as JSON |
| `location` | done | `ConsoleMessage.location` |  |
| `page` | done | `message.page()` |  |
| `text` | done | `ConsoleMessage.text` |  |
| `type` | done | `ConsoleMessage.kind` |  |
| `worker` | done | `message.worker()` |  |

### Request

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `allHeaders` | done | `request.all_headers()` |  |
| `failure` | done | `request.failure()` | waits for the end of the request |
| `frame` | done | `request.frame()` | a request of a web worker has the main frame |
| `headers` | done | `request.headers()` |  |
| `headersArray` | done | `request.headers_array()` |  |
| `headerValue` | done | `request.header_value(name)` |  |
| `isNavigationRequest` | done | `request.is_navigation()` |  |
| `method` | done | `Request.method` |  |
| `postData` | done | `Request.post_data` |  |
| `postDataBuffer` | done | `request.post_data_bytes()` |  |
| `postDataJSON` | done | `request.json<T>(), request.form()` | form() for the body of a form |
| `redirectedFrom` | done | `request.redirected_from()` |  |
| `redirectedTo` | done | `request.redirected_to()` |  |
| `resourceType` | done | `request.resource_type()` |  |
| `response` | done | `request.response()` |  |
| `serviceWorker` | done | `request.service_worker()` | context.service_worker_requests(pattern) gives the requests of service workers |
| `sizes` | done | `request.sizes()` |  |
| `timing` | done | `request.timing()` |  |
| `url` | done | `Request.url` |  |

### Response

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `allHeaders` | done | `response.all_headers()` |  |
| `body` | done | `response.body()` |  |
| `finished` | done | `response.finished()` |  |
| `frame` | done | `response.frame()` |  |
| `fromServiceWorker` | done | `response.from_service_worker()` |  |
| `headers` | done | `response.headers()` |  |
| `headersArray` | done | `response.headers_array()` |  |
| `headerValue` | done | `response.header_value(name)` |  |
| `headerValues` | done | `response.header_values(name)` |  |
| `json` | done | `response.json<T>()` |  |
| `ok` | done | `response.ok()` |  |
| `request` | done | `response.request()` |  |
| `securityDetails` | done | `response.security_details()` |  |
| `serverAddr` | done | `response.server_addr()` |  |
| `status` | done | `Response.status` |  |
| `statusText` | done | `response.status_text()` |  |
| `text` | done | `response.text()` |  |
| `url` | done | `Response.url` |  |

### Route

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `abort` | done | `Reply.AbortWith(reason), held.abort(reason)` |  |
| `continue` | done | `Reply.ContinueWith(Overrides), held.continue_with(Overrides)` |  |
| `fallback` | done | `Reply.FallbackWith(Overrides), held.fallback(Overrides)` |  |
| `fetch` | done | `held.fetch(Overrides), held.fetch_with(FetchOptions, Overrides)` | fetch asks through the browser and follows no redirects |
| `fulfill` | done | `Reply.Respond(Fulfillment), held.fulfill(Fulfillment)` |  |
| `request` | done | `PausedRoute.request, RouteHandler.answer(request)` |  |

### WebSocket

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `on` | partly | `socket.events(kind), socket.wait_for_event(kind)` | events are read from a log, there is no callback |
| `once` | partly | `socket.events(kind), socket.wait_for_event(kind)` | events are read from a log, there is no callback |
| `addListener` | partly | `socket.events(kind), socket.wait_for_event(kind)` | events are read from a log, there is no callback |
| `removeListener` | none |  | there are no listeners: events are read from a log |
| `off` | none |  | there are no listeners: events are read from a log |
| `prependListener` | none |  | there are no listeners: events are read from a log |
| `isClosed` | done | `socket.is_closed()` |  |
| `url` | done | `socket.url()` |  |
| `waitForEvent` | done | `socket.wait_for_event(kind), wait_for_event_where(kind, closure)` | call it after the action |

### WebSocketRoute

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `onMessage` | partly | `route.wait_for_message(), route.wait_for_server_message()` | the test takes each message; no callback |
| `onClose` | partly | `route.wait_for_close(), route.wait_for_server_close()` | the test waits for it; no callback |
| `close` | done | `route.close(code, reason), close_page, close_server` |  |
| `connectToServer` | done | `SocketReply.Ask, route.connect_to_server(SocketPass)` |  |
| `send` | done | `route.send(SocketData), route.send_to_server(SocketData)` |  |
| `url` | done | `route.url()` |  |

### Worker

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `evaluate` | done | `worker.eval<T>(js), worker.run(js)` |  |
| `evaluateHandle` | done | `worker.eval_handle(js)` |  |
| `on` | partly | `worker.wait_for_close(), page.wait_for_console(part)` | events are read from a log, there is no callback |
| `once` | partly | `worker.wait_for_close(), page.wait_for_console(part)` | events are read from a log, there is no callback |
| `addListener` | partly | `worker.wait_for_close(), page.wait_for_console(part)` | events are read from a log, there is no callback |
| `removeListener` | none |  | there are no listeners: events are read from a log |
| `off` | none |  | there are no listeners: events are read from a log |
| `prependListener` | none |  | there are no listeners: events are read from a log |
| `url` | done | `worker.url()` |  |
| `waitForEvent` | done | `worker.wait_for_event(kind), wait_for_event_where(kind, closure)` | call it after the action |

### JSHandle

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `evaluate` | done | `handle.eval<T>(function)` |  |
| `evaluateHandle` | done | `handle.eval_handle(function)` |  |
| `jsonValue` | done | `handle.json<T>()` |  |
| `asElement` | done | `handle.as_element()` |  |
| `dispose` | done | `handle.dispose()` |  |
| `getProperties` | done | `handle.properties()` |  |
| `getProperty` | done | `handle.property(name)` |  |

### ElementHandle

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `$` | done | `handle.query(selector)` |  |
| `$$` | done | `handle.query_all(selector)` |  |
| `$eval` | done | `handle.eval_on<T>(selector, js)` |  |
| `$$eval` | done | `handle.eval_on_all<T>(selector, js)` |  |
| `waitForSelector` | done | `handle.wait_for_selector(selector, options)` |  |
| `boundingBox` | done | `handle.bounding_box()` |  |
| `check` | done | `handle.check(CheckOptions)` |  |
| `click` | done | `handle.click(ClickOptions)` |  |
| `contentFrame` | done | `handle.content_frame()` |  |
| `dblclick` | done | `handle.dblclick(ClickOptions)` |  |
| `dispatchEvent` | done | `handle.dispatch_event(kind, init)` |  |
| `fill` | done | `handle.fill(text, ForceOptions)` |  |
| `focus` | done | `handle.focus()` |  |
| `getAttribute` | done | `handle.attr(name)` |  |
| `hover` | done | `handle.hover(HoverOptions)` |  |
| `innerHTML` | done | `handle.inner_html()` |  |
| `innerText` | done | `handle.text()` |  |
| `inputValue` | done | `handle.value()` |  |
| `isChecked` | done | `handle.is_checked()` |  |
| `isDisabled` | done | `handle.is_disabled()` |  |
| `isEditable` | done | `handle.is_editable()` |  |
| `isEnabled` | done | `handle.is_enabled()` |  |
| `isHidden` | done | `handle.is_hidden()` |  |
| `isVisible` | done | `handle.is_visible()` |  |
| `ownerFrame` | done | `handle.owner_frame()` |  |
| `press` | done | `handle.press(key, PressOptions)` |  |
| `screenshot` | done | `handle.screenshot(ShotOptions), screenshot_jpeg(quality, ShotOptions)` |  |
| `scrollIntoViewIfNeeded` | done | `handle.scroll_into_view()` |  |
| `selectOption` | done | `handle.select_option(value), handle.select_options(choices)` | by value, label or index |
| `selectText` | done | `handle.select_text()` |  |
| `setChecked` | done | `handle.set_checked(checked)` |  |
| `setInputFiles` | done | `handle.set_input_files(paths), handle.set_input_file_data(files)` |  |
| `tap` | done | `handle.tap(TapOptions)` | after page.set_touch(true) |
| `textContent` | done | `handle.text_content()` |  |
| `uncheck` | done | `handle.uncheck(CheckOptions)` |  |
| `waitForElementState` | done | `handle.wait_for_state(state)` |  |

### APIRequestContext

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `delete` | done | `api.delete(url, ApiCall)` |  |
| `dispose` | done | `api.dispose()` |  |
| `fetch` | done | `api.fetch(method, url, ApiCall), api.fetch_request(request, ApiCall)` | any method but CONNECT |
| `get` | done | `api.get(url, ApiCall)` |  |
| `head` | done | `api.head(url, ApiCall)` |  |
| `patch` | done | `api.patch(url, ApiCall)` |  |
| `post` | done | `api.post(url, ApiCall)` |  |
| `put` | done | `api.put(url, ApiCall)` |  |
| `storageState` | done | `api.storage_state(), api.save_storage_state(path)` | the local storage is that of ApiOptions.storage_state |

### APIRequest

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `newContext` | partly | `new_api_context(ApiOptions)` | ignoreHTTPSErrors and clientCertificates only with a server that has TLS 1.3; no PFX file and no passphrase |

### APIResponse

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `body` | done | `response.body()` |  |
| `dispose` | done | `response.dispose()` | a plain value: it also goes with its variable |
| `headers` | done | `response.headers()` |  |
| `headersArray` | done | `response.headers_array()` |  |
| `json` | done | `response.json<T>()` |  |
| `ok` | done | `response.ok()` |  |
| `status` | done | `ApiResponse.status` |  |
| `statusText` | done | `response.status_text()` |  |
| `text` | done | `response.text()` |  |
| `url` | done | `ApiResponse.url` |  |

### Clock

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `fastForward` | done | `clock.fast_forward(ms)` | duration_ms reads "01:30" |
| `install` | done | `clock.install(time)` |  |
| `pauseAt` | done | `clock.pause_at(time)` |  |
| `resume` | done | `clock.resume()` |  |
| `runFor` | done | `clock.run_for(ms)` |  |
| `setFixedTime` | done | `clock.set_fixed_time(time)` | epoch_ms reads "2027-06-01T12:00:00Z" |
| `setSystemTime` | done | `clock.set_system_time(time)` |  |

### Tracing

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `group` | done | `tracing.group(name, Option<SourcePlace>)` |  |
| `groupEnd` | done | `tracing.group_end()` |  |
| `start` | partly | `tracing.start(TraceRecording)` | Playwright's trace viewer opens the file; a step has a line in the source only through group(name, place), and sources keeps those files |
| `startChunk` | done | `tracing.start_chunk(title, name)` | as in Playwright, the requests in it are those since start |
| `stop` | done | `tracing.stop(path)` |  |
| `stopChunk` | done | `tracing.stop_chunk(path)` |  |

### Video

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `delete` | done | `video.delete()` |  |
| `path` | done | `video.path()` | context.close_and_save() writes the file |
| `saveAs` | done | `video.save_as(path)` | before the page is closed, it writes the video up to now |

### Coverage

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `startCSSCoverage` | done | `page.start_css_coverage(CssCoverageOptions)` |  |
| `startJSCoverage` | done | `page.start_js_coverage(JsCoverageOptions)` |  |
| `stopCSSCoverage` | done | `page.stop_css_coverage()` | places are bytes of the text |
| `stopJSCoverage` | done | `page.stop_js_coverage()` | places are bytes of the source |

### CDPSession

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `on` | partly | `session.events()` | read in turn; no callbacks |
| `addListener` | partly | `session.events()` | read in turn; no callbacks |
| `off` | none |  | there are no callbacks to take back |
| `removeListener` | none |  | there are no callbacks to take back |
| `once` | partly | `session.wait_for_event(method)` | a wait; no callbacks |
| `send` | done | `session.send(method, params)` | a step of a trace |
| `detach` | done | `session.detach()` | a step of a trace |

### Selectors

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `register` | partly | `bloodwright.register_selector(name, script), register_selector_file(name, path)` | no contentScript: a locator finds and uses its element in one script of the page, and an element of another world cannot be handed over to it |
| `setTestIdAttribute` | done | `bloodwright.set_test_id_attribute(name)` | ContextOptions.test_id_attribute for one context; not in a context with java_script: false |

### WebError

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `error` | done | `context.page_errors()` |  |
| `page` | done | `error.page()` |  |

### LocatorAssertions

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `toBeAttached` | done | `locator.expect(.Attached)` |  |
| `toBeChecked` | done | `locator.expect(.Checked), expect(.Unchecked), expect(.Indeterminate)` |  |
| `toBeDisabled` | done | `locator.expect(.Disabled)` |  |
| `toBeEditable` | done | `locator.expect(.Editable)` |  |
| `toBeEmpty` | done | `locator.expect(.Empty)` |  |
| `toBeEnabled` | done | `locator.expect(.Enabled)` |  |
| `toBeFocused` | done | `locator.expect(.Focused)` |  |
| `toBeHidden` | done | `locator.expect(.Hidden)` |  |
| `toBeInViewport` | done | `locator.expect(.InViewport), expect(.InViewportRatio(least))` |  |
| `toBeVisible` | done | `locator.expect(.Visible)` |  |
| `toContainClass` | done | `locator.expect(.ContainsClass(classes)), expect(.ContainsClasses(list))` |  |
| `toContainText` | done | `locator.expect(.ContainsText(text)), expect(.TextMatching(pattern)), expect(.ContainsTexts(list)), expect(.ContainsTextsMatching(patterns))` | all the text, or the displayed text with use_inner_text |
| `toHaveAccessibleDescription` | done | `locator.expect(.Description(text)), expect(.DescriptionMatching(pattern))` |  |
| `toHaveAccessibleErrorMessage` | done | `locator.expect(.ErrorMessage(text)), expect(.ErrorMessageMatching(pattern))` |  |
| `toHaveAccessibleName` | done | `locator.expect(.Name(text)), expect(.NameMatching(pattern))` |  |
| `toHaveAttribute` | done | `locator.expect(.Attr(name)), expect(.AttrIs(name, value)), expect(.AttrMatching(name, pattern))` |  |
| `toHaveClass` | done | `locator.expect(.Class(text)), expect(.ClassMatching(pattern)), expect(.Classes(list))` |  |
| `toHaveCount` | done | `locator.expect(.Count(n))` |  |
| `toHaveCSS` | done | `locator.expect(.Css(name, value)), expect(.CssMatching(name, pattern))` |  |
| `toHaveId` | done | `locator.expect(.Id(text)), expect(.IdMatching(pattern))` |  |
| `toHaveJSProperty` | done | `locator.expect(property_is(name, value))` |  |
| `toHaveRole` | done | `locator.expect(.Role(role))` |  |
| `toHaveScreenshot` | done | `locator.expect_screenshot(name, SnapshotOptions), locator.expect_own_screenshot(), locator.expect_not_screenshot(name)` | without a name only in page_test and run_test |
| `toHaveText` | done | `locator.expect(.Text(text)), expect(.TextMatching(pattern)), expect(.Texts(list))` | all the text, or the displayed text with use_inner_text |
| `toHaveValue` | done | `locator.expect(.Value(text)), expect(.ValueMatching(pattern))` |  |
| `toHaveValues` | done | `locator.expect(.Values(list)), expect(.ValuesMatching(patterns))` |  |
| `toMatchAriaSnapshot` | done | `locator.expect(.AriaSnapshot(tree)), locator.expect_aria_snapshot(name), locator.expect_own_aria_snapshot(), locator.expect_not_aria_snapshot(name)` |  |
| `not` | done | `locator.expect_not(check)` |  |

### PageAssertions

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `toHaveScreenshot` | done | `page.expect_screenshot(name, SnapshotOptions), page.expect_own_screenshot(), page.expect_not_screenshot(name)` | without a name only in page_test and run_test |
| `toHaveTitle` | done | `page.expect(.Title(text)), expect(.TitleMatching(pattern))` |  |
| `toHaveURL` | done | `page.expect(.Url(url)), expect(.UrlGlob(glob)), expect(.UrlMatching(pattern)), expect_url_where(closure)` |  |
| `not` | done | `page.expect_not(check)` |  |

### APIResponseAssertions

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `toBeOK` | done | `response.expect_ok()` |  |
| `not` | done | `response.expect_not_ok()` |  |

### SnapshotAssertions

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `toMatchSnapshot` | done | `expect_snapshot(name, text), expect_bytes_snapshot(name, bytes), png.expect_snapshot(name)` |  |

### BrowserType

| Playwright | Status | Bloodwright | Note |
|---|---|---|---|
| `connect` | partly | `Wire.Connect(server.ws_endpoint())` | to a browser of launch_server on this machine; not to a server of Playwright, whose protocol is its own |
| `connectOverCDP` | partly | `Wire.Connect(address), Wire.ConnectWith(address, ConnectOptions), Wire.Remote(address, RemoteOptions)` | by its ws:// address on this machine, and by its wss:// address elsewhere |
| `executablePath` | done | `bloodwright.chrome_path(options)` |  |
| `launch` | partly | `Wire.Launch(LaunchOptions)` | the sandbox is always on; no firefoxUserPrefs; handleSIG options and tracesDir are not needed: a helper process ends the browser, and no trace is on the disk before stop |
| `launchPersistentContext` | partly | `LaunchOptions.profile_dir, bloodwright.persistent_context(ContextOptions)` | limits of launch and newContext |
| `launchServer` | partly | `bloodwright.launch_server(LaunchOptions, port), server.ws_endpoint(), server.close()` | speaks the DevTools protocol; always 127.0.0.1, with Chrome's own path; no host, wsPath, kill or process |
| `name` | done | `bloodwright.browser_name()` |  |
