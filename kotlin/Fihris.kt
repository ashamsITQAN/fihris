// فهرس — the logic of a mushaf index in Kotlin (Android, Compose or views; Kotlin Multiplatform; any JVM): surahs, juz,
// hizb, quarters and pages, where a page falls, and what a typed name or number points to. The same as js/fihris.js,
// checked against the same vectors. No dependency: it reads the data file with its own small JSON reader.
//
//     val fx = Fihris.fromJson(assets.open("mushaf-hafs-madani-604.json").bufferedReader().readText())
//     fx.where(43)?.juz              // 3
//     fx.places("جزء ٣").first()      // Place(kind="juz", n=3, page=42, ayah="2:253", …)
package fihris

const val FIHRIS_VERSION = "1.0.0"
private const val AR = "٠١٢٣٤٥٦٧٨٩"
private const val FA = "۰۱۲۳۴۵۶۷۸۹"
private val MARKS = Regex("[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]")
private val NUM = Regex("^(سوره|السوره|جز|الجز|جزء|الجزء|حزب|الحزب|ربع|الربع|صفحه|الصفحه|ص)?\\s*([0-9]{1,3})$")
private val QUARTER = listOf("", "مطلع الحزب", "ربع الحزب", "نصف الحزب", "ثلاثة أرباع الحزب")

/** Arabic-Indic digits for display: ar(12) → "١٢" */
fun ar(v: Any): String = v.toString().map { if (it in '0'..'9') AR[it - '0'] else it }.joinToString("")

/** Western digits from any digits the reader typed: toLatin("٤٢") → "42" */
fun toLatin(s: String): String = s.map { c ->
    val a = AR.indexOf(c); val f = FA.indexOf(c)
    if (a >= 0) ('0' + a) else if (f >= 0) ('0' + f) else c
}.joinToString("")

/** What readers commonly type differently: diacritics, hamza seats, alif forms, ta marbuta, alif maqsura. */
fun fold(s: String): String = MARKS.replace(s, "")
    .replace(Regex("[أإآٱ]"), "ا").replace("ؤ", "و").replace("ئ", "ي").replace("ء", "").replace("ى", "ي").replace("ة", "ه")
    .trim()

/** "٧ آيات"، "١١ آية": the count with the word as Arabic counts it (3–10 take the plural). */
fun ayat(n: Int): String = "${ar(n)} ${if (n % 100 in 3..10) "آيات" else "آية"}"

private fun key(k: String): Pair<Int, Int> = k.split(":").let { it[0].toInt() to it[1].toInt() }
private fun cmp(a: String, b: String): Int { val x = key(a); val y = key(b); return if (x.first != y.first) x.first - y.first else x.second - y.second }

data class Surah(val n: Int, val name: String, val ayahs: Int, val place: String, val page: Int, val juz: Int)
/** A juz, a hizb or a quarter: where it begins and its opening words. For a quarter, [hizb] and [q] (1–4) are set. */
data class Division(val n: Int, val ayah: String, val page: Int, val opening: String, val juz: Int = 0, val hizb: Int = 0, val q: Int = 0)
data class PageInfo(val page: Int, val surahs: List<Int>, val first: String, val last: String, val juz: Int, val hizb: Int, val q: Int)
data class Where(val page: Int, val surahs: List<Surah>, val first: String, val last: String, val juz: Int, val hizb: Int, val rub: Division, val title: String, val line: String)
/** What a typed text points to. [kind]: "page", "surah", "juz", "hizb" or "rub". */
data class Place(val kind: String, val n: Int, val title: String, val sub: String, val page: Int, val ayah: String)
data class JuzGroup(val juz: Division, val surahs: List<Surah>, val continuesSurah: Surah?, val continuesAyah: Int)

