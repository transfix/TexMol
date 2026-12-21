#!/usr/bin/env python3
"""tests/arimol/fold_coverage.py: credit the test documents' coverage to the files they come from.

    fold_coverage.py DIR MAIN COPY SOURCE [COPY SOURCE]...

run.sh runs each tests/arimol/*_test.ari as a copy of share/arimol/main.ari with the test's
`tests:` block appended (`{ cat MAIN; printf '\\n'; cat SOURCE; } >COPY`), so an Ariadne host
with CVC_ARI_COVERAGE set (libcvc 4.0.19 and newer, docs/ARIADNE.md section 13) names the copy,
in a temporary directory, in its shard. The coverage report leaves such a file out: it is outside
the checkout. The same goes for the plain copies of share/arimol's other documents beside them,
which main.ari's imports read in a test run. This rewrites, in each shard in DIR
(`ari-coverage/1`) that names a COPY:

  - a record on one of MAIN's lines: to MAIN, at the same line and column;
  - a record in the appended block: to SOURCE, at its line there;
  - a record in a plain copy (COPY is SOURCE, byte for byte): to SOURCE, where it is;
  - a test (`tests`, a document test's own counts): to SOURCE, the file it is written in.

So main.ari's counts are its own, and the tests' are tests/arimol's, which the code base
(ci/arimol/code_base.txt) excludes. Records with the same key add up when the report reads them.
Each COPY must still be SOURCE, or MAIN, a newline and SOURCE, or this fails and writes nothing.
Shards that name no COPY are left as they are.

Standard library only.
"""
import json
import os
import sys


def norm(path):
    return os.path.normcase(os.path.realpath(path)).replace("\\", "/")


def slashes(path):
    return os.path.abspath(path).replace("\\", "/")


def main(argv):
    # Pairs, not COPY=SOURCE: Git Bash converts a path argument for a Windows program only when
    # the path is the whole argument.
    if len(argv) < 5 or len(argv) % 2 == 0:
        print("usage: fold_coverage.py DIR MAIN COPY SOURCE [COPY SOURCE]...", file=sys.stderr)
        return 2
    shard_dir, main_path = argv[1], argv[2]
    with open(main_path, "rb") as f:
        main_text = f.read()
    main_lines = main_text.count(b"\n") + (0 if main_text.endswith(b"\n") else 1)
    offset = (main_text + b"\n").count(b"\n")  # lines before the appended block
    main_name = slashes(main_path)

    # norm(COPY) -> (SOURCE as the shards will name it, whether COPY is MAIN with SOURCE appended)
    copies = {}
    for copy, source in zip(argv[3::2], argv[4::2]):
        with open(copy, "rb") as f, open(source, "rb") as g:
            copy_text, source_text = f.read(), g.read()
        if copy_text == source_text:
            appended = False
        elif copy_text == main_text + b"\n" + source_text:
            appended = True
        else:
            print(f"fold_coverage.py: {copy} is neither {source} nor {main_path}, a newline and "
                  f"{source}", file=sys.stderr)
            return 1
        copies[norm(copy)] = (slashes(source), appended)

    known = {}  # each file a shard names -> its copy's (SOURCE, appended), or None

    def source_of(name):
        if name not in known:
            known[name] = copies.get(norm(name))
        return known[name]

    def fold(layers):
        n = 0
        for records in layers.values():
            kept = []
            for r in records:
                copy = source_of(r["file"])
                if copy is None:
                    kept.append(r)
                    continue
                n += 1
                source, appended = copy
                if not appended:
                    r["file"] = source
                    kept.append(r)
                elif r["line"] <= main_lines:
                    r["file"] = main_name
                    kept.append(r)
                elif r["line"] > offset:
                    r["file"] = source
                    r["line"] -= offset
                    kept.append(r)
                # else the blank line between them, where nothing is written
            records[:] = kept
        return n

    shards = folded = tests = 0
    for name in sorted(os.listdir(shard_dir)):
        path = os.path.join(shard_dir, name)
        if not name.endswith(".json") or not os.path.isfile(path):
            continue
        with open(path, encoding="utf-8") as f:
            shard = json.load(f)
        if shard.get("format") != "ari-coverage/1":
            continue
        n = fold(shard.get("layers", {}))
        moved = 0
        for test in shard.get("tests", []):
            copy = source_of(test["file"])
            if copy is not None:
                test["file"] = copy[0]
                moved += 1
            n += fold(test.get("layers", {}))
        if n or moved:
            tmp = path + ".tmp"
            with open(tmp, "w", encoding="utf-8") as f:
                json.dump(shard, f, indent=1)
                f.write("\n")
            os.replace(tmp, path)
            shards += 1
            folded += n
            tests += moved
    print(f"fold_coverage.py: {shards} shard(s): {folded} records and {tests} tests credited to "
          "share/arimol and the test documents")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
