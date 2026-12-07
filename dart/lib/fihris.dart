/// فهرس — the logic of a mushaf index in Dart (Flutter on every platform): surahs, juz, hizb, quarters and pages, where
/// a page falls, and what a typed name or number points to. The same as js/fihris.js, checked against the same vectors.
///
///     final fx = Fihris.fromJson(await rootBundle.loadString('assets/mushaf-hafs-madani-604.json'));
///     fx.where(43)!.juz;            // 3
///     fx.places('جزء ٣').first;     // Place(kind: 'juz', n: 3, page: 42, ayah: '2:253', …)
library fihris;

import 'dart:convert';

const String fihrisVersion = '1.0.0';
const _ar = '٠١٢٣٤٥٦٧٨٩', _fa = '۰۱۲۳۴۵۶۷۸۹';
final _marks = RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]');
final _num = RegExp(r'^(سوره|السوره|جز|الجز|جزء|الجزء|حزب|الحزب|ربع|الربع|صفحه|الصفحه|ص)?\s*([0-9]{1,3})$');
const _quarter = ['', 'مطلع الحزب', 'ربع الحزب', 'نصف الحزب', 'ثلاثة أرباع الحزب'];

/// Arabic-Indic digits for display: ar(12) → "١٢"
String ar(Object v) => v.toString().replaceAllMapped(RegExp('[0-9]'), (m) => _ar[int.parse(m[0]!)]);

/// Western digits from any digits the reader typed: toLatin("٤٢") → "42"
String toLatin(String s) => s
    .replaceAllMapped(RegExp('[٠-٩]'), (m) => _ar.indexOf(m[0]!).toString())
    .replaceAllMapped(RegExp('[۰-۹]'), (m) => _fa.indexOf(m[0]!).toString());

/// What readers commonly type differently: diacritics, hamza seats, alif forms, ta marbuta, alif maqsura.
String fold(String s) => s
    .replaceAll(_marks, '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ؤ', 'و')
    .replaceAll('ئ', 'ي')
    .replaceAll('ء', '')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .trim();

/// "٧ آيات"، "١١ آية": the count with the word as Arabic counts it (3–10 take the plural).
String ayat(int n) => '${ar(n)} ${n % 100 >= 3 && n % 100 <= 10 ? 'آيات' : 'آية'}';

List<int> _key(String k) => k.split(':').map(int.parse).toList();
int _cmp(String a, String b) { final x = _key(a), y = _key(b); return x[0] != y[0] ? x[0] - y[0] : x[1] - y[1]; }

class Surah {
  final int n, ayahs, page, juz;
  final String name, place;
  Surah(this.n, this.name, this.ayahs, this.place, this.page, this.juz);
}

/// A juz, a hizb or a quarter: where it begins and its opening words. For a quarter, [hizb] and [q] (1–4) are set.
class Division {
  final int n, page, juz, hizb, q;
  final String ayah, opening;
  Division(this.n, this.ayah, this.page, this.opening, {this.juz = 0, this.hizb = 0, this.q = 0});
}

class PageInfo {
  final int page, juz, hizb, q;
  final List<int> surahs;
  final String first, last;
  PageInfo(this.page, this.surahs, this.first, this.last, this.juz, this.hizb, this.q);
}

class Where {
  final int page, juz, hizb;
  final List<Surah> surahs;
  final String first, last, title, line;
  final Division rub;
  Where(this.page, this.surahs, this.first, this.last, this.juz, this.hizb, this.rub, this.title, this.line);
}

/// What a typed text points to. [kind]: "page", "surah", "juz", "hizb" or "rub".
class Place {
  final String kind, title, sub, ayah;
  final int n, page;
  Place(this.kind, this.n, this.title, this.sub, this.page, this.ayah);
}

class JuzGroup {
  final Division juz;
  final List<Surah> surahs;
  final Surah? continuesSurah;
  final int continuesAyah;
  JuzGroup(this.juz, this.surahs, this.continuesSurah, this.continuesAyah);
}

