# Let a language model drive a browser

`bloodwright-mcp` is a server for the [Model Context Protocol](https://modelcontextprotocol.io). A client such as Claude Code, Cursor or VS Code starts it, and the model in that client can then open pages, click, type and read what is there.

It works as [Playwright's MCP server](https://github.com/microsoft/playwright-mcp) does. The tools, their arguments and most options have the same names, so a prompt written for one works with the other. [What is different](#what-is-different) lists the rest.

## Install

`bloodwright-mcp` comes with the other programs of a release. [Getting started](../getting-started.md#4-install-the-test-runner) says how to install them. Until the first release that has it, build it in a copy of the Bloodwright repository:

```sh
blood build mcp_server.main --release -o bloodwright-mcp
```

It uses the Chrome that you have installed.

## Add it to your client

In Claude Code:

```sh
claude mcp add bloodwright -- /path/to/bloodwright-mcp
```

Most other clients take a JSON file:

```json
{
  "mcpServers": {
    "bloodwright": {
      "command": "/path/to/bloodwright-mcp",
      "args": ["--isolated"]
    }
  }
}
```

VS Code has the same in `.vscode/mcp.json`, with `servers` in place of `mcpServers`.

Then ask for something: "Open http://localhost:3000, add two guests and tell me if the total is right." The browser starts with the first call that needs it.

## How the model sees a page

It reads the page as a tree of roles and names, not as a picture. Each element that it can act on has a ref:

```yaml
- heading "Your cart" [level=1] [ref=e2]
- textbox "Item" [ref=e7]
- button "Add" [ref=e12]
```

`browser_click` with the target `e12` clicks the button. A target can also be a CSS selector, or a locator such as `by_role("button").named("Add")`.

After an action the answer says what has changed in the tree. It also has the same action in Blood, which you can use in a test:

```blood
page.by_role("button").named("Add").click()?
```

## Tools

These are always there:

| Tools | What they do |
|---|---|
| `browser_navigate`, `browser_navigate_back`, `browser_tabs`, `browser_close` | Go to pages and handle tabs |
| `browser_snapshot`, `browser_find`, `browser_take_screenshot` | Read the page |
| `browser_click`, `browser_hover`, `browser_drag`, `browser_type`, `browser_press_key`, `browser_fill_form`, `browser_select_option` | Act on it |
| `browser_file_upload`, `browser_drop`, `browser_handle_dialog` | Give it files and answer its dialogs |
| `browser_wait_for`, `browser_evaluate` | Wait for a text, and run JavaScript |
| `browser_console_messages`, `browser_network_requests`, `browser_network_request` | See what went on |
| `browser_resize`, `browser_emulate_media` | Change its size, or ask for dark colors |

`--caps` adds more, such as `--caps testing,storage`. Every tool takes room in the context of the model, so add only what you need.

| Word | What it adds |
|---|---|
| `vision` | The mouse at a place in pixels, for pages that a tree does not describe |
| `pdf` | `browser_pdf_save` |
| `testing` | Checks, and `browser_generate_locator` |
| `storage` | Cookies, local and session storage, and files with a login |
| `network` | Made up answers to requests, and going offline |
| `devtools` | Playwright traces, videos, highlights, and what needs a person at the browser: recording and notes |

## Work with a person at the browser

These tools come with `--caps devtools`.

- `browser_highlight` draws a frame around an element, and `browser_hide_highlight` takes it away.
- `browser_start_recording` records what you do in the browser, and `browser_stop_recording` gives it to the model as Blood code. The code has all that you type, also passwords.
- `browser_annotate` opens a window with a picture of the page. Draw boxes on it, write what you mean, and press Send. The model waits meanwhile, then gets your notes and the picture. This needs a browser with a window. If your client gives up on a call after a minute or so, raise that limit first.

For a video, `browser_start_video` and `browser_stop_video` write a `.webm` file for each tab. `browser_video_chapter` shows a card with a title over the page. `browser_video_show_actions` shows the name of each action and a mouse that travels to it.

## Options

| Option | What it does |
|---|---|
| `--headless` | Shows no window. Without it there is one, unless Linux has no display |
| `--browser NAME`, `--executable-path PATH` | Choose the browser |
| `--isolated` | Forgets cookies and storage when the browser closes |
| `--user-data-dir DIR` | Keeps them in this profile |
| `--storage-state FILE` | Starts with a [saved login](writing-tests.md) |
| `--cdp-endpoint URL` | Uses a browser that runs already. An address of another machine must begin with `wss://` or `https://` |
| `--cdp-header "NAME: VALUE"` | Sent when connecting to such a machine, for a token, and to no other. Can be given several times |
| `--device NAME`, `--viewport-size "1280,720"` | Set the size of the page |
| `--allowed-origins LIST`, `--blocked-origins LIST` | Limit which servers the pages can ask |
| `--output-dir DIR` | The folder for screenshots, downloads and snapshots. Without it, `.bloodwright-mcp` |
| `--snapshot-mode none`, `--image-responses omit`, `--codegen none` | Make the answers shorter |

`bloodwright-mcp --help` lists all of them.

## The profile

Without `--isolated` the browser keeps its cookies, so you sign in once. Each folder that the server runs in has a profile of its own, in your cache folder. Only one server at a time can use a profile. Start others with `--isolated`.

## Use a browser that runs already

Start Chrome with a port and a profile for this, and name the port:

```sh
google-chrome --remote-debugging-port=9222 --user-data-dir=/tmp/shared
bloodwright-mcp --cdp-endpoint http://127.0.0.1:9222
```

The model sees the tabs that are open. `browser_close` leaves the browser and its tabs as they are.

It can also be [Kitesurf](kitesurf.md#with-the-mcp-server), on this machine or at Cloudflare.

## When something goes wrong

- A tab that has crashed or does not answer says so in the list of tabs, and the other tabs go on. `browser_navigate` opens a new tab in its place.
- If the browser was closed, the next call starts a new one and says that the earlier tabs are gone.
- The server hears the client while `browser_wait_for` and `browser_annotate` wait, so both can be cancelled. A call that does something in the page comes to its end first.

## Stay safe

A page can contain text that tries to give the model orders. So:

- The model reads and writes files only in the folder that the server runs in and in the output folder, and it cannot open `file:` addresses. `--allow-unrestricted-file-access` lifts both limits.
- That folder is usually your project, so the model can also write files there that other programs run, such as `.git/hooks/pre-commit` or `.mcp.json`. Start the server in a folder of its own if a model without supervision uses it.
- `--allowed-origins` and `--blocked-origins` help against mistakes. No call of the model takes them back, but they are no wall against a page that means harm.
- `browser_evaluate` runs any JavaScript in the page, with the logins that the browser has. Use `--isolated` for sites that you do not trust.

## What is different

- The code in the answers is Blood, not JavaScript.
- Two tools are missing. `browser_run_code_unsafe` runs code in the server, and Blood is compiled. `browser_resume` goes on with a Playwright test that was stopped in the debugger, and Bloodwright's tests have no such connection. [`page.pause`](debugging.md) has buttons for that.
- Videos are `.webm`, or `.mov` if the file name says so, and not `.mp4`. There is no `fps`: a video has at most 25 pictures a second.
- `browser_annotate` opens a window of the same browser and not the Playwright Dashboard.
- A highlight goes when its page goes to another document.
- The server speaks over standard input and output only. There is no `--port`, no configuration file and no browser extension.
- `--browser` knows Chrome, Chromium and Blood Browser. Firefox, WebKit and Edge are out of scope.
- Traces are one zip file, for `npx playwright show-trace`.
