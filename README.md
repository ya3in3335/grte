<p align="center"><img src="icon.png"/></p>

# Platformer 3D — نسخة أندرويد

لعبة منصات ثلاثية الأبعاد مبنية بمحرك **Godot 4.6**، محوّلة من نسخة PC إلى نسخة أندرويد
بأدوات تحكم باللمس.

الأصل: [Starter Kit 3D Platformer](https://github.com/KenneyNL/Starter-Kit-3D-Platformer)
من Kenney — الكود برخصة MIT والرسومات والأصوات برخصة CC0.

---

## كيفاش تجيب الـ APK

ما تحتاجش Godot ولا Android Studio ولا Blender على جهازك. كل push على `main`
يطلق بناء آلي في GitHub Actions ويخرج APK جاهز:

1. روح لتبويب **Actions** في هذا المستودع
2. افتح آخر تشغيل لـ **Build Android APK**
3. حمّل الـ artifact المسمّى **platformer-3d-apk**
4. فك الضغط وثبّت الـ APK على التيليفون (فعّل "تثبيت من مصادر غير معروفة")

تقدر تطلق البناء يدوياً من **Actions → Build Android APK → Run workflow**.

> الـ APK موقّع بمفتاح debug، يعني للتجربة الشخصية والـ sideload فقط — ماشي للنشر على Play Store.

## التحكم باللمس

| المنطقة | الوظيفة |
|---|---|
| النصف الأيسر من الشاشة | عصا تحكم ديناميكية للحركة — تظهر وين تحط صبعك |
| النصف الأيمن (سحب) | تدوير الكاميرا |
| الدائرة أسفل اليمين | القفز (دوس مرّتين للقفزة المزدوجة) |
| صبعين (pinch) | تقريب/تبعيد الكاميرا |

لوحة المفاتيح والـ gamepad باقيين يخدموا كيما كانوا على PC — ما تبدّل والو في الكود الأصلي
تاع اللاعب والكاميرا.

## واش تبدّل من نسخة PC

| الملف | التعديل |
|---|---|
| `scripts/touch_controls.gd` | **جديد** — كل منطق اللمس. يغذّي نفس الـ input actions الموجودة (`move_*`, `camera_*`, `jump`, `zoom_*`) عبر `Input.action_press()` |
| `scenes/touch_controls.tscn` | **جديد** — `CanvasLayer` فيها `Control` يرسم العصا وزرّ القفز بـ `_draw()` (بلا أي صورة) |
| `scenes/main.tscn` | إضافة `TouchControls` للمشهد الرئيسي |
| `project.godot` | محرّك العرض `gl_compatibility` (يخدم على التيليفونات القديمة)، اتجاه الشاشة `sensor_landscape`، ضغط textures بـ ETC2/ASTC، تعطيل MSAA على الموبايل، وتفعيل `emulate_touch_from_mouse` باش تجرّب اللمس بالفأرة على PC |
| `export_presets.cfg` | **جديد** — إعداد تصدير أندرويد: `arm64-v8a` + `armeabi-v7a`، وضع immersive |
| `.github/workflows/android.yml` | **جديد** — يثبّت Godot 4.6.3 + export templates + Android SDK، يصدّر الـ APK ويرفعه كـ artifact |

## التعديل محلياً (اختياري)

```bash
git clone https://github.com/ya3in3335/grte.git
```

حلّ المجلد في Godot 4.6، وشغّل المشهد `scenes/main.tscn`. بما أن
`emulate_touch_from_mouse` مفعّل، تقدر تجرّب أدوات اللمس بالفأرة مباشرة.

باش تبان أدوات اللمس على PC: اختر العقدة `TouchControls/Pad` وفعّل **Force Enabled**.

قيم تقدر تعدّلها من الـ Inspector على نفس العقدة:
`joystick_radius`, `joystick_dead_zone`, `look_sensitivity`, `zoom_sensitivity`,
`jump_button_radius`, `jump_button_margin`.

## الرخصة

الكود: MIT. الأصول (نماذج 3D، صور، أصوات): CC0 — من [Kenney](https://kenney.nl).
تفاصيل في [LICENSE.md](LICENSE.md).
