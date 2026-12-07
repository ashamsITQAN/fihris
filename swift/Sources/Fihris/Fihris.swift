// فهرس — the logic of a mushaf index in Swift (iOS, iPadOS, macOS, watchOS; SwiftUI or UIKit): surahs, juz, hizb,
// quarters and pages, where a page falls, and what a typed name or number points to. The same as js/fihris.js,
// checked against the same vectors. Text is handled scalar by scalar, as the other implementations do, so that
// Swift's canonical equivalence never makes it answer differently.
//
//     let fx = try Fihris(json: Data(contentsOf: Bundle.main.url(forResource: "mushaf-hafs-madani-604", withExtension: "json")!))
//     fx.where(43)?.juz             // 3
//     fx.places("جزء ٣").first       // Place(kind: "juz", n: 3, page: 42, ayah: "2:253", …)
import Foundation

public let fihrisVersion = "1.0.0"
private let arDigits = Array("٠١٢٣٤٥٦٧٨٩".unicodeScalars), faDigits = Array("۰۱۲۳۴۵۶۷۸۹".unicodeScalars)
private let quarterNames = ["", "مطلع الحزب", "ربع الحزب", "نصف الحزب", "ثلاثة أرباع الحزب"]
private let numKinds: Set<String> = ["سوره", "السوره", "جز", "الجز", "جزء", "الجزء", "حزب", "الحزب", "ربع", "الربع", "صفحه", "الصفحه", "ص"]

private func scalars(_ s: String) -> [Unicode.Scalar] { Array(s.unicodeScalars) }
private func str(_ a: [Unicode.Scalar]) -> String { var s = String.UnicodeScalarView(); s.append(contentsOf: a); return String(s) }
private func same(_ a: String, _ b: String) -> Bool { a.unicodeScalars.elementsEqual(b.unicodeScalars) }
/// The whitespace of JavaScript's \s and trim()
private func isSpace(_ c: Unicode.Scalar) -> Bool {
    switch c.value {
    case 0x09...0x0D, 0x20, 0xA0, 0x1680, 0x2000...0x200A, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000, 0xFEFF: return true
    default: return false
    }
}
private func trim(_ a: [Unicode.Scalar]) -> [Unicode.Scalar] {
    var s = a[...]
    while let f = s.first, isSpace(f) { s = s.dropFirst() }
    while let l = s.last, isSpace(l) { s = s.dropLast() }
    return Array(s)
}
private func hasPrefix(_ a: [Unicode.Scalar], _ p: String) -> Bool { let b = scalars(p); return a.count >= b.count && Array(a[0..<b.count]) == b }
private func dropPrefix(_ s: String, _ p: String) -> String { let a = scalars(s); return hasPrefix(a, p) ? str(Array(a[scalars(p).count...])) : s }
private func contains(_ s: String, _ sub: String) -> Bool {
    let a = scalars(s), b = scalars(sub)
    if b.isEmpty { return true }
    if b.count > a.count { return false }
    for i in 0...(a.count - b.count) where Array(a[i..<(i + b.count)]) == b { return true }
    return false
}

/// Arabic-Indic digits for display: ar(12) → "١٢"
public func ar(_ v: Any) -> String { str(scalars("\(v)").map { $0.value >= 48 && $0.value <= 57 ? arDigits[Int($0.value - 48)] : $0 }) }

/// Western digits from any digits the reader typed: toLatin("٤٢") → "42"
public func toLatin(_ s: String) -> String {
    str(scalars(s).map { c in
        if let i = arDigits.firstIndex(of: c) { return Unicode.Scalar(UInt8(48 + i)) }
        if let i = faDigits.firstIndex(of: c) { return Unicode.Scalar(UInt8(48 + i)) }
        return c
    })
}

/// What readers commonly type differently: diacritics, hamza seats, alif forms, ta marbuta, alif maqsura.
public func fold(_ s: String) -> String {
    var out: [Unicode.Scalar] = []
    for c in s.unicodeScalars {
        switch c.value {
        case 0x0610...0x061A, 0x064B...0x065F, 0x0670, 0x06D6...0x06ED, 0x0640, 0x0621: continue   // marks, tatweel, hamza
        case 0x0623, 0x0625, 0x0622, 0x0671: out.append("ا")
        case 0x0624: out.append("و")
        case 0x0626, 0x0649: out.append("ي")
        case 0x0629: out.append("ه")
        default: out.append(c)
        }
    }
    return str(trim(out))
}

/// "٧ آيات"، "١١ آية": the count with the word as Arabic counts it (3–10 take the plural).
public func ayat(_ n: Int) -> String { "\(ar(n)) \((3...10).contains(n % 100) ? "آيات" : "آية")" }

private func key(_ k: String) -> (Int, Int) { let p = k.split(separator: ":"); return (Int(p[0]) ?? 0, Int(p[1]) ?? 0) }
private func cmp(_ a: String, _ b: String) -> Int { let x = key(a), y = key(b); return x.0 != y.0 ? x.0 - y.0 : x.1 - y.1 }

