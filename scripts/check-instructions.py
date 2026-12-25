import argparse
import os
from pathlib import Path
import subprocess
import tempfile


def instructions(binary, mode, screen, flags):
    with tempfile.TemporaryDirectory() as directory:
        report = Path(directory) / "instructions"
        output = Path(directory) / "document.loomb"
        command = [screen, *flags, "-o", output] if mode == "compile" else ["check", screen]
        subprocess.run([
            # Keep Swift Foundation above 4 GiB on x86-64 to avoid a trap loading Telegram's modules.
            "valgrind", "--quiet", "--tool=callgrind", "--aspace-minaddr=0x100000000",
            f"--callgrind-out-file={report}", binary, *command
        ], check=True, stdout=subprocess.DEVNULL)
        with report.open() as lines:
            for line in lines:
                if line.startswith("summary: "):
                    return int(line.split()[1])
    raise SystemExit("Callgrind did not report an instruction count")


def compare(label, before, after):
    print(f"{label:32} {before:14,d} {after:14,d} {after / before - 1:+8.2%}", flush=True)


def main():
    parser = argparse.ArgumentParser(description="Compare Release loomc binaries under Valgrind on x86-64 Linux. "
                                     "The large Telegram screens need two loomc-telegram builds.")
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    parser.add_argument("documents", type=Path, nargs="*", help="standalone .loom files for plain loomc")
    args = parser.parse_args()
    binaries = [args.before.resolve(), args.after.resolve()]
    fixtures = Path(__file__).resolve().parents[1] / "Devkit/desktop/fixtures"
    screens = args.documents or [
        fixtures / f"{name}.loom"
        for name in ("chatlist.list", "peer.info.page", "settings.root", "chat.history.list.drawn")
    ]
    flags = [] if args.documents else ["--host-prelude"]
    os.environ["SWIFT_DETERMINISTIC_HASHING"] = "1"
    print(f"{'document':32} {'before':>14} {'after':>14} {'change':>8}")
    for mode in ("compile", "check"):
        before = after = 0
        for screen in screens:
            old, new = [instructions(binary, mode, screen, flags) for binary in binaries]
            compare(screen.name, old, new)
            before += old
            after += new
        compare(mode, before, after)


if __name__ == "__main__":
    main()
