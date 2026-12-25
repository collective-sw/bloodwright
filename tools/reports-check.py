"""The requests and the JSON that tools/reports-check.sh needs. Talks to 127.0.0.1 only."""
import json
import socket
import sys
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


def main(words):
    match words:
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
