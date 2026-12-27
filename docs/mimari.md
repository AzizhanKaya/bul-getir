# Bul-Getir: Mimari ve Teknik Tasarım

Bu doküman uygulamanın katmanlarını, veri modelini, SQLite–Firebase eşitleme mantığını ve bildirim akışını anlatır. Kapsam ve iş planı için [kapsam-ve-is-plani.md](kapsam-ve-is-plani.md) dosyasına bakın.

## 1. Teknoloji yığını

| Katman | Teknoloji | Not |
| --- | --- | --- |
| Uygulama | Flutter 3.50, Dart 3.14 | Material 3 (`material_ui` paketi), açık ve koyu tema |
| Durum yönetimi | `provider` + `ChangeNotifier` | Servisler `AppServices` içinde oluşturulur |
| Yönlendirme | `go_router` | Üç sekmeli kabuk (`StatefulShellRoute`), derin bağlantı `bulgetir://app/...` |
| Yerel veritabanı | SQLite (`sqflite`) | Arayüzün tek okuma kaynağı, çevrimdışı çalışma |
| Uzak sunucu | Firebase Authentication, Cloud Firestore, Cloud Storage, Cloud Messaging | Emülatörle yerel test |
| Harita ve konum | `flutter_map` (OpenStreetMap), `geolocator` | API anahtarı gerektirmez |
| Kamera ve galeri | `image_picker` | Fotoğraflar yüklenmeden önce küçültülür |
| QR | `qr_flutter` (üretme), `mobile_scanner` (okutma) | |
| Bildirim | `flutter_local_notifications`, `firebase_messaging` | |

> **Harita kararı:** Kapsam dokümanında Google Maps yazıyordu. Google Maps SDK, faturalandırma hesabına bağlı bir API anahtarı istediği için OpenStreetMap karolarını kullanan `flutter_map` seçildi. İşlev aynı: ilanın yerini haritada işaretleme ve ilanları haritada görme.

## 2. Katmanlar

```
┌──────────────────────────────────────────────────────────┐
│ Arayüz (features/*)                                      │
│  Kayıp · Bulundu · Profil sekmeleri, ilan formu, detay,  │
│  harita, mesajlar, bildirimler, QR etiketler             │
└───────────────┬──────────────────────────────────────────┘
                │ Stream / Future
┌───────────────▼──────────────────────────────────────────┐
│ Repository katmanı (data/repositories)                   │
│  ItemRepository · ChatRepository · NotificationRepository │
│  TagRepository · ReportRepository · AuthController        │
└──────┬─────────────────────────────────────┬─────────────┘
       │ önce yerel yazma                    │ eşitleme
┌──────▼──────────────┐            ┌─────────▼─────────────┐
│ SQLite (data/local) │◀──────────▶│ SyncService           │
│ AppDatabase + DAO   │  pull/push │ Firestore + Storage   │
└─────────────────────┘            └───────────────────────┘
```

* **Arayüz yalnızca SQLite'tan okur.** Her liste `AppDatabase.watch()` ile açılan bir akışı dinler; ilgili tablo değişince sorgu yeniden çalışır ve ekran kendiliğinden güncellenir.
* **Yazma önce SQLite'a yapılır** (`sync_status = pending`). Ardından `SyncService.requestSync()` çağrılır. İnternet yoksa kayıt kuyrukta bekler, bağlantı gelince gönderilir.
* **Sunucudaki kayıt esas alınır.** Firestore'dan gelen kayıt, yerelde gönderilmemiş bir değişiklik yoksa SQLite'taki kaydın üzerine yazılır (`ItemDao.upsertFromServer`).

## 3. Veri modeli

### SQLite tabloları

| Tablo | Amaç | Önemli alanlar |
| --- | --- | --- |
| `items` | İlan önbelleği, taslaklar, bekleyen değişiklikler | `id`, `type`, `title`, `category`, `event_date`, `lat`, `lng`, `photo_url`, `local_photo_path`, `status`, `owner_id`, `sync_status`, `is_deleted`, `is_draft` |
| `users` | Oturum açan kullanıcı (çevrimdışı açılış) | `id`, `name`, `email` |
| `categories` | Sabit kategori listesi | `id`, `name`, `sort_order` |
| `favorites` | Yalnızca cihazda tutulan favoriler | `user_id`, `item_id` |
| `conversations` | Sohbet listesi ve son mesaj | `other_user_name`, `last_message`, `unread_count` |
| `messages` | Son mesajlar, gönderilmeyi bekleyen mesajlar | `conversation_id`, `sender_id`, `text`, `sync_status` |
| `notifications` | Uygulama içi bildirim merkezi | `kind`, `title`, `body`, `is_read` |
| `tags` | Kullanıcının QR etiketleri | `label`, `note`, `sync_status` |
| `settings` | Tema, bildirim tercihleri, son eşitleme zamanı | `key`, `value` |
| `search_history` | Son 10 arama | `query`, `used_at` |

