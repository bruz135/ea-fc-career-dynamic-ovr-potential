"""Assemble both single-file Live Editor scripts. Python 3.9+, no dependencies."""
import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PARTS = ("career", "ratings", "progression", "apply")
TARGETS = (
    ("FC26_1_Preparer.lua", "false", "1/2 INITIALISATION ET APERÇU"),
    ("FC26_2_Appliquer.lua", "true", "2/2 APPLICATION ANNUELLE"),
)


def build(check=False):
    body = "".join((ROOT / "src" / f"{name}.lua").read_text(encoding="utf-8")
                   for name in PARTS)
    errors = []
    for name, enabled, label in TARGETS:
        path = ROOT / "scripts" / name
        banner = f"-- FC 26 · Carrière Manager masculine hors ligne · v1.1 · {label}\n"
        content = (banner + f"local APPLIQUER={enabled}\n" + body).encode("utf-8")
        if check:
            if not path.exists() or path.read_bytes() != content:
                errors.append(name)
        else:
            path.parent.mkdir(exist_ok=True)
            path.write_bytes(content)
    if errors:
        raise SystemExit("Rebuild with python tools/build.py. Stale files: " + ", ".join(errors))
    print("Scripts verified." if check else "Scripts built.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Fail on stale scripts")
    build(parser.parse_args().check)
