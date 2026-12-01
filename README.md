# Ezan Uygulaması (Flutter, Uygurca)

Diyanet hesaplama yöntemiyle namaz vakti bildirimi (giriş/hesap gerekmez), kıble, beyaz gün ve Pazartesi/Perşembe oruç hatırlatıcısı, Ramazan uyarıları, vakitte sessize alma. Telefon, tablet ve bilgisayar için uyumlu düzen. Arayüz tamamen Uygurca ve sağdan sola.

> Bu kod burada derlenip çalıştırılmadı. İlk çalıştırmada küçük düzeltmeler gerekebilir.

## Özellikler

- **Vakitler (giriş gerekmez):** Ücretsiz, anahtarsız Aladhan servisi, `method=13` (Diyanet hesaplama yöntemi) ve `calendarMethod=DIYANET` (Diyanet Hicri takvimi). Konum GPS veya şehir+ülke adıyla seçilir. Bu ay + gelecek ay çekilir, 7 gün önbelleğe alınır, çevrimdışı eski veriyle çalışır. **Diyanet'in yayınladığı tablonun kendisi değildir**; 1-2 dk fark ve Hicri tarihte 1 gün fark olabilir (beyaz günleri etkiler). Sıradaki vakte geri sayım.
- **Her vakit için ayrı bildirim:** her vakit ayrı açılıp kapanır, vakitten 0/5/10/15/20/30 dk önce uyarı (imsak için 10-20-30 dk uyandırma dahil).
- **Bildirim sesi (Android):** her vakit için ayrı ses: varsayılan, uygulamaya gömülü ezan sesleri veya telefondan seçilen ses (Android zil sesi seçicisi). Önizleme (çal/durdur) ve "tüm vakitlere uygula" var. Aşağıda "Ezan sesleri" bölümüne bakın.
- **Cuma namazı:** Cuma öğle vaktinde "Cuma namazı" bildirimi, ek olarak X dk önce hatırlatma ve ayrı sessiz mod süresi.
- **Vakitte sessize alma (Android):** her vakit için ayrı aç/kapa ve süre. Detay aşağıda.
- **Kıble pusulası:** konumdan Kabe yönü (büyük daire hesabı), telefon kıbleye dönünce renk değişir ve titrer.
- **Hicri takvim ve aylık vakit tablosu:** beyaz günler ve Pazartesi/Perşembe işaretli.
- **Oruç hatırlatıcıları:** beyaz gün (Hicri 13-14-15) ve Pazartesi/Perşembe için bir gün önce akşam + sahur uyarısı.
- **Ramazan:** Hicri 9. ayda sahur ve iftar uyarısı.
- **Sabit vakit satırı (Android):** bildirim çubuğunda küçük camili simge durur; çubuğu aşağı çekince altı vakit tek satırda görünür (sıradaki vakit altın renkli), genişletince "Sıradaki vakit: ..." satırı da çıkar. Her vakitte ve gece yarısı kendini yeniler (uygulama kapalıyken de), telefon yeniden başlayınca geri gelir. Ayarlar → "Bildirim çubuğu ve widget"tan kapatılabilir. Bildirim iznine bağlıdır; Android 14+ kullanıcı bu bildirimi kaydırıp kapatabilir.
- **Ana ekran widget'ı (Android):** 4×2 boyutunda, bugünün altı vakti, sıradaki vakit (vurgulu) ve tarih. Ayarlar'daki "Ana ekrana widget ekle" düğmesi ya da ana ekranı uzun basıp Widget → Müezzin ile eklenir. Dokununca uygulama açılır. Veri, uygulama en az bir kez açıldığında hazırlanan 14 günlük vakitten gelir; 14 günden uzun açılmazsa "uygulamayı açın" yazar.
- **Zikirmatik (تەسبىھ):** 33/99/100/sınırsız hedef, titreşim.
- **Günlük namaz takibi** ve **mekruh vakitler** (yaklaşık 45 dk, tahmini).

### Henüz yok (Moslay/Bilal'de olanlardan)
Kur'an, hatim, zikir-dua metinleri, Esmaül Hüsna, ana ekran widget'ı, çoklu müezzin sesi. Kur'an/dua metinleri için doğrulanmış Uygurca kaynak gerekir; ses dosyaları için lisanslı kayıtlar gerekir.

## APK almak (bilgisayarınızda Flutter kurmadan)

1. github.com'da boş bir depo (repository) açın.
2. Bu zip'in içindekileri depoya yükleyin (`.github` klasörü dahil, "Add file → Upload files").
3. Depoda **Actions** sekmesi → **APK derle** → **Run workflow**.
4. 5-10 dk sonra bitince çalışmanın sayfasından **ezan-apk** dosyasını indirin, içinden `app-release.apk` çıkar. Telefonda "bilinmeyen kaynaklardan yükleme"ye izin verip kurun.

Derleme hata verirse Actions sayfasındaki hata günlüğünü bana gönderin, düzelteyim. (Kod henüz hiç derlenmedi, ilk denemede hata çıkması olasıdır.)

Kendi bilgisayarınızda derlemek isterseniz: Flutter + Android SDK kurulu olsun, proje klasöründe sırayla
`flutter create --org com.example --project-name ezan_app --platforms=android .`, `python3 tools/patch_android.py .`, `flutter pub get`, `flutter build apk --release`.

## Kurulum

