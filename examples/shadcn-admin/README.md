# Tests of shadcn-admin

[shadcn-admin](https://github.com/satnaing/shadcn-admin) is an open source admin dashboard by Sat Naing, built with React, Vite and [shadcn/ui](https://ui.shadcn.com). It has tables, forms, dialogs, drawers, menus, a command menu, a calendar and two themes. This folder holds 38 Bloodwright tests of it.

The app is not a part of this repository. `setup.sh` fetches it at the commit that the tests were written for and builds it. The tests then run against that build on this machine. The app has no server of its own and keeps its made up data in the browser.

## What is tested

| File | Tests | What they cover |
|---|---|---|
| `tests/sign_in_tests.blood` | 6 | Messages of the sign in form, showing a password, signing in and out, the one time code, links between the pages |
| `tests/tasks_tests.blood` | 11 | Filter, sort and pages of the table, the drawer for a new task, the menu of a row, bulk actions, importing a file |
| `tests/users_tests.blood` | 4 | Inviting, adding and deleting a user, filters by role and by name |
| `tests/settings_tests.blood` | 6 | The five settings forms: text, select, radio, switch, checkbox, calendar and a list with search |
| `tests/shell_tests.blood` | 11 | Sidebar, command menu, theme, keyboard shortcuts, a phone sized window, the 404 page, tabs, apps and chats |

`tests/app.blood` has the two helpers that all tests share.

## What it shows of Bloodwright

- **Elements are found as a person finds them:** by role and name, by label, by placeholder and by text. CSS is used only where the app gives nothing better, such as the rows of a table and the toasts.
- **No test sleeps.** Every click and every check waits by itself for the dialog, the menu or the toast.
- **The clock belongs to the test.** The app waits two seconds when it signs in and when it changes many tasks. `page.clock().install()` and `fast_forward(2_000)` make that take no time. `set_fixed_time` makes the calendar open on a month that the test knows.
- **Requests can be stopped.** The app asks Google for its fonts. `app_test` stops those requests, so a run never leaves this machine.
- **Files come from memory.** The import test gives the file input a CSV file and a text file that exist only in the test.
- **The browser is set up for a test:** a dark color scheme for one, a window as narrow as a phone for another.
- **Cookies are read.** The app keeps its token and the state of the sidebar in cookies, and the tests look at both.
- **Each test has a browser context of its own,** so the tests run side by side and share nothing.

## Run it

You need Blood 0.0.23 (with a newer one, run `blood toolchain install 0.0.23` and `export BLOOD_TOOLCHAIN=0.0.23` first), Chrome or `chrome-headless-shell`, git, Node 22 and pnpm.

```sh
cd examples/shadcn-admin
./setup.sh                                    # fetches and builds the app into app/, once
export BLOODWRIGHT_CHROME=/path/to/chrome-headless-shell
```

With the runner, which starts the app and stops it again:

```sh
(cd ../.. && blood build runner.main -o bloodwright-test)
cd tests
../../../bloodwright-test
```

It prints one line for each test, ends with `38 passed`, and writes an HTML report to `tests/bloodwright-report/`. `tests/bloodwright.config.json` tells it how to start the app.

With `blood test` alone, start the app yourself:

```sh
(cd app && pnpm exec vite preview --port 4173 --strictPort --host 127.0.0.1) &
cd tests
blood test
```

It ends with `passed=38 failed=0`. On an Apple M series laptop the 38 tests take about 8 seconds this way, and about 11 seconds with the runner, which also starts the app.

## How the package is set up

`tests/package.blood` fetches Bloodwright from GitHub, as a project of your own would. `tests/package.lock` names the commit. Run `blood pkg update` in `tests/` for a newer one.

The tests are in a folder beside the app and not around it, because Blood does not load a package that has symbolic links in its folder, and pnpm makes such links in `node_modules`.

## When the app changes

`COMMIT` in `setup.sh` names the commit of the app. To test a newer one, change it, run `setup.sh` again and mend what fails. The tests read the tasks and the users from the page, so new made up data does not break them.

shadcn-admin has the MIT license. Its code is fetched to your machine and is not copied into this repository.
