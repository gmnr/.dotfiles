#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Wrap the sqlriver formatter into a python script to format sql scripts
"""

__author__ = "Guido Minieri"
__license__ = "GPL"


import os
import re
import sys
from difflib import SequenceMatcher
from subprocess import Popen, PIPE

SQLRIVER = os.path.expanduser("~/.local/share/sqlriver/node_modules/.bin/sqlriver")

# strings, comments and quoted names are single tokens, so blank lines inside
# them are never touched
TOKEN = re.compile(
    r"""'(?:[^']|'')*'|"[^"]*"|\[[^\]]*\]|--[^\n]*|/\*.*?\*/|\w+|\n\s*\n""",
    re.DOTALL,
)


def scan(text):
    """Return the normalized tokens and the blank lines, as {token index: match}"""
    tokens, blanks = [], {}
    for m in TOKEN.finditer(text):
        if m.group().isspace():
            blanks[len(tokens)] = m
        else:
            # sqlriver rewrites `-- x` as `/* x */` and changes keyword case
            tokens.append(m.group().strip("-/* \t\r\n").lower())
    return tokens, blanks


def between_statements(before, after):
    """Tell a gap between two statements from one inside a statement"""
    if re.search(r"(;|\bGO)\s*$", before, re.IGNORECASE):
        return True
    if re.search(r"\b(UNION|ALL|EXCEPT|INTERSECT)\s*$", before):
        return False
    # clauses are indented, statements are not (except for WITH)
    return re.match(r"\S|\s*WITH\b", after) is not None


def keep_blank_lines(source, formatted):
    """
    sqlriver puts a blank line between all statements: keep only those that are
    also in the source, as two blank lines
    """
    src_tokens, src_blanks = scan(source)
    out_tokens, out_blanks = scan(formatted)
    keep = set()
    if src_blanks:
        matcher = SequenceMatcher(None, src_tokens, out_tokens, autojunk=False)
        for src, out, size in matcher.get_matching_blocks():
            keep.update(i - src + out for i in src_blanks if src <= i < src + size)

    # go backwards so the match positions stay valid
    for i, m in reversed(out_blanks.items()):
        before, after = formatted[: m.start()], formatted[m.end() :]
        wanted = i in keep and between_statements(before, after)
        formatted = before + ("\n\n\n" if wanted else "\n") + after
    return formatted


# read input
sql = sys.stdin.read()

env = {
    **os.environ,
    "PATH": "/opt/homebrew/bin:" + os.environ.get("PATH", ""),
}
# execute command
p = Popen(
    env=env,
    stdin=PIPE,
    args=[SQLRIVER, "--dialect", "tsql"],
    stdout=PIPE,
    stderr=PIPE,
    text=True,
)

stdout, stderr = p.communicate(sql)
output = stdout.rstrip()

# fail loudly so conform keeps the buffer instead of replacing it with nothing
if p.returncode != 0 or not output:
    sys.stderr.write(stderr or "sqlriver produced no output\n")
    sys.exit(p.returncode or 1)

output = keep_blank_lines(sql, output)

my_mapping = {
    r"\bformat\b": "FORMAT",
    r"\bpivot\b": "PIVOT",
    # only an ON that starts its line (joins), not `SET XACT_ABORT ON`
    r"(?m)^( +)ON\b": r"\1  ON",
}

for pattern, replacement in my_mapping.items():
    output = re.sub(pattern, replacement, output)

# print output
print(output, end="")