```
flutter create --org com.example --project-name ezan_app ezan_app
# bu klasördeki lib/, assets/, android_native/ ve pubspec.yaml dosyalarını ezan_app içine kopyalayın
cd ezan_app && flutter pub get
```

Hesap/giriş yoktur. Uygulamada Ayarlar → Konum bölümünden "Şu anki konumu kullan"a basın veya şehir ve ülkeyi Latin harfleriyle yazın (örn. Istanbul / Turkey).

### Android
1. `android_native/MainActivity.kt` ve `SilentScheduler.kt` dosyalarını `android/app/src/main/kotlin/com/example/ezan_app/` içine kopyalayın (mevcut MainActivity.kt'nin yerine).
2. `android_native/AndroidManifest-snippet.xml` içindekileri `AndroidManifest.xml` dosyasına ekleyin (izinler, alıcılar, uygulama adı).
3. `android/app/build.gradle` içinde:
   ```
   android { compileOptions { coreLibraryDesugaringEnabled true } }
   dependencies { coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4' }
   ```

### iOS / macOS
`Info.plist` içine konum açıklaması ekleyin:
`NSLocationWhenInUseUsageDescription` = "Kıble yönünü hesaplamak için konumunuz kullanılır."
iOS aynı anda en fazla 64 bildirim kabul eder, bu yüzden 7 günlük bildirim kurulur. iOS uygulamaların telefonu otomatik sessize almasına izin vermez, bu özellik yalnızca Android'dedir.

### Bilgisayar (Windows/Linux/macOS/Web)
Düzen otomatik uyum sağlar (≥1100 px geniş yan menü). Bildirim zamanlama yalnızca Android, iOS ve macOS'ta çalışır. Web ve Windows/Linux'ta vakitler, takvim ve zikirmatik çalışır ama bildirim gelmez. Kıble pusulası sensörsüz cihazda yalnızca derece gösterir. Web'de Aladhan'ın tarayıcı isteklerine (CORS) izin verdiği denenmelidir.

## Ezan sesleri

- **Gömülü sesler:** ses dosyalarınızı derlemeden ÖNCE `android_native/res/raw/` klasörüne koyun. Adları `ezan_` ile başlamalı, küçük harf/rakam/alt çizgi olmalı (`ezan_1.mp3`, `ezan_sabah.ogg`). `tools/patch_android.py` bunları Android projesine kopyalar, `keep.xml` release derlemede silinmelerini önler. GitHub ile derliyorsanız dosyaları depoya aynı klasöre yükleyin. Kayıtların kullanım hakkı size ait olmalı.
- **Telefondan seçme:** Android'in zil sesi seçicisini açar. Kendi ezan dosyanızı telefondaki `Notifications` (veya `Ringtones`) klasörüne kopyalarsanız listede görünür.
- Android'de bildirim sesi kanala bağlıdır; sesi değiştirince yeni kanal kullanılır, eski ses ayarı bildirimleri etkilemez.
- Sınırlar: bazı telefonlar uzun bildirim seslerini keser (30-60 sn güvenli). Sesi telefonun bildirim ses seviyesi ve "Rahatsız Etmeyin" modu belirler. iPhone'da bu özellik yok (gömülü ses ancak Xcode'da eklenir ve en fazla 30 sn).

## Sessiz mod nasıl çalışır (Android)

Dart tarafı her vakit için bir pencere (başlangıç, bitiş) hesaplar, Kotlin tarafı bunları `AlarmManager` ile kurar. Pencere başlayınca "Rahatsız Etmeyin: yalnızca alarmlar" açılır, bitince eski ayar geri yüklenir. Telefon yeniden başlarsa `BootReceiver` alarmları tekrar kurar.
- Ayarlar'dan "Rahatsız Etmeyin" erişimi verilmelidir. Verilmezse yalnızca titreşim moduna geçilir.
- Android, kesin alarm iznini (SCHEDULE_EXACT_ALARM) kullanıcıdan isteyebilir.
- Üreticilerin pil tasarrufu bazı telefonlarda alarmları geciktirebilir. Uygulamayı pil kısıtlamasından muaf tutun.

## Uygurca arayüz

- Tüm metinler `lib/l10n/ug.dart` içinde (Android tarafındaki bildirim kanalı adı ve widget'ın ilk yer tutucu metinleri `android_native/` altında). **Çeviriler ana dili Uygurca olan biri tarafından gözden geçirilmeli.**
- Uygulama adı: `android:label="مۇئەززىن"`, iOS'ta `CFBundleDisplayName`.
- Logo ve süsleme (`lib/widgets/brand.dart`) Id Kah Camii tipi mimariden esinlenen özgün çizimlerdir. Gerçek cami fotoğrafı için `assets/images/header.jpg` ekleyin (telif/lisans size ait olmalı).

## Bilinen sınırlar

- Vakitler konumun saat dilimindedir; telefonun saat diliminden farklı bir konum seçerseniz bildirim saatleri kayar.
- Bildirimler uygulama her açıldığında 7 gün için yeniden kurulur. 7 günden uzun açmazsanız biter (arka plan yenileme eklenebilir).
- Aladhan yanıt alanları (`timings.Fajr`, `date.hijri.day` vb.) buradan test edilemedi; ilk çalıştırmada gerçek yanıtla doğrulayın. Vakitleri Diyanet'in sitesindeki tabloyla karşılaştırın.
