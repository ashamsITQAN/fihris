/* فهرس للويب — the index as a ready panel: tabs for the surahs (in the juz they begin in), the ajza', the ahzab with
   their quarters, and the 240 quarters, each division named by its opening words; a box that takes a page number, and
   a search that understands a surah's name or a number of a page, surah, juz, hizb or quarter; and, if wanted, a slider
   to turn the pages. It draws, and tells the host where the reader chose to go: the host shows the page.

   FihrisWeb.mount(element, { data, page, onGo(page, ayahKey, item), tabs, pager, openingWords, labels })
   returns { setPage(n), setTab(id), focusSearch(), destroy() }.  Needs js/fihris.js loaded first (or passed as `Fihris`). */
(function (root, factory) {
  if (typeof module === "object" && module.exports) module.exports = factory(require("./fihris.js"));
  else root.FihrisWeb = factory(root.Fihris);
})(typeof self !== "undefined" ? self : this, function (Fihris) {
  "use strict";
  const CSS = `
.fh{--fh-ink:#1f2a24;--fh-muted:#66706a;--fh-line:#dfe3df;--fh-panel:#fff;--fh-paper:#f6f7f4;--fh-accent:#0f6b4f;--fh-font:inherit;--fh-quran:inherit;
  direction:rtl;font-family:var(--fh-font);color:var(--fh-ink);background:var(--fh-panel);display:flex;flex-direction:column;min-height:0;height:100%;box-sizing:border-box}
.fh *{box-sizing:border-box}
.fh button,.fh input{font:inherit;color:inherit}
.fh-top{display:flex;flex-wrap:wrap;gap:8px;align-items:center;padding:10px 12px 8px}
.fh-search{flex:1 1 220px;min-width:0;padding:8px 12px;border:1px solid var(--fh-line);border-radius:10px;background:var(--fh-panel);font-size:16px}
.fh-jump{display:flex;align-items:center;gap:6px;flex:none}
.fh-jump label{color:var(--fh-muted);font-size:14px}
.fh-jump input{width:4.2em;padding:7px 8px;border:1px solid var(--fh-line);border-radius:10px;text-align:center;font-size:16px;background:var(--fh-panel)}
.fh-btn{border:1px solid var(--fh-accent);background:var(--fh-accent);color:#fff !important;border-radius:10px;padding:7px 14px;cursor:pointer}
.fh-tabs{display:flex;gap:2px;overflow-x:auto;border-bottom:1px solid var(--fh-line);padding:0 10px;scrollbar-width:thin}
.fh-tabs button{background:none;border:0;border-bottom:3px solid transparent;padding:9px 12px;cursor:pointer;color:var(--fh-muted);white-space:nowrap}
.fh-tabs button[aria-selected="true"]{color:var(--fh-ink);border-bottom-color:var(--fh-accent);font-weight:700}
.fh-list{list-style:none;margin:0;padding:6px 10px 14px;overflow:auto;flex:1;min-height:0}
.fh-list ol,.fh-list ul{list-style:none;margin:0;padding:0}
.fh-row{display:grid;grid-template-columns:2.6em minmax(0,1fr) auto;align-items:center;gap:10px;width:100%;text-align:start;background:none;border:0;border-bottom:1px solid var(--fh-line);padding:9px 4px;cursor:pointer}
.fh-row:hover,.fh-row:focus-visible{background:var(--fh-paper)}
.fh-n{justify-self:center;min-width:2.1em;height:2.1em;border:1px solid var(--fh-line);border-radius:999px;display:grid;place-items:center;font-size:14px}
.fh-t{min-width:0}.fh-t b{font-weight:600}
.fh-t small{display:block;color:var(--fh-muted);font-size:13px;margin-top:2px;font-family:var(--fh-quran);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.fh-pg{color:var(--fh-muted);font-size:13px;white-space:nowrap}
.fh-here{background:color-mix(in srgb,var(--fh-accent) 9%,transparent)}
.fh-here .fh-n{border:2px solid var(--fh-accent);font-weight:700}
.fh-pill{display:inline-block;border:1px solid var(--fh-line);border-radius:999px;padding:0 8px;margin-inline-start:6px;font-size:12px;color:var(--fh-muted)}
.fh-pill.fh-now{border-color:var(--fh-accent);color:var(--fh-accent);font-weight:700}
.fh-jh{display:flex;justify-content:space-between;align-items:baseline;width:100%;background:var(--fh-paper);border:0;border-radius:8px;padding:8px 10px;margin-top:10px;cursor:pointer;font-weight:700;text-align:start}
.fh-jh small{color:var(--fh-muted);font-weight:400}
.fh-cont{display:block;width:100%;text-align:start;background:none;border:0;color:var(--fh-muted);font-size:13px;padding:6px 10px;cursor:pointer}
.fh-qs .fh-row{grid-template-columns:2.6em minmax(0,1fr) auto;padding-inline-start:18px;border-bottom-style:dashed}
.fh-pie{width:20px;height:20px;justify-self:center;color:var(--fh-accent)}
.fh-empty{color:var(--fh-muted);padding:18px 6px}
.fh-pager{display:flex;align-items:center;gap:8px;padding:8px 12px;border-top:1px solid var(--fh-line)}
.fh-pager input{flex:1;accent-color:var(--fh-accent);direction:rtl}
.fh-pager button{background:var(--fh-paper);border:1px solid var(--fh-line);border-radius:10px;padding:5px 12px;cursor:pointer}
.fh-pager output{min-width:5.5em;text-align:center;font-size:14px}
@media (prefers-color-scheme:dark){.fh.fh-auto{--fh-ink:#e8ece9;--fh-muted:#a3aca6;--fh-line:#36403b;--fh-panel:#1a201d;--fh-paper:#232b27;--fh-accent:#3fb38a}}
`;
  const TABS = { surah: "السور", juz: "الأجزاء", hizb: "الأحزاب", rub: "الأرباع" };
  let styled = false;
  const el = (tag, cls, text) => { const e = document.createElement(tag); if (cls) e.className = cls; if (text != null) e.textContent = text; return e; };
  // a circle with a quarter, half or three quarters filled: where in its hizb a quarter falls (a shape, not a colour)
  function pie(q) {
    const d = ["", "", "M8 8 L8 2 A6 6 0 0 1 14 8 Z", "M8 8 L8 2 A6 6 0 0 1 8 14 Z", "M8 8 L8 2 A6 6 0 1 1 2 8 Z"][q] || "";
    const s = document.createElementNS("http://www.w3.org/2000/svg", "svg");
    s.setAttribute("viewBox", "0 0 16 16"); s.setAttribute("class", "fh-pie"); s.setAttribute("aria-hidden", "true");
    s.innerHTML = `<circle cx="8" cy="8" r="6" fill="none" stroke="currentColor" stroke-width="1.4"/>${d ? `<path d="${d}" fill="currentColor"/>` : `<circle cx="8" cy="8" r="2" fill="currentColor"/>`}`;
    return s;
  }

  function mount(host, opt) {
    const F = (opt.Fihris || Fihris), fx = F.create(opt.data), ar = F.ar;
    const tabs = (opt.tabs || ["surah", "juz", "hizb", "rub"]).filter((t) => TABS[t]);
    const words = opt.openingWords || 5, go = opt.onGo || (() => {});
    let page = fx.pageFrom(opt.page || fx.first) || fx.first, tab = opt.tab && tabs.includes(opt.tab) ? opt.tab : tabs[0], q = "";
    if (!styled && opt.css !== false) { const st = el("style"); st.textContent = CSS; document.head.append(st); styled = true; }
    const id = "fh" + Math.random().toString(36).slice(2, 7);
    const root = el("div", "fh" + (opt.theme === "auto" ? " fh-auto" : ""));
    root.setAttribute("role", "region"); root.setAttribute("aria-label", opt.label || "فهرس المصحف");
    const top = el("div", "fh-top"), search = el("input", "fh-search");
    search.type = "search"; search.placeholder = opt.placeholder || "اسم سورة، أو رقم صفحة أو سورة أو جزء أو حزب"; search.setAttribute("aria-label", "ابحث في الفهرس"); search.autocomplete = "off";
    const form = el("form", "fh-jump"), lab = el("label", "", "صفحة"), num = el("input"), submit = el("button", "fh-btn", "انتقال");
    num.id = id + "-num"; lab.htmlFor = num.id; num.type = "text"; num.inputMode = "numeric"; num.autocomplete = "off"; num.dir = "ltr"; num.setAttribute("aria-label", `رقم الصفحة من ${ar(fx.first)} إلى ${ar(fx.last)}`); submit.type = "submit";
    form.append(lab, num, submit); top.append(search, form);
    const bar = el("div", "fh-tabs"); bar.setAttribute("role", "tablist");
    const list = el("ol", "fh-list"); list.id = id + "-list"; list.setAttribute("aria-live", "polite");
    root.append(top, bar, list);
    let pager = null;
    if (opt.pager) {
      pager = { box: el("div", "fh-pager"), prev: el("button", "", "السابقة"), next: el("button", "", "التالية"), range: el("input"), out: el("output") };
      Object.assign(pager.range, { type: "range", min: fx.first, max: fx.last, step: 1 }); pager.range.setAttribute("aria-label", "تقليب الصفحات");
      pager.prev.type = pager.next.type = "button";
      pager.box.append(pager.prev, pager.range, pager.out, pager.next); root.append(pager.box);
      pager.prev.addEventListener("click", () => choose(Math.max(fx.first, page - 1)));
      pager.next.addEventListener("click", () => choose(Math.min(fx.last, page + 1)));
      pager.range.addEventListener("input", () => { pager.out.textContent = "ص " + ar(pager.range.value); });
      pager.range.addEventListener("change", () => choose(+pager.range.value));
    }
    host.replaceChildren(root);

    const choose = (pg, ayah, item) => { page = pg; go(pg, ayah || null, item || { kind: "page", n: pg }); paint(); };
    function row(n, title, sub, pg, here, fn, icon) {
      const li = el("li"), b = el("button", "fh-row" + (here ? " fh-here" : "")), t = el("span", "fh-t"), tt = el("b", "", title);
      b.type = "button"; t.append(tt); if (sub) t.append(el("small", "", sub));
      b.append(icon || el("span", "fh-n", ar(n)), t, el("span", "fh-pg", "ص " + ar(pg)));
      if (here) { const now = el("span", "fh-pill fh-now", "أنت هنا"); tt.after(now); b.setAttribute("aria-current", "location"); }
      b.addEventListener("click", fn); li.append(b); return li;
    }
    function rows() {
      const w = fx.where(page);
      if (q.trim()) {
        const found = fx.places(q);
        if (!found.length) return [el("li", "fh-empty", "لا يوافق هذا شيئًا في الفهرس. اكتب اسم سورة، أو رقمًا، أو «جزء ٣»، «حزب ٥»، «ربع ١٧»، «ص ١٠٠»، أو أول كلمات ربع مثل «سيقول السفهاء».")];
        return found.map((x) => row(x.n, x.title, x.sub, x.page, false, () => { search.value = ""; q = ""; choose(x.page, x.ayah, x); }));
      }
      if (tab === "surah") return fx.surahsByJuz().map(({ juz, surahs, continues }) => {
        const li = el("li"), h = el("button", "fh-jh"), ol = el("ol");
        h.type = "button"; h.append(el("span", "", "الجزء " + ar(juz.n)), el("small", "", "من ص " + ar(juz.page)));
        h.addEventListener("click", () => choose(juz.page, juz.ayah, { kind: "juz", n: juz.n })); li.append(h);
        if (continues) { const c = el("button", "fh-cont", `يبدأ في أثناء سورة ${continues.surah.name} من الآية ${ar(continues.ayah)}`); c.type = "button"; c.addEventListener("click", () => choose(juz.page, juz.ayah, { kind: "juz", n: juz.n })); li.append(c); }
        surahs.forEach((s) => ol.append(row(s.n, "سورة " + s.name, `${s.place} · ${fx.ayat(s.ayahs)}`, s.page, w.surahs.some((x) => x.n === s.n), () => choose(s.page, s.n + ":1", { kind: "surah", n: s.n }))));
        if (ol.children.length) li.append(ol); return li;
      });
      if (tab === "juz") return fx.data.juz.map((d) => row(d.n, "الجزء " + ar(d.n), fx.opening(d, words), d.page, w.juz === d.n, () => choose(d.page, d.ayah, { kind: "juz", n: d.n })));
      if (tab === "hizb") return fx.data.hizb.map((d) => {
        const li = row(d.n, "الحزب " + ar(d.n), fx.opening(d, words), d.page, w.hizb === d.n, () => choose(d.page, d.ayah, { kind: "hizb", n: d.n })), ul = el("ul", "fh-qs");
        fx.quarters(d.n).filter((r) => r.q > 1).forEach((r) => ul.append(row(r.n, fx.quarterName(r), fx.opening(r, words), r.page, w.rub.n === r.n, () => choose(r.page, r.ayah, { kind: "rub", n: r.n }), pie(r.q))));
        li.append(ul); return li;
      });
      return fx.data.rub.map((r) => row(r.n, `${r.q === 1 ? "الحزب" : fx.quarterName(r)} ${ar(r.hizb)} · الجزء ${ar(r.juz)}`, fx.opening(r, words), r.page, w.rub.n === r.n, () => choose(r.page, r.ayah, { kind: "rub", n: r.n }), pie(r.q)));
    }
    function paint() {
      bar.hidden = !!q.trim();
      bar.replaceChildren(...tabs.map((t) => { const b = el("button", "", TABS[t]); b.type = "button"; b.setAttribute("role", "tab"); b.setAttribute("aria-selected", t === tab); b.setAttribute("aria-controls", list.id); b.addEventListener("click", () => { tab = t; paint(); }); return b; }));
      list.replaceChildren(...rows());
      if (document.activeElement !== num) num.value = ar(page);
      if (pager) { pager.range.value = page; pager.out.textContent = "ص " + ar(page); pager.prev.disabled = page <= fx.first; pager.next.disabled = page >= fx.last; }
      const on = list.querySelector(".fh-here");
      if (on && !q.trim()) on.scrollIntoView({ block: "center" }); else list.scrollTop = 0;
    }
    form.addEventListener("submit", (e) => { e.preventDefault(); const n = fx.pageFrom(num.value); if (n) choose(n, null, { kind: "page", n }); else { num.select(); num.setAttribute("aria-invalid", "true"); } });
    num.addEventListener("input", () => num.removeAttribute("aria-invalid"));
    search.addEventListener("input", () => { q = search.value; paint(); });
    search.addEventListener("keydown", (e) => { if (e.key === "Enter") { const f = list.querySelector(".fh-row"); if (f && q.trim()) f.click(); } });
    paint();
    return {
      setPage(n) { const p = fx.pageFrom(n); if (p && p !== page) { page = p; paint(); } },
      setTab(t) { if (tabs.includes(t)) { tab = t; paint(); } },
      focusSearch() { search.focus(); },
      get page() { return page; },
      fihris: fx,
      destroy() { host.replaceChildren(); },
    };
  }
  return { mount, version: "1.0.0" };
});
