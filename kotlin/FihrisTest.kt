// Runs the shared vectors against this implementation.
//   kotlinc Fihris.kt FihrisTest.kt -include-runtime -d fihris-test.jar && java -jar fihris-test.jar ..
import fihris.*
import java.io.File
import kotlin.system.exitProcess

fun main(args: Array<String>) {
    val root = args.getOrElse(0) { ".." }
    val fx = Fihris.fromJson(File("$root/data/mushaf-hafs-madani-604.json").readText(Charsets.UTF_8))
    fun e(s: String) = if (s == "<empty>") "" else s
    fun E(s: String) = if (s.isEmpty()) "<empty>" else s
    fun place(x: Place) = listOf(x.kind, x.n, x.page, x.ayah, x.title, x.sub).joinToString(" | ")
    var fails = 0; var checks = 0
    for (line in File("$root/tests/vectors.txt").readText(Charsets.UTF_8).split("\n")) {
        if (line.isEmpty() || line.startsWith("#")) continue
        val p = line.split("\t"); val want = p.last()
        val got = when (p[0]) {
            "AR" -> ar(p[1].toInt())
            "AYAT" -> ayat(p[1].toInt())
            "FOLD" -> E(fold(e(p[1])))
            "TOLATIN" -> E(toLatin(e(p[1])))
            "WHERE" -> fx.where(p[1].toInt())!!.let { w -> listOf(w.juz, w.hizb, w.rub.n, w.surahs.joinToString(",") { it.n.toString() }, w.first, w.last, w.title, w.line).joinToString(" | ") }
            "PAGEOF" -> fx.pageOf(p[1]).toString()
            "PAGEFROM" -> fx.pageFrom(e(p[1])).toString()
            "BYJUZ" -> fx.surahsByJuz()[p[1].toInt() - 1].let { g -> g.surahs.joinToString(",") { it.n.toString() } + " | " + (g.continuesSurah?.let { "${it.n}:${g.continuesAyah}" } ?: "-") }
            "QUARTERS" -> fx.quarters(p[1].toInt()).joinToString(",") { "${it.n}:${it.q}:${it.page}:${it.ayah}" }
            "QNAME" -> fx.quarterName(fx.rub(p[1].toInt()))
            "OPENING" -> { val n = p[2].toInt(); fx.opening(when (p[1]) { "juz" -> fx.juz(n); "hizb" -> fx.hizb(n); else -> fx.rub(n) }, p[3].toInt()) }
            "PLACES" -> fx.places(p[1]).joinToString(" || ") { place(it) }.ifEmpty { "-" }
            else -> { System.err.println("unknown check ${p[0]}"); exitProcess(2) }
        }
        checks++
        if (got != want) { fails++; if (fails <= 20) System.err.println("FAIL $line\n  got  $got") }
    }
    println("kotlin: $checks checks, $fails failed")
    if (fails > 0 || checks == 0) exitProcess(1)
}
