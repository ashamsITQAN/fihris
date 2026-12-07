"""فهرس — the logic of a mushaf index in Python: surahs, juz, hizb, quarters and pages, where a page falls, and what a
typed name or number points to. The same as js/fihris.js, checked against the same vectors (tests/vectors.txt).

    import json, fihris
    fx = fihris.create(json.load(open("data/mushaf-hafs-madani-604.json", encoding="utf8")))
    fx.where(43)["juz"]          # 3
    fx.places("جزء ٣")[0]        # {"kind": "juz", "n": 3, "title": "الجزء ٣", "sub": "…", "page": 42, "ayah": "2:253"}
"""
import re

VERSION = "1.0.0"
_AR, _FA = "٠١٢٣٤٥٦٧٨٩", "۰۱۲۳۴۵۶۷۸۹"
_MARKS = re.compile("[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]")
_QUARTER = ["", "مطلع الحزب", "ربع الحزب", "نصف الحزب", "ثلاثة أرباع الحزب"]
_NUM = re.compile(r"^(سوره|السوره|جز|الجز|جزء|الجزء|حزب|الحزب|ربع|الربع|صفحه|الصفحه|ص)?\s*([0-9]{1,3})$")


def ar(v):
    """Arabic-Indic digits for display: ar(12) -> "١٢" """
    return re.sub(r"[0-9]", lambda m: _AR[int(m.group())], str(v))


def to_latin(s):
    """Western digits from any digits the reader typed: to_latin("٤٢") -> "42" """
    s = re.sub("[٠-٩]", lambda m: str(_AR.index(m.group())), str(s))
    return re.sub("[۰-۹]", lambda m: str(_FA.index(m.group())), s)


def fold(s):
    """What readers commonly type differently: diacritics, hamza seats, alif forms, ta marbuta, alif maqsura."""
    s = _MARKS.sub("", str(s))
    s = re.sub("[أإآٱ]", "ا", s).replace("ؤ", "و").replace("ئ", "ي").replace("ء", "").replace("ى", "ي").replace("ة", "ه")
    return s.strip()


def ayat(n):
    """"٧ آيات", "١١٠ آيات", "١١ آية": the count with the word as Arabic counts it (3–10 take the plural)."""
    return f"{ar(n)} {'آيات' if 3 <= n % 100 <= 10 else 'آية'}"


def _key(k):
    s, a = k.split(":")
    return int(s), int(a)