class Fihris(val surahs: List<Surah>, val juzList: List<Division>, val hizbList: List<Division>, val rubList: List<Division>,
             val pages: List<PageInfo>, val first: Int, val last: Int) {
    private val bySurah = surahs.associateBy { it.n }
    private val byPage = pages.associateBy { it.page }

    companion object {
        /** From the data file's text (data/mushaf-hafs-madani-604.json). */
        @Suppress("UNCHECKED_CAST")
        fun fromJson(text: String): Fihris {
            val d = Json(text).value() as? Map<String, Any?> ?: error("Fihris: the data file is not an object")
            if (d["surahs"] == null || d["pages"] == null) error("Fihris: the data file is missing or incomplete")
            fun i(m: Map<String, Any?>, k: String) = (m[k] as? Number)?.toInt() ?: 0
            fun s(m: Map<String, Any?>, k: String) = m[k] as? String ?: ""
            fun list(k: String) = (d[k] as List<Any?>).map { it as Map<String, Any?> }
            fun div(m: Map<String, Any?>) = Division(i(m, "n"), s(m, "ayah"), i(m, "page"), s(m, "opening"), i(m, "juz"), i(m, "hizb"), i(m, "q"))
            val pages = list("pages").map { m -> PageInfo(i(m, "page"), (m["surahs"] as List<Any?>).map { (it as Number).toInt() }, s(m, "first"), s(m, "last"), i(m, "juz"), i(m, "hizb"), i(m, "q")) }
            return Fihris(list("surahs").map { m -> Surah(i(m, "n"), s(m, "name"), i(m, "ayahs"), s(m, "place"), i(m, "page"), i(m, "juz")) },
                list("juz").map(::div), list("hizb").map(::div), list("rub").map(::div), pages,
                (d["first"] as? Number)?.toInt() ?: 1, (d["last"] as? Number)?.toInt() ?: pages.size)
        }
    }

    fun surah(n: Int): Surah? = bySurah[n]
    fun juz(n: Int): Division = juzList[n - 1]
    fun hizb(n: Int): Division = hizbList[n - 1]
    fun rub(n: Int): Division = rubList[n - 1]
    fun surahName(n: Int): String = bySurah[n]?.let { "سورة ${it.name}" } ?: ""

    /** Where a page falls: its surahs, juz, hizb and quarter. */
    fun where(page: Int): Where? {
        val p = byPage[page] ?: return null
        val rub = rubList.lastOrNull { it.page <= p.page } ?: rubList.first()
        return Where(p.page, p.surahs.map { bySurah.getValue(it) }, p.first, p.last, p.juz, p.hizb, rub,
            "الصفحة ${ar(p.page)}", "${p.surahs.joinToString("، ") { surahName(it) }} · الجزء ${ar(p.juz)} · الحزب ${ar(p.hizb)}")
    }

    /** The surahs in the juz they begin in. */
    fun surahsByJuz(): List<JuzGroup> = juzList.map { j ->
        val (s, a) = key(j.ayah)
        JuzGroup(j, surahs.filter { it.juz == j.n }, if (a > 1) bySurah[s] else null, if (a > 1) a else 0)
    }

    /** The four quarters of a hizb, the first being the hizb's own opening. */
    fun quarters(hizb: Int): List<Division> = rubList.filter { it.hizb == hizb }
    fun quarterName(r: Division): String = if (r.q in 1..4) QUARTER[r.q] else ""

    /** "سورة البقرة ﴿الم ذلك…﴾": a division by its surah and its first words. */
    fun opening(d: Division, n: Int = 5): String {
        val s = key(d.ayah).first
        val w = d.opening.removeSuffix(" …").split(" ").filter { it.isNotEmpty() }
        if (w.isEmpty()) return surahName(s)
        val more = if (w.size > n || d.opening.endsWith(" …")) "…" else ""
        return "${surahName(s)} ﴿${w.take(n).joinToString(" ")}$more﴾"
    }

    /** What a typed text points to: a page, surah, juz, hizb or quarter by number, or a surah by name. */
    fun places(text: String): List<Place> {
        val q = fold(toLatin(text)); val out = mutableListOf<Place>()
        fun sur(s: Surah) = out.add(Place("surah", s.n, "سورة ${s.name}", "${s.place} · ${ayat(s.ayahs)} · الصفحة ${ar(s.page)}", s.page, "${s.n}:1"))
        val m = NUM.find(q)
        if (m != null) {
            val n = m.groupValues[2].toInt()
            val kind = m.groupValues[1].removePrefix("ال").removeSuffix("ء")
            fun isK(k: String) = kind.isEmpty() || kind == k
            if ((isK("صفحه") || kind == "ص") && n in first..last) out.add(Place("page", n, "الصفحة ${ar(n)}", where(n)!!.line, n, byPage.getValue(n).first))
            if (isK("سوره")) bySurah[n]?.let { sur(it) }
            for ((t, k, name) in listOf(Triple("hizb", "حزب", "الحزب "), Triple("juz", "جز", "الجزء "))) {
                if (!isK(k)) continue
                (if (t == "juz") juzList else hizbList).firstOrNull { it.n == n }?.let { d ->
                    out.add(Place(t, n, name + ar(n), "${opening(d)} · الصفحة ${ar(d.page)}", d.page, d.ayah))
                }
            }
            if (kind == "ربع" && n in 1..rubList.size) {
                val r = rubList[n - 1]
                out.add(Place("rub", n, "الربع ${ar(n)}: ${quarterName(r)} ${ar(r.hizb)}", "${opening(r)} · الصفحة ${ar(r.page)}", r.page, r.ayah))
            }
            return out
        }
        val name = q.replaceFirst(Regex("^(سوره|السوره)\\s+"), "")
        fun bare(t: String) = fold(t).removePrefix("ال")
        if (name.length >= 2) {
            val nb = name.removePrefix("ال")
            surahs.filter { fold(it.name).contains(name) || (nb.length >= 2 && bare(it.name).contains(nb)) }.take(8).forEach { sur(it) }
        } else if (name.isNotEmpty()) surahs.filter { fold(it.name) == name }.forEach { sur(it) }   // «ص»، «ق»: a surah of one letter
        // a quarter (and so a hizb or juz) by its opening words, as huffaz know them: «سيقول السفهاء». From the start of the opening; spaces and alifs aside («يا أيها» is «ياأيها» in the text).
        fun key(t: String) = t.filterNot { it in " \t\n\r\u00A0ا" }
        val qk = key(q)
        if (qk.length >= 3) rubList.filter { key(fold(it.opening.removeSuffix(" …"))).startsWith(qk) }.take(8).forEach { r ->
            out.add(Place("rub", r.n, "${if (r.q == 1) "الحزب" else quarterName(r)} ${ar(r.hizb)} · الجزء ${ar(r.juz)}", "${opening(r)} · الصفحة ${ar(r.page)}", r.page, r.ayah))
        }
        return out
    }

    /** The page an ayah is on ("2:255" → 42). */
    fun pageOf(key: String): Int { var pg = first; for (p in pages) if (cmp(p.first, key) <= 0) pg = p.page; return pg }

    /** A page number from what the reader typed, or 0 when it is not a page of this mushaf. */
    fun pageFrom(text: String): Int {
        val d = toLatin(text).filter { it in '0'..'9' }
        if (d.isEmpty() || d.length > 9) return 0
        val n = d.toInt()
        return if (n in first..last) n else 0
    }
}

