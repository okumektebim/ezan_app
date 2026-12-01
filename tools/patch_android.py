#!/usr/bin/env python3
"""flutter create sonrası Android projesini bu uygulama için ayarlar.

Yaptıkları (tekrar çalıştırılabilir):
  1. AndroidManifest.xml: izinler, uygulama adı, bildirim ve sessiz mod alıcıları
  2. app/build.gradle(.kts): core library desugaring (flutter_local_notifications için)
  3. Kotlin dosyalarını (android_native/*.kt) MainActivity'nin yerine kopyalar
  4. res/raw sesleri, uygulama simgesi, widget ve bildirim düzenlerini kopyalar
  5. Sabit bildirim ve widget alıcılarını manifeste ekler
"""
import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ".")
APP_ID = "com.example.ezan_app"
APP_LABEL = "مۇئەززىن"

# ---------- 1) Manifest ----------
manifest = ROOT / "android/app/src/main/AndroidManifest.xml"
text = manifest.read_text(encoding="utf-8")

perms = [
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.SCHEDULE_EXACT_ALARM",
    "android.permission.RECEIVE_BOOT_COMPLETED",
    "android.permission.VIBRATE",
    "android.permission.ACCESS_NOTIFICATION_POLICY",
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.ACCESS_FINE_LOCATION",
]
missing = [p for p in perms if p not in text]
if missing:
    block = "\n".join(f'    <uses-permission android:name="{p}"/>' for p in missing)
    text = re.sub(r"(<manifest[^>]*>)", r"\1\n" + block, text, count=1)

text = re.sub(r'android:label="[^"]*"', f'android:label="{APP_LABEL}"', text, count=1)

receivers = """
        <receiver android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
        <receiver android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
            </intent-filter>
        </receiver>
        <receiver android:name=".SilentReceiver" android:exported="false"/>
        <receiver android:name=".BootReceiver" android:exported="false">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
            </intent-filter>
        </receiver>
"""
if "SilentReceiver" not in text:
    text = text.replace("</application>", receivers + "    </application>", 1)

status_receivers = f"""
        <receiver android:name=".StatusReceiver" android:exported="false">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.TIME_SET"/>
                <action android:name="android.intent.action.TIMEZONE_CHANGED"/>
            </intent-filter>
        </receiver>
        <receiver android:name=".PrayerWidget" android:exported="true" android:label="{APP_LABEL}">
            <intent-filter>
                <action android:name="android.appwidget.action.APPWIDGET_UPDATE"/>
            </intent-filter>
            <meta-data android:name="android.appwidget.provider" android:resource="@xml/prayer_widget_info"/>
        </receiver>
"""
if "StatusReceiver" not in text:
    text = text.replace("</application>", status_receivers + "    </application>", 1)

manifest.write_text(text, encoding="utf-8")
print("Manifest güncellendi")

# ---------- 2) Gradle ----------
kts = ROOT / "android/app/build.gradle.kts"
groovy = ROOT / "android/app/build.gradle"
if kts.exists():
    g = kts.read_text(encoding="utf-8")
    if "isCoreLibraryDesugaringEnabled" not in g:
        g = g.replace("compileOptions {", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", 1)
    if "jvmTarget =" not in g:
        g = g.replace("android {", "android {\n    kotlinOptions {\n        jvmTarget = \"11\"\n    }", 1)
        g = g.replace("jvmTarget = JavaVersion.VERSION_11", "jvmTarget = JavaVersion.VERSION_11", 1)
    if "coreLibraryDesugaring(" not in g:
        g += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")\n}\n'
    kts.write_text(g, encoding="utf-8")
    print("build.gradle.kts güncellendi")
elif groovy.exists():
    g = groovy.read_text(encoding="utf-8")
    if "coreLibraryDesugaringEnabled" not in g:
        g = g.replace("compileOptions {", "compileOptions {\n        coreLibraryDesugaringEnabled true", 1)
    if "kotlinOptions" not in g:
        g = g.replace("android {", "android {\n    kotlinOptions {\n        jvmTarget = '11'\n    }", 1)
    if "coreLibraryDesugaring '" not in g:
        g += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'\n}\n"
    groovy.write_text(g, encoding="utf-8")
    print("build.gradle güncellendi")
else:
    sys.exit("android/app/build.gradle(.kts) bulunamadı")

# 6) Plug-in modülleri dahil tüm Kotlin görevlerini JVM 11'e eşitle.
root_kts = ROOT / "android/build.gradle.kts"
root_groovy = ROOT / "android/build.gradle"
if root_kts.exists():
    g = root_kts.read_text(encoding="utf-8")
    marker = "allprojects"
    block = '''\nsubprojects {
    afterEvaluate {
        if (extensions.findByName("android") != null) {
            tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
                kotlinOptions.jvmTarget = "11"
            }
        }
    }
}
'''
    if "tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>" not in g:
        g += block
    root_kts.write_text(g, encoding="utf-8")
elif root_groovy.exists():
    g = root_groovy.read_text(encoding="utf-8")
    block = '''\nsubprojects {
    afterEvaluate { project ->
        if (project.hasProperty("android")) {
            project.android.compileOptions {
                sourceCompatibility JavaVersion.VERSION_11
                targetCompatibility JavaVersion.VERSION_11
            }
            project.tasks.withType(org.jetbrains.kotlin.gradle.tasks.KotlinCompile).configureEach {
                kotlinOptions.jvmTarget = "11"
            }
        }
    }
}
'''
    if "tasks.withType(org.jetbrains.kotlin.gradle.tasks.KotlinCompile)" not in g:
        g += block
    root_groovy.write_text(g, encoding="utf-8")

# ---------- 3) Kotlin dosyaları ----------
dest = ROOT / "android/app/src/main/kotlin" / pathlib.Path(*APP_ID.split("."))
dest.mkdir(parents=True, exist_ok=True)
for kt in (ROOT / "android_native").glob("*.kt"):
    shutil.copy(kt, dest / kt.name)
print("Kotlin dosyaları kopyalandı:", dest)

# ---------- 4) Gömülü sesler (res/raw) ----------
raw_src = ROOT / "android_native/res/raw"
raw_dst = ROOT / "android/app/src/main/res/raw"
if raw_src.exists():
    raw_dst.mkdir(parents=True, exist_ok=True)
    count = 0
    for f in raw_src.iterdir():
        # Android kaynak adları küçük harf/rakam/_ olmalı; README.txt gibi dosyalar kopyalanmaz.
        if f.is_file() and re.fullmatch(r"[a-z0-9_]+\.[a-z0-9]+", f.name):
            shutil.copy(f, raw_dst / f.name)
            count += 1
    print(f"res/raw: {count} dosya kopyalandı")

# ---------- 5) Simgeler, widget ve bildirim düzenleri (mipmap, layout, drawable, xml) ----------
res_src = ROOT / "android_native/res"
res_dst = ROOT / "android/app/src/main/res"
copied = 0
for d in res_src.iterdir():
    if not d.is_dir() or d.name == "raw":  # raw yukarıda ayrıca işlendi
        continue
    for f in d.iterdir():
        if f.is_file():
            (res_dst / d.name).mkdir(parents=True, exist_ok=True)
            shutil.copy(f, res_dst / d.name / f.name)
            copied += 1
# Yeni Flutter şablonu adaptive-icon XML'i (mipmap-anydpi-v26) eklemişse, PNG'nin ezilmemesi için silinir.
for x in (res_dst / "mipmap-anydpi-v26").glob("ic_launcher*.xml"):
    x.unlink()
print(f"Kaynaklar: {copied} dosya kopyalandı (simge, widget, bildirim düzenleri)")
