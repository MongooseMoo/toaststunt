"""Check that string values holding a newline survive a checkpoint and reload.

A string value is written on one line, so a newline inside it used to split
the record and the next load failed. Such values are now written as a counted
string (type 127, byte length, bytes). This script runs the server in
emergency mode on disposable copies of test/Test.db.

    python3 run_newline_string_checkpoint.py path/to/moo [--baseline path/to/old/moo]

With --baseline, a database holding no newline strings must be written
byte for byte the same by both servers.
"""
import argparse
import pathlib
import shutil
import subprocess
import sys
import tempfile

TEST_DB = pathlib.Path(__file__).resolve().parent / "Test.db"

CREATE = """\
;add_property(#0, "nl_strings", {"x" + chr(10) + "y", "plain", chr(10), chr(10) + chr(10)}, {#3, "r"})
;;x = "a" + chr(10) + "b"; suspend(3600); return x;
;;y = chr(10) + "c"; fork (3600) z = y; endfork
"""

CHECK = """\
;encode_binary(#0.nl_strings)
;length(queued_tasks())
"""


def run(binary, source, target, commands):
    result = subprocess.run(
        [str(binary), "-e", "-p", "0", str(source), str(target)],
        input=commands + "quit\n", capture_output=True, text=True, timeout=120)
    output = result.stdout + result.stderr
    if result.returncode != 0 or "Cannot load database" in output:
        sys.exit(f"{binary} failed on {source} (exit {result.returncode}):\n{output}")
    return [line.split("=> ", 1)[1] for line in output.splitlines() if "=> " in line]


def counted_records(path):
    """Each counted string record as (length, bytes), in file order."""
    lines = path.read_bytes().split(b"\n")
    records = []
    i = 0
    while i < len(lines):
        if lines[i] == b"127":
            length = int(lines[i + 1])
            data = b"\n".join(lines[i + 2:])[:length]
            records.append((length, data))
            i += 2 + data.count(b"\n") + 1
        else:
            i += 1
    return records


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("binary", type=pathlib.Path)
    parser.add_argument("--baseline", type=pathlib.Path)
    args = parser.parse_args()
    failures = []
    with tempfile.TemporaryDirectory(prefix="toast-newline-strings-") as temp:
        root = pathlib.Path(temp)
        source = root / "in.db"
        shutil.copy(TEST_DB, source)

        first = root / "first.db"
        run(args.binary, source, first, CREATE)
        records = counted_records(first)
        expected = [(3, b"x\ny"), (1, b"\n"), (2, b"\n\n"), (3, b"a\nb"), (2, b"\nc")]
        for record in expected:
            if record not in records:
                failures.append(f"first dump lacks counted string {record!r}; has {records!r}")

        second = root / "second.db"
        values = run(args.binary, first, second, CHECK)
        if values != ['"x~0Ayplain~0A~0A~0A"', "2"]:
            failures.append(f"reloaded values {values!r}")
        if sorted(counted_records(second)) != sorted(records):
            failures.append("reloaded dump changed the counted strings")

        if args.baseline:
            plain = ';add_property(#0, "plain_strings", {"plain", ""}, {#3, "r"})\n'
            old, new = root / "old.db", root / "new.db"
            run(args.baseline, source, old, plain)
            run(args.binary, source, new, plain)
            if old.read_bytes() != new.read_bytes():
                failures.append("a database without newline strings is written differently")

    for failure in failures:
        print("FAIL:", failure)
    if not failures:
        print("ok")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
