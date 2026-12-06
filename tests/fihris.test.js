// node tests/fihris.test.js — the index's logic against the data file. Exits non-zero on the first failure.
const assert = require("assert");
const Fihris = require("../js/fihris.js");
const fx = Fihris.create(require("../data/mushaf-hafs-madani-604.json"));
const t = (name, fn) => { try { fn(); console.log("ok  ", name); } catch (e) { console.error("FAIL", name, "\n", e.message); process.exit(1); } };

t("the data: 114 surahs, 30 ajza', 60 ahzab, 240 quarters, 604 pages", () => {
  assert.deepStrictEqual([fx.data.surahs.length, fx.data.juz.length, fx.data.hizb.length, fx.data.rub.length, fx.data.pages.length], [114, 30, 60, 240, 604]);
});
t("every division has its opening words and a page inside the mushaf", () => {
  for (const d of [...fx.data.juz, ...fx.data.hizb, ...fx.data.rub]) { assert.ok(d.opening && d.opening.length > 3, JSON.stringify(d)); assert.ok(d.page >= 1 && d.page <= 604); }
});
t("each hizb has four quarters, the first at the hizb's own start", () => {
  for (const h of fx.data.hizb) { const q = fx.quarters(h.n); assert.strictEqual(q.length, 4, "hizb " + h.n); assert.strictEqual(q[0].ayah, h.ayah); assert.deepStrictEqual(q.map((r) => r.q), [1, 2, 3, 4]); }
});
t("where page 43 falls", () => {
  const w = fx.where(43);
  assert.deepStrictEqual([w.juz, w.hizb, w.rub.n, w.surahs[0].name], [3, 5, 17, "البقرة"]);
});
t("a bare number: the page first, then the surah and the hizb (and the juz when it can be)", () => {
  assert.deepStrictEqual(fx.places("٤٢").map((x) => x.kind), ["page", "surah", "hizb"]);
  assert.deepStrictEqual(fx.places("3").map((x) => x.kind), ["page", "surah", "hizb", "juz"]);
});
t("a number with its kind", () => {
  assert.deepStrictEqual(fx.places("جزء ٣").map((x) => [x.kind, x.page]), [["juz", 42]]);
  assert.deepStrictEqual(fx.places("الجزء 30").map((x) => [x.kind, x.page]), [["juz", 582]]);
  assert.deepStrictEqual(fx.places("حزب ٥").map((x) => [x.kind, x.page]), [["hizb", 42]]);
  assert.deepStrictEqual(fx.places("ربع ١٧").map((x) => [x.kind, x.page]), [["rub", 42]]);
  assert.deepStrictEqual(fx.places("ص ١٠٠").map((x) => [x.kind, x.page]), [["page", 100]]);
  assert.deepStrictEqual(fx.places("سورة 18").map((x) => [x.kind, x.page]), [["surah", 293]]);
});
t("a surah by name, as people type it", () => {
  for (const q of ["البقرة", "البقره", "بقرة", "سورة البقرة"]) assert.strictEqual(fx.places(q)[0].n, 2, q);
  assert.strictEqual(fx.places("الاسراء")[0].n, 17);
  assert.deepStrictEqual(fx.places("999"), []);
});
t("a page number typed in any digits", () => {
  assert.deepStrictEqual([fx.pageFrom("٦٠٤"), fx.pageFrom("۱۲"), fx.pageFrom("605"), fx.pageFrom("")], [604, 12, 0, 0]);
});
t("the page of an ayah", () => {
  assert.deepStrictEqual([fx.pageOf("1:1"), fx.pageOf("2:255"), fx.pageOf("114:6")], [1, 42, 604]);
});
t("counting ayat in Arabic", () => {
  assert.deepStrictEqual([Fihris.ayat(7), Fihris.ayat(11), Fihris.ayat(110), Fihris.ayat(103)], ["٧ آيات", "١١ آية", "١١٠ آيات", "١٠٣ آيات"]);
});
console.log("all passed");
