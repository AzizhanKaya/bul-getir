# Bul-Getir: Final Raporu

## 1. Proje künyesi

| Alan | Bilgi |
| --- | --- |
| Proje adı | Bul-Getir: Kampüs Kayıp Eşya İlan Uygulaması |
| Ders | Mobile Programming, 2026–2027 Güz |
| Ekip | 1 kişi (tüm roller proje yürütücüsünde) |
| Proje yürütücüsü | Azizhan Kaya, 1306220029 |
| Platform | iOS ve Android (Flutter 3.50) |
| Veri saklama | SQLite (cihazda) + Firebase (uzak sunucu): ikisi birlikte |
| GitHub | [github.com/AzizhanKaya/bul-getir](https://github.com/AzizhanKaya/bul-getir) (public) |
| Firebase projesi | `bul-getir-app` (Spark planı, Firestore bölgesi eur3) |

## 2. Amaç

Kampüste kaybolan bir eşyanın sahibine tek bir uygulamadan, en kısa sürede ulaşmasını sağlamak. Bugün WhatsApp grupları, Instagram hesapları, panolar ve güvenlik birimi arasında dağınık duran kayıp eşya duyuruları Bul-Getir'de aranabilir ilanlara dönüşür. Benzer bir ilan eklendiğinde ilgili kişiye bildirim gider, taraflar telefon numarası paylaşmadan uygulama içinden mesajlaşır.

## 3. Kapsamın gerçekleşmesi

### Temel özellikler (8/8)

| Özellik | Planlanan | Gerçekleşen |
| --- | --- | --- |
| Giriş / kayıt | Okul e-postasıyla hesap | ✅ `…edu.tr` zorunlu, şifre sıfırlama, e-posta doğrulama gönderimi |
| İlan oluşturma | Kayıp/Bulundu, başlık, kategori, açıklama, tarih | ✅ Doğrulamalı form, taslak kaydetme, düzenleme, silme, "teslim edildi" ile kapatma |
| Fotoğraf | Kamera veya galeri | ✅ Yüklemeden önce 900–1280 px'e sıkıştırma, EXIF/GPS temizleme, tam ekran görüntüleme |
| Konum | Haritada işaretleme | ✅ Gerçek kampüs binalarından hızlı seçim, sürüklenebilir harita, "konumumu kullan" |
| Liste ve arama | Kategori, tür, tarih filtresi | ✅ Türkçe karakter bağımsız arama, durum ve sıralama filtresi, arama geçmişi, ilan haritası |
| Çevrimdışı kullanım | SQLite + eşitleme | ✅ Arayüz yalnızca SQLite'tan okur, bekleyen değişiklikler bağlantı gelince gönderilir |
| Bildirim | Eşleşme ve mesaj bildirimi | ✅ Yerel bildirimler, bildirim merkezi, FCM jeton kaydı, push için Cloud Function |
| Mesajlaşma | İlan sahibiyle iletişim | ✅ Gerçek zamanlı sohbet, okunmamış sayıları, çevrimdışı gönderim kuyruğu |

### Ek özellikler (3/3, "zaman kalırsa" listesi)

| Özellik | Gerçekleşen |
| --- | --- |
| Akıllı eşleştirme | ✅ Kategori, kelime, tarih ve konuma göre puanlama; detayda "Benzer ilanlar" (yüzdeyle), yeni ilanda karşı tarafa bildirim |
| QR etiket | ✅ Etiket oluşturma, yazdırılabilir kart olarak paylaşma, okutma (kamera, galeri, elle giriş), sahibine haber verip sohbet başlatma |
| Karanlık tema | ✅ Sistem / Açık / Koyu |

Kapsamda olmayan ama eklenenler: favoriler, ilan şikâyeti, ilan paylaşma, ilanlar haritası, uygulama ikonu ve açılış ekranı.

### Kapsamdan sapmalar

| Plan | Değişiklik | Neden |
| --- | --- | --- |
| Google Maps | OpenStreetMap (`flutter_map`) | Google Maps SDK faturalandırma hesabına bağlı API anahtarı istiyor; işlev aynı |
| Fotoğraflar Cloud Storage'da | Gerçek projede sıkıştırılarak Firestore'da | Ücretsiz Spark planında yeni projeler için Storage kovası açılamıyor. Kod Storage'ı da destekliyor, emülatörde Storage kullanılıyor |
| FCM ile push | Uygulama açıkken yerel bildirim; push için Cloud Function hazır | Cloud Functions dağıtımı Blaze planı istiyor |

## 4. Ders şartlarının karşılanması

| Şart | Karşılanma |
| --- | --- |
| Proje başlığı, kapsam ve iş planı dokümanı | [kapsam-ve-is-plani.md](kapsam-ve-is-plani.md) |
| Proje yürütücüsü ve organizasyon şeması | [organizasyon-semasi.md](organizasyon-semasi.md) |
| Public GitHub reposu, ekip üyelerinin katkısı | Tek kişilik ekip; tüm commit'ler proje yürütücüsünün hesabında |
| Haftalık ilerleme raporu | [haftalik-raporlar/](haftalik-raporlar/) |
| Halkla ilişkiler ve tanıtım | LinkedIn paylaşımı, [taslak](tanitim/linkedin-paylasimi.md) |
| SQLite ve uzak sunucu | İkisi birlikte: SQLite (10 tablo) + Firebase Auth/Firestore/Storage/Messaging |
| Ön prototip ve final sunumu | Final sunumu ve demo videosu |
| Final raporu | Bu doküman |

## 5. Teknik özet

* **Mimari:** Arayüz → Repository katmanı → SQLite; eşitleme servisi SQLite ile Firestore arasında çift yönlü çalışır. Ayrıntılar: [mimari.md](mimari.md).
* **SQLite tabloları:** `items`, `users`, `categories`, `favorites`, `conversations`, `messages`, `notifications`, `tags`, `settings`, `search_history`.
* **Firestore koleksiyonları:** `users` (+ `inbox`), `items`, `photos`, `conversations` (+ `messages`), `tags`, `reports`.
* **Güvenlik:** Her koleksiyon için sahiplik ve alan doğrulaması yapan kurallar, 31 emülatör testiyle doğrulanır.
* **Kod büyüklüğü:** `app/lib` altında 96 Dart dosyası (~17.500 satır), 32 test dosyası (~4.750 satır).

## 6. Test özeti

| Test | Sayı |
| --- | --- |
| Birim + widget testi | 266 |
| Uçtan uca test (simülatör + Firebase emülatörü) | 1 senaryo, 8 adım |
| Güvenlik kuralı testi | 31 |
| Cloud Functions testi | 5 |
| Elle simülatör senaryosu (iki cihazla) | 24 |

Ayrıntılar ve test sırasında düzeltilen hatalar: [test-raporu.md](test-raporu.md).

## 7. Ekran görüntüleri

| | | |
| --- | --- | --- |
| ![Tanıtım](ekran-goruntuleri/00-tanitim.png) | ![Giriş](ekran-goruntuleri/01-giris.png) | ![Kayıp](ekran-goruntuleri/02-kayip-listesi.png) |
| Tanıtım | Giriş | Kayıp ilanları |
| ![Bulundu](ekran-goruntuleri/03-bulundu-listesi.png) | ![Detay](ekran-goruntuleri/04-ilan-detayi.png) | ![Benzer ilanlar](ekran-goruntuleri/05-ilan-detayi-harita.png) |
| Bulundu ilanları | İlan detayı | Konum ve benzer ilanlar |
| ![Harita](ekran-goruntuleri/06-ilan-haritasi.png) | ![Form](ekran-goruntuleri/07-yeni-ilan-formu.png) | ![Bildirimler](ekran-goruntuleri/08-bildirimler.png) |
| İlanlar haritası | Yeni ilan | Bildirim merkezi |
| ![Profil](ekran-goruntuleri/09-profil.png) | ![Mesajlar](ekran-goruntuleri/10-mesajlar.png) | ![Sohbet](ekran-goruntuleri/11-sohbet.png) |
| Profil | Mesajlar | Sohbet |
| ![QR etiket](ekran-goruntuleri/12-qr-etiket.png) | | |
| QR etiket | | |

## 8. Ekip, roller ve performans raporu

Ekip tek kişiden oluştuğu için organizasyon şemasındaki beş rolün tamamı proje yürütücüsündedir. Haftalık kayıtlar [organizasyon-semasi.md](organizasyon-semasi.md) ve [haftalık raporlarda](haftalik-raporlar/) tutulur.

| Rol | Sorumlu | Tamamlanan işler | Başarı |
| --- | --- | --- | --- |
| Proje yönetimi | Azizhan Kaya | Kapsam, iş planı, organizasyon şeması, haftalık raporlar, final raporu | Tamamlandı |
| Mobil geliştirme | Azizhan Kaya | 23 ekran, tema, kamera, harita, bildirim, QR | Tamamlandı |
| Veri ve sunucu | Azizhan Kaya | SQLite şeması, eşitleme motoru, Firebase kurulumu, güvenlik kuralları, Cloud Functions | Tamamlandı |
| Test ve dokümantasyon | Azizhan Kaya | 300+ otomatik test, simülatör testleri, README, mimari ve test raporu | Tamamlandı |
| Halkla ilişkiler | Azizhan Kaya | LinkedIn tanıtım paylaşımı | Final haftasında yapılacak |

## 9. Geliştirme süreci

* Geliştirme, iş planındaki sırayı izleyen 47 commit ile özellik özellik yapıldı: altyapı ve veri modeli → giriş ve ilan → liste, arama ve harita → eşitleme → mesajlaşma ve bildirim → QR etiket → test ve düzeltmeler.
* Her özellik `flutter analyze` (sorunsuz) ve `flutter test` (tümü geçti) koşulu sağlandıktan sonra commit'lendi.
* Kullanılan araçlar: Flutter SDK, Xcode ve iOS simülatörü, Firebase CLI ve Emulator Suite, AXe (simülatör otomasyonu), Git/GitHub. Kodlama ve test sürecinde yapay zekâ kodlama asistanı Claude Code kullanıldı; bu commit'ler `Co-Authored-By` satırıyla işaretlidir.

## 10. Karşılaşılan sorunlar ve çözümler

| Sorun | Çözüm |
| --- | --- |
| Flutter 3.50'de Material, `material_ui` adlı ayrı pakete taşındı; bazı paketler hâlâ eski içe aktarmayı kullanıyor | Uygulama `material_ui` ile yazıldı, eski paketler için `MaterialUiCompatibilityBridge` kullanıldı |
| Firebase iOS SDK emülatör yapılandırmasında açılışta çöktü | Geçerli biçimde demo yapılandırması, emülatör ve gerçek proje ayarları ayrıldı |
| Spark planında Cloud Storage yok | Fotoğraflar sıkıştırılıp Firestore'da saklanıyor; Storage desteği kodda korunuyor |
| İki cihaz arasında mesaj ve bildirim testi | İki iOS simülatörü aynı anda, farklı hesaplarla çalıştırıldı |
| Cihaz saatine bağlı eşitleme hataları | `updatedAt` sunucu saatiyle yazılıyor ve kuralla zorunlu tutuluyor |

## 11. Kısıtlar ve gelecek çalışmalar

* **Push bildirimi:** Blaze planına geçilip `functions/` dağıtılırsa uygulama kapalıyken de bildirim gider. Gerçek cihazda bunun için APNs anahtarı da gerekir.
* **Mağaza yayını:** App Store ve Google Play yayını için geliştirici hesabı gerekir (opsiyonel şart).
* **Görüntü benzerliği:** Fotoğraflardan yapay zekâ ile eşleştirme, kapsam dışı bırakılan ileri sürüm fikri olarak duruyor.
* **Okul sistemi:** Öğrenci bilgi sistemiyle entegrasyon ve güvenlik biriminin yönetici paneli yapılabilir.

## 12. Süreç boyunca üretilen dosyalar

| Dosya / klasör | İçerik |
| --- | --- |
| `README.md` | Proje tanıtımı, çalıştırma ve test komutları |
| `docs/kapsam-ve-is-plani.md` | Proje başlığı, kapsam, iş planı, riskler, tanıtım planı |
| `docs/organizasyon-semasi.md` | Organizasyon şeması ve performans kaydı |
| `docs/haftalik-raporlar/` | Haftalık ilerleme raporları |
| `docs/mimari.md` | Mimari, veri modeli, eşitleme, bildirim akışı, güvenlik |
| `docs/test-raporu.md` | Otomatik ve elle yapılan testler, düzeltilen hatalar |
| `docs/tanitim/linkedin-paylasimi.md` | Tanıtım paylaşımı taslağı |
| `docs/ekran-goruntuleri/` | 13 ekran görüntüsü |
| `app/` | Flutter uygulaması, birim/widget testleri, uçtan uca test |
| `firebase/` | Güvenlik kuralları, indeksler, kural testleri |
| `functions/` | Cloud Functions (TypeScript) |
| `scripts/` | Emülatör örnek veri betiği |
| `app/assets/branding/` | Uygulama ikonunun SVG kaynağı |
| 1. sunum (Keynote) | Proje amacı, kapsam, ekran taslağı, mimari, ekip ve iş planı |
