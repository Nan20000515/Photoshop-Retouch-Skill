"""Store only the current user's explicitly selected retouching modules."""
import argparse
import json
import os
from pathlib import Path
import tempfile

MODULES = "肤质 颊线 头发 体态 瘦身 腋下 腰腹 腿形 服装 环境 调色 一致性".split()
path = Path.home() / ".config" / "ptu" / "features.json"


def show():
    try:
        values = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return "首次选择"
    except (UnicodeError, ValueError):
        return "请重新选择"
    if not isinstance(values, list) or not values or any(v not in MODULES for v in values):
        return "请重新选择"
    return "已启用 " + " ".join(v for v in MODULES if v in values)


def save(values):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, encoding="utf-8", delete=False) as tmp:
        json.dump([v for v in MODULES if v in values], tmp, ensure_ascii=False)
    os.replace(tmp.name, path)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    commands.add_parser("show")
    commands.add_parser("reset")
    commands.add_parser("save").add_argument("modules", nargs="+", choices=MODULES)
    args = parser.parse_args()
    if args.action == "save":
        save(args.modules)
    elif args.action == "reset":
        path.unlink(missing_ok=True)
    print(show())
