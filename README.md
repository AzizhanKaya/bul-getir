# Bul-Getir 🔎

Kampüste kaybolan ve bulunan eşyaları fotoğraflı ilanlarla buluşturan mobil uygulama.

**Ders:** Mobile Programming, 2026–2027 Güz
**Geliştirici:** Azizhan Kaya (1306220029)
**Platform:** iPhone öncelikli (Flutter; aynı kodla Android)

<p>
  <img src="docs/ekran-goruntuleri/03-bulundu-listesi.png" width="190" alt="Bulundu ilanları">
  <img src="docs/ekran-goruntuleri/05-eslesme-ekrani.png" width="190" alt="Eşleşme ekranı">
  <img src="docs/ekran-goruntuleri/04-ilan-detayi.png" width="190" alt="İlan detayı">
  <img src="docs/ekran-goruntuleri/11-sohbet.png" width="190" alt="Uygulama içi mesajlaşma">
</p>

## Özellikler

**Temel özellikler**

| Özellik | Ne yapar | Kullanılan mobil yetenek |
| --- | --- | --- |
| Giriş / kayıt | Okul e-postasıyla (`…edu.tr`) hesap, şifre sıfırlama | Firebase Authentication |
| İlan oluşturma | Kayıp veya Bulundu ilanı: başlık, kategori, açıklama, tarih; taslak kaydetme | Form ve doğrulama, SQLite |
| Fotoğraf | Kameradan veya galeriden, yüklemeden önce sıkıştırma | Kamera, galeri izni |
| Konum | Kampüs binalarından hızlı seçim, haritada işaretleme, "konumumu kullan" | GPS, OpenStreetMap |
| Liste ve arama | Kategori, tür, tarih, durum filtresi; Türkçe karakter bağımsız arama; arama geçmişi | Liste, arama, SQLite |
| Çevrimdışı kullanım | İlanlar cihazda saklanır, internet gelince eşitlenir | SQLite + Firestore |
| Bildirim | Eşleşen ilan, yeni mesaj, QR etiket okutulması | Yerel bildirim, Firebase Cloud Messaging |
| Mesajlaşma | İlan sahibiyle gerçek zamanlı yazışma, telefon numarası paylaşmadan | Cloud Firestore |

**Ek özellikler**

- **Akıllı eşleştirme:** Kategori, ortak kelime, tarih ve konuma göre benzer ilanları yüzdeyle önerir ve ilan sahiplerine bildirim gönderir.
- **QR etiket:** Eşyana yapıştırdığın QR'ı okutan kişi sana haber verir ve sohbet başlatır.
- **Karanlık tema:** Sistem, Açık ve Koyu seçenekleri.
- **Görsel kimlik:** iPhone'un kendi uygulamaları çizgisinde iOS tasarımı (SF Pro, gruplu listeler, SF Symbols ikonları, tek vurgu mavisi); ayrıntılar [docs/gorsel-kimlik.md](docs/gorsel-kimlik.md) ve [DESIGN.md](DESIGN.md).
- **Diğerleri:** İlanlar haritası, favoriler, ilan şikâyeti, "teslim edildi" ile ilan kapatma.

## Teknolojiler

Flutter 3.50 · Dart 3.14 · SQLite (`sqflite`) · Firebase (Authentication, Cloud Firestore, Cloud Storage, Cloud Messaging, Cloud Functions) · `flutter_map` (OpenStreetMap) · `go_router` · `provider`

Mimari ayrıntıları için [docs/mimari.md](docs/mimari.md) dosyasına bakın.

## Çalıştırma

Gerekenler: Flutter 3.50+, Xcode (iOS için), Node.js ve Firebase CLI (emülatör için), Java 21 (emülatör için).

```bash
cd app
flutter pub get

# Gerçek Firebase projesine (bul-getir-app) bağlı çalıştırma
flutter run

# Yerel Firebase Emulator Suite ile çalıştırma (örnek verilerle)
firebase emulators:start --only auth,firestore,storage --project demo-bul-getir   # depo kökünde
node scripts/seed_emulator.mjs --reset                                          # depo kökünde
flutter run --dart-define=USE_EMULATOR=true
```

Emülatördeki örnek hesaplar (şifre `bulgetir123`): `ayse@ogr.iuc.edu.tr`, `mehmet@ogr.iuc.edu.tr`, `zeynep@ogr.iuc.edu.tr`, `elif@ogr.iuc.edu.tr`, `burak@ogr.iuc.edu.tr`. Ayrıntılar: [scripts/README.md](scripts/README.md).

## Testler

| Test | Sayı | Komut |
| --- | --- | --- |
| Birim ve widget testleri | 331 | `cd app && flutter test` |
| Uçtan uca test (simülatör + emülatör) | 1 senaryo | `cd app && flutter test integration_test -d <simülatör> --dart-define=USE_EMULATOR=true` |
| Firestore ve Storage güvenlik kuralları | 34 | `firebase emulators:exec --only firestore,storage --project demo-bul-getir "npm test --prefix firebase/test"` |
| Cloud Functions | 5 | `npm --prefix functions test` |

Test kapsamı ve elle yapılan simülatör testleri: [docs/test-raporu.md](docs/test-raporu.md).

## Proje yapısı

```
app/          Flutter uygulaması (lib/, test/, integration_test/)
firebase/     Firestore ve Storage güvenlik kuralları, indeksler, kural testleri
functions/    Cloud Functions (bildirim push)
scripts/      Emülatöre örnek veri yükleme betiği
docs/         Proje dokümanları, raporlar ve ekran görüntüleri
```

## Dokümanlar

- [Kapsam ve iş planı](docs/kapsam-ve-is-plani.md)
- [Gereksinimler, iş takip çizelgesi ve B planı](docs/gereksinimler.md)
- [Organizasyon şeması ve performans kaydı](docs/organizasyon-semasi.md)
- [Mimari ve teknik tasarım](docs/mimari.md)
- [Görsel kimlik](docs/gorsel-kimlik.md) · [Tasarım sistemi (DESIGN.md)](DESIGN.md) · [Görsel üretim prompt'ları](docs/gorsel-uretim-promptlari.md)
- [Test raporu](docs/test-raporu.md)
- [Final raporu](docs/final-raporu.md)
- [Haftalık raporlar](docs/haftalik-raporlar/)
- [Ekran görüntüleri](docs/ekran-goruntuleri/)

## Proje durumu

- [x] Kapsam ve iş planı (6. hafta)
- [x] Altyapı: Flutter projesi, SQLite şeması, Firebase kurulumu
- [x] Temel özellikler: ilan, fotoğraf, konum, liste ve arama, eşitleme
- [x] Bildirim ve mesajlaşma
- [x] Ek özellikler: akıllı eşleştirme, QR etiket, karanlık tema
- [x] Görsel kimlik ve iOS yeniden tasarımı (eşleşme ekranı dahil)
- [x] Logo, uygulama ikonu ve 12 illüstrasyon (Higgsfield · Recraft V4.1, palete uyarlanmış)
- [x] Testler ve dokümantasyon
- [x] Tanıtım ve anlatım videoları
- [ ] Final sunumu ve LinkedIn tanıtım paylaşımı

## Tanıtım

- [Tanıtım videosu (YouTube)](https://www.youtube.com/watch?v=3p5OvPFH3Dc)
- LinkedIn: proje sonunda paylaşılacak ([taslak](docs/tanitim/linkedin-paylasimi.md))
