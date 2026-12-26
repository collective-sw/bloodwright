#!/bin/sh
# Builds bloodwright-test and runs it on a copy of tools/runner-fixture in every way that the
# docs name: exit codes, retries, projects, shards, reports, a web server, signals. Prints one
# line for each check and exits with 1 unless all are right and nothing is left running.
# Needs python3 for the web server and to read JSON. With BLOODWRIGHT_CHROME it also tests the
# shared browser. Words as arguments run only the parts whose name has one of them. After `--not`
# they name the parts to leave out.
set -u
cd "$(dirname "$0")/.." || exit 1
repo=$PWD
leave_out=0
if [ "${1:-}" = "--not" ]; then leave_out=1; shift; fi
only=$*

work=$(mktemp -d "${TMPDIR:-/tmp}/bloodwright-runner.XXXXXX") || exit 1
work=$(cd "$work" && pwd -P)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' INT TERM
mkdir "$work/state" "$work/tmp"
export SHOP_STATE="$work/state" TMPDIR="$work/tmp"
unset CI BLOODWRIGHT_ENDPOINT BLOODWRIGHT_OUTPUT BLOODWRIGHT_PROJECT FORCE_COLOR BLOODWRIGHT_UPDATE_SNAPSHOTS GITHUB_ACTIONS GITLAB_CI JENKINS_URL

blood build runner.main -o "$work/bloodwright-test" >"$work/build.log" 2>&1 || { cat "$work/build.log" >&2; exit 1; }
cp -R tools/runner-fixture "$work/shop"
cd "$work/shop" || exit 1

passed=0
bad=0
ok() { passed=$((passed + 1)); echo "ok    $1"; }
wrong() { bad=$((bad + 1)); echo "WRONG $1"; echo "--- exit $code"; cat "$work/out" "$work/err"; echo "---"; }
# run EXIT ARGS...: runs the program and notes what it did.
code=0
run() {
    "$work/bloodwright-test" "$@" >"$work/out" 2>"$work/err"
    code=$?
}
exits() { if [ "$code" -eq "$1" ]; then ok "$2"; else wrong "$2 (wanted exit $1, got $code)"; fi; }
has() { if grep -qF -- "$1" "$work/out" "$work/err"; then ok "$2"; else wrong "$2 (no \"$1\")"; fi; }
hasnt() { if grep -qF -- "$1" "$work/out" "$work/err"; then wrong "$2 (found \"$1\")"; else ok "$2"; fi; }
is() { if [ "$1" = "$2" ]; then ok "$3"; else wrong "$3 (\"$1\" is not \"$2\")"; fi; }
json() { python3 -I -c "import json,sys; d=json.load(open(sys.argv[1])); print($2)" "$1" 2>&1; }
config() { printf '%s\n' "$1" >bloodwright.config.json; }
fresh() { rm -rf "$work/state" test-results bloodwright-report blob-report bloodwright.config.json; mkdir "$work/state"; }
part() {
    fresh
    named=0
    for word in $only; do case "$1" in *"$word"*) named=1 ;; esac; done
    # Without words, every part runs.
    if [ -z "$only" ] || [ "$named" -ne "$leave_out" ]; then echo "== $1"; return 0; fi
    return 1
}
# A process that has ended stays in the list until its parent takes note. `kill -0` still finds it, so ask for its state.
alive() { case "$(ps -o stat= -p "$1" 2>/dev/null)" in "" | Z*) return 1 ;; esac; }
gone() {
    for _ in $(seq 100); do alive "$1" || break; sleep 0.1; done
    if alive "$1"; then wrong "$2 (process $1 is still there: $(ps -o ppid=,stat=,args= -p "$1"))"; kill -9 "$1"; else ok "$2"; fi
}

if part "run"; then
    run -g "adds$"
    exits 0 "a run that passes"
    has "  ok 1 shop_tests.blood:5 shop.adds (" "the list reporter names file, line and test"
    has "  1 passed (" "the summary counts what passed"
    run --grep-invert @long
    exits 1 "a run with failures"
    has "5 failed" "failures are counted"
    has "3 != 4" "the values of an assert are shown"
    has "Test timeout of 300ms exceeded." "a timeout says so"
    has "printed to out" "what a failed test printed is shown"
    has "skip 1 shop_tests.blood:26 shop.is left out" "a skipped test is told"
    run --quiet "says something"
    hasnt "printed to out" "--quiet hides what tests print"
    run nothing.like.this
    exits 1 "no tests found is a failure"
    has "Error: no tests found" "no tests found is said"
    run --pass-with-no-tests nothing.like.this
    exits 0 "--pass-with-no-tests"
    run --nonsense
    exits 1 "a wrong option"
    has "Error: --nonsense is not an option; --help lists them" "a wrong option is named"
    run --help
    exits 0 "--help"
    run "shop_tests.blood:5"
    has "  1 passed (" "a filter with a line takes one test"
    run "with <odd> & 'signs' \$5"
    exits 0 "a test with an odd name runs"
    has "shop_tests.blood:41 shop.has a \"name\" with <odd> & 'signs' \$5" "and has its place"
    run -g "writes a skipped"
    has "skip 1" "a test that skips itself counts as skipped"
    run -g "writes a failed"
    has "expected the total <5> & got \"4\"" "the error that the test helpers wrote is shown"
    has "the title is wrong" "and the soft failures"
    run -g 'adds$'
    is "$(find test-results -name result.json)" "" "a run deletes the files of the run before it"
    printf 'test "talks" { provide { std.sys.Host } { for i in 0..20000 { std.sys.Stdio.write_out("line $i of a lot of text\\n")? }; assert false } }\n' >>shop_tests.blood
    run -g talks
    has "line 19999 of a lot" "much output does not block the run"
    printf 'test "broken" { nope() }\n' >>shop_tests.blood
    run
    exits 1 "a file that does not compile"
    has "nope is not bound" "the message of the compiler is shown"
    cp "$repo/tools/runner-fixture/shop_tests.blood" .
