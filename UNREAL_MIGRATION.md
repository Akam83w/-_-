# Street Football — Unreal Engine 5 migration

## الهدف والمحافظة على الأصل
هذا الفرع ينقل نفس لعبة كرة الشوارع إلى Unreal Engine 5 مع الإبقاء على مشروع Godot كاملاً في main كمرجع ومصدر مقارنة. لا توجد إعادة تصميم لمفهوم المباراة: خمسة ضد خمسة، ملعب محصور بلا حكم، الصقور والذئاب، نفس قائمة اللاعبين وتقييماتهم، مدة 180 ثانية، حد 7 أهداف، والهدف الذهبي عند التعادل.

## الأصول المنسوخة إلى مجلد Unreal Content
تمت إعادة استخدام Git blobs الأصلية دون إعادة ضغط أو تعديل:
- Content/StreetFootball/Characters/player_a.glb إلى player_d.glb — النماذج الأربعة الأصلية.
- Content/StreetFootball/Characters/LICENSE-MakeHuman-CC0.md — رخصة النماذج.
- Content/StreetFootball/UI/DejaVuSans-Bold.ttf ورخصة الخط.
- Content/StreetFootball/Reference/IronYard_Reference.jpg, OldAlley_Reference.jpg, Rooftop_Reference.jpg, StreetSurge_Reference.jpg, Menu_Reference.jpg — صور مرجعية أصلية.
- الملفات الأصلية بقيت كذلك في assets/ وscreenshots/ دون حذف.

تنبيه مهم: ملفات GLB موجودة الآن داخل Content كمصادر خام. لم ينتج Unreal منها بعد ملفات SkeletalMesh/Materials بصيغة uasset؛ يلزم فتحها في Unreal Editor واستيرادها عبر glTF Importer plugin أو مسار FBX متوافق، ثم فحص الهيكل العظمي واتجاه الشخصية والخامات. صور الملاعب مراجع وليست مجسمات ثلاثية الأبعاد.

## الأنظمة المنقولة إلى C++
- AStreetFootballCharacter: حركة لاعب بزخم وتسارع وتباطؤ ودوران، تحمل واستعادة stamina، كاميرا تتبع، أرقام اللاعب واسمه ولقبه وتقييماته، تحكم التمرير والتسديد المشحون والمهارة والافتكاك وGamebreaker.
- AStreetBall: كرة فيزيائية، ركل وتسديد، وحالة حمل الكرة عند الاستحواذ.
- AStreetFootballGameMode: بناء فريقي 5v5، اختيار خمسة من قائمة العشرة، اختيار الحارس بحسب تقييم الحراسة، وتوليد تشكيل البداية.
- AStreetFootballAIController: ضغط على حامل الكرة، مساندة الزملاء، حمل الكرة والتسديد/المهارة/التمرير حسب المسافة.
- AStreetFootballMatchManager: استحواذ ولمسات مراوغة متتابعة، تمرير إلى زميل مناسب، تسديد بشحنة، مهارات (stepover/roulette/elastico/rainbow)، افتكاك، مقياس Street Surge، التفعيل، النتيجة والوقت والهدف الذهبي.
- AStreetPitch: إنشاء ملعب محصور بثلاثة ألوان وأجواء: ساحة الحديد، الزقاق العتيق، سطح المدينة، مع فتحات المرمى وعلامات الملعب.
- AStreetFootballHUD: نتيجة ووقت المباراة ومقياس Surge.
- Config/DefaultInput.ini: الحركة WASD والأسهم، Shift للجري، J للتمرير/تبديل اللاعب، K للتسديد/الافتكاك، L للمهارة، U للـ Gamebreaker.

## استيراد الأصول داخل Unreal Editor
1. افتح StreetFootball.uproject بمحرك UE 5.7 أو نسخة متوافقة، وفعّل إضافة glTF Importer إذا كانت متاحة.
2. استورد player_a.glb إلى Content/StreetFootball/Characters وكرر ذلك لبقية النماذج.
3. افحص Skeleton وScale وForward Axis والمواد. اربط Skeletal Mesh المستورد إلى Mesh في Blueprint مشتق من AStreetFootballCharacter.
4. أنشئ واربط Animation Blueprint بحركات المشي والجري والوقوف والركل والمراوغات والافتكاك والحارس. النماذج الأصلية لا تعني وجود Motion Capture جاهز.
5. عيّن نسخة Blueprint للشخصية والملعب والكرة في GameMode إذا أضفت إعدادات خاصة. إعدادات C++ الافتراضية توفر نقطة تشغيل أولية.

## ما لم يكتمل بعد — لا نعتبره نقلاً نهائياً
- لم يتم تشغيل Unreal Editor أو ترجمة C++ فعلياً في هذه البيئة؛ لذلك لا يوجد ادعاء بأن المشروع يفتح أو يبني دون أخطاء.
- لم يتم إنتاج ملفات uasset من ملفات GLB، ولا ربطها بالـ Blueprints أو Animation Blueprint.
- تحريك العظام الاحترافي، Motion Capture، تفاصيل حارس المرمى (رد الفعل/الغطس/التصدي)، التوازن الدقيق للمراوغات والالتحامات، والذكاء التكتيكي الكامل ما زالت بحاجة إلى استكمال ومقارنة مباشرة مع scripts/*.gd.
- واجهة اللمس الكاملة للهاتف، القوائم العربية لاختيار الفريق والملعب، المؤثرات والصوت، والكاميرا السينمائية الخاصة بالـ Gamebreaker لم تكتمل بعد.
- لم يتم إنشاء APK أو اختبار الأداء على جهاز Android.

## التحقق المطلوب قبل إصدار Android
افتح المشروع في Unreal 5.7، ابنِ Editor target، استورد النماذج، اربط الحركات والـ Blueprints، ثم اختبر مباراة كاملة 5v5 على جهاز Android. يجب مقارنة نتائج اللعب وسلوك الكرة والـ AI مع نسخة Godot الأصلية قبل اعتماد النقل.
