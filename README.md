# Street Football (اسم مؤقت)

لعبة كرة قدم شوارع ثلاثية الأبعاد، خمسة ضد خمسة، داخل قفص ليلي بدون حكم. مبنية بـ **Godot 4.3**.
**الحالة: نموذج أولي (Prototype) قابل للعب.**

![المباراة](screenshots/iron_yard.jpg)
![انفجار الشارع](screenshots/surge.jpg)

## التشغيل

**من المتصفح (تلفون أو حاسبة)** — بعد تفعيل GitHub Pages مرة واحدة:
`Settings → Pages → Build and deployment → Deploy from a branch → main` والمجلد `/docs` ثم `Save`.
الرابط: https://akam83w.github.io/-_-/ (أول تحميل حوالي 40MB، والتلفون يكون بالعرض).

**على الحاسبة:** نزّل [Godot 4.3](https://godotengine.org/download/archive/4.3-stable/) ← Import ← اختر `project.godot` ← اضغط F5.

**على Android:** من GitHub افتح `Actions → Build Android test APK → Run workflow`، ثم نزّل artifact باسم `street-football-android-debug` وثبّت ملف APK على الهاتف. هذا إصدار تجريبي موقّع بمفتاح debug.

## التحكم

| الفعل | كيبورد | يد تحكم | تلفون |
|---|---|---|---|
| حركة | WASD / الأسهم | العصا اليسرى | العصا |
| جري | Shift | RB | جري |
| تمريرة أرضية / تبديل لاعب | J | A | تمرير |
| تمريرة عالية | I | LB | عالية |
| تمريرة بينية | O | Y | بينية |
| تسديد (مطولاً = أقوى) / افتكاك | K | X | تسديد |
| مهارة | L / مسافة | B | مهارة |
| انفجار الشارع | U | RT | انفجار |
| تغيير الكاميرا | C | Back | — |
| إيقاف | Esc | Start | II |

الضغط المطوّل = تمريرة أقوى وأبعد. اضغط قبل وصول الكرة للعب من لمسة واحدة. الكرة العالية + تسديد = ضربة رأس.

## بنية المشروع

| المسار | المحتوى |
|---|---|
| `scripts/match.gd` | القوانين، الاستحواذ، التمرير والتسديد، المهارات، الذكاء الاصطناعي، الكاميرا |
| `scripts/footballer.gd` | الحركة بالزخم والدوران |
| `scripts/player_model.gd` | تلبيس اللاعب وتحريك الهيكل العظمي برمجياً |
| `scripts/pitch.gd` + `shaders/` | الملاعب الثلاثة |
| `scripts/ball.gd` | فيزياء الكرة |
| `scripts/globals.gd` | اللاعبون، الملاعب، أزرار التحكم، الأصوات |
| `tools/build_players.py` | توليد نماذج اللاعبين |
| `docs/` | نسخة المتصفح المبنية |

وثيقة التصميم: [DESIGN.md](DESIGN.md)

## استبدال النماذج المؤقتة
ضع ملف GLB بنفس الاسم في `assets/players/` بشرط نفس أسماء العظام
(`hips, spine, chest, neck, head, clav_L, uarm_L, farm_L, hand_L, thigh_L, shin_L, foot_L, toe_L` ومثلها `_R`)
ونفس أسماء المواد (`skin, jersey, shorts, socks, boots, hair, eyes`).
الحركة تفترض أن دوران الراحة لكل عظمة = صفر، والنموذج يواجه +Z.

## الفحص التلقائي
```
godot --headless --path . --import
godot --headless --fixed-fps 60 --path . -- --sim=5     # مباريات كاملة بين الذكاء الاصطناعي
godot --headless --fixed-fps 60 --path . -- --fuzz=90   # ضغط أزرار عشوائي
godot --headless --fixed-fps 60 --path . -- --passes=100  # دقة التمرير
godot --headless --path . --export-release Web docs/index.html
```

## الرخص
- أجسام اللاعبين مشتقة من بيانات [MakeHuman](https://github.com/makehumancommunity/makehuman) المنشورة برخصة CC0.
- الخط DejaVu Sans Bold ([الرخصة](assets/fonts/LICENSE-DejaVu.txt)).
- نسخة المتصفح تتضمن محرك [Godot](https://godotengine.org/license/) برخصة MIT.
- الملاعب والأصوات والأسماء من صنع المشروع. لا توجد أي أصول أو شعارات من FIFA أو PES.
