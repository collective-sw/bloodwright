#!/bin/sh
# Makes a project that fetches the library as a package, as the README says, and runs a test in it.
# What a fetched package may not do, such as putting a service in the place of its caller's, shows
# only there and not in this workspace. It fetches the last commit of the branch that is checked
# out, so commit first. Exits with 1 unless the project checks and its tests pass.
#
#   BLOODWRIGHT_CHROME=/path/to/chrome tools/consumer-check.sh
set -u
cd "$(dirname "$0")/.." || exit 1
repo=$PWD
branch=$(git rev-parse --abbrev-ref HEAD) || exit 1
[ -z "$(git status --porcelain -- bloodwright)" ] || echo "note: the library has changes that are not committed, and they are not tested here" >&2

work=$(mktemp -d "${TMPDIR:-/tmp}/bloodwright-consumer.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
trap 'exit 1' INT TERM
mkdir "$work/login" "$work/tmp"
cd "$work/login" || exit 1

# The grants are those of the README. Keep them the same.
cat >package.blood <<EOF
Package {
    name: "login"
    toolchain: "0.0.28"
    caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler]
    deps: [
        Dep { name: "bloodwright", source: .Git { url: "file://$repo", branch: "$branch", path: "bloodwright" }, caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler] }
    ]
    grants: [
        Grant { via: ["bloodwright", "http"], source: .Blood, caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
        Grant { via: ["bloodwright", "http", "schedule"], source: .Blood, caps: [.Clock] }
        Grant { via: ["bloodwright", "http", "tls.io"], source: .Blood, caps: [.Fs, .Net] }
        Grant { via: ["bloodwright", "tls"], source: .Blood, caps: [.Fs] }
    ]
}
EOF
cat >login_tests.blood <<'EOF'
namespace login

@tag("chrome")
test "a page is opened and checked" {
    provide { bloodwright.ChromeTest } {
        bloodwright.page_test("a page is opened and checked") { page => try {
            page.set_content("<title>Login</title><h1>Sign in</h1><button onclick=\"this.textContent = 'In'\">Go</button>")?
            page.by_role("button").named("Go").click()?
            page.by_role("button").expect(.Text("In"))?
        } }?
    }
}

test "a test without a browser runs" {
    provide { bloodwright.ApiTest } {
        bloodwright.run_test("a test without a browser runs") { => try { bloodwright.expect_equal("two", 1u64 + 1u64, 2u64)? } }?
    }
}
EOF

fail() { echo "consumer: $1" >&2; cat "$work/log" >&2; exit 1; }
blood pkg lock >"$work/log" 2>&1 || fail "the packages cannot be locked"
blood check --all-errors >"$work/log" 2>&1 || fail "the project does not check"
TMPDIR="$work/tmp" BLOOD_NO_VERDICT_CACHE=1 BLOODWRIGHT_OUTPUT="$work/out" blood test >"$work/log" 2>&1 || fail "its tests do not pass"
tail -1 "$work/log"
echo "ok: a project that fetches the library at $(git -C "$repo" rev-parse --short HEAD) checks, and its tests pass"
