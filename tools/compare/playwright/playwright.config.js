const { defineConfig } = require("@playwright/test")

module.exports = defineConfig({
  testDir: ".",
  // Lets the tests of one file use all workers. `--workers=1` still runs them one by one.
  fullyParallel: true,
  reporter: "line",
  use: {
    launchOptions: {
      executablePath: process.env.BLOODWRIGHT_CHROME,
      headless: true,
      // Bloodwright keeps the sandbox of Chrome on. Playwright turns it off unless told not to.
      chromiumSandbox: true,
      // Without these, macOS can show keychain prompts.
      args: ["--use-mock-keychain", "--password-store=basic"],
    },
  },
})