class Fihris {
  final List<Surah> surahs;
  final List<Division> juzList, hizbList, rubList;
  final List<PageInfo> pages;
  final int first, last;
  final Map<int, Surah> _bySurah;
  final Map<int, PageInfo> _byPage;

  Fihris._(this.surahs, this.juzList, this.hizbList, this.rubList, this.pages, this.first, this.last)
      : _bySurah = {for (final s in surahs) s.n: s},
        _byPage = {for (final p in pages) p.page: p};

  /// From the data file's text (data/mushaf-hafs-madani-604.json).
  factory Fihris.fromJson(String text) => Fihris.fromMap(jsonDecode(text) as Map<String, dynamic>);

  factory Fihris.fromMap(Map<String, dynamic> d) {
    if (d['surahs'] == null || d['pages'] == null) throw ArgumentError('Fihris: the data file is missing or incomplete');
    Division div(dynamic x) => Division(x['n'], x['ayah'], x['page'], x['opening'] ?? '', juz: x['juz'] ?? 0, hizb: x['hizb'] ?? 0, q: x['q'] ?? 0);
    final pages = [for (final p in d['pages']) PageInfo(p['page'], List<int>.from(p['surahs']), p['first'], p['last'], p['juz'], p['hizb'], p['q'] ?? 0)];
    return Fihris._(
      [for (final s in d['surahs']) Surah(s['n'], s['name'], s['ayahs'], s['place'], s['page'], s['juz'])],
      [for (final x in d['juz']) div(x)], [for (final x in d['hizb']) div(x)], [for (final x in d['rub']) div(x)],
      pages, d['first'] ?? 1, d['last'] ?? pages.length);
  }

  Surah? surah(int n) => _bySurah[n];
  Division juz(int n) => juzList[n - 1];
  Division hizb(int n) => hizbList[n - 1];
  Division rub(int n) => rubList[n - 1];
  String surahName(int n) { final s = _bySurah[n]; return s == null ? '' : 'سورة ${s.name}'; }

  /// Where a page falls: its surahs, juz, hizb and quarter.
  Where? where(int page) {
    final p = _byPage[page];
    if (p == null) return null;
    final rubs = rubList.where((r) => r.page <= p.page).toList();
    return Where(p.page, [for (final n in p.surahs) _bySurah[n]!], p.first, p.last, p.juz, p.hizb, rubs.isEmpty ? rubList.first : rubs.last,
        'الصفحة ${ar(p.page)}', '${p.surahs.map(surahName).join('، ')} · الجزء ${ar(p.juz)} · الحزب ${ar(p.hizb)}');
  }

  /// The surahs in the juz they begin in.
  List<JuzGroup> surahsByJuz() => [
        for (final j in juzList)
          JuzGroup(j, surahs.where((s) => s.juz == j.n).toList(), _key(j.ayah)[1] > 1 ? _bySurah[_key(j.ayah)[0]] : null, _key(j.ayah)[1] > 1 ? _key(j.ayah)[1] : 0)
      ];

  /// The four quarters of a hizb, the first being the hizb's own opening.
  List<Division> quarters(int hizb) => rubList.where((r) => r.hizb == hizb).toList();
  String quarterName(Division r) => r.q > 0 && r.q < 5 ? _quarter[r.q] : '';

  /// "سورة البقرة ﴿الم ذلك…﴾": a division by its surah and its first words.
  String opening(Division d, [int n = 5]) {
    final s = _key(d.ayah)[0];
    final w = d.opening.replaceAll(RegExp(r' …$'), '').split(' ').where((x) => x.isNotEmpty).toList();
    if (w.isEmpty) return surahName(s);
    final more = w.length > n || d.opening.endsWith(' …') ? '…' : '';
    return '${surahName(s)} ﴿${w.take(n).join(' ')}$more﴾';
  }