/** A small JSON reader: objects become Map, arrays List, numbers Double or Long, so the library needs nothing else. */
private class Json(private val s: String) {
    private var i = 0
    fun value(): Any? {
        ws()
        return when (s[i]) {
            '{' -> obj(); '[' -> arr(); '"' -> str()
            't' -> { i += 4; true }; 'f' -> { i += 5; false }; 'n' -> { i += 4; null }
            else -> num()
        }
    }
    private fun ws() { while (i < s.length && s[i].isWhitespace()) i++ }
    private fun obj(): Map<String, Any?> {
        val m = LinkedHashMap<String, Any?>(); i++; ws()
        if (s[i] == '}') { i++; return m }
        while (true) { ws(); val k = str(); ws(); i++; m[k] = value(); ws(); if (s[i++] == '}') return m }
    }
    private fun arr(): List<Any?> {
        val l = ArrayList<Any?>(); i++; ws()
        if (s[i] == ']') { i++; return l }
        while (true) { l.add(value()); ws(); if (s[i++] == ']') return l }
    }
    private fun str(): String {
        val b = StringBuilder(); i++
        while (true) {
            val c = s[i++]
            when (c) {
                '"' -> return b.toString()
                '\\' -> when (val e = s[i++]) {
                    'n' -> b.append('\n'); 't' -> b.append('\t'); 'r' -> b.append('\r'); 'b' -> b.append('\b'); 'f' -> b.append('\u000C')
                    'u' -> { b.append(s.substring(i, i + 4).toInt(16).toChar()); i += 4 }
                    else -> b.append(e)
                }
                else -> b.append(c)
            }
        }
    }
    private fun num(): Number {
        val st = i
        while (i < s.length && (s[i].isDigit() || s[i] in "+-.eE")) i++
        val t = s.substring(st, i)
        return if (t.any { it in ".eE" }) t.toDouble() else t.toLong()
    }
}