fi

if part "retries"; then
    run --retries 2 "works the second time"
    exits 0 "a test that passes on a retry does not fail the run"
    has "  1 flaky" "it is flaky"
    has "FAIL 1 shop_tests.blood:10 shop.works the second time" "the first run is told"
    has "(retry #1)" "and the retry"
    is "$(cat state/count--0 2>/dev/null || cat "$work/state/count--0")" "xx" "it ran twice, not three times"
    fresh
    run --retries 1 -g "second time|adds"
    exits 1 "a test that fails on every retry fails the run"
    is "$(grep -c 'shop.adds (' "$work/out")" "1" "a test that passed is not run again"
    has "Retry #1" "the errors of a retry are shown"
    fresh
    run --retries 1 --fail-on-flaky-tests "works the second time"
    exits 1 "--fail-on-flaky-tests"
fi

if part "projects"; then
    config '{"projects": [
        {"name": "setup", "grep": "adds$"},
        {"name": "phone", "use": {"viewport": {"width": 390, "height": 844}}, "grep": "sees its|second time", "retries": 1, "timeout": 7000, "workers": 3, "dependencies": ["setup"]},
        {"name": "desk", "grep": "sees its", "dependencies": ["setup"], "snapshotDir": "shots"}]}'
    run
    exits 0 "projects with a dependency"
    has "[setup] " "the project is named before the test"
    is "$(grep -E '^ *(ok|FAIL) 1 ' "$work/out" | grep -c '\[setup\]')" "1" "the set-up project runs first"
    is "$(grep '^BLOODWRIGHT_PROJECT=' "$work/state/env-phone")" "BLOODWRIGHT_PROJECT=phone" "a test sees its project"
    is "$(grep '^BLOODWRIGHT_PROJECT_OPTIONS=' "$work/state/env-phone")" 'BLOODWRIGHT_PROJECT_OPTIONS={"viewport":{"width":390,"height":844}}' "and its options"
    is "$(grep '^BLOOD_TEST_TIMEOUT_MS=' "$work/state/env-phone")" "BLOOD_TEST_TIMEOUT_MS=7000" "and its timeout"
    is "$(grep '^BLOOD_JOBS=' "$work/state/env-phone")" "BLOOD_JOBS=3" "and its workers"
    is "$(grep '^BLOODWRIGHT_OUTPUT=' "$work/state/env-desk")" "BLOODWRIGHT_OUTPUT=$work/shop/test-results/desk" "and its folder"
    is "$(grep '^BLOODWRIGHT_SNAPSHOT_DIR=' "$work/state/env-desk")" "BLOODWRIGHT_SNAPSHOT_DIR=$work/shop/shots" "and its snapshots"
    run --project desk
    has "Running 2 tests" "--project takes the project and what it depends on"
    hasnt "[phone]" "and leaves the others"
    run --project desk --no-deps
    has "Running 1 test " "--no-deps leaves the set-up out"
    run --project nope
    exits 1 "an unknown project"
    has "nope" "is named"
    config '{"projects": [{"name": "setup", "grep": "adds wrong", "teardown": "clean"}, {"name": "clean", "grep": "sees its"}, {"name": "desk", "grep": "adds$", "dependencies": ["setup"]}]}'
    run
    exits 1 "a set-up project that fails"
    has "1 did not run" "keeps the projects after it from running"
    has "[clean] " "but the tear-down project runs"
    run -x
    has "[clean] " "also when -x has stopped the run"
    config '{"projects": [{"name": "a", "dependencies": ["b"]}, {"name": "b", "dependencies": ["a"]}]}'
    run
    exits 1 "projects that depend on each other are refused"
fi