public struct Surah: Decodable { public let n: Int, name: String, ayahs: Int, place: String, page: Int, juz: Int }
/// A juz, a hizb or a quarter: where it begins and its opening words. For a quarter, `hizb` and `q` (1–4) are set.
public struct Division: Decodable {
    public let n: Int, ayah: String, page: Int, opening: String, juz: Int, hizb: Int, q: Int
    enum K: String, CodingKey { case n, ayah, page, opening, juz, hizb, q }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: K.self)
        n = try c.decode(Int.self, forKey: .n); ayah = try c.decode(String.self, forKey: .ayah); page = try c.decode(Int.self, forKey: .page)
        opening = try c.decodeIfPresent(String.self, forKey: .opening) ?? ""
        juz = try c.decodeIfPresent(Int.self, forKey: .juz) ?? 0; hizb = try c.decodeIfPresent(Int.self, forKey: .hizb) ?? 0; q = try c.decodeIfPresent(Int.self, forKey: .q) ?? 0
    }
}
public struct PageInfo: Decodable { public let page: Int, surahs: [Int], first: String, last: String, juz: Int, hizb: Int, q: Int }
public struct Where { public let page: Int, surahs: [Surah], first: String, last: String, juz: Int, hizb: Int, rub: Division, title: String, line: String }
/// What a typed text points to. `kind`: "page", "surah", "juz", "hizb" or "rub".
public struct Place { public let kind: String, n: Int, title: String, sub: String, page: Int, ayah: String }
public struct JuzGroup { public let juz: Division, surahs: [Surah], continuesSurah: Surah?, continuesAyah: Int }

private struct FileData: Decodable { let first: Int?, last: Int?, surahs: [Surah], juz: [Division], hizb: [Division], rub: [Division], pages: [PageInfo] }

public final class Fihris {
    public let surahs: [Surah], juzList: [Division], hizbList: [Division], rubList: [Division], pages: [PageInfo], first: Int, last: Int
    private let bySurah: [Int: Surah], byPage: [Int: PageInfo]

    /// From the data file (data/mushaf-hafs-madani-604.json).
    public init(json: Data) throws {
        let d = try JSONDecoder().decode(FileData.self, from: json)
        surahs = d.surahs; juzList = d.juz; hizbList = d.hizb; rubList = d.rub; pages = d.pages
        first = d.first ?? 1; last = d.last ?? d.pages.count
        bySurah = Dictionary(uniqueKeysWithValues: d.surahs.map { ($0.n, $0) })
        byPage = Dictionary(uniqueKeysWithValues: d.pages.map { ($0.page, $0) })
    }

    public func surah(_ n: Int) -> Surah? { bySurah[n] }
    public func juz(_ n: Int) -> Division { juzList[n - 1] }
    public func hizb(_ n: Int) -> Division { hizbList[n - 1] }
    public func rub(_ n: Int) -> Division { rubList[n - 1] }
    public func surahName(_ n: Int) -> String { bySurah[n].map { "سورة \($0.name)" } ?? "" }

    /// Where a page falls: its surahs, juz, hizb and quarter.
    public func `where`(_ page: Int) -> Where? {
        guard let p = byPage[page] else { return nil }
        let rub = rubList.last { $0.page <= p.page } ?? rubList[0]
        return Where(page: p.page, surahs: p.surahs.compactMap { bySurah[$0] }, first: p.first, last: p.last, juz: p.juz, hizb: p.hizb, rub: rub,
                     title: "الصفحة \(ar(p.page))", line: "\(p.surahs.map { surahName($0) }.joined(separator: "، ")) · الجزء \(ar(p.juz)) · الحزب \(ar(p.hizb))")
    }

    /// The surahs in the juz they begin in.
    public func surahsByJuz() -> [JuzGroup] {
        juzList.map { j in
            let (s, a) = key(j.ayah)
            return JuzGroup(juz: j, surahs: surahs.filter { $0.juz == j.n }, continuesSurah: a > 1 ? bySurah[s] : nil, continuesAyah: a > 1 ? a : 0)
        }
    }

    /// The four quarters of a hizb, the first being the hizb's own opening.
    public func quarters(_ hizb: Int) -> [Division] { rubList.filter { $0.hizb == hizb } }
    public func quarterName(_ r: Division) -> String { (1...4).contains(r.q) ? quarterNames[r.q] : "" }

    /// "سورة البقرة ﴿الم ذلك…﴾": a division by its surah and its first words.
    public func opening(_ d: Division, _ n: Int = 5) -> String {
        let s = key(d.ayah).0, ends = d.opening.unicodeScalars.reversed().starts(with: " …".unicodeScalars.reversed())
        var text = scalars(d.opening)
        if ends { text.removeLast(2) }
        let w = text.split(separator: " ", omittingEmptySubsequences: true).map { str(Array($0)) }   // by scalars, never by grapheme
        if w.isEmpty { return surahName(s) }
        let more = w.count > n || ends ? "…" : ""
        return "\(surahName(s)) ﴿\(w.prefix(n).joined(separator: " "))\(more)﴾"
    }

