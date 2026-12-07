// فهرس — the logic of a mushaf index in C# (netstandard2.0, C# 7.3: .NET MAUI, Xamarin, Unity, Avalonia, WPF, any modern
// .NET): surahs, juz, hizb, quarters and pages, where a page falls, and what a typed name or number points to. The same
// as js/fihris.js, checked against the same vectors. No dependency: it reads the data file with its own small JSON reader.
//
//     var fx = Fihris.FihrisIndex.FromJson(File.ReadAllText("mushaf-hafs-madani-604.json"));
//     fx.Where(43).Juz;                 // 3
//     fx.Places("جزء ٣")[0];            // Place { Kind = "juz", N = 3, Page = 42, Ayah = "2:253", … }
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace Fihris
{
    public sealed class Surah { public int N, Ayahs, Page, Juz; public string Name, Place; }
    /// <summary>A juz, a hizb or a quarter: where it begins and its opening words. For a quarter, Hizb and Q (1–4) are set.</summary>
    public sealed class Division { public int N, Page, Juz, Hizb, Q; public string Ayah, Opening; }
    public sealed class PageInfo { public int Page, Juz, Hizb, Q; public List<int> Surahs; public string First, Last; }
    public sealed class Where { public int Page, Juz, Hizb; public List<Surah> Surahs; public string First, Last, Title, Line; public Division Rub; }
    /// <summary>What a typed text points to. Kind: "page", "surah", "juz", "hizb" or "rub".</summary>
    public sealed class Place { public string Kind, Title, Sub, Ayah; public int N, Page; }
    public sealed class JuzGroup { public Division Juz; public List<Surah> Surahs; public Surah ContinuesSurah; public int ContinuesAyah; }

    public static class FihrisText
    {
        const string AR = "٠١٢٣٤٥٦٧٨٩", FA = "۰۱۲۳۴۵۶۷۸۹";
        static readonly Regex Marks = new Regex("[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]");

        /// <summary>Arabic-Indic digits for display: Ar(12) → "١٢"</summary>
        public static string Ar(object v)
        {
            var s = Convert.ToString(v, CultureInfo.InvariantCulture); var b = new StringBuilder(s.Length);
            foreach (var c in s) b.Append(c >= '0' && c <= '9' ? AR[c - '0'] : c);
            return b.ToString();
        }
        /// <summary>Western digits from any digits the reader typed: ToLatin("٤٢") → "42"</summary>
        public static string ToLatin(string s)
        {
            var b = new StringBuilder(s.Length);
            foreach (var c in s) { int a = AR.IndexOf(c), f = FA.IndexOf(c); b.Append(a >= 0 ? (char)('0' + a) : f >= 0 ? (char)('0' + f) : c); }
            return b.ToString();
        }
        /// <summary>What readers commonly type differently: diacritics, hamza seats, alif forms, ta marbuta, alif maqsura.</summary>
        public static string Fold(string s)
        {
            s = Marks.Replace(s, "");
            s = Regex.Replace(s, "[أإآٱ]", "ا").Replace("ؤ", "و").Replace("ئ", "ي").Replace("ء", "").Replace("ى", "ي").Replace("ة", "ه");
            return TrimJs(s);
        }
        /// <summary>"٧ آيات"، "١١ آية": the count with the word as Arabic counts it (3–10 take the plural).</summary>
        public static string Ayat(int n) { var m = n % 100; return Ar(n) + " " + (m >= 3 && m <= 10 ? "آيات" : "آية"); }

        internal static bool IsSpace(char c) => c == ' ' || (c >= '\t' && c <= '\r') || c == '\u00A0' || c == '\u1680' || (c >= '\u2000' && c <= '\u200A')
            || c == '\u2028' || c == '\u2029' || c == '\u202F' || c == '\u205F' || c == '\u3000' || c == '\uFEFF';
        internal static string TrimJs(string s) { int a = 0, b = s.Length; while (a < b && IsSpace(s[a])) a++; while (b > a && IsSpace(s[b - 1])) b--; return s.Substring(a, b - a); }
    }

    public sealed class FihrisIndex
    {
        static readonly string[] QuarterNames = { "", "مطلع الحزب", "ربع الحزب", "نصف الحزب", "ثلاثة أرباع الحزب" };
        static readonly HashSet<string> Kinds = new HashSet<string> { "سوره", "السوره", "جز", "الجز", "جزء", "الجزء", "حزب", "الحزب", "ربع", "الربع", "صفحه", "الصفحه", "ص" };
        public const string Version = "1.0.0";
        public readonly List<Surah> Surahs; public readonly List<Division> JuzList, HizbList, RubList; public readonly List<PageInfo> Pages;
        public readonly int First, Last;
        readonly Dictionary<int, Surah> bySurah; readonly Dictionary<int, PageInfo> byPage;

        FihrisIndex(List<Surah> s, List<Division> j, List<Division> h, List<Division> r, List<PageInfo> p, int first, int last)
        {
            Surahs = s; JuzList = j; HizbList = h; RubList = r; Pages = p; First = first; Last = last;
            bySurah = s.ToDictionary(x => x.N); byPage = p.ToDictionary(x => x.Page);
        }

        /// <summary>From the data file's text (data/mushaf-hafs-madani-604.json).</summary>
        public static FihrisIndex FromJson(string text)
        {
            var d = new Json(text).Value() as Dictionary<string, object> ?? throw new FormatException("Fihris: the data file is not an object");
            if (!d.ContainsKey("surahs") || !d.ContainsKey("pages")) throw new FormatException("Fihris: the data file is missing or incomplete");
            int I(Dictionary<string, object> m, string k) => m.TryGetValue(k, out var v) && v is double x ? (int)x : 0;
            string S(Dictionary<string, object> m, string k) => m.TryGetValue(k, out var v) && v is string x ? x : "";
            List<Dictionary<string, object>> L(string k) => ((List<object>)d[k]).Cast<Dictionary<string, object>>().ToList();
            Division Div(Dictionary<string, object> m) => new Division { N = I(m, "n"), Ayah = S(m, "ayah"), Page = I(m, "page"), Opening = S(m, "opening"), Juz = I(m, "juz"), Hizb = I(m, "hizb"), Q = I(m, "q") };
            var pages = L("pages").Select(m => new PageInfo { Page = I(m, "page"), Surahs = ((List<object>)m["surahs"]).Select(x => (int)(double)x).ToList(), First = S(m, "first"), Last = S(m, "last"), Juz = I(m, "juz"), Hizb = I(m, "hizb"), Q = I(m, "q") }).ToList();
            return new FihrisIndex(L("surahs").Select(m => new Surah { N = I(m, "n"), Name = S(m, "name"), Ayahs = I(m, "ayahs"), Place = S(m, "place"), Page = I(m, "page"), Juz = I(m, "juz") }).ToList(),
                L("juz").Select(Div).ToList(), L("hizb").Select(Div).ToList(), L("rub").Select(Div).ToList(), pages,
                d.TryGetValue("first", out var f) && f is double ff ? (int)ff : 1, d.TryGetValue("last", out var l) && l is double ll ? (int)ll : pages.Count);
        }

        static (int, int) Key(string k) { var p = k.Split(':'); return (int.Parse(p[0], CultureInfo.InvariantCulture), int.Parse(p[1], CultureInfo.InvariantCulture)); }
        static int Cmp(string a, string b) { var x = Key(a); var y = Key(b); return x.Item1 != y.Item1 ? x.Item1 - y.Item1 : x.Item2 - y.Item2; }
        static string DropAl(string s) => s.StartsWith("ال", StringComparison.Ordinal) ? s.Substring(2) : s;

        public Surah Surah(int n) => bySurah.TryGetValue(n, out var s) ? s : null;
        public Division Juz(int n) => JuzList[n - 1];
        public Division Hizb(int n) => HizbList[n - 1];
        public Division Rub(int n) => RubList[n - 1];
        public string SurahName(int n) => bySurah.TryGetValue(n, out var s) ? "سورة " + s.Name : "";

        /// <summary>Where a page falls: its surahs, juz, hizb and quarter.</summary>
        public Where Where(int page)
        {
            if (!byPage.TryGetValue(page, out var p)) return null;
            var rub = RubList.LastOrDefault(r => r.Page <= p.Page) ?? RubList[0];
            return new Where { Page = p.Page, Surahs = p.Surahs.Select(n => bySurah[n]).ToList(), First = p.First, Last = p.Last, Juz = p.Juz, Hizb = p.Hizb, Rub = rub,
                Title = "الصفحة " + FihrisText.Ar(p.Page), Line = string.Join("، ", p.Surahs.Select(SurahName)) + " · الجزء " + FihrisText.Ar(p.Juz) + " · الحزب " + FihrisText.Ar(p.Hizb) };
        }

        /// <summary>The surahs in the juz they begin in.</summary>
        public List<JuzGroup> SurahsByJuz() => JuzList.Select(j =>
        {
            var k = Key(j.Ayah);
            return new JuzGroup { Juz = j, Surahs = Surahs.Where(s => s.Juz == j.N).ToList(), ContinuesSurah = k.Item2 > 1 ? Surah(k.Item1) : null, ContinuesAyah = k.Item2 > 1 ? k.Item2 : 0 };
        }).ToList();

        /// <summary>The four quarters of a hizb, the first being the hizb's own opening.</summary>
        public List<Division> Quarters(int hizb) => RubList.Where(r => r.Hizb == hizb).ToList();
        public string QuarterName(Division r) => r.Q >= 1 && r.Q <= 4 ? QuarterNames[r.Q] : "";

        /// <summary>"سورة البقرة ﴿الم ذلك…﴾": a division by its surah and its first words.</summary>
        public string Opening(Division d, int n = 5)
        {
            var s = Key(d.Ayah).Item1; var ends = d.Opening.EndsWith(" …", StringComparison.Ordinal);
            var w = (ends ? d.Opening.Substring(0, d.Opening.Length - 2) : d.Opening).Split(' ').Where(x => x.Length > 0).ToList();
            if (w.Count == 0) return SurahName(s);
            return SurahName(s) + " ﴿" + string.Join(" ", w.Take(n)) + (w.Count > n || ends ? "…" : "") + "﴾";
        }

        /// <summary>What a typed text points to: a page, surah, juz, hizb or quarter by number, or a surah by name.</summary>
        public List<Place> Places(string text)
        {
            var q = FihrisText.Fold(FihrisText.ToLatin(text)); var o = new List<Place>();
            void Sur(Surah s) => o.Add(new Place { Kind = "surah", N = s.N, Title = "سورة " + s.Name, Sub = s.Place + " · " + FihrisText.Ayat(s.Ayahs) + " · الصفحة " + FihrisText.Ar(s.Page), Page = s.Page, Ayah = s.N + ":1" });
            // a number of one to three digits at the end; before it nothing, or one of the kinds and any spaces
            int k = q.Length; while (k > 0 && q[k - 1] >= '0' && q[k - 1] <= '9') k--;
            int digits = q.Length - k; var head = q.Substring(0, k); int h = head.Length; while (h > 0 && FihrisText.IsSpace(head[h - 1])) h--; head = head.Substring(0, h);
            if (digits >= 1 && digits <= 3 && (head.Length == 0 || Kinds.Contains(head)))
            {
                int n = int.Parse(q.Substring(k), CultureInfo.InvariantCulture);
                var kind = DropAl(head); if (kind.EndsWith("ء", StringComparison.Ordinal)) kind = kind.Substring(0, kind.Length - 1);
                bool IsK(string x) => kind.Length == 0 || kind == x;
                if ((IsK("صفحه") || kind == "ص") && n >= First && n <= Last) o.Add(new Place { Kind = "page", N = n, Title = "الصفحة " + FihrisText.Ar(n), Sub = Where(n).Line, Page = n, Ayah = byPage[n].First });
                if (IsK("سوره") && bySurah.ContainsKey(n)) Sur(bySurah[n]);
                foreach (var t in new[] { ("hizb", "حزب", "الحزب "), ("juz", "جز", "الجزء ") })
                {
                    if (!IsK(t.Item2)) continue;
                    var d = (t.Item1 == "juz" ? JuzList : HizbList).FirstOrDefault(x => x.N == n);
                    if (d != null) o.Add(new Place { Kind = t.Item1, N = n, Title = t.Item3 + FihrisText.Ar(n), Sub = Opening(d) + " · الصفحة " + FihrisText.Ar(d.Page), Page = d.Page, Ayah = d.Ayah });
                }
                if (kind == "ربع" && n >= 1 && n <= RubList.Count)
                {
                    var r = RubList[n - 1];
                    o.Add(new Place { Kind = "rub", N = n, Title = "الربع " + FihrisText.Ar(n) + ": " + QuarterName(r) + " " + FihrisText.Ar(r.Hizb), Sub = Opening(r) + " · الصفحة " + FihrisText.Ar(r.Page), Page = r.Page, Ayah = r.Ayah });
                }
                return o;
            }
            var name = q;
            foreach (var p in new[] { "سوره", "السوره" })
                if (name.StartsWith(p, StringComparison.Ordinal) && name.Length > p.Length && FihrisText.IsSpace(name[p.Length]))
                { int i = p.Length; while (i < name.Length && FihrisText.IsSpace(name[i])) i++; name = name.Substring(i); break; }
            if (name.Length >= 2)
            {
                var nb = DropAl(name);
                foreach (var s in Surahs.Where(s => FihrisText.Fold(s.Name).IndexOf(name, StringComparison.Ordinal) >= 0 || (nb.Length >= 2 && DropAl(FihrisText.Fold(s.Name)).IndexOf(nb, StringComparison.Ordinal) >= 0)).Take(8)) Sur(s);
            }
            else if (name.Length > 0) foreach (var s in Surahs.Where(s => FihrisText.Fold(s.Name) == name)) Sur(s);   // «ص»، «ق»: a surah of one letter
            // a quarter (and so a hizb or juz) by its opening words, as huffaz know them: «سيقول السفهاء». From the start of the opening; spaces and alifs aside («يا أيها» is «ياأيها» in the text).
            var qk = OpeningKey(q);
            if (qk.Length >= 3)
                foreach (var r in RubList.Where(r => OpeningKey(FihrisText.Fold(r.Opening.EndsWith(" …", StringComparison.Ordinal) ? r.Opening.Substring(0, r.Opening.Length - 2) : r.Opening)).StartsWith(qk, StringComparison.Ordinal)).Take(8))
                    o.Add(new Place { Kind = "rub", N = r.N, Title = (r.Q == 1 ? "الحزب" : QuarterName(r)) + " " + FihrisText.Ar(r.Hizb) + " · الجزء " + FihrisText.Ar(r.Juz), Sub = Opening(r) + " · الصفحة " + FihrisText.Ar(r.Page), Page = r.Page, Ayah = r.Ayah });
            return o;
        }

        static string OpeningKey(string t)
        {
            var b = new StringBuilder();
            foreach (var c in t) if (c != ' ' && c != '\t' && c != '\n' && c != '\r' && c != '\u00A0' && c != 'ا') b.Append(c);
            return b.ToString();
        }

        /// <summary>The page an ayah is on ("2:255" → 42).</summary>
        public int PageOf(string key) { var pg = First; foreach (var p in Pages) if (Cmp(p.First, key) <= 0) pg = p.Page; return pg; }

        /// <summary>A page number from what the reader typed, or 0 when it is not a page of this mushaf.</summary>
        public int PageFrom(string text)
        {
            var d = new string(FihrisText.ToLatin(text).Where(c => c >= '0' && c <= '9').ToArray());
            if (d.Length == 0 || d.Length > 9) return 0;
            var n = int.Parse(d, CultureInfo.InvariantCulture);
            return n >= First && n <= Last ? n : 0;
        }
    }

    /// <summary>A small JSON reader: objects become Dictionary, arrays List, numbers double, so nothing else is needed.</summary>
    sealed class Json
    {
        readonly string s; int i;
        public Json(string s) { this.s = s; }
        public object Value()
        {
            Ws();
            switch (s[i])
            {
                case '{': return Obj();
                case '[': return Arr();
                case '"': return Str();
                case 't': i += 4; return true;
                case 'f': i += 5; return false;
                case 'n': i += 4; return null;
                default: return Num();
            }
        }
        void Ws() { while (i < s.Length && char.IsWhiteSpace(s[i])) i++; }
        Dictionary<string, object> Obj()
        {
            var m = new Dictionary<string, object>(); i++; Ws();
            if (s[i] == '}') { i++; return m; }
            while (true) { Ws(); var k = Str(); Ws(); i++; m[k] = Value(); Ws(); if (s[i++] == '}') return m; }
        }
        List<object> Arr()
        {
            var l = new List<object>(); i++; Ws();
            if (s[i] == ']') { i++; return l; }
            while (true) { l.Add(Value()); Ws(); if (s[i++] == ']') return l; }
        }
        string Str()
        {
            var b = new StringBuilder(); i++;
            while (true)
            {
                var c = s[i++];
                if (c == '"') return b.ToString();
                if (c != '\\') { b.Append(c); continue; }
                var e = s[i++];
                switch (e)
                {
                    case 'n': b.Append('\n'); break;
                    case 't': b.Append('\t'); break;
                    case 'r': b.Append('\r'); break;
                    case 'b': b.Append('\b'); break;
                    case 'f': b.Append('\f'); break;
                    case 'u': b.Append((char)Convert.ToInt32(s.Substring(i, 4), 16)); i += 4; break;
                    default: b.Append(e); break;
                }
            }
        }
        double Num()
        {
            int st = i;
            while (i < s.Length && (char.IsDigit(s[i]) || "+-.eE".IndexOf(s[i]) >= 0)) i++;
            return double.Parse(s.Substring(st, i - st), CultureInfo.InvariantCulture);
        }
    }
}