if part "choosing"; then
    run --list --shard=1/3 --grep-invert @long; cp "$work/out" "$work/one"
    run --list --shard=2/3 --grep-invert @long; cp "$work/out" "$work/two"
    run --list --shard=3/3 --grep-invert @long; cp "$work/out" "$work/three"
    run --list --grep-invert @long
    exits 0 "--list"
    is "$(grep -h '^  ' "$work/one" "$work/two" "$work/three" | sort)" "$(grep '^  ' "$work/out" | sort)" "the shards together are all tests, each once"
    run --shard=4/3
    exits 1 "a shard that is not there"
    run --repeat-each 3 "shop_tests.blood:5"
    has "  3 passed (" "--repeat-each"
    run -g "@money" --list
    has "Total: 1 test in 1 file" "--grep finds tags"
    run -g adds
    run --last-failed
    has "Running 1 test " "--last-failed takes what failed"
    has "shop.adds wrong" "and nothing else"
    run -x --workers 1 --grep-invert "@long|@slow"
    exits 1 "-x"
    has "  1 failed" "-x stops at the first failure"
    has "did not run" "and says how many did not run"
    run --max-failures 2 --workers 1 --grep-invert "@long|@slow"
    has "  2 failed" "--max-failures stops at that many"
    run --timeout 200 "takes a while"
    exits 1 "--timeout"
    has "Test timeout of 200ms exceeded." "is told to blood test"
    run --timeout 0 "takes a while"
    exits 0 "--timeout 0 is no limit"
    run --workers 2 -u --output out "sees its"
    is "$(grep '^BLOOD_JOBS=' "$work/state/env-")" "BLOOD_JOBS=2" "--workers"
    is "$(grep '^BLOODWRIGHT_UPDATE_SNAPSHOTS=' "$work/state/env-")" "BLOODWRIGHT_UPDATE_SNAPSHOTS=1" "--update-snapshots"
    is "$(grep '^BLOODWRIGHT_OUTPUT=' "$work/state/env-")" "BLOODWRIGHT_OUTPUT=$work/shop/out/tests" "--output"
    rm -rf out
    printf '\n@tag("only")\ntest "is alone" { assert true }\n' >>shop_tests.blood
    run
    has "Running 1 test " "a test with the tag only runs alone"
    run --forbid-only
    exits 1 "--forbid-only"
    cp "$repo/tools/runner-fixture/shop_tests.blood" .
    printf '# two tests\nshop.adds\nreport_tests.blood:35 shop.report.sees its project\n' >names.txt
    run --list --test-list names.txt
    has "Total: 2 tests in 2 files" "--test-list"
    run --list --test-list-invert names.txt
    has "Total: 10 tests" "--test-list-invert"
    rm names.txt
    config '{"preserveOutput": "failures-only"}'
    run -g "writes a"
    is "$(find test-results -name result.json | wc -l | tr -d ' ')" "1" "preserveOutput keeps only failures"
    rm bloodwright.config.json
    git init -q . && printf '.blood\ntest-results\n' >.gitignore && git add -A &&
        git -c user.name=check -c user.email=check@localhost -c commit.gpgsign=false commit -qm one
    echo >>report_tests.blood
    run --list --only-changed
    has "Total: 4 tests in 1 file" "--only-changed"
    run --only-changed nowhere
    exits 1 "--only-changed with a revision that is not there"
    has "--only-changed: git diff failed:" "says what git says"
    rm -rf .git .gitignore
    cp "$repo/tools/runner-fixture/report_tests.blood" .
    mkdir -p mine && echo keep >mine/file
    run --output mine "shop_tests.blood:5"
    is "$(cat mine/file)" "keep" "a folder of someone else is not emptied"
    rm -rf mine
fi

if part "reports"; then
    config '{"name": "Shop", "retries": 1, "projects": [{"name": "desk"}], "grepInvert": "@long|@slow", "reporter": [["list"], ["json", {"outputFile": "r/report.json"}], ["junit", {"outputFile": "r/junit.xml"}], ["html", {"outputFolder": "r/html"}], ["github"]]}'
    run
    exits 1 "several reporters at once"
    has "::error file=shop_tests.blood" "github: an annotation has the file"
    has "::warning file=shop_tests.blood" "github: a flaky test is a warning"
    has "%0A" "github: new lines are escaped"
    j=r/report.json
    is "$(json $j 'd["stats"]["unexpected"], d["stats"]["flaky"], d["stats"]["skipped"], d["stats"]["expected"]')" "4 1 2 3" "json: the counts"
    is "$(json $j 'sorted(s["file"] for s in d["suites"])')" "['report_tests.blood', 'shop_tests.blood']" "json: a suite for each file"
    is "$(json $j '[(t["status"], [r["status"] for r in t["results"]]) for s in d["suites"] for p in s["specs"] if p["title"]=="works the second time" for t in p["tests"]]')" "[('flaky', ['failed', 'passed'])]" "json: the attempts of a flaky test"
    is "$(json $j '[t["results"][0]["steps"][0]["steps"][0]["title"] for s in d["suites"] for p in s["specs"] if p["title"]=="writes a failed result" for t in p["tests"]]')" "['log in']" "json: steps in steps"
    is "$(json $j '[r["errorLocation"]["line"] for s in d["suites"] for p in s["specs"] if p["title"]=="says something and fails" for t in p["tests"] for r in t["results"]]')" "[37, 37]" "json: the line of the error"
    is "$(python3 -I -c 'import xml.etree.ElementTree as e; r=e.parse("r/junit.xml").getroot(); print(r.get("tests"), r.get("failures"), r.get("skipped"), len(r.findall(".//testcase")), len(r.findall(".//failure")))')" "10 4 2 10 4" "junit: XML that a parser reads, with the counts"
    is "$(grep -c 'src="data:image/png;base64,iVBORw0KGgo=' r/html/index.html)" "2" "html: the picture is in the page"
    is "$(find r/html/data -name '*-trace.zip' | wc -l | tr -d ' ')" "2" "html: the trace is beside it"
    is "$(grep -c '&lt;odd&gt; &amp;' r/html/index.html)" "1" "html: names are escaped"
    is "$(grep -cE 'src="http|href="http|@import' r/html/index.html)" "0" "html: nothing is loaded from elsewhere"
    mkdir -p other && echo "<html>mine</html>" >other/index.html
    BLOODWRIGHT_HTML_OUTPUT_DIR=other run --reporter html,dot "shop_tests.blood:5"
    exits 1 "a page of someone else"
    is "$(cat other/index.html)" "<html>mine</html>" "is not overwritten"
    rm bloodwright.config.json
    run --reporter json "shop_tests.blood:5"
    is "$(json "$work/out" 'd["stats"]["expected"]')" "1" "json to standard output is only json"
    run --reporter nope
    exits 1 "an unknown reporter"
    rm -rf r other "$work/state"; mkdir "$work/state"
    run --shard 1/2 --reporter blob --grep-invert "@long|@slow"
    run --shard 2/2 --reporter blob --grep-invert "@long|@slow"
    is "$(find blob-report -name 'report-*.json' | wc -l | tr -d ' ')" "2" "blob: a file for each shard"
    run merge-reports --reporter json blob-report
    exits 0 "merge-reports"
    is "$(json "$work/out" 'sum(d["stats"][k] for k in ("expected","unexpected","flaky","skipped"))')" "10" "merge-reports has all tests"
    run merge-reports nowhere
    exits 1 "merge-reports without blobs"
