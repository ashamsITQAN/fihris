// Runs the shared vectors (../tests/vectors.txt) against this implementation.   dart run test/vectors_test.dart
import 'dart:io';
import '../lib/fihris.dart';

void main(List<String> args) {
  final root = args.isNotEmpty ? args[0] : '..';
  final fx = Fihris.fromJson(File('$root/data/mushaf-hafs-madani-604.json').readAsStringSync());
  String e(String s) => s == '<empty>' ? '' : s;
  String E(String s) => s.isEmpty ? '<empty>' : s;
  String place(Place x) => [x.kind, x.n, x.page, x.ayah, x.title, x.sub].join(' | ');
  var fails = 0, checks = 0;
  for (final line in File('$root/tests/vectors.txt').readAsLinesSync()) {
    if (line.isEmpty || line.startsWith('#')) continue;
    final p = line.split('\t'), want = p.last;
    String got;
    switch (p[0]) {
      case 'AR': got = ar(int.parse(p[1])); break;
      case 'AYAT': got = ayat(int.parse(p[1])); break;
      case 'FOLD': got = E(fold(e(p[1]))); break;
      case 'TOLATIN': got = E(toLatin(e(p[1]))); break;
      case 'WHERE':
        final w = fx.where(int.parse(p[1]))!;
        got = [w.juz, w.hizb, w.rub.n, w.surahs.map((s) => s.n).join(','), w.first, w.last, w.title, w.line].join(' | ');
        break;
      case 'PAGEOF': got = '${fx.pageOf(p[1])}'; break;
      case 'PAGEFROM': got = '${fx.pageFrom(e(p[1]))}'; break;
      case 'BYJUZ':
        final g = fx.surahsByJuz()[int.parse(p[1]) - 1];
        got = '${g.surahs.map((s) => s.n).join(',')} | ${g.continuesSurah == null ? '-' : '${g.continuesSurah!.n}:${g.continuesAyah}'}';
        break;
      case 'QUARTERS': got = fx.quarters(int.parse(p[1])).map((r) => '${r.n}:${r.q}:${r.page}:${r.ayah}').join(','); break;
      case 'QNAME': got = fx.quarterName(fx.rub(int.parse(p[1]))); break;
      case 'OPENING':
        final n = int.parse(p[2]);
        final d = p[1] == 'juz' ? fx.juz(n) : p[1] == 'hizb' ? fx.hizb(n) : fx.rub(n);
        got = fx.opening(d, int.parse(p[3]));
        break;
      case 'PLACES': final r = fx.places(p[1]); got = r.isEmpty ? '-' : r.map(place).join(' || '); break;
      default: stderr.writeln('unknown check ${p[0]}'); exit(2);
    }
    checks++;
    if (got != want) { fails++; if (fails <= 20) stderr.writeln('FAIL $line\n  got  $got'); }
  }
  print('dart: $checks checks, $fails failed');
  if (fails > 0 || checks == 0) exit(1);
}