    /// What a typed text points to: a page, surah, juz, hizb or quarter by number, or a surah by name.
    public func places(_ text: String) -> [Place] {
        let q = fold(toLatin(text)), qs = scalars(q)
        var out: [Place] = []
        func sur(_ s: Surah) { out.append(Place(kind: "surah", n: s.n, title: "سورة \(s.name)", sub: "\(s.place) · \(ayat(s.ayahs)) · الصفحة \(ar(s.page))", page: s.page, ayah: "\(s.n):1")) }
        // a number of one to three digits at the end, before it nothing, or one of the kinds and any spaces
        var k = qs.count
        while k > 0, qs[k - 1].value >= 48, qs[k - 1].value <= 57 { k -= 1 }
        var head = Array(qs[0..<k])
        while let l = head.last, isSpace(l) { head.removeLast() }
        let digits = qs.count - k
        if digits >= 1 && digits <= 3 && (head.isEmpty || numKinds.contains(str(head))) {
            let n = Int(str(Array(qs[k...])))!
            var kind = dropPrefix(str(head), "ال")
            if kind.unicodeScalars.last == "ء" { kind = str(scalars(kind).dropLast()) }
            func isK(_ x: String) -> Bool { kind.isEmpty || same(kind, x) }
            if (isK("صفحه") || same(kind, "ص")) && n >= first && n <= last { out.append(Place(kind: "page", n: n, title: "الصفحة \(ar(n))", sub: self.where(n)!.line, page: n, ayah: byPage[n]!.first)) }
            if isK("سوره"), let s = bySurah[n] { sur(s) }
            for (t, kk, name) in [("hizb", "حزب", "الحزب "), ("juz", "جز", "الجزء ")] where isK(kk) {
                if let d = (t == "juz" ? juzList : hizbList).first(where: { $0.n == n }) {
                    out.append(Place(kind: t, n: n, title: name + ar(n), sub: "\(opening(d)) · الصفحة \(ar(d.page))", page: d.page, ayah: d.ayah))
                }
            }
            if same(kind, "ربع") && n >= 1 && n <= rubList.count {
                let r = rubList[n - 1]
                out.append(Place(kind: "rub", n: n, title: "الربع \(ar(n)): \(quarterName(r)) \(ar(r.hizb))", sub: "\(opening(r)) · الصفحة \(ar(r.page))", page: r.page, ayah: r.ayah))
            }
            return out
        }
        var name = q
        for p in ["سوره", "السوره"] {
            let a = scalars(name), b = scalars(p)
            if hasPrefix(a, p), a.count > b.count, isSpace(a[b.count]) {
                var i = b.count; while i < a.count && isSpace(a[i]) { i += 1 }
                name = str(Array(a[i...])); break
            }
        }
        func bare(_ t: String) -> String { dropPrefix(fold(t), "ال") }
        if name.utf16.count >= 2 {
            let nb = dropPrefix(name, "ال")
            for s in surahs.filter({ contains(fold($0.name), name) || (nb.unicodeScalars.count >= 2 && contains(bare($0.name), nb)) }).prefix(8) { sur(s) }
        } else if !name.isEmpty {
            for s in surahs where same(fold(s.name), name) { sur(s) }   // «ص»، «ق»: a surah of one letter, by its whole name
        }
        // a quarter (and so a hizb or juz) by its opening words, as huffaz know them: «سيقول السفهاء». From the start of the opening; spaces and alifs aside («يا أيها» is «ياأيها» in the text).
        let skip: Set<UInt32> = [0x20, 0x9, 0xA, 0xD, 0xA0, 0x627]
        func key(_ t: String) -> [Unicode.Scalar] { scalars(t).filter { !skip.contains($0.value) } }
        let qk = key(q)
        if qk.count >= 3 {
            for r in rubList.filter({ r in
                var op = scalars(r.opening); if hasPrefix(Array(op.suffix(2)), " …") { op.removeLast(2) }
                let k = key(fold(str(op))); return k.count >= qk.count && Array(k[0..<qk.count]) == qk
            }).prefix(8) {
                out.append(Place(kind: "rub", n: r.n, title: "\(r.q == 1 ? "الحزب" : quarterName(r)) \(ar(r.hizb)) · الجزء \(ar(r.juz))", sub: "\(opening(r)) · الصفحة \(ar(r.page))", page: r.page, ayah: r.ayah))
            }
        }
        return out
    }

    /// The page an ayah is on ("2:255" → 42).
    public func pageOf(_ key: String) -> Int { var pg = first; for p in pages where cmp(p.first, key) <= 0 { pg = p.page }; return pg }

    /// A page number from what the reader typed, or 0 when it is not a page of this mushaf.
    public func pageFrom(_ text: String) -> Int {
        let d = scalars(toLatin(text)).filter { $0.value >= 48 && $0.value <= 57 }
        if d.isEmpty || d.count > 9 { return 0 }
        let n = Int(str(d))!
        return n >= first && n <= last ? n : 0
    }
}