fi

# Whatever still runs from here has the name of this folder in its command.
left() { ps -axo pid=,ppid=,command= | grep -F "$work" | grep -vF 'grep -' | grep -v -- "$1"; }

# A web server that notes its own process id. Port 0 is not possible: the config needs the number.
cat >"$work/server.py" <<'E'
import http.server, os, signal, socketserver, sys, time
port, state, wait = int(sys.argv[1]), sys.argv[2], float(sys.argv[3])
open(state + "/server.pid", "w").write(str(os.getpid()))
def stop(number, frame):
    open(state + "/signal", "w").write(signal.Signals(number).name)
    os._exit(0)
signal.signal(signal.SIGTERM, stop)
signal.signal(signal.SIGINT, stop)
time.sleep(wait)
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200 if self.path == "/ready" else 500); self.end_headers(); self.wfile.write(b"hi")
    def log_message(self, *a): pass
print("serving", flush=True)
# Not HTTPServer: it asks a name server for the name of this machine first.
socketserver.TCPServer.allow_reuse_address = True
socketserver.TCPServer(("127.0.0.1", port), H).serve_forever()
E
free_port() { python3 -I -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])'; }

if part "server"; then
    port=$(free_port)
    serve="python3 -I '$work/server.py' $port '$work/state' 0.3"
    config "{\"webServer\": {\"command\": \"$serve\", \"url\": \"http://127.0.0.1:$port/ready\", \"stdout\": \"pipe\"},
        \"globalSetup\": \"echo SHOP_TOKEN=abc >>\\\"\$BLOODWRIGHT_ENV_FILE\\\"\", \"globalTeardown\": \"echo done >'$work/state/teardown'\"}"
    run "sees its"
    exits 0 "a web server, a set-up and a tear-down"
    has "serving" "what the server prints is shown"
    gone "$(cat "$work/state/server.pid")" "the server is stopped after the tests"
    is "$(cat "$work/state/signal")" "SIGTERM" "with a signal, and not by force"
    is "$(grep '^SHOP_TOKEN=' "$work/state/env-")" "SHOP_TOKEN=abc" "the set-up hands a variable to the tests"
    is "$(cat "$work/state/teardown")" "done" "the tear-down ran"
    config "{\"webServer\": {\"command\": \"python3 -I '$work/server.py' $port '$work/state' 0\", \"port\": $port, \"gracefulShutdown\": {\"signal\": \"SIGINT\"}}}"
    run "sees its"
    is "$(cat "$work/state/signal")" "SIGINT" "gracefulShutdown chooses the signal"
    has_base=$(grep '^BLOODWRIGHT_PROJECT_OPTIONS=' "$work/state/env-")
    is "$has_base" "BLOODWRIGHT_PROJECT_OPTIONS={\"baseURL\":\"http://localhost:$port\"}" "the port of the server is the base of addresses"
    config "{\"webServer\": {\"command\": \"python3 -I '$work/server.py' $port '$work/state' 0\", \"url\": \"http://127.0.0.1:$port/\", \"timeout\": 1500}}"
    run "sees its"
    exits 1 "a server that only answers with errors is not ready"
    # The same with TLS, and a certificate that nobody knows.
    openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj /CN=localhost -keyout "$work/key.pem" -out "$work/cert.pem" 2>/dev/null
    cat >"$work/tls.py" <<'E'
import http.server, os, socketserver, ssl, sys
open(sys.argv[2] + "/server.pid", "w").write(str(os.getpid()))
context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); context.load_cert_chain(sys.argv[3] + "/cert.pem", sys.argv[3] + "/key.pem")
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self): self.send_response(200); self.end_headers()
    def log_message(self, *a): pass
class S(socketserver.TCPServer):
    allow_reuse_address = True
    def handle_error(self, *a): pass
