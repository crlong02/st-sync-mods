#!/usr/bin/env python3
"""Make a change list that turns a stock Ford file into a modded one.

The change list holds only the modder's own lines plus line counts, so it can be
published without redistributing the stock file. The installer on SYNC rebuilds
the modded file from the stock file already on the truck (apply_chg in
lib/chg.sh) and checks the result against the modded file's SHA-256.

Format (one item per line, '\n' line ends; content lines are copied byte for byte,
so CR characters at the end of Ford's CRLF lines are kept):
    CHG1 <stock sha256> <modded sha256>
    K <n>   keep the next n stock lines
    S <n>   skip (drop) the next n stock lines
    A <n>   add the next n lines of this file
    E       end; the result ends with a newline
    Z       end; the result's last line has no newline

usage: make_chg.py <stock file> <modded file> <out.chg>
"""
import difflib, hashlib, sys


def lines(b):
    parts = b.split(b"\n")
    if parts and parts[-1] == b"":
        parts.pop()
    return parts


def main(stock_path, mod_path, out_path):
    stock = open(stock_path, "rb").read()
    mod = open(mod_path, "rb").read()
    a, b = lines(stock), lines(mod)
    out = [b"CHG1 %s %s" % (hashlib.sha256(stock).hexdigest().encode(), hashlib.sha256(mod).hexdigest().encode())]
    sm = difflib.SequenceMatcher(None, a, b, autojunk=False)
    added = 0
    for tag, i1, i2, j1, j2 in sm.get_opcodes():
        if tag == "equal":
            out.append(b"K %d" % (i2 - i1))
        else:
            if i2 > i1:
                out.append(b"S %d" % (i2 - i1))
            if j2 > j1:
                out.append(b"A %d" % (j2 - j1))
                out.extend(b[j1:j2])
                added += j2 - j1
    out.append(b"E" if mod.endswith(b"\n") else b"Z")
    open(out_path, "wb").write(b"\n".join(out) + b"\n")
    print("%s: %d stock lines, %d modded lines, %d lines carried" % (out_path, len(a), len(b), added))


if __name__ == "__main__":
    main(*sys.argv[1:4])