### Firestore koleksiyonları

| Koleksiyon | İçerik |
| --- | --- |
| `users/{uid}` | Ad, e-posta, FCM jetonları |
| `users/{uid}/inbox/{id}` | Kullanıcıya gönderilen bildirimler (eşleşme, QR okutma) |
| `items/{id}` | İlanlar; `keywords` arama için, `deleted` silinen ilanlar için işaret |
| `photos/{id}` | Cloud Storage kullanılamadığında sıkıştırılmış fotoğraf (base64) |
| `conversations/{id}` + `messages/{id}` | İki kullanıcı arasındaki sohbet ve mesajlar |
| `tags/{id}` | QR etiketler |
| `reports/{id}` | İlan şikâyetleri |

İlan kimliği istemcide (`uuid`) üretilir. Böylece çevrimdışı oluşturulan ilanın kimliği sunucuya gönderildikten sonra da değişmez.

## 4. Eşitleme (SQLite ⇄ Firestore)

`FirestoreSyncService` (`app/lib/data/sync/`) iki yönlü çalışır:

**Gönderme (push)**
1. Kullanıcı ilanı kaydeder → `ItemRepository.save()` kaydı SQLite'a `pending` olarak yazar ve `requestSync()` çağırır.
2. Bekleyen kayıtlar sırayla, tek seferde bir işlem olacak şekilde gönderilir (aynı anda gelen istekler birleştirilir).
3. Fotoğraf varsa önce yüklenir: emülatörde Cloud Storage, gerçek projede (ücretsiz Spark planı) 900 px JPEG'e sıkıştırılıp Firestore `photos/{id}` belgesine yazılır. Yeniden kodlama EXIF/GPS bilgisini de siler.
4. İlan Firestore'a yazılır; `updatedAt` alanı sunucu saatidir (`serverTimestamp`), güvenlik kuralı da bunu zorunlu kılar. Böylece cihaz saatine güvenmeden "son çekmeden beri değişenler" sorgulanabilir.
5. Yazma başarılı olunca kayıt `synced` olur. Gönderim sırasında kullanıcı ilanı tekrar düzenlediyse kayıt `pending` kalır ve yeniden gönderilir.
6. Hata olursa kayıt `error` olarak işaretlenir ve artan bekleme süresiyle tekrar denenir. Her ağ çağrısının zaman aşımı vardır.

**Çekme (pull)**
1. İlk açılışta (veya son çekme 14 günden eskiyse) son 300 ilan çekilir.
2. Sonra `updatedAt > son çekme zamanı` sorgusu gerçek zamanlı dinlenir; gelen değişiklikler `ItemDao.upsertFromServer` ile SQLite'a yazılır.
3. Yerelde gönderilmemiş değişikliği olan kaydın üzerine yazılmaz. Başka cihazda silinen ilan (`deleted: true`) yerelden de kaldırılır.
4. Son çekme zamanı SQLite `settings` tablosunda (`sync.items.lastPull`) tutulur.

**Bağlantı**
* Bağlantı, `connectivity_plus` olayları ve düzenli bir internet erişim denemesiyle izlenir ("Wi-Fi bağlı ama internet yok" durumu da yakalanır). Çevrimdışıyken listelerin üstünde şerit görünür, bekleyen ilanların yanında bulut simgesi çıkar.
* Bağlantı gelince kuyruk otomatik gönderilir.
* Firestore'un kendi çevrimdışı önbelleği kapatılmıştır; tek önbellek SQLite'tır.

## 5. Akıllı eşleştirme

`ItemMatcher` (saf Dart, birim testli) bir Kayıp ilanını Bulundu ilanlarıyla (veya tersi) puanlar:

