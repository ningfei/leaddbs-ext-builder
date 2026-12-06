#!/usr/bin/env python3
"""Rename internal QtCharts GLWidget to QtChartsGLWidget to avoid ODR symbol collision."""

import pathlib
import re
import sys


def main() -> int:
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} <qtcharts/src/charts_dir>", file=sys.stderr)
        return 1

    charts_dir = pathlib.Path(sys.argv[1])
    if not charts_dir.is_dir():
        print(f"ERROR: Directory not found: {charts_dir}", file=sys.stderr)
        return 1

    targets = [
        "glwidget_p.h",
        "glwidget.cpp",
        "chartpresenter_p.h",
        "chartpresenter.cpp",
        "qabstractseries.h",
    ]
    pattern = re.compile(r"\bGLWidget\b")
    total = 0

    for name in targets:
        path = charts_dir / name
        if not path.is_file():
            print(f"ERROR: Expected source file not found: {path}", file=sys.stderr)
            return 1
        text = path.read_text(encoding="utf-8")
        new_text, count = pattern.subn("QtChartsGLWidget", text)
        new_text = new_text.replace("GLWIDGET_P_H", "QTCHARTS_GLWIDGET_P_H")
        if count == 0 and "QtChartsGLWidget" not in new_text:
            print(f"ERROR: Expected GLWidget occurrence in {path}", file=sys.stderr)
            return 1
        path.write_text(new_text, encoding="utf-8")
        total += count

    print(f"Patched {total} GLWidget occurrences across {len(targets)} files in {charts_dir}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
