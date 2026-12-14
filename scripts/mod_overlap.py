# SPDX-License-Identifier: MPL-2.0
"""Report Godot mod scripts declaring methods on the same base script."""

import argparse
import json
import os
import re
import sys
import zipfile
import zlib
from collections import defaultdict
from pathlib import Path, PurePosixPath

LIMIT = 4 * 1024 * 1024
BASE = re.compile(r"""^extends\s+(['"])(res://[^'"]+\.gd)\1\s*(?:#.*)?$""")
METHOD = re.compile(r"^(?:static\s+)?func\s+(\w+)\s*\(")
QUOTES = re.compile(r"""#|"{3}|'{3}|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'""")


def declarations(source):
    """Ignore comments, nested functions and multiline string contents."""
    base, methods, block = None, {}, None
    for number, line in enumerate(source.splitlines(), 1):
        if block is None:
            match = BASE.match(line)
            if match:
                base = match[2]
            match = METHOD.match(line)
            if match:
                methods[match[1]] = number
        pos = 0
        while pos < len(line):
            if block:
                end = line.find(block, pos)
                if end < 0:
                    break
                pos, block = end + 3, None
            else:
                token = QUOTES.search(line, pos)
                if not token or token[0] == "#":
                    break
                if token[0] in ('"' * 3, "'" * 3):
                    block = token[0]
                pos = token.end()
    return base, methods


def directory(path):
    def fail(error):
        raise error

    for folder, dirs, files in os.walk(path, onerror=fail):
        dirs[:] = sorted(d for d in dirs if not d.startswith("."))
        for name in sorted(files):
            file = Path(folder) / name
            if file.is_file() and not file.is_symlink():
                yield file.relative_to(path).as_posix(), file


def collect(entries, opener, mods, groups):
    roots = {
        PurePosixPath(name).parent
        for name in entries
        if PurePosixPath(name).name == "manifest.json"
    }
    if not roots:
        raise ValueError("no manifest.json found")
    for root in sorted(roots):
        mod = root.name
        if not mod or mod in mods:
            raise ValueError(f"duplicate or missing mod directory name: {mod!r}")
        mods.append(mod)
    for name in sorted(entries):
        if not name.endswith(".gd"):
            continue
        path = PurePosixPath(name)
        root = next((p for p in path.parents if p in roots), None)
        if root is None:
            continue
        with opener(entries[name]) as stream:
            data = stream.read(LIMIT + 1)
        if len(data) > LIMIT:
            raise ValueError(f"script exceeds 4 MiB: {name}")
        base, methods = declarations(data.decode("utf-8-sig"))
        if base:
            groups[base].append(
                {
                    "mod": root.name,
                    "file": str(path.relative_to(root)),
                    "methods": methods,
                }
            )


def scan(paths):
    mods, groups = [], defaultdict(list)
    for path in paths:
        if path.is_dir():
            entries = {f"{path.name}/{n}": f for n, f in directory(path)}
            collect(entries, lambda f: f.open("rb"), mods, groups)
        else:
            with zipfile.ZipFile(path) as archive:
                entries = {}
                for info in archive.infolist():
                    if info.is_dir():
                        continue
                    member = PurePosixPath(info.filename.replace("\\", "/"))
                    if (
                        member.is_absolute()
                        or ".." in member.parts
                        or str(member) in entries
                    ):
                        raise ValueError(f"ambiguous archive path: {member}")
                    entries[str(member)] = info
                collect(entries, archive.open, mods, groups)
    overlaps = []
    for base, scripts in sorted(groups.items()):
        if len({s["mod"] for s in scripts}) < 2:
            continue
        owners = defaultdict(set)
        for script in scripts:
            for method in script["methods"]:
                owners[method].add(script["mod"])
        shared = sorted(m for m, ids in owners.items() if len(ids) > 1)
        locations = []
        for script in sorted(scripts, key=lambda s: (s["mod"], s["file"])):
            methods = script["methods"]
            locations.append(
                {**script, "methods": {m: methods[m] for m in shared if m in methods}}
            )
        overlaps.append({"base": base, "shared": shared, "scripts": locations})
    return {
        "mods": sorted(mods),
        "extensions": sum(map(len, groups.values())),
        "overlaps": overlaps,
    }


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "paths", type=Path, nargs="+", help="unpacked directories or individual ZIPs"
    )
    parser.add_argument("--json", action="store_true")
    parser.add_argument(
        "--fail-on-shared", action="store_true", help="exit 1 for shared methods"
    )
    args = parser.parse_args(argv)
    try:
        report = scan([p.resolve() for p in args.paths])
    except (
        OSError,
        ValueError,
        zipfile.BadZipFile,
        RuntimeError,
        zlib.error,
        EOFError,
    ) as error:
        parser.error(str(error))
    if args.json:
        print(json.dumps(report, indent=2))
    else:
        print(
            f"Mods: {len(report['mods'])} | Extensions: {report['extensions']} | "
            f"Shared targets: {len(report['overlaps'])}. Static hints only."
        )
        for item in report["overlaps"]:
            print(item["base"], ", ".join(item["shared"]) or "(different methods)")
            for script in item["scripts"]:
                refs = ", ".join(f"{m}:{n}" for m, n in script["methods"].items())
                print(f"  {script['mod']}/{script['file']} {refs}".rstrip())
    return int(args.fail_on_shared and any(i["shared"] for i in report["overlaps"]))


if __name__ == "__main__":
    sys.exit(main())