  /// What a typed text points to: a page, surah, juz, hizb or quarter by number, or a surah by name.
  List<Place> places(String text) {
    final q = fold(toLatin(text)), out = <Place>[];
    void sur(Surah s) => out.add(Place('surah', s.n, 'سورة ${s.name}', '${s.place} · ${ayat(s.ayahs)} · الصفحة ${ar(s.page)}', s.page, '${s.n}:1'));
    final m = _num.firstMatch(q);
    if (m != null) {
      final n = int.parse(m[2]!);
      final kind = (m[1] ?? '').replaceFirst(RegExp('^ال'), '').replaceFirst(RegExp(r'ء$'), '');
      bool isK(String k) => kind.isEmpty || kind == k;
      if ((isK('صفحه') || kind == 'ص') && n >= first && n <= last) out.add(Place('page', n, 'الصفحة ${ar(n)}', where(n)!.line, n, _byPage[n]!.first));
      if (isK('سوره') && _bySurah.containsKey(n)) sur(_bySurah[n]!);
      for (final t in [['hizb', 'حزب', 'الحزب '], ['juz', 'جز', 'الجزء ']]) {
        if (!isK(t[1])) continue;
        final list = t[0] == 'juz' ? juzList : hizbList;
        for (final d in list) {
          if (d.n == n) { out.add(Place(t[0], n, t[2] + ar(n), '${opening(d)} · الصفحة ${ar(d.page)}', d.page, d.ayah)); break; }
        }
      }
      if (kind == 'ربع' && n >= 1 && n <= rubList.length) {
        final r = rubList[n - 1];
        out.add(Place('rub', n, 'الربع ${ar(n)}: ${quarterName(r)} ${ar(r.hizb)}', '${opening(r)} · الصفحة ${ar(r.page)}', r.page, r.ayah));
      }
      return out;
    }
    final name = q.replaceFirst(RegExp(r'^(سوره|السوره)\s+'), '');
    String bare(String t) => fold(t).replaceFirst(RegExp('^ال'), '');
    if (name.length >= 2) {
      final nb = name.replaceFirst(RegExp('^ال'), '');
      surahs.where((s) => fold(s.name).contains(name) || (nb.length >= 2 && bare(s.name).contains(nb))).take(8).forEach(sur);
    } else if (name.isNotEmpty) {
      surahs.where((s) => fold(s.name) == name).forEach(sur); // «ص»، «ق»: a surah of one letter, by its whole name
    }
    // a quarter (and so a hizb or juz) by its opening words, as huffaz know them: «سيقول السفهاء». From the start of the opening; spaces and alifs aside («يا أيها» is «ياأيها» in the text).
    String key(String t) => t.replaceAll(RegExp('[ \t\n\r\u00A0ا]'), '');
    final qk = key(q);
    if (qk.length >= 3) {
      rubList.where((r) => key(fold(r.opening.replaceAll(RegExp(r' …$'), ''))).startsWith(qk)).take(8).forEach((r) => out.add(Place('rub', r.n,
          '${r.q == 1 ? 'الحزب' : quarterName(r)} ${ar(r.hizb)} · الجزء ${ar(r.juz)}', '${opening(r)} · الصفحة ${ar(r.page)}', r.page, r.ayah)));
    }
    return out;
  }

  /// The page an ayah is on ("2:255" → 42).
  int pageOf(String key) { var pg = first; for (final p in pages) { if (_cmp(p.first, key) <= 0) pg = p.page; } return pg; }

  /// A page number from what the reader typed, or 0 when it is not a page of this mushaf.
  int pageFrom(String text) {
    final d = toLatin(text).replaceAll(RegExp('[^0-9]'), '');
    if (d.isEmpty || d.length > 9) return 0;
    final n = int.parse(d);
    return n >= first && n <= last ? n : 0;
  }
}
