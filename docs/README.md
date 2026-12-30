# Bloodwright documentation

Bloodwright drives Chrome from the [Blood](https://github.com/anomalyco/blood) programming language, for browser tests and scripts. If you know Playwright, you know most of the names.

## Start here

- [Getting started](getting-started.md): install Bloodwright, write a test and run it.

## Guides

| Guide | Read it to |
|---|---|
| [Write tests](guides/writing-tests.md) | Give tests steps, checks, groups, snapshots and shared logins |
| [Find elements and act on them](guides/locators.md) | Choose locators that last, and know what each action waits for |
| [Run tests](guides/test-runner.md) | Use `bloodwright-test`: filters, retries, projects, web servers, reports, CI |
| [Mock the network](guides/network.md) | Answer requests yourself, replay recordings and call an HTTP API |
| [Debug tests](guides/debugging.md) | Read a failure, step through a test, and record traces and videos |
| [Use Blood Browser](guides/blood-browser.md) | Run tests in Blood Browser in place of Chrome |
| [Use Kitesurf](guides/kitesurf.md) | Run tests in Cloudflare's browser for agents, on your machine or at Cloudflare |
| [Let a language model drive a browser](guides/mcp.md) | Add `bloodwright-mcp` to Claude Code, Cursor and other MCP clients |
| [Record a test](guides/codegen.md) | Let `bloodwright-codegen` write the first version of a test |

## Reference

- [API reference](api/README.md): every call, with a description and an example.
- [COVERAGE.md](../COVERAGE.md): each member of Playwright, with the Bloodwright call for it.
- [CHANGELOG.md](../CHANGELOG.md): what has changed.

## Change these docs

`tools/docs-check.py` compiles every Blood example in this folder. It also fails when a link is broken, or when a public call is missing from the API reference or has another signature there. Run it after a change to the library's API or to these pages.
