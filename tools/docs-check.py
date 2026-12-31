#!/usr/bin/env python3
"""Checks docs/ against the source. Run it from the root of the repository: tools/docs-check.py

It fails when a public name of the library is missing from docs/api, when a signature or a field there
is not that of the source, when a link leads nowhere, and when an example does not compile. An
example that is not a whole declaration is compiled as the body of a function that has the values of
EXAMPLE_VALUES.
"""
import os, re, shutil, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOCS = os.path.join(ROOT, "docs")

EXAMPLE_VALUES = {
    "page": "Page", "context": "Context", "frame": "Frame", "element": "ElementHandle", "api": "ApiContext",
}
NEEDS = ["std.test.Asserts", "bloodwright.Browser", "bloodwright.Http", "bloodwright.Test"] + [
    "std.sys." + s for s in ["Fs", "Env", "Clock", "Process", "Random", "Stdio", "Net", "Dns", "Poll", "TlsRoots"]]
CAPS = "[.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler, .Stdio]"


def split_top(text, separator=","):
    """Splits at separators that are in no bracket and no string."""
    parts, depth, start, quoted = [], 0, 0, False
    for i, c in enumerate(text):
        if c == '"' and text[i - 1:i] != "\\":
            quoted = not quoted
        elif quoted:
            continue
        elif c in "([{<":
            depth += 1
        elif c in ")]}" or (c == ">" and text[i - 1:i] != "-"):
            depth -= 1
        elif c == separator and depth == 0:
            parts.append(text[start:i])
            start = i + 1
    parts.append(text[start:])
    return [p.strip() for p in parts if p.strip()]


def closing(text, start):
    """The place of the bracket that closes the one at `start`."""
    pairs, depth, quoted = {"(": ")", "{": "}", "<": ">"}, 0, False
    opening = text[start]
    for i in range(start, len(text)):
        c = text[i]
        if c == '"' and text[i - 1] != "\\":
            quoted = not quoted
        elif quoted:
            continue
        elif c == opening:
            depth += 1
        elif c == pairs[opening] and not (c == ">" and text[i - 1] == "-"):
            depth -= 1
            if depth == 0:
                return i
    raise ValueError("no closing bracket: " + text[:80])


def sources():
    folder = os.path.join(ROOT, "bloodwright")
    for name in sorted(os.listdir(folder)):
        if name.endswith(".blood") and not name.endswith("_tests.blood") and name != "package.blood":
            text = open(os.path.join(folder, name), encoding="utf-8").read()
            space = re.search(r"^namespace bloodwright(?:\.(\w+))?$", text, re.M)
            yield text, (space[1] + "." if space[1] else "")


def signature(name, line):
    """`Page.goto(url: str)` for a `pub fn`, and the services that it needs besides the browser."""
    at = line.index(name) + len(name)
    generic = ""
    if line[at] == "<":
        end = closing(line, at)
        generic = "<" + ", ".join(g.split(":")[0] for g in split_top(line[at + 1:end])) + ">"
        at = end + 1
    end = closing(line, at)
    params = split_top(line[at + 1:end])
    owner = name.rpartition(".")[0]
    if owner and params and re.match(r"(mut |move )?\w+: " + owner + "$", params[0]):
        params = params[1:]
    params = [re.sub(r" = (\w+) \{\}$", "?", re.sub(r"^(mut|move) ", "", p)) for p in params]
    rest = line[end + 1:].strip()
    result = ""
    if rest.startswith("->"):
        result = " " + re.split(r" (?:needs|fails) \{| \{$| \{ ", rest)[0].rstrip(" {")
    needs = re.search(r"needs \{([^}]*)\}", rest)
    needs = [n.strip() for n in needs[1].split(",")] if needs else []
    return f"{name}{generic}({', '.join(params)}){result}", [n for n in needs if n not in ("Browser", "std.test.Asserts")]


def functions():
    found = {}
    for text, space in sources():
        for m in re.finditer(r"^pub fn ([\w.]+)", text, re.M):
            line = text[m.start():text.index("\n", closing(text, text.index("(", m.end())))]
            line = re.sub(r"\s+", " ", line)
            text_of, needs = signature(m[1], line)
            found[space + m[1]] = (space + text_of, needs)
    return found


