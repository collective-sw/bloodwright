#!/bin/sh
# Builds bloodwright-test and runs it on a copy of tools/runner-fixture in every way that the
# docs name: exit codes, retries, projects, shards, reports, a web server, signals. Prints one
# line for each check and exits with 1 unless all are right and nothing is left running.
# Needs python3 for the web server and to read JSON. With BLOODWRIGHT_CHROME it also tests the
# shared browser. A word as argument runs only the parts whose name has it.
set -u
cd "$(dirname "$0")/.." || exit 1
repo=$PWD
only=${1:-}

work=$(mktemp -d "${TMPDIR:-/tmp}/bloodwright-runner.XXXXXX") || exit 1
work=$(cd "$work" && pwd -P)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' INT TERM
mkdir "$work/state" "$work/tmp"
export SHOP_STATE="$work/state" TMPDIR="$work/tmp"
unset CI BLOODWRIGHT_ENDPOINT BLOODWRIGHT_OUTPUT BLOODWRIGHT_PROJECT FORCE_COLOR BLOODWRIGHT_UPDATE_SNAPSHOTS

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
    case "$1" in *"$only"*) echo "== $1"; return 0 ;; esac
    return 1
}
alive() { kill -0 "$1" 2>/dev/null; }
gone() {
    for _ in $(seq 100); do alive "$1" || break; sleep 0.1; done
    if alive "$1"; then wrong "$2 (process $1 is still there)"; kill -9 "$1"; else ok "$2"; fi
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

# Whatever still runs from here has the name of this folder in its command.
left() { ps -axo pid=,ppid=,command= | grep -F "$work" | grep -vF 'grep -' | grep -v -- "$1"; }
for _ in $(seq 50); do [ -z "$(left --internal-)" ] && break; sleep 0.1; done
is "$(left --internal-)" "" "no process is left behind"
# `blood test` keeps a compiler process for its next call. It ends by itself after some seconds.
for _ in $(seq 120); do [ -z "$(left nothing)" ] && break; sleep 1; done
is "$(left nothing)" "" "nor the helpers of blood test"
is "$(find "$work/tmp" -mindepth 1 -maxdepth 1 -name 'bloodwright*' | wc -l | tr -d ' ')" "0" "no folder is left behind"
echo "passed $passed, wrong $bad"
[ "$bad" -eq 0 ]
