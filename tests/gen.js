// Writes tests/vectors.txt from the JavaScript implementation (the reference); tests/gen.py writes the same file from
// the Python one. Usage: node tests/gen.js   (the CI runs it and checks the file did not change)
const fs = require("fs"), path = require("path");
const F = require("../js/fihris.js");
const data = JSON.parse(fs.readFileSync(path.join(__dirname, "../data/mushaf-hafs-madani-604.json"), "utf8"));
const C = JSON.parse(fs.readFileSync(path.join(__dirname, "cases.json"), "utf8"));
fs.writeFileSync(path.join(__dirname, "vectors.txt"), vectors(F, data, C));
function vectors(F, data, C) {
  const fx = F.create(data), E = (s) => (s === "" ? "<empty>" : s);
  const place = (x) => [x.kind, x.n, x.page, x.ayah, x.title, x.sub].join(" | ");
  const out = ["# Fihris test vectors, format 1. Written by tests/gen.py and tests/gen.js (they must agree). One check per line:",
    '# NAME<TAB>input…<TAB>expected (split on tabs only; never trim: some inputs begin or end with spaces). Fields inside a value are joined by " | ", records by " || "; <empty> is the empty string.'];
  for (const n of [...Array(31).keys(), 99, 100, 101, 103, 110, 111, 113, 199, 200, 286]) { out.push(`AR\t${n}\t${F.ar(n)}`); out.push(`AYAT\t${n}\t${F.ayat(n)}`); }
  for (const t of C.FOLDS) { out.push(`FOLD\t${E(t)}\t${E(F.fold(t))}`); out.push(`TOLATIN\t${E(t)}\t${E(F.toLatin(t))}`); }
  for (let p = fx.first; p <= fx.last; p++) { const w = fx.where(p); out.push(`WHERE\t${p}\t` + [w.juz, w.hizb, w.rub.n, w.surahs.map((s) => s.n).join(","), w.first, w.last, w.title, w.line].join(" | ")); }
  for (const k of [...C.KEYS, ...data.rub.map((d) => d.ayah), ...data.surahs.map((s) => `${s.n}:${s.ayahs}`)]) out.push(`PAGEOF\t${k}\t${fx.pageOf(k)}`);
  for (const t of C.PAGE_TEXTS) out.push(`PAGEFROM\t${E(t)}\t${fx.pageFrom(t)}`);
  for (const g of fx.surahsByJuz()) out.push(`BYJUZ\t${g.juz.n}\t` + g.surahs.map((s) => s.n).join(",") + " | " + (g.continues ? `${g.continues.surah.n}:${g.continues.ayah}` : "-"));
  for (let h = 1; h <= 60; h++) out.push(`QUARTERS\t${h}\t` + fx.quarters(h).map((r) => `${r.n}:${r.q}:${r.page}:${r.ayah}`).join(","));
  for (const r of data.rub) out.push(`QNAME\t${r.n}\t${fx.quarterName(r)}`);
  for (const kind of ["juz", "hizb", "rub"]) for (const d of data[kind]) for (const words of [3, 5, 8]) out.push(`OPENING\t${kind}\t${d.n}\t${words}\t${fx.opening(d, words)}`);
  for (const q of C.QUERIES) out.push(`PLACES\t${q}\t` + (fx.places(q).map(place).join(" || ") || "-"));
  return out.join("\n") + "\n";
}
