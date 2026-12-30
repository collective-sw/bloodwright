"""The checks of tools/mcp-check.sh: python3 tools/mcp-check.py PROGRAM FOLDER"""
import base64, http.server, json, os, queue, re, signal, subprocess, sys, threading, time

PROGRAM, WORK = sys.argv[1], sys.argv[2]
CHROME = os.environ["BLOODWRIGHT_CHROME"]
passed = wrong = 0


def check(name, right, told=""):
    global passed, wrong
    if right:
        passed += 1
        print("ok    " + name)
    else:
        wrong += 1
        print(f"WRONG {name}\n--- {told}\n---")


SHOP = """<!doctype html><title>Shop</title><h1>Your cart</h1>
<form onsubmit="event.preventDefault(); log.textContent = 'added ' + item.value"><label>Item <input id=item></label>
<label><input type=checkbox id=gift> Gift</label> <select id=size aria-label=Size><option>Small<option>Large</select><button>Add</button></form>
<p id=log></p><button onclick="log.textContent = prompt('Name?')">Ask</button> <button onclick="window.open('/two')">Open</button>
<button onclick="fetch('/api').then(r => r.text()).then(t => log.textContent = t)">Fetch</button>
<button onclick="console.log('hello'); console.error('bad')">Log</button> <input type=file id=file onchange="log.textContent = file.files[0].name">
<a href=/file>Get file</a> <iframe srcdoc="<button onclick='parent.log.textContent = 1234'>Inside</button>"></iframe>"""


class Site(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        page = {"/": SHOP, "/two": "<title>Two</title><h1>Second</h1>", "/api": "from the server", "/file": "contents"}.get(self.path)
        self.send_response(200 if page else 404)
        self.send_header("content-type", "text/html" if self.path in ("/", "/two") else "text/plain")
        if self.path == "/file":
            self.send_header("content-disposition", 'attachment; filename="../notes.txt"')
        self.end_headers()
        self.wfile.write((page or "not here").encode())

    def log_message(self, *_):
        pass


site = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Site)
threading.Thread(target=site.serve_forever, daemon=True).start()
URL = f"http://127.0.0.1:{site.server_port}/"


