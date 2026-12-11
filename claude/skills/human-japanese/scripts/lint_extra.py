"""lint_extra.py — natural-japanese の lint.py が拾わない書き癖の候補を並べる。

判断はしない。出た候補を直すかどうかは SKILL.md の規則で決める。
標準ライブラリだけで動く: python3 scripts/lint_extra.py [--json] <file>
"""

from __future__ import annotations


def check(text: str) -> list[dict]:
    """text の中の候補を {"rule", "line", "text"} の辞書で返す。"""
    return []