class Fihris:
    def __init__(self, data):
        if not data or "surahs" not in data or "pages" not in data:
            raise ValueError("Fihris: the data file is missing or incomplete")
        self.data = data
        self._surah = {s["n"]: s for s in data["surahs"]}
        self._page = {p["page"]: p for p in data["pages"]}
        self.first = data.get("first") or 1
        self.last = data.get("last") or len(data["pages"])

    def surah(self, n): return self._surah.get(int(n))
    def juz(self, n): return self.data["juz"][n - 1]
    def hizb(self, n): return self.data["hizb"][n - 1]
    def rub(self, n): return self.data["rub"][n - 1]

    def surah_name(self, n):
        s = self._surah.get(int(n))
        return "سورة " + s["name"] if s else ""

    def where(self, page):
        """Where a page falls: its surahs, juz, hizb and quarter."""
        p = self._page.get(int(page))
        if not p: return None
        rubs = [r for r in self.data["rub"] if r["page"] <= p["page"]]
        rub = rubs[-1] if rubs else self.data["rub"][0]
        return {"page": p["page"], "surahs": [self._surah[n] for n in p["surahs"]], "first": p["first"], "last": p["last"],
                "juz": p["juz"], "hizb": p["hizb"], "rub": rub, "title": f"الصفحة {ar(p['page'])}",
                "line": f"{'، '.join(self.surah_name(n) for n in p['surahs'])} · الجزء {ar(p['juz'])} · الحزب {ar(p['hizb'])}"}

    def surahs_by_juz(self):
        """The surahs in the juz they begin in: [{juz, surahs, continues: {surah, ayah} or None}]"""
        out = []
        for j in self.data["juz"]:
            s, a = _key(j["ayah"])
            out.append({"juz": j, "surahs": [x for x in self.data["surahs"] if x["juz"] == j["n"]],
                        "continues": {"surah": self._surah[s], "ayah": a} if a > 1 else None})
        return out

    def quarters(self, hizb):
        """The four quarters of a hizb, the first being the hizb's own opening."""
        return [r for r in self.data["rub"] if r["hizb"] == int(hizb)]

    @staticmethod
    def quarter_name(r): return _QUARTER[r["q"]] if 0 < r["q"] < 5 else ""

    def opening(self, d, n=5):
        """"سورة البقرة ﴿الم ذلك…﴾": a division by its surah and its first words."""
        s = d["ayah"].split(":")[0]
        op = d.get("opening") or ""
        w = [x for x in re.sub(r" …$", "", op).split(" ") if x]
        if not w: return self.surah_name(s)
        k = n or 5
        more = "…" if len(w) > k or op.endswith(" …") else ""
        return f"{self.surah_name(s)} ﴿{' '.join(w[:k])}{more}﴾"

    def places(self, text):
        """What a typed text points to: a page, surah, juz, hizb or quarter by number, or a surah by name.
        Each result: {kind, n, title, sub, page, ayah}."""
        q, out = fold(to_latin(text)), []

        def sur(s):
            out.append({"kind": "surah", "n": s["n"], "title": "سورة " + s["name"],
                        "sub": f"{s['place']} · {ayat(s['ayahs'])} · الصفحة {ar(s['page'])}", "page": s["page"], "ayah": f"{s['n']}:1"})
        m = _NUM.match(q)
        if m:
            n = int(m.group(2))
            kind = re.sub("ء$", "", re.sub("^ال", "", m.group(1) or ""))
            is_ = lambda k: not kind or kind == k
            if (is_("صفحه") or kind == "ص") and self.first <= n <= self.last:
                out.append({"kind": "page", "n": n, "title": f"الصفحة {ar(n)}", "sub": self.where(n)["line"], "page": n, "ayah": self._page[n]["first"]})
            if is_("سوره") and n in self._surah: sur(self._surah[n])
            for t, k, name in (("hizb", "حزب", "الحزب "), ("juz", "جز", "الجزء ")):
                d = next((x for x in self.data[t] if x["n"] == n), None) if is_(k) else None
                if d: out.append({"kind": t, "n": n, "title": name + ar(n), "sub": f"{self.opening(d)} · الصفحة {ar(d['page'])}", "page": d["page"], "ayah": d["ayah"]})
            if kind == "ربع" and 1 <= n <= len(self.data["rub"]):
                r = self.data["rub"][n - 1]
                out.append({"kind": "rub", "n": n, "title": f"الربع {ar(n)}: {self.quarter_name(r)} {ar(r['hizb'])}",
                            "sub": f"{self.opening(r)} · الصفحة {ar(r['page'])}", "page": r["page"], "ayah": r["ayah"]})
            return out
        name = re.sub(r"^(سوره|السوره)\s+", "", q)
        bare = lambda t: re.sub("^ال", "", fold(t))
        if len(name) >= 2:
            hits = [s for s in self.data["surahs"] if name in fold(s["name"]) or (len(re.sub("^ال", "", name)) >= 2 and re.sub("^ال", "", name) in bare(s["name"]))]
            for s in hits[:8]: sur(s)
        elif name:   # «ص»، «ق»، «ن»: a surah of one letter, by its whole name
            for s in self.data["surahs"]:
                if fold(s["name"]) == name: sur(s)
        # a quarter (and so a hizb or juz) by its opening words, as huffaz know them: «سيقول السفهاء». From the start of the opening; spaces and alifs aside («يا أيها» is «ياأيها» in the text).
        key = lambda t: re.sub("[ \t\n\r\u00a0ا]", "", t)
        qk = key(q)
        if len(qk) >= 3:
            hits = [r for r in self.data["rub"] if key(fold(re.sub(r" …$", "", r.get("opening") or ""))).startswith(qk)]
            for r in hits[:8]:
                out.append({"kind": "rub", "n": r["n"], "title": f"{'الحزب' if r['q'] == 1 else self.quarter_name(r)} {ar(r['hizb'])} · الجزء {ar(r['juz'])}",
                            "sub": f"{self.opening(r)} · الصفحة {ar(r['page'])}", "page": r["page"], "ayah": r["ayah"]})
        return out

    def page_of(self, key):
        """The page an ayah is on ("2:255" -> 42)."""
        pg, k = self.first, _key(key)
        for p in self.data["pages"]:
            if _key(p["first"]) <= k: pg = p["page"]
        return pg

    def page_from(self, text):
        """A page number from what the reader typed, or 0 when it is not a page of this mushaf."""
        d = re.sub(r"[^0-9]", "", to_latin(text))
        if not d or len(d) > 9: return 0
        n = int(d)
        return n if self.first <= n <= self.last else 0


def create(data): return Fihris(data)
