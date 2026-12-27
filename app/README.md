# Bul-Getir — Flutter uygulaması

Proje açıklaması, özellikler ve dokümanlar için depo kökündeki [README](../README.md) dosyasına bakın.

## Hızlı başlangıç

```bash
flutter pub get
flutter run                                   # gerçek Firebase projesi (bul-getir-app)
flutter run --dart-define=USE_EMULATOR=true   # yerel Firebase Emulator Suite
```

| `--dart-define` | Varsayılan | Etkisi |
| --- | --- | --- |
| `USE_EMULATOR` | `false` | Auth, Firestore ve Storage emülatörlerine bağlanır (`demo-bul-getir`) |
| `EMULATOR_HOST` | iOS'ta `127.0.0.1`, Android'de `10.0.2.2` | Emülatör adresi (gerçek cihazda bilgisayarın yerel ağ IP'si verilir) |
| `USE_STORAGE` | emülatörde `true` | Fotoğrafları Cloud Storage'a yükler; kapalıysa Firestore'da sıkıştırılmış saklar |

## Testler

```bash
flutter analyze
flutter test                                                          # birim + widget
flutter test integration_test -d <simülatör> --dart-define=USE_EMULATOR=true   # uçtan uca
```

## Klasörler

```
lib/
├── main.dart, app.dart, app_services.dart   Başlatma, tema, servislerin bağlanması
├── core/      config, theme, router, utils, ortak widget'lar
├── data/      models, local (SQLite), remote, repositories, sync
└── features/  auth, list, items, map, chat, notifications, matching, profile, tags, shell
test/
├── unit/      Saf mantık ve SQLite (sqflite_common_ffi) testleri
├── widget/    Ekran testleri (Firebase'siz sahte servislerle)
└── helpers/   Ortak test ortamı
integration_test/  Simülatörde gerçek uygulama + emülatör
```
