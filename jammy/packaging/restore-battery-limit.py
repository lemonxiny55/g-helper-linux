import json
import sys
from pathlib import Path


def main():
    config = Path.home() / ".local/state/ghelper-jammy/home/.config/ghelper/config.json"
    if not config.exists():
        return

    limit = json.loads(config.read_text()).get("charge_limit")
    if type(limit) is not int or not 40 <= limit <= 100:
        return

    threshold = Path(sys.argv[1])
    before = int(threshold.read_text())
    if before != limit:
        threshold.write_text(f"{limit}\n")
    actual = int(threshold.read_text())
    if actual != limit:
        raise RuntimeError(f"BAT0 threshold readback {actual}% differs from saved {limit}%")
    print(f"{threshold.parent.name} charge limit verified: {before}% -> {actual}%")


if __name__ == "__main__":
    main()