| Ölçüt | Ağırlık |
| --- | --- |
| Aynı kategori | 0,35 |
| Ortak anahtar kelime (Türkçe karakterler sadeleştirilir) | en çok 0,30 |
| Tarih yakınlığı (bulunma tarihi kaybolmadan önce olamaz) | en çok 0,20 |
| Konum yakınlığı (koordinat veya yer adı) | en çok 0,15 |

0,55 ve üstü "benzer ilan" sayılır. İlan detayında "Benzer ilanlar" bölümü yerel önbellekten hesaplanır. Yeni ilan sunucuya gönderildiğinde `MatchService` Firestore'daki adayları puanlar ve eşleşen ilanların sahiplerine bildirim gönderir.

## 6. Bildirim akışı

```
Gönderen cihaz ──yazar──▶ users/{alıcı}/inbox/{id}
                                 │
          ┌──────────────────────┴───────────────────────┐
          ▼                                              ▼
Alıcı cihaz (uygulama açıkken)              Cloud Function (Blaze planı)
inbox'ı dinler → SQLite notifications        onInboxCreated → FCM push
→ yerel bildirim
```

* Eşleşme ve QR okutma bildirimleri gelen kutusu üzerinden gider.
* Yeni mesaj bildirimi, sohbet dinleyicisinden üretilir (açık olan sohbet için bildirim gösterilmez).
* Bildirim kimlikleri belirlenimlidir (ör. `match_<ilan>_<ilan>`), aynı bildirim iki kez gösterilmez.
* Cloud Functions yalnızca Blaze planında dağıtılabildiği için uygulama onsuz da çalışacak şekilde tasarlandı. `functions/` klasöründeki `onInboxCreated` fonksiyonu, Blaze planına geçilirse uygulama kapalıyken de FCM push gönderir.
* iOS simülatöründe APNs olmadığı için FCM jetonu alınamaz; bu durum yakalanır ve yerel bildirimler çalışmaya devam eder.

## 7. Güvenlik

* Kayıt yalnızca `…edu.tr` uzantılı okul e-postasıyla yapılır.
* Firestore kuralları (`firebase/firestore.rules`, 29 emülatör testiyle doğrulanır):
  * İlanı yalnızca sahibi oluşturup düzenleyebilir. Alan türleri ve uzunlukları denetlenir (başlık 1–80 karakter, `type` yalnızca `lost`/`found`).
  * Sohbetleri ve mesajları yalnızca iki katılımcı okuyabilir. Mesajlar düzenlenemez ve silinemez.
  * Gelen kutusuna yazan kişi kendini gönderen olarak belirtmek zorundadır. Alıcı yalnızca okundu bilgisini değiştirebilir.
  * Kullanıcı profilindeki e-posta, oturum açılan hesabın e-postasıyla aynı olmalıdır.
  * Şikâyetler `<ilan>_<kullanıcı>` kimliğiyle yazılır ve kimse tarafından okunamaz.
* Storage kuralları: yalnızca 5 MB altı JPEG, yükleyenin kimliği meta veride zorunlu (5 test).
* Telefon numarası istenmez; iletişim yalnızca uygulama içi mesajlaşmayla yapılır.
* İlanlar şikâyet edilebilir (`reports` koleksiyonu).

## 8. Klasör yapısı

```
app/lib/
├── main.dart, app.dart, app_services.dart
├── core/        config, theme, router, utils, ortak widget'lar
├── data/
│   ├── models/        Item, Category, AppUser, Conversation, ChatMessage, AppNotification, QrTag
│   ├── local/         AppDatabase (şema), DAO'lar, LocalPhotoStore
│   ├── remote/        FirebasePhotoService (Storage + Firestore yedeği), fotoğraf sıkıştırma
│   ├── repositories/  Item, Chat, Notification, Tag, Report, Auth, Settings
│   └── sync/          SyncService, FirestoreSyncService, ağ izleme, eşitleme kuralları
└── features/    auth, list, items, map, chat, notifications, matching, profile, tags, shell

firebase/        Firestore/Storage güvenlik kuralları, indeksler, kural testleri
functions/       Cloud Functions (TypeScript): gelen kutusu → FCM push
scripts/         Emülatöre örnek veri yükleyen betik
```

## 9. Ortamlar

| Ortam | Nasıl çalıştırılır | Firebase |
| --- | --- | --- |
| Gerçek proje | `flutter run` | `bul-getir-app` (Spark planı, eur3) |
| Yerel test | `flutter run --dart-define=USE_EMULATOR=true` | Emulator Suite, `demo-bul-getir` |
