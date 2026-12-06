// Runs the shared vectors against this implementation:  dotnet run --project Fihris.Tests -- ..
using System;
using System.IO;
using System.Linq;
using System.Text;
using Fihris;

var root = args.Length > 0 ? args[0] : "..";
var fx = FihrisIndex.FromJson(File.ReadAllText(Path.Combine(root, "data", "mushaf-hafs-madani-604.json"), Encoding.UTF8));
string e(string s) => s == "<empty>" ? "" : s;
string E(string s) => s.Length == 0 ? "<empty>" : s;
string place(Place x) => string.Join(" | ", x.Kind, x.N, x.Page, x.Ayah, x.Title, x.Sub);
int fails = 0, checks = 0;
foreach (var line in File.ReadAllText(Path.Combine(root, "tests", "vectors.txt"), Encoding.UTF8).Split('\n'))
{
    if (line.Length == 0 || line.StartsWith("#")) continue;
    var p = line.Split('\t'); var want = p[p.Length - 1]; string got;
    switch (p[0])
    {
        case "AR": got = FihrisText.Ar(int.Parse(p[1])); break;
        case "AYAT": got = FihrisText.Ayat(int.Parse(p[1])); break;
        case "FOLD": got = E(FihrisText.Fold(e(p[1]))); break;
        case "TOLATIN": got = E(FihrisText.ToLatin(e(p[1]))); break;
        case "WHERE": { var w = fx.Where(int.Parse(p[1])); got = string.Join(" | ", w.Juz, w.Hizb, w.Rub.N, string.Join(",", w.Surahs.Select(s => s.N)), w.First, w.Last, w.Title, w.Line); break; }
        case "PAGEOF": got = fx.PageOf(p[1]).ToString(); break;
        case "PAGEFROM": got = fx.PageFrom(e(p[1])).ToString(); break;
        case "BYJUZ": { var g = fx.SurahsByJuz()[int.Parse(p[1]) - 1]; got = string.Join(",", g.Surahs.Select(s => s.N)) + " | " + (g.ContinuesSurah == null ? "-" : g.ContinuesSurah.N + ":" + g.ContinuesAyah); break; }
        case "QUARTERS": got = string.Join(",", fx.Quarters(int.Parse(p[1])).Select(r => $"{r.N}:{r.Q}:{r.Page}:{r.Ayah}")); break;
        case "QNAME": got = fx.QuarterName(fx.Rub(int.Parse(p[1]))); break;
        case "OPENING": { var n = int.Parse(p[2]); got = fx.Opening(p[1] == "juz" ? fx.Juz(n) : p[1] == "hizb" ? fx.Hizb(n) : fx.Rub(n), int.Parse(p[3])); break; }
        case "PLACES": { var r = fx.Places(p[1]); got = r.Count == 0 ? "-" : string.Join(" || ", r.Select(place)); break; }
        default: Console.Error.WriteLine("unknown check " + p[0]); return 2;
    }
    checks++;
    if (!string.Equals(got, want, StringComparison.Ordinal)) { fails++; if (fails <= 20) Console.Error.WriteLine($"FAIL {line}\n  got  {got}"); }
}
Console.WriteLine($"csharp: {checks} checks, {fails} failed");
return fails > 0 || checks == 0 ? 1 : 0;