server = S(("127.0.0.1", int(sys.argv[1])), H)
server.socket = context.wrap_socket(server.socket, server_side=True)
server.serve_forever()
E
    config "{\"webServer\": {\"command\": \"python3 -I '$work/tls.py' $port '$work/state' '$work'\", \"url\": \"https://127.0.0.1:$port/\", \"ignoreHTTPSErrors\": true}}"
    run "shop_tests.blood:5"
    exits 0 "a server with https and ignoreHTTPSErrors"
    gone "$(cat "$work/state/server.pid")" "is stopped too"
    config "{\"webServer\": {\"command\": \"python3 -I '$work/tls.py' $port '$work/state' '$work'\", \"url\": \"https://127.0.0.1:$port/\", \"timeout\": 1500}}"
    run "shop_tests.blood:5"
    exits 1 "and without it the certificate counts"
    # One that is there already.
    config "{\"webServer\": {\"command\": \"$serve\", \"url\": \"http://127.0.0.1:$port/ready\"}}"
    python3 -I "$work/server.py" "$port" "$work/state" 0 >/dev/null 2>&1 &
    mine=$!
    for _ in $(seq 100); do python3 -I -c "import socket; socket.create_connection(('127.0.0.1',$port),1)" 2>/dev/null && break; sleep 0.1; done
    run "shop_tests.blood:5"
    exits 1 "a server that is there already"
    has "is already used" "is refused"
    config "{\"webServer\": {\"command\": \"exit 9\", \"port\": $port, \"reuseExistingServer\": true}}"
    run "shop_tests.blood:5"
    exits 0 "reuseExistingServer"
    if alive "$mine"; then ok "and it is left running"; else wrong "and it is left running"; fi
    kill "$mine"; wait "$mine" 2>/dev/null
    config "{\"webServer\": {\"command\": \"exit 9\", \"port\": $port}}"
    run "shop_tests.blood:5"
    exits 1 "a server that ends"
    has "ended before it was ready, with exit code 9" "says its exit code"
    config "{\"webServer\": {\"command\": \"python3 -I '$work/server.py' $port '$work/state' 60\", \"port\": $port, \"timeout\": 700}}"
    run "shop_tests.blood:5"
    exits 1 "a server that never answers"
    has "waited 700ms for the web server at port $port" "is given up"
    gone "$(cat "$work/state/server.pid")" "and stopped"
    config '{"globalSetup": "exit 4", "globalTeardown": "echo done >\"$SHOP_STATE/teardown2\""}'
    run "shop_tests.blood:5"
    exits 1 "a set-up that fails"
    has "ended with exit code 4" "is said"
    is "$(cat "$work/state/teardown2")" "done" "and the tear-down still runs"
fi

if part "signals"; then
    port=$(free_port)
    config "{\"webServer\": {\"command\": \"python3 -I '$work/server.py' $port '$work/state' 0\", \"port\": $port}, \"globalTeardown\": \"echo done >'$work/state/teardown'\"}"
    for signal in INT TERM KILL; do
        rm -f "$work/state/long.pid" "$work/state/teardown"
        # Python starts it with signals as they are by default: a shell has its background jobs ignore INT.
        python3 -I -c 'import os,signal,sys; signal.signal(signal.SIGINT, signal.SIG_DFL); os.execv(sys.argv[1], sys.argv[1:])' "$work/bloodwright-test" "runs for long" >"$work/out" 2>"$work/err" &
        runner=$!
        for _ in $(seq 300); do [ -s "$work/state/long.pid" ] && break; sleep 0.1; done
        kill -s $signal "$runner"
        wait "$runner"; code=$?
        case $signal in INT) want=130 ;; TERM) want=143 ;; KILL) want=137 ;; esac
        exits $want "the exit code after $signal"
        gone "$(cat "$work/state/server.pid")" "the server is gone after $signal"
        gone "$(cat "$work/state/long.pid")" "the test is gone after $signal"
        [ $signal = KILL ] || is "$(cat "$work/state/teardown" 2>&1)" "done" "the tear-down ran after $signal"
    done
    fresh
    run --global-timeout 3000 "runs for long"
    exits 1 "--global-timeout"
    has "took longer than its 3000ms" "says so"
fi

if [ -n "${BLOODWRIGHT_CHROME:-}" ] && part "browser"; then
    run --shared-browser "sees its"
    exits 1 "--shared-browser without the script"
    has "cannot find tools/start-browser.sh" "says what is missing"
    config "{\"sharedBrowser\": \"$repo/tools/start-browser.sh\"}"
    run "sees its"
    exits 0 "a shared browser"
    is "$(grep -c '^BLOODWRIGHT_ENDPOINT=ws://127.0.0.1:' "$work/state/env-")" "1" "its address is given to the tests"
    port=$(sed -n 's/^BLOODWRIGHT_ENDPOINT=ws:..127.0.0.1:\([0-9]*\).*/\1/p' "$work/state/env-")
    if python3 -I -c "import socket; socket.create_connection(('127.0.0.1',$port),1)" 2>/dev/null; then wrong "it is stopped at the end"; else ok "it is stopped at the end"; fi
fi

