// Runs the shared vectors against this implementation:  swift run FihrisVectors ..
import Foundation
import Fihris

let root = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".."
let fx = try Fihris(json: Data(contentsOf: URL(fileURLWithPath: root + "/data/mushaf-hafs-madani-604.json")))
func e(_ s: String) -> String { s == "<empty>" ? "" : s }
func E(_ s: String) -> String { s.isEmpty ? "<empty>" : s }
func place(_ x: Place) -> String { [x.kind, "\(x.n)", "\(x.page)", x.ayah, x.title, x.sub].joined(separator: " | ") }
var fails = 0, checks = 0
let text = try String(contentsOf: URL(fileURLWithPath: root + "/tests/vectors.txt"), encoding: .utf8)
for line in text.components(separatedBy: "\n") {
    if line.isEmpty || line.hasPrefix("#") { continue }
    let p = line.components(separatedBy: "\t"), want = p.last!
    var got = ""
    switch p[0] {
    case "AR": got = ar(Int(p[1])!)
    case "AYAT": got = ayat(Int(p[1])!)
    case "FOLD": got = E(fold(e(p[1])))
    case "TOLATIN": got = E(toLatin(e(p[1])))
    case "WHERE":
        let w = fx.where(Int(p[1])!)!
        got = ["\(w.juz)", "\(w.hizb)", "\(w.rub.n)", w.surahs.map { "\($0.n)" }.joined(separator: ","), w.first, w.last, w.title, w.line].joined(separator: " | ")
    case "PAGEOF": got = "\(fx.pageOf(p[1]))"
    case "PAGEFROM": got = "\(fx.pageFrom(e(p[1])))"
    case "BYJUZ":
        let g = fx.surahsByJuz()[Int(p[1])! - 1]
        got = g.surahs.map { "\($0.n)" }.joined(separator: ",") + " | " + (g.continuesSurah.map { "\($0.n):\(g.continuesAyah)" } ?? "-")
    case "QUARTERS": got = fx.quarters(Int(p[1])!).map { "\($0.n):\($0.q):\($0.page):\($0.ayah)" }.joined(separator: ",")
    case "QNAME": got = fx.quarterName(fx.rub(Int(p[1])!))
    case "OPENING":
        let n = Int(p[2])!
        got = fx.opening(p[1] == "juz" ? fx.juz(n) : p[1] == "hizb" ? fx.hizb(n) : fx.rub(n), Int(p[3])!)
    case "PLACES": let r = fx.places(p[1]); got = r.isEmpty ? "-" : r.map(place).joined(separator: " || ")
    default: FileHandle.standardError.write("unknown check \(p[0])\n".data(using: .utf8)!); exit(2)
    }
    checks += 1
    if !got.unicodeScalars.elementsEqual(want.unicodeScalars) {
        fails += 1
        if fails <= 20 { FileHandle.standardError.write("FAIL \(line)\n  got  \(got)\n".data(using: .utf8)!) }
    }
}
print("swift: \(checks) checks, \(fails) failed")
if fails > 0 || checks == 0 { exit(1) }