def members(body):
    """The public fields or the variants of a type: (doc, text) for each."""
    out, doc = [], []
    lines = body.split("\n")
    i = 0
    while i < len(lines):
        line = lines[i].strip()
        i += 1
        if line.startswith("///"):
            doc.append(line[3:].strip())
        elif line and not line.startswith("//"):
            parts = split_top(line)
            for part in parts:
                out.append((" ".join(doc), part))
            doc = []
    return out


def types():
    """Name -> (kind, header, members)."""
    found = {}
    for text, space in sources():
        for m in re.finditer(r"^pub (?:linear )?(struct|enum|bundle|service|layer) ([\w.]+)", text, re.M):
            line = text[m.start():text.index("\n", m.start())]
            inside = []
            if m[1] in ("struct", "enum") and "{" in line:
                start = text.index("{", m.end())
                depth, end = 0, start
                clean = re.sub(r"//[^\n]*|\"(?:[^\"\\\n]|\\.)*\"", lambda s: "x" * len(s[0]), text[start:start + 20000])
                for end, c in enumerate(clean):
                    depth += (c == "{") - (c == "}")
                    if depth == 0:
                        break
                inside = members(text[start + 1:start + end])
                if m[1] == "struct":
                    inside = [(d, p[4:]) for d, p in inside if p.startswith("pub ")]
            found[space + m[2]] = (m[1], line, inside)
    return found


def member_name(part):
    return re.match(r"\w+", part)[0]


def slug(heading):
    text = re.sub(r"\[([^]]*)\]\([^)]*\)", r"\1", heading).replace("`", "").strip().lower()
    return re.sub(r"[^\w\- ]", "", text).replace(" ", "-")


def pages():
    for folder, _, names in os.walk(DOCS):
        for name in sorted(names):
            if name.endswith(".md"):
                path = os.path.join(folder, name)
                yield path, open(path, encoding="utf-8").read()


def without_code(text):
    return re.sub(r"^```.*?^```$", "", text, flags=re.M | re.S)


def anchors(text):
    seen, out = {}, set()
    for heading in re.findall(r"^#+ (.+)$", without_code(text), re.M):
        s = slug(heading)
        n = seen.get(s, 0)
        seen[s] = n + 1
        out.add(s if n == 0 else f"{s}-{n}")
    return out


def check_links(problems):
    for path, text in pages():
        for target in re.findall(r"\]\(([^)\s]+)\)", re.sub(r"`[^`\n]*`", "", without_code(text))):
            if re.match(r"\w+:", target):
                continue
            file, _, anchor = target.partition("#")
            to = os.path.normpath(os.path.join(os.path.dirname(path), file)) if file else path
            shown = os.path.relpath(path, ROOT)
            if not os.path.exists(to):
                problems.append(f"{shown}: there is no {target}")
            elif anchor and to.endswith(".md") and anchor not in anchors(open(to, encoding="utf-8").read()):
                problems.append(f"{shown}: there is no heading for {target}")


def check_names(problems):
    text = "\n".join(t for p, t in pages() if os.sep + "api" + os.sep in p)
    prose = without_code(text)
    told = set(re.findall(r"^(?:- |\| )?`((?:\w+\.)*\w+(?:<[\w, ]+>)?\(.*?\)(?: -> [^`]+)?)`(?= \||(?: needs .*)?$)", prose, re.M))
    wanted = functions()
    for name, (sig, _) in wanted.items():
        if sig not in told:
            problems.append(f"docs/api: missing or outdated: {sig}")
    known = {sig for sig, _ in wanted.values()}
    all_types = types()
    variants = {member_name(part) for kind, _, inside in all_types.values() if kind == "enum" for _, part in inside}
    for sig in sorted(told - known):
        if sig.split("(")[0] in variants | set(all_types):
            continue
        problems.append(f"docs/api: not in the source: {sig}")
    internal = re.search(r"^## Internal types$(.*?)(?=^# |\Z)", prose, re.M | re.S)
    internal = set(re.findall(r"`([\w.]+)`", internal[1])) if internal else set()
    sections = {}
    for heading, body in re.findall(r"^#+ (\S+)$(.*?)(?=^#+ |\Z)", prose, re.M | re.S):
        sections[heading] = sections.get(heading, "") + body
    for name, (kind, _, inside) in all_types.items():
        if name in internal:
            continue
        if name not in sections:
            problems.append(f"docs/api: the {kind} {name} is missing")
            continue
        for _, part in inside:
            if f"`{member_name(part)}" not in sections[name]:
                problems.append(f"docs/api: {name} has no {member_name(part)} in its table")
    for name in sorted(internal - set(all_types)):
        problems.append(f"docs/api: internal, but not in the source: {name}")


