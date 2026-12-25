const { test } = require("@playwright/test")
const { logIn } = require("./login")

test("log in", logIn)
