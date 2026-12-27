# Yerel geliştirme: Firebase Emulator Suite ve örnek veri

Uygulama gerçek bir Firebase projesi olmadan, bilgisayarda çalışan
**Firebase Emulator Suite** (Authentication, Firestore, Storage) ile denenebilir.
`demo-bul-getir` bir *demo* projesidir: giriş yapmak veya kart bilgisi vermek
gerekmez, hiçbir veri internete çıkmaz.

## Gereksinimler

- Node.js 22+ ve Firebase CLI (`npm install -g firebase-tools`)
- Java 21+ (Firestore/Storage emülatörleri için)
- Flutter SDK (uygulama için)

## 1. Emülatörleri başlatın

Depo kökünde:

```bash
firebase emulators:start --project demo-bul-getir
```

| Servis | Adres |
| --- | --- |
| Emülatör arayüzü | http://127.0.0.1:4000 |
| Authentication | 127.0.0.1:9099 |
| Firestore | 127.0.0.1:8080 |
| Storage | 127.0.0.1:9199 |

Kurallar `firebase/firestore.rules` ve `firebase/storage.rules` dosyalarından
yüklenir. `functions/` derlenmemişse Functions emülatörü bir uyarı yazar; diğer
emülatörler normal çalışır. Bildirim fonksiyonunu da emülatörde görmek için
önce `npm --prefix functions install && npm --prefix functions run build`
çalıştırın (emülatörde push gönderilmez, ileti günlüğe yazılır).

Veriyi kapanışta saklayıp sonraki açılışta geri yüklemek için:

```bash
firebase emulators:start --project demo-bul-getir \
  --import=firebase-export-demo --export-on-exit=firebase-export-demo
```

## 2. Örnek veriyi yükleyin

Emülatörler açıkken, ikinci bir terminalde (depo kökünde):

```bash
npm install --prefix scripts          # yalnızca ilk sefer
node scripts/seed_emulator.mjs         # ekle / güncelle (tekrar çalıştırılabilir)
node scripts/seed_emulator.mjs --reset # önce emülatördeki tüm veriyi sil
```

Betik yalnızca emülatöre ve `demo-*` projelerine yazar. Adresler
`FIRESTORE_EMULATOR_HOST` / `FIREBASE_AUTH_EMULATOR_HOST` ortam
değişkenleriyle değiştirilebilir (varsayılan `127.0.0.1:8080` / `127.0.0.1:9099`).

**Test hesapları** (şifre hepsinde `bulgetir123`):

| E-posta | Ad |
| --- | --- |
| ayse@ogr.iuc.edu.tr | Ayşe Yılmaz |
| mehmet@ogr.iuc.edu.tr | Mehmet Demir |
| zeynep@ogr.iuc.edu.tr | Zeynep Kaya |
| elif@ogr.iuc.edu.tr | Elif Şahin |
| burak@ogr.iuc.edu.tr | Burak Aydın |

**İlanlar** (son 10 güne yayılmış, 13'ünde harita konumu var):

| Tür | Başlık | Yer | Sahibi |
| --- | --- | --- | --- |
| Kayıp | Beyaz kablosuz kulaklık | Kütüphane 2. kat | Ayşe |
| Kayıp | Gri sırt çantası | Kantin | Burak |
| Kayıp | Kahverengi deri cüzdan | Yemekhane önü | Zeynep |
| Kayıp | Bilimsel hesap makinesi | B Blok, 105 numaralı amfi | Elif |
| Kayıp | Lacivert şemsiye | A Blok girişi | Mehmet |
| Kayıp | Mavi çelik termos | Spor Salonu, tribün | Elif |
| Kayıp | Laptop adaptörü | B Blok, 204 numaralı derslik | Ayşe |
| Kayıp | Siyah çerçeveli gözlük *(teslim edildi)* | Konferans Salonu | Mehmet |
| Bulundu | Öğrenci kartı | Yemekhane | Mehmet |
| Bulundu | Beyaz kulaklık kutusu | Kütüphane | Zeynep |
| Bulundu | Çelik kol saati | A Blok, zemin kat | Burak |
| Bulundu | Kırmızı yün atkı | B Blok, 2. kat | Elif |
| Bulundu | Mavi ipli anahtarlık | Spor Salonu | Zeynep |
| Bulundu | Koyu gri şişme mont | Kantin | Ayşe |
| Bulundu | Siyah fermuarlı cüzdan | Otopark girişi | Mehmet |

"Beyaz kablosuz kulaklık" (Ayşe, kayıp) ile "Beyaz kulaklık kutusu" (Zeynep, bulundu) eşleştirme
özelliğini göstermek için birbirine benzetilmiştir.

Her ilanın fotoğrafı vardır: `seed_photos/<ilan>.jpg` dosyaları, uygulamanın
Spark planındaki biçimiyle `photos/<ilanId>` belgesine base64 olarak yazılır
(`photoUrl: firestore://photos/<ilanId>?v=…`). Fotoğraflar
yapay zekâ ile üretilmiştir; ayrıntılar
[seed_photos/KAYNAKLAR.md](seed_photos/KAYNAKLAR.md) dosyasındadır.

Belgeler `Item.toFirestore()` ile birebir aynı alanlara sahiptir. `updatedAt`
sunucu saatiyle (yükleme anı) yazılır; böylece uygulamanın artımlı eşitlemesi
(`updatedAt > sonÇekim`) daha önce açılmış bir cihazda da yeni verileri görür.

## 3. Uygulamayı emülatöre bağlayın

```bash
cd app
flutter run --dart-define=USE_EMULATOR=true
```

- iOS Simülatörü bilgisayardaki `localhost`a doğrudan ulaşır.
- Android emülatöründe bilgisayar `10.0.2.2` adresindedir:
  `flutter run --dart-define=USE_EMULATOR=true --dart-define=EMULATOR_HOST=10.0.2.2`
- Gerçek cihazda bilgisayarın yerel ağ IP'sini verin ve `firebase.json`
  içindeki emülatör `host` değerlerini `0.0.0.0` yapın.
- Fotoğrafları Storage yerine Firestore'da saklamak için (Spark planı):
  `--dart-define=USE_STORAGE=false`

`app/lib/firebase_options.dart` şu an bir yer tutucudur
(`DefaultFirebaseOptions.isPlaceholder = true`); bu durumda uygulama
`USE_EMULATOR` verilmese de emülatöre bağlanır. Gerçek projeye geçmek için
`flutterfire configure` çalıştırın; dosya gerçek ayarlarla yeniden üretilir.

## Güvenlik kuralı testleri

```bash
npm install --prefix firebase/test     # yalnızca ilk sefer
firebase emulators:exec --only firestore,storage --project demo-bul-getir \
  "npm test --prefix firebase/test"
```

Komut emülatörleri kendisi başlatıp kapatır (açık bir emülatör varsa önce onu
durdurun; aynı portları kullanırlar).
