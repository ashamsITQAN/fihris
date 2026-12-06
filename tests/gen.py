"""Writes tests/vectors.txt from the Python implementation; tests/gen.js writes the same file from the JavaScript one,
and the CI checks that both give it byte for byte. Every other implementation is then run against it.
Usage: python tests/gen.py"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "python"))
import fihris  # noqa: E402

data = json.load(open(os.path.join(HERE, "..", "data", "mushaf-hafs-madani-604.json"), encoding="utf8"))
fx = fihris.create(data)
C = json.load(open(os.path.join(HERE, "cases.json"), encoding="utf8"))
QUERIES, PAGE_TEXTS, FOLDS, KEYS = C["QUERIES"], C["PAGE_TEXTS"], C["FOLDS"], C["KEYS"]
E = lambda s: "<empty>" if s == "" else s
place = lambda x: " | ".join([x["kind"], str(x["n"]), str(x["page"]), x["ayah"], x["title"], x["sub"]])
out = ["# Fihris test vectors, format 1. Written by tests/gen.py and tests/gen.js (they must agree). One check per line:",
       "# NAME<TAB>input…<TAB>expected (split on tabs only; never trim: some inputs begin or end with spaces). Fields inside a value are joined by \" | \", records by \" || \"; <empty> is the empty string."]
for n in list(range(0, 31)) + [99, 100, 101, 103, 110, 111, 113, 199, 200, 286]:
    out.append(f"AR\t{n}\t{fihris.ar(n)}")
    out.append(f"AYAT\t{n}\t{fihris.ayat(n)}")
for t in FOLDS:
    out.append(f"FOLD\t{E(t)}\t{E(fihris.fold(t))}")
    out.append(f"TOLATIN\t{E(t)}\t{E(fihris.to_latin(t))}")
for p in range(fx.first, fx.last + 1):
    w = fx.where(p)
    out.append(f"WHERE\t{p}\t" + " | ".join([str(w["juz"]), str(w["hizb"]), str(w["rub"]["n"]), ",".join(str(s["n"]) for s in w["surahs"]), w["first"], w["last"], w["title"], w["line"]]))
for k in KEYS + [d["ayah"] for d in data["rub"]] + [f"{s['n']}:{s['ayahs']}" for s in data["surahs"]]:
    out.append(f"PAGEOF\t{k}\t{fx.page_of(k)}")
for t in PAGE_TEXTS:
    out.append(f"PAGEFROM\t{E(t)}\t{fx.page_from(t)}")
for g in fx.surahs_by_juz():
    c = g["continues"]
    out.append(f"BYJUZ\t{g['juz']['n']}\t" + ",".join(str(s["n"]) for s in g["surahs"]) + " | " + (f"{c['surah']['n']}:{c['ayah']}" if c else "-"))
for h in range(1, 61):
    out.append(f"QUARTERS\t{h}\t" + ",".join(f"{r['n']}:{r['q']}:{r['page']}:{r['ayah']}" for r in fx.quarters(h)))
for r in data["rub"]:
    out.append(f"QNAME\t{r['n']}\t{fx.quarter_name(r)}")
for kind in ("juz", "hizb", "rub"):
    for d in data[kind]:
        for words in (3, 5, 8):
            out.append(f"OPENING\t{kind}\t{d['n']}\t{words}\t{fx.opening(d, words)}")
for q in QUERIES:
    out.append(f"PLACES\t{q}\t" + (" || ".join(place(x) for x in fx.places(q)) or "-"))
open(os.path.join(HERE, "vectors.txt"), "w", encoding="utf8", newline="\n").write("\n".join(out) + "\n")
print(len(out), "lines")
