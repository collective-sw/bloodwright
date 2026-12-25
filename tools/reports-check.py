"""The requests and the JSON that tools/reports-check.sh needs. Talks to 127.0.0.1 only."""
import json
import os
import socket
import sys
import time
from urllib.parse import urlsplit


def request(url, *headers, method="GET", body=b""):
    """Sends the path as it is written, which urllib would not do. Returns status, head, body."""
    at = urlsplit(url)
    target = at.path + ("?" + at.query if at.query else "")
    if not any(h.lower().startswith("host:") for h in headers):
        headers += (f"Host: {at.netloc}",)
    head = "\r\n".join([f"{method} {target} HTTP/1.1", *headers, f"Content-Length: {len(body)}", "", ""])
    with socket.create_connection((at.hostname, at.port), 30) as s:
        s.sendall(head.encode() + body)
        data = b""
        while part := s.recv(65536):
            data += part
    top, _, rest = data.partition(b"\r\n\r\n")
    return int(top.split()[1]), top.decode(), rest


def start(address):
    """Starts the long test and returns when it runs."""
    base, _, token = address.partition("/?token=")
    header = f"X-Bloodwright-Token: {token}"
    pid = os.environ["SHOP_STATE"] + "/long.pid"
    if os.path.exists(pid):
        os.remove(pid)
    end = time.monotonic() + 120
    ids = []
    while not ids and time.monotonic() < end:
        for e in json.loads(request(f"{base}/events?from=0", header)[2])["events"]:
            ids = [t["id"] for t in e.get("tests", []) if t["title"] == "runs for long"] or ids
        time.sleep(0.1)
    while request(base + "/run", header, method="POST", body=json.dumps({"ids": ids}).encode())[0] == 409:
        time.sleep(0.1)
    while not (os.path.exists(pid) and os.path.getsize(pid)) and time.monotonic() < end:
        time.sleep(0.1)


def ui(address):
    """Lists, runs, stops and watches with the real runner. Prints one line for each thing seen."""
    base, _, token = address.partition("/?token=")
    header = f"X-Bloodwright-Token: {token}"
    events = []

    def post(path, ids=()):
        return request(base + path, header, method="POST", body=json.dumps({"ids": list(ids)}).encode())[0]

    def until(fits):
        """Reads events until one fits, for two minutes at most. Returns it."""
        end = time.monotonic() + 120
        while time.monotonic() < end:
            _, _, body = request(f"{base}/events?from={until.at}", header)
            answer = json.loads(body)
            until.at = answer["next"]
            events.extend(answer["events"])
            for i in range(until.read, len(events)):
                until.read = i + 1
                if fits(events[i]):
                    return events[i]
        raise SystemExit("nothing came")

    until.at = until.read = 0
    named = lambda name: lambda e: e["event"] == name
    tests = {t["name"]: t["id"] for t in until(named("tests"))["tests"]}
    print("listed", "shop.adds" in tests)
    print("wrong token", request(base + "/", header + "x")[0], request(base + "/")[0])
    print("other site", request(base + "/", header, "Origin: http://evil.test")[0])
    print("unknown test", post("/run", ["nothing"]))
    print("run", post("/run", [tests["shop.adds"], tests["shop.adds wrong"]]))
    done = until(named("done"))
    ends = [e for e in events if e["event"] == "onTestEnd"]
    print("results", *sorted(e["status"] for e in ends), done["ok"])
    print("long", post("/run", [next(v for k, v in tests.items() if k.endswith("runs for long"))]))
    until(named("run"))
    pid = os.environ["SHOP_STATE"] + "/long.pid"
    end = time.monotonic() + 60
    while not os.path.exists(pid) and time.monotonic() < end:
        time.sleep(0.1)
    print("second run", post("/run", []))
    print("stop", post("/stop"), until(named("done"))["stopped"])
    print("watch", post("/watch", [tests["shop.adds"]]))
    with open("shop_tests.blood", "a") as f:
        f.write("\n// changed\n")
    until(named("run"))
    print("ran again", until(named("onTestEnd"))["testId"] == tests["shop.adds"], until(named("done"))["ok"])
    with open("shop_tests.blood", "a") as f:
        f.write("\ntest {\n")
    print("broken", bool(until(named("broken"))["text"]))


def main(words):
    match words:
        case ["start", address]:
            start(address)
        case ["ui", address]:
            ui(address)
        case ["names", path]:
            print(*[json.loads(line)["event"] for line in open(path)])
        case ["field", path, line, *keys]:
            value = json.loads(open(path).read().splitlines()[int(line)])
            for key in keys:
                value = value[key]
            print(value)
        case ["status", url, *headers]:
            print(request(url, *headers)[0])


main(sys.argv[1:])