# The rest runs tests that use the test helpers: a workspace with the library and a second fixture.
mkdir "$work/desk"
cp -R "$repo/bloodwright" "$repo/package.lock" "$work/desk/"
find "$work/desk/bloodwright" -name '*_tests.blood' -exec rm {} +
cp -R "$repo/tools/runner-fixture-helpers" "$work/desk/desk"
sed 's/members: .*/members: ["bloodwright", "desk"]/' "$repo/workspace.blood" >"$work/desk/workspace.blood"
cd "$work/desk" || exit 1
state=$work/state
notes() { cat "$state/$1" 2>/dev/null | tr '\n' ' ' | sed 's/ $//'; }
# behind ARGS...: runs the program in the background, with signals as they are by default.
behind() {
    python3 -I -c 'import os,signal,sys; signal.signal(signal.SIGINT, signal.SIG_DFL); os.execv(sys.argv[1], sys.argv[1:])' "$work/bloodwright-test" "$@" >"$work/out" 2>"$work/err" &
    runner=$!
}
# until_there TEXT FILE: waits for the text, or 40 seconds.
until_there() { for _ in $(seq 400); do grep -qF -- "$1" "$2" 2>/dev/null && return 0; sleep 0.1; done; return 1; }

if part "live"; then
    for reporter in list dot; do
        rm -f "$state/go"
        behind --reporter $reporter "live >"
        case $reporter in list) sign="ends first" ;; dot) sign="·" ;; esac
        if until_there "$sign" "$work/out"; then ok "$reporter tells a test while another still runs"; else wrong "$reporter tells a test while another still runs"; fi
        hasnt "  2 passed" "$reporter: and the run has not ended"
        touch "$state/go"
        wait "$runner"; code=$?
        exits 0 "$reporter: the run ends well"
        [ $reporter = dot ] || is "$(grep -c 'ends first (' "$work/out")" "1" "$reporter: each test is told once"
    done
    # A reporter that is a program hears of a test when it ends: this one lets the other test go on.
    rm -f "$state/go" "$state/heard"
    cat >hears.sh <<'EOF'
#!/bin/sh
while IFS= read -r line; do
    printf '%s\n' "$line" >>"$SHOP_STATE/heard"
    case $line in *'"event":"onTestEnd"'*) touch "$SHOP_STATE/go" ;; esac
done
EOF
    chmod +x hears.sh
    behind --reporter ./hears.sh "live >"
    if until_there '"event":"onEnd"' "$state/heard"; then ok "a program hears of a test while another still runs"; else kill "$runner" 2>/dev/null; touch "$state/go"; wrong "a program hears of a test while another still runs"; fi
    wait "$runner"; code=$?
    exits 0 "program: the run ends well"
    is "$(grep -c '"event":"onTestBegin"' "$state/heard") $(grep -c '"event":"onTestEnd"' "$state/heard") $(grep -c '"status":"passed"' "$state/heard")" "2 2 3" "program: each test begins and ends once, and the run passes"
    is "$(grep -o '"event":"on[A-Za-z]*"' "$state/heard" | head -1) $(grep -o '"event":"on[A-Za-z]*"' "$state/heard" | tail -1)" '"event":"onBegin" "event":"onExit"' "program: between the begin and the exit of the run"
    rm -f hears.sh
    fresh
    config '{"retries": 1, "projects": [{"name": "one"}, {"name": "two"}]}'
    touch "$state/fail-first"
    behind "live >"
    if until_there "FAIL 1 [one]" "$work/out"; then ok "a failure is told before its retry"; else wrong "a failure is told before its retry"; fi
    touch "$state/go"
    wait "$runner"; code=$?
    exits 0 "live with retries and projects"
    is "$(grep -cE '^ *(ok|FAIL) ' "$work/out")" "6" "every attempt is told once"
    is "$(grep -E '^ *(ok|FAIL) ' "$work/out" | awk '{print $2}' | tr '\n' ' ')" "1 2 3 4 5 6 " "and counted in the order of telling"
    fresh
    touch "$state/fail-first"
    run -x "live >"
    exits 1 "-x while another test runs"
    has "  1 failed" "stops it, and only the failure counts"
    has "  1 did not run" "the other has no result"
    fresh
    touch "$state/fail-first"
    run -x --reporter json "live >"
    exits 1 "-x with the json reporter"
    is "$(json "$work/out" 'd["stats"]["unexpected"]')" "1" "leaves the report whole"
    if grep -qF "Testing stopped early" "$work/err"; then ok "and says on the other stream that it stopped"; else wrong "and says on the other stream that it stopped"; fi
    fresh
    # The third begins before the runner has seen the second fail. It stays until it is stopped, so it never counts.
    touch "$state/fail-a" "$state/fail-b" "$state/fail-c" "$state/fail-d" "$state/stay-c"
    run --max-failures 2 --workers 1 "seat >"
    has "  2 failed" "--max-failures counts the failures as they come"
    if [ "$(notes seats | wc -w)" -lt 4 ]; then ok "and does not start the rest"; else wrong "and does not start the rest"; fi
fi

