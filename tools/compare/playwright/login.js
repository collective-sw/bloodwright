const { expect } = require("@playwright/test")
const { appendFileSync } = require("node:fs")
const { join } = require("node:path")
const { pathToFileURL } = require("node:url")

const url = new URL("login.html", pathToFileURL(join(__dirname, "/"))).href

/** One login, from a new context to the last assertion. Writes down how long that took. */
exports.logIn = async ({ browser }) => {
  const start = process.hrtime.bigint()
  const context = await browser.newContext()
  const page = await context.newPage()
  await page.goto(url)
  await page.getByTestId("username").fill("ada")
  await page.getByTestId("password").fill("correct horse")
  await page.getByText("Sign in").click()
  await page.waitForURL(/#dashboard$/)
  await expect(page.locator("h1")).toContainText("Welcome, Ada")
  expect(await page.title()).toBe("Dashboard")
  const us = (process.hrtime.bigint() - start) / 1000n
  appendFileSync(process.env.BODY_TIMES, `body_us ${us}\n`)
  await context.close()
}