def shop(code):
    """The layer `Shop` that some examples name."""
    if "Shop" not in code:
        return ""
    return "layer Shop: bloodwright.RouteHandler { fn answer(request: bloodwright.Request) -> bloodwright.Reply { .Continue } }\n"


def write_examples(folder):
    """Writes the Blood examples of all pages as files. Gives the place of each in the docs."""
    places = {}
    for path, text in pages():
        blocks = [(m.start(), m[1]) for m in re.finditer(r"^```blood\n(.*?)^```$", text, re.M | re.S)]
        for m in re.finditer(r"^\| `[^\n]*\| `([^`\n]+)` \|$", text, re.M):
            if text[:m.start()].rfind("| Call |") > text[:m.start()].rfind("\n\n"):
                blocks.append((m.start(), m[1].replace("\\|", "|") + "\n"))
        page = re.sub(r"\W", "_", os.path.relpath(path, DOCS)[:-3]).lower()
        for n, (at, code) in enumerate(sorted(blocks)):
            if re.match(r"(Package|Workspace) \{", code):
                continue
            name = f"x_{page}_{n}"
            code = re.sub(r"\Anamespace .*\n", "", code)
            if re.match(r"\s*(namespace|layer|fn|const|struct|@|test) ?", code):
                body = code
            elif code.startswith("provide "):
                body = f'{shop(code)}test "{name}" {{\n{code}}}\n'
            else:
                first = {v: re.search(rf"(?<![\w.]){v}\b", code) for v in EXAMPLE_VALUES}
                values = [v for v, m in first.items() if m and not code[:m.start()].endswith("let ")]
                params = ", ".join(f"move {v}: bloodwright.{EXAMPLE_VALUES[v]}" for v in values)
                body = f"{shop(code)}fn example({params}) needs {{ {', '.join(NEEDS)} }} fails {{ bloodwright.Error, std.sys.IoError, std.Malformed }} {{\n{code}()\n}}\n"
            open(os.path.join(folder, name + ".blood"), "w", encoding="utf-8").write(f"namespace docexamples.{name}\n\n{body}")
            places[name] = f"{os.path.relpath(path, ROOT)}:{text.count(chr(10), 0, at) + 1}"
    return places


def check_examples(problems):
    with tempfile.TemporaryDirectory() as work:
        copy = os.path.join(work, "repo")
        os.mkdir(copy)
        shutil.copytree(os.path.join(ROOT, "bloodwright"), os.path.join(copy, "bloodwright"))
        shutil.copy(os.path.join(ROOT, "package.lock"), copy)
        folder = os.path.join(copy, "docexamples")
        os.mkdir(folder)
        workspace = open(os.path.join(ROOT, "workspace.blood"), encoding="utf-8").read()
        workspace = re.sub(r"members: \[[^]]*\]", 'members: ["bloodwright", "docexamples"]', workspace)
        open(os.path.join(copy, "workspace.blood"), "w", encoding="utf-8").write(workspace)
        open(os.path.join(folder, "package.blood"), "w", encoding="utf-8").write(
            f'Package {{\n    name: "docexamples"\n    caps: {CAPS}\n    deps: [Dep {{ name: "bloodwright", source: .Path {{ path: "../bloodwright" }}, caps: {CAPS.replace(", .Stdio", "")} }}, Dep {{ name: "tls", source: .Blood, caps: [.Fs] }}]\n}}\n')
        places = write_examples(folder)
        run = subprocess.run(["blood", "check", "docexamples", "--all-errors", "--no-color"], cwd=copy, capture_output=True, text=True)
        if run.returncode != 0:
            said = run.stdout + run.stderr
            for name, place in places.items():
                said = re.sub(rf"\b(docexamples/)?{name}\.blood", lambda _: f"{place} ({name})", said)
            problems.append("examples that do not compile:\n" + said)
        return len(places)


def main():
    problems = []
    check_links(problems)
    check_names(problems)
    count = 0 if "--no-examples" in sys.argv else check_examples(problems)
    for p in problems:
        print(p)
    if problems:
        sys.exit(1)
    print(f"docs-check: ok, {len(functions())} functions, {len(types())} types, {count} examples")


if __name__ == "__main__":
    main()