if part "workers"; then
    run --workers 2 "seat >"
    exits 0 "two workers"
    is "$(sort -u "$state/seats" | tr '\n' ' ')" "0 1 " "parallel_index is below the number of workers"
    fresh
    run --workers 1 "seat >"
    is "$(notes workers)" "0 0 0 0" "one worker keeps its number"
    fresh
    touch "$state/fail-a"
    run --workers 1 --retries 1 "seat >"
    # The order of the tests is that of blood test. Up to the failure it is worker 0, then 1, and 2 for the retry.
    # When the failure is the last test, nothing ran in worker 1, and the retry is the first to get it.
    before=$(grep -n '^FAIL' "$work/out" | head -1 | cut -d: -f1)
    expected=$(python3 -I -c "n=$before-1; print(*[0]*n, *[1]*(4-n), 2 if n < 4 else 1)")
    is "$(notes workers)" "$expected" "a failure and a retry start a new worker"
    fresh
    config '{"fullyParallel": false}'
    touch "$state/fail-three"
    run "steps >"
    is "$(notes order)" "three0 sweep0" "a serial group stops also without fullyParallel"
    fresh
    config '{"fullyParallel": false, "workers": "50%"}'
    run "seat > a" "seat > b" "steps > one" "live > ends"
    exits 0 "fullyParallel false"
    is "$(notes order)" "first0 one0 sweep0" "the tests of a file run in the order of the file"
    is "$(notes seats)" "0 0" "and one at a time"
fi

if part "facts"; then
    config '{"metadata": {"build": 7}, "tag": "nightly", "projects": [{"name": "phone", "retries": 2, "repeatEach": 2, "timeout": 9000}]}'
    run --workers 3 "facts >"
    exits 0 "a test that asks about itself"
    first=$(grep '|0|3330|' "$state/facts")
    is "$(echo "$first" | cut -d'|' -f1-13)" "$work/desk/desk/desk_tests.blood|$(grep -n 'test "facts >' desk/desk_tests.blood | cut -d: -f1)|1|money,nightly|desk/desk_tests.blood > facts > of a test|phone|2|3|$work/desk|$work/desk/bloodwright.config.json|{\"build\":7}|0|3330" "file, line, column, tags, titles, project, config, repeat, time"
    is "$(cut -d'|' -f12 "$state/facts" | sort | tr '\n' ' ')" "0 1 " "repeat_each_index"
    is "$(cut -d'|' -f14 "$state/facts" | sort -u | wc -l | tr -d ' ')" "2" "each repeat has an id of its own"
    id=$(echo "$first" | cut -d'|' -f14)
    fresh
    config '{"projects": [{"name": "phone"}]}'
    run --reporter json "facts >"
    is "$(json "$work/out" '[p["id"] for s in d["suites"] for p in s["specs"]]')" "['$id']" "test_id is that of the reports, and the same in the next run"
    fresh
    SHOP_STATE=$state blood test "desk.facts > of a test" >"$work/out" 2>"$work/err"; code=$?
    exits 0 "blood test without the runner"
    is "$(cut -d'|' -f1-11 "$state/facts")" "|0|0||facts > of a test||0|0|||{}" "knows nothing of it, and nothing fails"
fi

if part "groups"; then
    run "steps >"
    exits 0 "a serial group"
    is "$(notes order)" "three0 two0 one0 sweep0" "runs in the order of the file, and cleans up last"
    fresh
    touch "$state/fail-two"
    run "steps >"
    exits 1 "a serial group with a failure"
    is "$(notes order)" "three0 two0 sweep0" "leaves out the rest, and still cleans up"
    has "1 did not run" "and says so"
    run --last-failed --list
    has "Total: 4 tests" "--last-failed takes the whole group"
    fresh
    touch "$state/fail-two"
    run --retries 1 "steps >"
    exits 0 "a serial group with a retry"
    is "$(notes order)" "three0 two0 three1 two1 one1 sweep0" "is tried again as a whole"
    has "  1 flaky" "and only the test that failed is flaky"
    fresh
    run "timed >"
    exits 1 "describe-timeout"
    has "Test timeout of 1000ms exceeded." "is the time of each test"
    run "closed >"
    exits 0 "describe-skip"
    has "1 skipped" "skips the group"
    run "alone >"
    exits 0 "a test that is expected to fail"
    sed 's/^test "alone/@tag("describe-only") test "alone/' "$repo/tools/runner-fixture-helpers/desk_tests.blood" >desk/desk_tests.blood
    run
    has "Running 1 test " "describe-only"
    exits 0 "with expect_failure it is test.fail.only"
    run --forbid-only
    exits 1 "--forbid-only knows describe-only"
    sed 's/describe-skip/describe-skipp/' "$repo/tools/runner-fixture-helpers/desk_tests.blood" >desk/desk_tests.blood
    run
    exits 1 "a wrong word in a tag"
    has "there is no tag \"describe-skipp\"; there are describe-serial" "is told with those that there are"
    cp "$repo/tools/runner-fixture-helpers/desk_tests.blood" desk/
fi

