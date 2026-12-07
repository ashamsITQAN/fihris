<div dir="rtl">

# فهرس المصحف

**مكوّن الفهرس والتنقّل في المصحف: السور والأجزاء والأحزاب والأرباع بمطالعها، والانتقال إلى صفحة، والبحث عن موضع باسمه أو رقمه.**

لماذا صُمّم هكذا وما قيمته: [مقال عن الفهرس](docs/article.md).

أُخذ من تطبيق «مبين – القرآن الكريم» وفُصل ليدخل في أي تطبيق. جرّبه في [صفحة التجربة](https://ashamsitqan.github.io/fihris/demo/).

## ما فيه

| الجزء | ما يعرضه |
| --- | --- |
| **السور** | السور مقسّمة على الأجزاء: تحت كل جزء السور التي تبدأ فيه، ولكل سورة مكان نزولها وعدد آياتها وصفحتها. وإن بدأ الجزء في أثناء سورة قيل ذلك: «يبدأ في أثناء سورة البقرة من الآية ١٤٢». |
| **الأجزاء** | الأجزاء الثلاثون، كل جزء بمطلعه: «سورة البقرة ﴿سَيَقُولُ السُّفَهَاءُ مِنَ النَّاسِ…﴾». |
| **الأحزاب** | الأحزاب الستون بمطالعها، وتحت كل حزب أرباعه الثلاثة الباقية (ربع الحزب، نصف الحزب، ثلاثة أرباع الحزب) بمطالعها، ولكل ربع دائرة يمتلئ منها ربعها أو نصفها أو ثلاثة أرباعها. |
| **الأرباع** | الأرباع المئتان والأربعون، كل ربع باسمه في حزبه وجزئه ومطلعه. |
| **الانتقال إلى صفحة** | خانة تقبل رقم الصفحة بالأرقام العربية أو الهندية أو الفارسية. |
| **البحث في الفهرس** | يفهم اسم السورة كما يكتبه الناس («البقره»، «بقرة»، «سورة البقرة»)، والرقم وحده (فيعرض الصفحة ثم السورة ثم الحزب ثم الجزء بهذا الرقم)، والرقم مع نوعه: «جزء ٣»، «حزب ٥»، «ربع ١٧»، «ص ١٠٠»، «سورة ١٨»، وأول كلمات الربع كما يعرفه الحفّاظ: «سيقول السفهاء»، «قد سمع». |
| **تقليب الصفحات** (اختياري) | شريط بين «السابقة» و«التالية». |

والموضع الذي فيه القارئ يُعلَّم في كل تبويب بعبارة «أنت هنا» وبإطار، لا باللون وحده.

المطلع أول كلمات الآية التي يبدأ بها الجزء أو الحزب أو الربع. وإن كانت الآية كلمة أو كلمتين («حم»، «الم») أُلحقت بها الآية التي بعدها، لأن «حم» وحدها لا تعرّف الموضع. وعلامة الوقف (ۚ ۖ ۛ) تُكتب على الكلمة التي قبلها، فلا تُعدّ كلمة.

## ما هو وما ليس هو

المكوّن **يعرض الفهرس ويخبر بالمكان الذي اختاره القارئ**. لا يعرض صفحات المصحف ولا يحمّل شيئًا من الشبكة: التطبيق يأخذ رقم الصفحة (ومعه الآية الأولى للموضع) فيعرضها بطريقته.

وهو في جزأين:

| الملف | ما هو |
| --- | --- |
| `js/fihris.js` | **المنطق فقط**، بلا واجهة: أين تقع صفحة، وأرباع حزب، ومطلع موضع، وما يقصده نص مكتوب. يعمل في المتصفح وفي Node وفي أي إطار. |
| `js/fihris-web.js` | **الواجهة الجاهزة للويب**: لوحة الفهرس كاملة بتبويباتها وبحثها وخانة الصفحة. |
| `data/mushaf-hafs-madani-604.json` | **البيانات**: مصحف المدينة النبوية برواية حفص، ٦٠٤ صفحات. ملف JSON واحد (نحو ١٢٠ ك.ب) يصلح لأي لغة برمجة. |

## الأنظمة وأطر العمل

المنطق مكتوب بست لغات، وكلها تجتاز ملف الاختبارات نفسه (`tests/vectors.txt`، ٢٨٧٤ فحصًا) في كل رفع إلى المستودع، فتعطي
كل نسخة الجواب نفسه حرفًا بحرف:

| المجلد | اللغة | يصلح لـ |
| --- | --- | --- |
| `js/` | JavaScript | الويب، React، Vue، Angular، Svelte، React Native، Ionic وCapacitor، Electron، Node |
| `dart/` | Dart | Flutter لكل المنصات |
| `kotlin/` | Kotlin | أندرويد (Compose والواجهات التقليدية)، Kotlin Multiplatform، أي JVM |
| `swift/` | Swift | iOS وiPadOS وmacOS وwatchOS (SwiftUI وUIKit) |
| `csharp/` | C#‎ (netstandard2.0) | ‎.NET MAUI، Xamarin، Unity، Avalonia، WPF |
| `python/` | Python | الخوادم والسكربتات وتجهيز البيانات |

لا تعتمد أي نسخة على مكتبة خارجية: نسختا Kotlin وC#‎ تقرآن ملف البيانات بقارئ JSON صغير في داخلهما. والواجهة الجاهزة
للويب وحده، لأن لكل نظام طريقته في رسم الواجهات، فيبني كل تطبيق واجهته فوق المنطق.

```kotlin
val fx = Fihris.fromJson(assets.open("mushaf-hafs-madani-604.json").bufferedReader().readText())
fx.places("جزء ٣").first().page        // 42
```
```swift
let fx = try Fihris(json: data)
fx.where(43)?.juz                       // 3
```
```dart
final fx = Fihris.fromJson(text);
fx.pageOf('2:255');                     // 42
```
```csharp
var fx = Fihris.FihrisIndex.FromJson(File.ReadAllText("mushaf-hafs-madani-604.json"));
fx.PageOf("2:255");                     // 42
```
```python
fx = fihris.create(json.load(open("data/mushaf-hafs-madani-604.json", encoding="utf8")))
fx.places("بقرة")[0]["page"]            # 2
```

## الاستعمال في الويب

```html
<div id="index" style="height:600px"></div>
<script src="js/fihris.js"></script>
<script src="js/fihris-web.js"></script>
<script>
  fetch("data/mushaf-hafs-madani-604.json").then((r) => r.json()).then((data) => {
    const ix = FihrisWeb.mount(document.getElementById("index"), {
      data,
      page: 1,                              // الصفحة المفتوحة الآن: يُعلَّم موضعها «أنت هنا»
      pager: true,                          // شريط تقليب الصفحات (اختياري)
      onGo(page, ayah, item) {              // اختار القارئ موضعًا: اعرض الصفحة
        showMushafPage(page);               // item: {kind: "surah"|"juz"|"hizb"|"rub"|"page", n}
      },
    });
    // وإذا قلّب القارئ الصفحات في المصحف نفسه: ix.setPage(n)
  });
</script>
```

| الخيار | المعنى | الأصل |
| --- | --- | --- |
| `data` | ملف البيانات (مطلوب) | — |
| `page` | الصفحة المفتوحة | ١ |
| `onGo(page, ayah, item)` | يُستدعى حين يختار القارئ موضعًا. `ayah` مثل `"2:142"`، أو `null` إن اختار رقم صفحة | — |
| `tabs` | التبويبات وترتيبها | `["surah", "juz", "hizb", "rub"]` |
| `tab` | التبويب المفتوح أولًا | أول التبويبات |
| `pager` | شريط تقليب الصفحات | `false` |
| `openingWords` | عدد كلمات المطلع المعروضة | ٥ |
| `theme` | `"auto"` يتبع الوضع الليلي للجهاز | فاتح |
| `css` | `false` لتكتب أنت التنسيق كله | `true` |

وما يرجع من `mount`: ‏`setPage(n)`، ‏`setTab(id)`، ‏`focusSearch()`، ‏`page`، ‏`fihris` (المنطق)، ‏`destroy()`.

**الألوان والخطوط** متغيرات CSS على `.fh`: ‏`--fh-ink`، ‏`--fh-muted`، ‏`--fh-line`، ‏`--fh-panel`، ‏`--fh-paper`، ‏`--fh-accent`، ‏`--fh-font`، ‏`--fh-quran` (خط المطالع).

## المنطق وحده (لأي واجهة)

```js
const fx = Fihris.create(data);
fx.where(43);          // {juz: 3, hizb: 5, rub: {n: 17, q: 1, …}, surahs: [{name: "البقرة", …}], line: "سورة البقرة · الجزء ٣ · الحزب ٥"}
fx.places("جزء ٣");    // [{kind: "juz", n: 3, title: "الجزء ٣", sub: "…", page: 42, ayah: "2:253"}]
fx.places("بقرة");     // [{kind: "surah", n: 2, …}]
fx.places("سيقول السفهاء");   // [{kind: "rub", n: 9, title: "الحزب ٣ · الجزء ٢", page: 22, ayah: "2:142", …}]
fx.quarters(5);        // أرباع الحزب الخامس الأربعة
fx.opening(fx.juz(2)); // "سورة البقرة ﴿سَيَقُولُ السُّفَهَاءُ مِنَ النَّاسِ…﴾"
fx.pageOf("2:255");    // 42
fx.pageFrom("٦٠٤");    // 604 (أو 0 إن لم تكن صفحة في المصحف)
```


## صيغة ملف البيانات

```
surahs: [{n, name, ayahs, place: "مكية"|"مدنية", page, juz}]          ١١٤
juz:    [{n, ayah: "سورة:آية", page, opening}]                         ٣٠
hizb:   [{n, juz, ayah, page, opening}]                                 ٦٠
rub:    [{n: 1–240, hizb, q: 1–4, juz, ayah, page, opening}]          ٢٤٠   (q: ١ مطلع الحزب، ٢ ربعه، ٣ نصفه، ٤ ثلاثة أرباعه)
pages:  [{page, surahs, first, last, juz, hizb, q}]                    ٦٠٤
```

يبنيه `tools/build-data.py` من بيانات تطبيق مبين المنشورة، وهي مأخوذة من صفحات المصحف المقسّمة كلماتٍ في
[quran-ws/quran-svg-elements](https://github.com/quran-ws/quran-svg-elements) (مجمع الملك فهد، رواية حفص).

## الاختبارات

`tests/vectors.txt` يكتبه `tests/gen.js` و`tests/gen.py` معًا، ويجب أن يتطابقا، ثم تُشغَّل عليه النسخ الست. كل سطر فحص واحد:
اسمه، ثم المدخلات، ثم الجواب المنتظر، مفصولة بعلامة الجدولة. والحالات المختبرة في `tests/cases.json`.

```
node tests/fihris.test.js            python python/test_fihris.py
cd kotlin && kotlinc Fihris.kt FihrisTest.kt -include-runtime -d t.jar && java -jar t.jar ..
cd swift && swift run FihrisVectors ..
cd csharp && dotnet run --project Fihris.Tests -- ..
cd dart && dart run test/vectors_test.dart ..
```

## الرخصة

PolyForm Noncommercial 1.0.0، مثل مكوّن تكرار. للاستعمال التجاري يُستأذن أحمد شمس. التفاصيل في `LICENSE.md`.

</div>