class Client:
    """A client with a folder of its own. It fails when an answer does not come within half a minute."""

    def __init__(self, name, *options):
        self.folder, self.temporary = f"{WORK}/{name}", f"{WORK}/{name}-tmp"
        for folder in (self.folder, self.temporary):
            os.makedirs(folder, exist_ok=True)
        env = {**os.environ, "TMPDIR": self.temporary, "XDG_CACHE_HOME": f"{WORK}/cache"}
        self.program = subprocess.Popen([PROGRAM, *options], cwd=self.folder, env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
        self.lines, self.last = queue.Queue(), 0
        threading.Thread(target=lambda: [self.lines.put(line) for line in self.program.stdout], daemon=True).start()
        self.hello = self.ask("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "check", "version": "1"}})
        self.send({"method": "notifications/initialized"})

    def send(self, message):
        self.program.stdin.write(json.dumps({"jsonrpc": "2.0", **message}) + "\n")
        self.program.stdin.flush()

    def ask(self, method, params):
        self.last += 1
        self.send({"id": self.last, "method": method, "params": params})
        while True:
            answer = json.loads(self.lines.get(timeout=30))
            if answer.get("id") == self.last:
                return answer

    def call(self, tool, **arguments):
        """The text of the answer. That of an error starts with "### Error"."""
        self.answer = self.ask("tools/call", {"name": "browser_" + tool, "arguments": arguments})
        return self.answer["result"]["content"][0]["text"] if "result" in self.answer else str(self.answer)

    def end(self):
        self.program.stdin.close()
        return self.program.wait(timeout=15)


def running(word):
    return [int(n) for n in subprocess.run(["pgrep", "-f", "--", word], capture_output=True, text=True).stdout.split()]


def gone(word, folder):
    """Whether no process with the word is left, and no profile in the folder. It takes a moment."""
    for _ in range(80):
        kept = [name for name in os.listdir(folder) if name.startswith("bloodwright-")]
        if not running(word) and not kept:
            return True
        time.sleep(0.1)
    return False


def acts():
    c = Client("acts", "--isolated", "--caps", "vision,pdf,testing,storage,network,devtools")
    check("the server says its name and how to use it", c.hello["result"]["serverInfo"]["name"] == "Bloodwright" and "browser_snapshot" in c.hello["result"]["instructions"], c.hello)
    tools = {tool["name"]: tool for tool in c.ask("tools/list", {})["result"]["tools"]}
    check("tools for all capabilities, each with a schema", {"browser_click", "browser_mouse_wheel", "browser_pdf_save", "browser_route"} <= set(tools) and all(t["inputSchema"]["type"] == "object" for t in tools.values()), tools.keys())
    told = c.call("tabs", action="list")
    check("without a page there are no tabs", "No open tabs" in told and not running(f"user-data-dir={c.temporary}/"), told)
    told = c.call("navigate", url=URL)
    check("navigate tells the page", "- Page Title: Shop" in told and "### Snapshot" in told, told)
    ref = lambda text: re.search(re.escape(text) + r".*?\[ref=(\w+)\]", c.call("snapshot")).group(1)
    c.call("type", target=ref('textbox "Item"'), text="Milk", submit=True)
    told = c.call("snapshot")
    check("a field is found by its ref, and Enter sends the form", "added Milk" in told, told)
    told = c.call("click", target=ref('button "Inside"'))
    check("an element in a frame has a ref too", "1234" in told, told)
    told = c.call("click", target="e999")
    check("a ref that is not there is told", told.startswith("### Error\nRef e999 not found") and c.answer["result"]["isError"], told)
    c.call("fill_form", fields=[{"name": "Gift", "type": "checkbox", "target": "#gift", "value": "true"}, {"name": "Size", "type": "combobox", "target": "#size", "value": "Large"}])
    told = c.call("snapshot")
    check("a form is filled", 'checkbox "Gift" [checked]' in told and 'option "Large" [selected]' in told, told)
    told = c.call("click", target='by_role("button").named("Ask")')
    check("a dialog stays open", '["prompt" dialog with message "Name?"]' in told, told)
    told = c.call("snapshot")
    check("and must be answered first", "does not handle the modal state" in told, told)
    told = c.call("handle_dialog", accept=True, promptText="Ada") + c.call("snapshot")
    check("its answer reaches the page", "Ada" in told, told)
    told = c.call("click", target="text=Open")
    check("a new tab is listed", "- 1: [Two]" in told, told)
    told = c.call("tabs", action="select", index=1) + c.call("tabs", action="close")
    check("tabs are chosen and closed", "- 1: (current) [Two]" in told and told.endswith(f"- 0: (current) [Shop]({URL})"), told)
    c.call("click", target="text=Log")
    told = c.call("console_messages", level="error")
    check("messages of the console", "[ERROR] bad" in told and "hello" not in told, told)
    c.call("click", target="text=Fetch")
    told = c.call("network_requests", static=False)
    number = re.search(r"(\d+)\. \[GET\] \S+/api => \[200\] OK", told)
    check("requests with their answers", number and "/two" not in told, told)
    told = c.call("network_request", index=int(number.group(1)), part="response-body") if number else ""
    check("the body of an answer", "from the server" in told, told)
    c.call("route", pattern="**/api", body="made up")
    told = c.call("click", target="text=Fetch")
    check("a route answers in place of the server", "made up" in told, told)
    told = c.call("evaluate", function="() => ({ n: 1 + 1 })") + c.call("evaluate", function="el => el.tagName", target="h1")
    check("a script gives its value", '"n": 2' in told and '"H1"' in told, told)
    told = c.call("take_screenshot")
    picture = c.answer["result"]["content"][-1]
    check("a screenshot is a picture and a file", picture["type"] == "image" and base64.b64decode(picture["data"])[1:4] == b"PNG" and os.path.exists(f"{c.folder}/" + re.search(r"\((\S+\.png)\)", told).group(1)), told)
    told = c.call("take_screenshot", filename="/etc/shot.png") + c.call("navigate", url="file:///etc/passwd")
    check("files outside of the folder are refused", "File access denied" in told and 'Access to "file:" protocol is blocked' in told, told)
    os.symlink("/etc", f"{c.folder}/link")
    told = c.call("take_screenshot", filename="link/shot.png")
    check("also through a link", "File access denied" in told, told)
    with open(f"{c.folder}/up.txt", "w") as file:
        file.write("x")
    told = c.call("click", target="#file") + c.call("file_upload", paths=["up.txt"])
    check("a file is chosen", "[File chooser]" in told and "up.txt" in told, told)
    told = c.call("click", target="text=Get file")
    saved = re.search(r'Downloaded file .* to "(.*)"', told + ("" if "Downloaded" in told else c.call("snapshot")))
    check("a download is saved in the output folder", saved and saved.group(1).startswith(".bloodwright-mcp/") and open(f"{c.folder}/{saved.group(1)}").read() == "contents", told)
    c.call("localstorage_set", key="k", value="v")
    c.call("storage_state", filename="state.json")
    c.call("localstorage_clear")
    c.call("set_storage_state", filename="state.json")
    told = c.call("localstorage_get", key="k")
    check("the storage is saved and restored", "k=v" in told, told)
    told = c.call("wait_for", text="never", time=0.3)
    check("a wait ends", told.startswith("### Error\nTimed out after 300 ms"), told)
    told = c.call("nonsense")
    check("an unknown tool is an error of the protocol", "unknown tool" in told and "error" in c.answer, told)
    told = c.call("click") + c.call("navigate", url="127.0.0.1:1/")
    check("the server goes on after errors", 'Invalid arguments for tool "browser_click"' in told and "net::ERR_" in told and "Shop" in c.call("navigate", url=URL), told)
    c.call("close")
    check("close ends the browser", gone(f"user-data-dir={c.temporary}/", c.temporary))
    told = c.call("navigate", url=URL)
    check("the next call starts another", "Page Title: Shop" in told, told)
    check("the end of the input ends the server", c.end() == 0 and gone(f"user-data-dir={c.temporary}/", c.temporary))


def films():
    c = Client("films", "--isolated", "--caps", "devtools")
    path = lambda name: f"{c.folder}/{name}"
    is_video = lambda name: os.path.exists(path(name)) and os.path.getsize(path(name)) > 1000 and open(path(name), "rb").read(4) == b"\x1aE\xdf\xa3"
    c.call("navigate", url=URL)
    ref = re.search(r'button "Add".*?\[ref=(\w+)\]', c.call("snapshot")).group(1)
    told = c.call("highlight", target=ref, style="outline: 2px dashed red") + c.call("highlight", target="#item")
    there = "() => document.querySelectorAll('bloodwright-highlight').length"
    check("two elements are highlighted", 'Highlighted by_role("button").named("Add")' in told and 'Highlighted locator("#item")' in told and "1" in c.call("evaluate", function=there), told)
    told = c.call("hide_highlight", target="text=Add")
    left = c.call("evaluate", function=there)
    gone_too = c.call("hide_highlight") + c.call("evaluate", function=there)
    check("one highlight goes, then all", "Hid highlight for" in told and "\n1\n" in left and "Hid page highlight" in gone_too and "\n0\n" in gone_too, told + left + gone_too)
    told = c.call("start_video", filename="film.mp4") + c.call("stop_video")
    check("a video needs a format that there is, and a start", ".webm or .mov" in told and "No videos were recorded." in told, told)
    c.call("start_video", filename="film.webm")
    told = c.call("start_video")
    check("there is one video at a time", "already been started" in told, told)
    told = c.call("video_show_actions", duration=100, style={"highlight": "outline: 2px solid red", "point": "width: 9px; height: 9px; background: red"})
    began = time.time()
    told += c.call("video_chapter", title="One", description="Two", duration=200) + c.call("click", target=ref)
    took = time.time() - began
    check("a chapter and an action are shown for as long as they should", "Chapter 'One' added." in told and "### Error" not in told and took > 0.6, told)
    c.call("video_hide_actions")
    c.call("tabs", action="new", url=URL + "two")
    told = c.call("stop_video")
    check("each tab has its video", is_video("film.webm") and is_video("film-2.webm") and "film-2.webm" in told and not os.path.exists(path("film.webm.parts")), told)
    told = c.call("stop_recording")
    check("a recording needs a start", "No recording in progress" in told, told)
    c.call("tabs", action="close")
    c.call("start_recording")
    c.call("type", target="#item", text="Tea")
    told = c.call("stop_recording")
    check("what is done in the page is recorded as code", 'page.by_role("textbox").named("Item").fill("Tea")?' in told, told)
    told = c.call("annotate")
    check("nobody can write notes without a window", told.startswith("### Error") and "no window" in told and "Shop" in c.call("tabs", action="list"), told)
    c.call("start_video", filename="last.webm")
    c.call("click", target="text=Add")
    check("a video that runs at the end is saved", c.end() == 0 and is_video("last.webm"))


def profiles():
    c = Client("kept")
    c.call("navigate", url=URL)
    c.call("evaluate", function="() => { localStorage.kept = 'yes'; document.cookie = 'who=ada; max-age=9999' }")
    told = c.call("click", target="text=Get file")
    told += "" if "Downloaded" in told else c.call("snapshot")
    check("a download with a kept profile", "Downloaded file" in told and not any(os.scandir(f"{c.folder}/.bloodwright-mcp/.downloads")), told)
    second = Client("kept")
    told = second.call("navigate", url=URL)
    check("two servers cannot share a profile", told.startswith("### Error") and "--isolated" in told, told)
    second.end()
    c.end()
    c = Client("kept")
    c.call("navigate", url=URL)
    told = c.call("evaluate", function="() => localStorage.kept + document.cookie")
    check("the profile of a folder is kept", "yeswho=ada" in told, told)
    c.end()
    check("no browser is left on it", gone(f"user-data-dir={WORK}/cache/", c.temporary))


def limits():
    c = Client("limits", "--isolated", "--blocked-origins", f"127.0.0.1:{site.server_port}", "--snapshot-mode", "none", "--codegen", "none")
    told = c.call("navigate", url=URL)
    check("a blocked origin is not asked", "ERR_BLOCKED_BY_CLIENT" in told, told)
    check("without --caps there are fewer tools", "browser_pdf_save" not in str(c.ask("tools/list", {})))
    told = c.call("navigate", url="data:text/html,<title>Own</title>hi")
    check("no snapshot and no code when they are not wanted", "Page Title: Own" in told and "Snapshot" not in told and "code" not in told, told)
    for number in running(f"^{re.escape(CHROME)}.*user-data-dir={c.temporary}/"):
        try:
            os.kill(number, signal.SIGKILL)
        except ProcessLookupError:
            pass
    told = c.call("snapshot")
    again = c.call("navigate", url="data:text/html,<title>Back</title>")
    check("a browser that has gone is started again", "Page Title: Back" in again, told + again)
    c.program.kill()
    c.program.wait()
    check("kill -9 of the server ends its browser", gone(f"user-data-dir={c.temporary}/", c.temporary))
    for options in (["--nonsense"], ["--caps", "x"], ["--isolated", "--user-data-dir", "p"]):
        done = subprocess.run([PROGRAM, *options], capture_output=True, text=True, stdin=subprocess.DEVNULL)
        check(" ".join(options) + " is refused", done.returncode == 2 and not done.stdout and "Try bloodwright-mcp --help" in done.stderr, done)


def running_browser():
    profile = f"{WORK}/running"
    browser = subprocess.Popen([CHROME, "--remote-debugging-port=0", f"--user-data-dir={profile}", f"{URL}two"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        for _ in range(150):
            if os.path.exists(f"{profile}/DevToolsActivePort"):
                break
            time.sleep(0.1)
        time.sleep(0.3)
        port, path = open(f"{profile}/DevToolsActivePort").read().split()
        for address in (f"http://127.0.0.1:{port}", f"ws://127.0.0.1:{port}{path}"):
            c = Client("running", "--cdp-endpoint", address)
            told = c.call("tabs", action="list")
            check(f"the tabs of a browser that runs already, by {address[:2]}", "[Two]" in told, told)
            c.call("close")
            c.end()
            check("and it goes on", browser.poll() is None)
    finally:
        browser.terminate()
        browser.wait()


def part(run):
    try:
        run()
    except Exception as bad:
        check(f"{run.__name__} got to its end", False, repr(bad))


parts = [threading.Thread(target=part, args=(run,)) for run in (acts, films, profiles, limits, running_browser)]
for one in parts:
    one.start()
for one in parts:
    one.join()
print(f"{passed} right, {wrong} wrong")
sys.exit(1 if wrong else 0)