if part "once"; then
    for workers in 1 4; do
        fresh
        run --workers $workers "shared >"
        exits 0 "a set-up for a group with $workers workers"
        is "$(notes signed-in)" "x" "runs once"
        is "$(sort -u "$state/logins" | wc -l | tr -d ' ') $(wc -l <"$state/logins" | tr -d ' ')" "1 3" "every test gets the same value"
        is "$(notes signed-out)" "$(sort -u "$state/logins")" "and the clean-up too"
    done
    fresh
    touch "$state/no-login"
    run "shared >"
    exits 1 "a set-up that fails"
    is "$(notes signed-in)" "x" "is not tried by every test"
    has "  3 failed" "but fails them all"
    has 'once("sign in") has failed in another test: the door is shut' "with its reason"
    is "$(notes signed-out)" "" "there is nothing to clean up"
    fresh
    touch "$state/fail-b"
    run --retries 1 "shared >"
    exits 0 "a retry"
    is "$(notes signed-in)" "x x" "has a set-up of its own"
    is "$(wc -l <"$state/signed-out" | tr -d ' ')" "2" "and both are cleaned up"
    for shard in 1 2; do
        fresh
        run --shard $shard/2 "shared >"
        is "$(notes signed-in) $(wc -l <"$state/signed-out" | tr -d ' ')" "x 1" "shard $shard sets up and cleans up for itself"
    done
    is "$(find . -name .run)" "" "the values are deleted at the end"
fi

if part "helpers"; then
    run "helped >"
    exits 0 "a program for a group"
    is "$(wc -l <"$state/helper.pid" | tr -d ' ')" "1" "is started once"
    gone "$(notes helper.pid)" "and stopped at the end"
    fresh
    touch "$state/fail-a"
    run --retries 1 "helped > a" "helped > b"
    exits 0 "a retry with a program"
    is "$(wc -l <"$state/helper.pid" | tr -d ' ')" "2" "has a new one"
    is "$(notes both)" "" "after the old one has stopped"
    for pid in $(notes helper.pid); do gone "$pid" "and none is left"; done
    for how in x time INT TERM KILL; do
        fresh
        touch "$state/hold"
        case $how in
            x) touch "$state/fail-first"; run -x "helped > a" "live >"; exits 1 "stopped by -x" ;;
            time) run --global-timeout 6000 "helped > a"; exits 1 "stopped by --global-timeout" ;;
            *)
                behind "helped > a"
                until_there a "$state/helped"
                kill -s $how "$runner"
                wait "$runner"; code=$?
                case $how in INT) want=130 ;; TERM) want=143 ;; KILL) want=137 ;; esac
                exits $want "stopped by $how"
                ;;
        esac
        # With -x the program may not have been asked for yet.
        for pid in $(notes helper.pid); do gone "$pid" "its program is gone after $how"; done
        for _ in $(seq 100); do [ -z "$(left --internal-)" ] && break; sleep 0.1; done
        is "$(left --internal-)" "" "no process is left after $how"
        [ $how = KILL ] || is "$(find . -name .run)" "" "nor what the tests shared"
    done
    is "$(stat -c %a test-results/.run 2>/dev/null || stat -f %Lp test-results/.run)" "700" "what is left after KILL is for this user only"
    run "live > ends"
    is "$(find . -name .run)" "" "and the next run deletes it"
fi

if part "passing on"; then
    config '{"updateSnapshots": "missing", "projects": [{"name": "phone", "expect": {"timeout": 1}, "use": {"unheardOf": true}}]}'
    cp -R "$work/shop" "$work/plain"; cp bloodwright.config.json "$work/plain/"
    (cd "$work/plain" && "$work/bloodwright-test" "sees its" >"$work/out" 2>"$work/err")
    is "$(grep '^BLOODWRIGHT_PROJECT_OPTIONS=' "$state/env-phone")" 'BLOODWRIGHT_PROJECT_OPTIONS={"expect":{"timeout":1},"unheardOf":true,"updateSnapshots":"missing"}' "options that the runner does not know reach the tests"
    is "$(grep '^BLOODWRIGHT_UPDATE_SNAPSHOTS=' "$state/env-phone")" "BLOODWRIGHT_UPDATE_SNAPSHOTS=0" "missing writes nothing with a library that cannot"
    cd "$work/plain" || exit 1
    rm bloodwright.config.json
    git init -q . && printf '.blood\ntest-results\nreport_tests.blood\n' >.gitignore && git add -A &&
        git -c user.name=check -c user.email=check@localhost -c commit.gpgsign=false commit -qm one
    echo >>shop.blood
    run --list --only-changed
    has "shop_tests.blood:5 shop.adds" "--only-changed finds tests that use what has changed"
    hasnt "report_tests.blood" "and no others"
    config '{"respectGitIgnore": true}'
    run --list
    hasnt "report_tests.blood" "respectGitIgnore"
    rm bloodwright.config.json
    run --list "shop_.*blood$"
    hasnt "report_tests.blood" "a filter can be a regular expression"
    cd "$work/desk" || exit 1
fi

for _ in $(seq 50); do [ -z "$(left --internal-)" ] && break; sleep 0.1; done
is "$(left --internal-)" "" "no process is left behind"
# `blood test` keeps a compiler process for its next call. It ends by itself after some seconds.
for _ in $(seq 120); do [ -z "$(left nothing)" ] && break; sleep 1; done
is "$(left nothing)" "" "nor the helpers of blood test"
is "$(find "$work/tmp" -mindepth 1 -maxdepth 1 -name 'bloodwright*' | wc -l | tr -d ' ')" "0" "no folder is left behind"
echo "passed $passed, wrong $bad"
[ "$bad" -eq 0 ]
