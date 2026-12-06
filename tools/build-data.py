"""Builds data/mushaf-hafs-madani-604.json, the one data file of the component.
Usage: python tools/build-data.py [meta.json search.json]
With no arguments it reads both from the Mubeen app's published site, which builds them from the word-split pages of
quran-ws/quran-svg-elements (KFGQPC Hafs, the Madani mushaf of 604 pages).

Every division (juz, hizb, quarter) carries the first words of the ayah it opens with: «مطلع» the reader knows it by."""
import json, sys, urllib.request
SITE = "https://ashamsitqan.github.io/iqra-quran-app/data/"
def load(arg, name):
    if arg: return json.load(open(arg, encoding="utf8"))
    return json.load(urllib.request.urlopen(SITE + name, timeout=120))
args = sys.argv[1:] + [None, None]
meta, search = load(args[0], "meta.json"), load(args[1], "search.json")
# A pause mark (ۚ ۖ ۛ …) comes in the source after a space, as a word of its own; it is set on the word it follows, so that
# "the first five words" are five words in every language, and the mark sits over its word.
words = {f"{s}:{a}": [x.replace(" ", "") for x in w] for s, a, _, w in search}
OPEN = 8   # words kept per opening; an app shows as many as it likes
order = [f"{x[0]}:{x[1]}" for x in search]
def op(key):   # an ayah of a word or two («حم», «الم») is too short to know a division by: the next ayah follows it
    i, w = order.index(key), list(words[key])
    while len(w) < 4 and i + 1 < len(order) and order[i + 1].split(":")[0] == key.split(":")[0]:
        i += 1; w += words[order[i]]
    return " ".join(w[:OPEN]) + (" …" if len(w) > OPEN else "")
juz_of_page = {p["page"]: p["juz"] for p in meta["pages"]}
surahs = [{"n": int(k), "name": v["name"], "ayahs": v["ayahs"], "place": v["place"], "page": v["page"]} for k, v in meta["surahs"].items()]
surahs.sort(key=lambda s: s["n"])
def juz_at(key):   # the juz an ayah falls in
    s, a = map(int, key.split(":")); j = 1
    for d in meta["juz"]:
        ds, da = map(int, d["ayah"].split(":"))
        if (ds, da) <= (s, a): j = d["n"]
    return j
for s in surahs: s["juz"] = juz_at(f"{s['n']}:1")
juz = [{"n": d["n"], "ayah": d["ayah"], "page": d["page"], "opening": op(d["ayah"])} for d in meta["juz"]]
hizb = [{"n": d["n"], "juz": (d["n"] + 1) // 2, "ayah": d["ayah"], "page": d["page"], "opening": op(d["ayah"])} for d in meta["hizb"]]
rub = []
for i, d in enumerate(meta["rub"]):
    rub.append({"n": i + 1, "hizb": d["hizb"], "q": d["n"], "juz": (d["hizb"] + 1) // 2, "ayah": d["ayah"], "page": d["page"], "opening": op(d["ayah"])})
pages = [{"page": p["page"], "surahs": p["surahs"], "first": p["first"], "last": p["last"], "juz": p["juz"], "hizb": p["hizb"], "q": p["rub"]} for p in meta["pages"]]
assert len(surahs) == 114 and len(juz) == 30 and len(hizb) == 60 and len(rub) == 240 and len(pages) == 604, (len(surahs), len(juz), len(hizb), len(rub), len(pages))
out = {"mushaf": "مصحف المدينة النبوية برواية حفص عن عاصم، ٦٠٤ صفحات", "source": "quran-ws/quran-svg-elements (KFGQPC Hafs)",
       "first": 1, "last": 604, "surahs": surahs, "juz": juz, "hizb": hizb, "rub": rub, "pages": pages}
json.dump(out, open("data/mushaf-hafs-madani-604.json", "w", encoding="utf8"), ensure_ascii=False, separators=(",", ":"))
print("ok:", {k: len(v) for k, v in out.items() if isinstance(v, list)})
