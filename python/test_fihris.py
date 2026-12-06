"""Runs the shared vectors (tests/vectors.txt) against this implementation.   python python/test_fihris.py"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, "..")
sys.path.insert(0, HERE)
import fihris  # noqa: E402

fx = fihris.create(json.load(open(os.path.join(ROOT, "data", "mushaf-hafs-madani-604.json"), encoding="utf8")))
e = lambda s: "" if s == "<empty>" else s
E = lambda s: "<empty>" if s == "" else s
place = lambda x: " | ".join([x["kind"], str(x["n"]), str(x["page"]), x["ayah"], x["title"], x["sub"]])
fails = checks = 0
for line in open(os.path.join(ROOT, "tests", "vectors.txt"), encoding="utf8").read().split("\n"):
    if not line or line.startswith("#"): continue
    p = line.split("\t"); k, want = p[0], p[-1]
    if k == "AR": got = fihris.ar(int(p[1]))
    elif k == "AYAT": got = fihris.ayat(int(p[1]))
    elif k == "FOLD": got = E(fihris.fold(e(p[1])))
    elif k == "TOLATIN": got = E(fihris.to_latin(e(p[1])))
    elif k == "WHERE":
        w = fx.where(int(p[1]))
        got = " | ".join([str(w["juz"]), str(w["hizb"]), str(w["rub"]["n"]), ",".join(str(s["n"]) for s in w["surahs"]), w["first"], w["last"], w["title"], w["line"]])
    elif k == "PAGEOF": got = str(fx.page_of(p[1]))
    elif k == "PAGEFROM": got = str(fx.page_from(e(p[1])))
    elif k == "BYJUZ":
        g = fx.surahs_by_juz()[int(p[1]) - 1]; c = g["continues"]
        got = ",".join(str(s["n"]) for s in g["surahs"]) + " | " + (f"{c['surah']['n']}:{c['ayah']}" if c else "-")
    elif k == "QUARTERS": got = ",".join(f"{r['n']}:{r['q']}:{r['page']}:{r['ayah']}" for r in fx.quarters(int(p[1])))
    elif k == "QNAME": got = fx.quarter_name(fx.rub(int(p[1])))
    elif k == "OPENING": got = fx.opening({"juz": fx.juz, "hizb": fx.hizb, "rub": fx.rub}[p[1]](int(p[2])), int(p[3]))
    elif k == "PLACES": got = " || ".join(place(x) for x in fx.places(p[1])) or "-"
    else: sys.exit("unknown check " + k)
    checks += 1
    if got != want:
        fails += 1
        if fails <= 20: print("FAIL", line, "\n  got ", got, file=sys.stderr)
print(f"python: {checks} checks, {fails} failed")
sys.exit(1 if fails or not checks else 0)
