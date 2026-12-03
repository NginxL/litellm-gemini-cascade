from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LINK_RE = re.compile(r"\]\(([^)]+)\)")


class ReadmeTests(unittest.TestCase):
    def test_relative_links_exist(self) -> None:
        text = (ROOT / "README.md").read_text(encoding="utf-8")
        missing: list[str] = []
        for target in LINK_RE.findall(text):
            if target.startswith(("http://", "https://", "#", "mailto:")):
                continue
            path = target.split("#", 1)[0]
            if path and not (ROOT / path).exists():
                missing.append(target)
        self.assertEqual(missing, [])

    def test_code_fences_are_balanced(self) -> None:
        text = (ROOT / "README.md").read_text(encoding="utf-8")
        self.assertEqual(text.count("```") % 2, 0)


if __name__ == "__main__":
    unittest.main()
