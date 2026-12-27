# Bul-Getir: Test Raporu

**Tarih:** 14 Aralık 2026 (yeniden tasarım sonrası); otomatik test sayıları 27 Aralık 2026'da güncellendi
**Test ortamı:** macOS 26, Xcode 26.3, Flutter 3.50.3, iPhone 17 Pro ve iPhone 17 simülatörleri (iOS 26), Firebase Emulator Suite ve gerçek Firebase projesi (`bul-getir-app`)

## 1. Özet

| Test türü | Sayı | Sonuç |
| --- | --- | --- |
| Birim testleri (`app/test/unit`) | 203 | Geçti |
| Widget testleri (`app/test/widget`) | 128 | Geçti |
| Uçtan uca entegrasyon testi (`app/integration_test`) | 1 senaryo, 8 adım | Geçti (simülatörde 7 sn) |
| Firestore güvenlik kuralı testleri (`firebase/test`) | 29 | Geçti |
| Storage güvenlik kuralı testleri | 5 | Geçti |
| Cloud Functions testleri (`functions/src`) | 5 | Geçti |
| Statik analiz (`flutter analyze`) | – | Sorun yok |
| Elle simülatör testi | 24 senaryo | 24 başarılı (aşağıda) |
| Tasarım incelemesi (bağımsız) | 25 ekran, 2 düzeltme turu | Düzeltmeler uygulandı (bölüm 6) |

## 2. Otomatik testler

### Birim testleri

| Dosya | Test | Kapsam |
| --- | --- | --- |
| `matcher_test.dart` | 8 | Eşleştirme puanı, aynı tür/sahip/kapalı ilan dışlama, Türkçe karakter sadeleştirme, sıralama |
| `item_dao_test.dart` | 11 | SQLite ilan ekleme, filtreler, taslak, bekleyen kayıt, sunucu birleştirme, favori, arama geçmişi |
| `firestore_sync_service_test.dart` | 22 | Eşitleme motoru: gönderme, çekme, çakışma, silme işareti, hata ve tekrar deneme (sahte uzak kaynakla) |
| `sync_policy_test.dart` | 13 | Eşitleme kararları (yerel mi sunucu mu kazanır) |
| `photo_codec_test.dart` | 9 | Fotoğraf küçültme, JPEG kodlama, Firestore boyut sınırı |
| `item_filter_test.dart` | 20 | Liste filtre modeli, tarih kısayolları, etkin filtre sayısı |
| `item_form_rules_test.dart` | 15 | İlan formu doğrulama kuralları |
| `chat_dao_test.dart` | 9 | Sohbet ve mesaj önbelleği, okunmamış sayıları |
| `chat_notification_rules_test.dart` | 11 | Hangi mesajın bildirim üreteceği (açık sohbet, kendi mesajı vb.) |
| `notification_dao_test.dart` | 7 | Bildirim merkezi, tekrar eklenmeme, okundu işaretleme |
| `match_notifications_test.dart` | 7 | Eşleşme bildirimlerinin kime ve nasıl gideceği |
| `tag_dao_test.dart`, `tag_repository_test.dart`, `tag_link_test.dart` | 30 | QR etiket veri katmanı ve bağlantı ayrıştırma |
| `report_repository_test.dart` | 5 | Şikâyet gönderme, zaman aşımı |
| `item_repository_test.dart` | 2 | Taslak yayımlanınca ve ilan düzenlenince oluşturulma zamanı |
| `auth_controller_test.dart` | 5 | Çıkış öncesi işlemler, kayıtta ve ad değiştirmede ad doğrulama |
| `router_redirect_test.dart` | 5 | Açılış, tanıtım ve giriş yönlendirmeleri, hedef sayfanın korunması |
| `network_monitor_test.dart` | 3 | İnternet erişiminin kopması ve geri gelmesi |
| Diğer (`location_utils`, `pin_layout`, `item_texts`, `category_icon`) | 21 | En yakın kampüs binası, harita pinleri, metinler, ikon seçimi |

SQLite testleri `sqflite_common_ffi` ile bellekte gerçek bir SQLite veritabanı üzerinde çalışır.

### Widget testleri

Giriş/kayıt formları, tanıtım ekranı, Kayıp/Bulundu listeleri, harita, ilan formu, ilan detayı, konum seçici, sohbet bileşenleri, bildirim merkezi, profil, ayarlar ve QR etiket kartı test edilir. Firebase gerektiren servisler sahte (fake) sınıflarla değiştirilir. Profil, giriş ve ayar ekranları 320×568 boyutunda ve 1,4× yazı ölçeğinde, açık ve koyu temada taşma olmadan çizildiği için ayrıca denetlenir.

### Uçtan uca test

`app/integration_test/app_flow_test.dart` gerçek uygulamayı iOS simülatöründe Firebase Emulator Suite'e karşı çalıştırır:

1. Tanıtım ekranını atlar, örnek kullanıcıyla giriş yapar.
2. Emülatördeki ilanların Firestore'dan SQLite'a eşitlenip listede göründüğünü doğrular.
3. "kulak" aramasının yalnızca "Beyaz kablosuz kulaklık" ilanını bulduğunu doğrular (Türkçe karakter bağımsız arama).
4. İlan detayında akıllı eşleştirmenin "Beyaz kulaklık kutusu" ilanını önerdiğini doğrular.
5. Bulundu sekmesine geçer.
6. Yeni bir Bulundu ilanı yayınlar.
7. "İlan yayınlandı" mesajını bekler.
8. İlanın birkaç saniye içinde Firestore'a eşitlendiğini sunucudan okuyarak doğrular.

## 3. Elle yapılan simülatör testleri

İki simülatör aynı anda kullanıldı: iPhone 17 Pro'da "Ayşe", iPhone 17'de "Zeynep" hesabı. Böylece mesajlaşma ve bildirimler iki cihaz arasında denendi. Dokunma ve yazma işlemleri AXe aracıyla, ekran görüntüleri `simctl` ile alındı.

| # | Senaryo | Beklenen | Sonuç |
| --- | --- | --- | --- |
| 1 | İlk açılış | Logolu açılış ekranı, ardından 3 adımlı tanıtım | ✅ |
| 2 | Tanıtım → Giriş | "Başlayın" giriş ekranına götürür, tanıtım tekrar gösterilmez | ✅ |
| 3 | Okul e-postası dışında kayıt | "Okul e-postanızı kullanın" hatası | ✅ (widget testi) |
| 4 | Giriş | Örnek hesapla giriş, bildirim izni istenir | ✅ |
| 5 | Kayıp listesi | 7 açık ilan (güncel örnek veri), sunumdaki kart düzeni (solda görsel, sağda başlık ve yer) | ✅ |
| 6 | Fotoğrafsız ilan ikonu | Başlığa göre ikon (şemsiye, priz, kulaklık) | ✅ (test sırasında düzeltildi) |
| 7 | İlan detayı | Bilgi satırları, açıklama, mini harita, benzer ilanlar (%91) | ✅ |
| 8 | İlan haritası | Gerçek kampüs binaları üzerinde renkli pinler, pin → önizleme kartı | ✅ (koordinatlar düzeltildi) |
| 9 | Koyu tema | Ayarlar → Koyu; tüm ekranlar okunaklı | ✅ |
| 10 | Çıkış ve tekrar giriş | Onay penceresi, giriş ekranına dönüş, veriler yeniden eşitlenir | ✅ |
| 11 | Yeni ilan: galeriden fotoğraf | Fotoğraf seçici açılır, seçilen görsel forma gelir | ✅ |
| 12 | Yeni ilan: kategori, açıklama, kampüs yeri | Yemekhane seçilince mini harita ve yer tarifi dolar | ✅ |
| 13 | Yayınla | "İlan yayınlandı", fotoğraf yüklenir, ilan eşitlenir | ✅ |
| 14 | Eşleşme bildirimi (ilan sahibi) | "Eşleşme bulundu" yerel bildirimi anında gelir | ✅ |
| 15 | Eşleşme bildirimi (karşı taraf) | Zeynep'in bildirim merkezinde "Benzer bir ilan eklendi" | ✅ |
| 16 | Bildirime dokunma | İlgili ilanın detayı açılır, fotoğraf diğer cihazda da görünür | ✅ |
| 17 | Mesaj gönderme | Zeynep yazar, Ayşe'ye anında bildirim gelir | ✅ |
| 18 | Sohbet listesi ve cevap | Okunmamış rozeti, ilan başlığı, karşılıklı mesajlar iki cihazda eşzamanlı | ✅ |
| 19 | Profil rozeti | Okunmamış mesaj ve bildirim toplamı | ✅ (çift sayma düzeltildi) |
| 20 | QR etiket oluşturma | Etiket kartı (QR + eşya adı + not), paylaş/kaydet | ✅ |
| 21 | QR okutma (kamerasız cihaz) | "Kamera kullanılamıyor" → Fotoğraflardan seçin / Kodu elle girin | ✅ (simülatör uyarısı iyileştirildi) |
| 22 | Etiketi bulan kişi | "Bu eşyanın sahibi var" kartı, sahibin yalnızca adı ve notu görünür | ✅ |
| 23 | Sahibine haber verin | Sohbet açılır, ilk mesaj gider, sahibine bildirim gelir | ✅ |
| 24 | Gerçek Firebase (emülatörsüz) | Giriş, fotoğraflı ilan, Firestore'da ilan ve sıkıştırılmış fotoğraf (900 px) | ✅ |

## 4. Test sırasında bulunan ve düzeltilen hatalar

| Hata | Düzeltme | Commit |
| --- | --- | --- |
| Firebase iOS SDK, emülatör için verilen sahte API anahtarı biçimini kabul etmeyip açılışta çöküyordu | Geçerli biçimde (39 karakter) yer tutucu değerler | `Emülatör için Firebase ayarları iOS formatına uyarlandı` |
| Bölüm başlıklarında "Bildirimler" → "BILDIRIMLER" (Türkçe İ hatası) | Türkçe büyük harf dönüşümü | `Bölüm başlıklarında Türkçe büyük harf…` |
| Aynı ilanı tekrar şikâyet etmek güvenlik kuralına takılıyordu | `reports` için güncelleme kuralı ve belge kimliği denetimi | `Şikâyetin tekrar gönderilebilmesi için…` |
| Harita, kampüsün kenarındaki ağaçlık alanda açılıyordu | OpenStreetMap'teki gerçek bina koordinatları | `Kampüs konumları gerçek bina koordinatlarıyla…` |
| Şemsiye ilanında saat, şarj aletinde kulaklık ikonu | Başlıktaki kelimeye göre ikon seçimi | aynı commit |
| Profil rozeti yeni mesajı iki kez sayıyordu | Rozette mesaj bildirimleri hariç tutuluyor | `Profil sekmesi rozetinde…` |
| Simülatörde galeriden QR okuma "başka görsel dene" diyordu | Açıklayıcı mesaj ve elle giriş penceresi | `Galeriden QR okuma desteklenmediğinde…` |

## 5. Kod incelemesi ve sonradan düzeltilen hatalar

Bağımsız bir kod incelemesi modüller arası hataları aradı. Bulunanlar düzeltildi ve testlerle korundu:

* Yeni açılan sohbette karşı tarafın mesajlarının görünmemesi (dinleyici yeniden başlatılıyor, kural sohbet kimliğine dayanıyor)
* Kayıtta adın e-posta önekiyle ezilmesi
* Oturum açma/kapama geçişlerinin sıraya alınmaması
* Başka cihazda değişen fotoğrafın eski kopyasının yeniden yüklenmesi
* Çıkışta bildirim jetonunun bir sonraki hesaba geçmesi
* Taslaktan yayımlanan ilanın eski tarihte kalması
* Sohbet kimliğinin başka bir kullanıcı çifti tarafından önceden alınabilmesi
* İlk açılışta sunucu çekmesi başarısız olursa listenin 15 saniye boş kalması (artık 2 ve 5 saniyede yeniden deneniyor)

## 6. Tasarım incelemesi

Yeni görsel kimlik iPhone 17 Pro simülatöründe açık ve koyu temada 25 ekranla incelendi. Bulunan ve düzeltilenler:

* Eşleşme ekranında yüzde ile fotoğrafın çakışması
* Eşleşme bandında yer tutucunun fotoğrafı kapatması
* Yer bilgisi olmayan ilanda kategori adının yer gibi gösterilmesi
* Koyu temada fotoğraf üstündeki durum çubuğunun okunmaması
* SF başlıklarında eski harf aralıkları
* Koyu temada dolu düğmelerin kontrastının 4,5:1'in altında kalması
* Formda iki ayrı yayınla eylemi
* Fotoğrafsız ilan detayında ikonun düğmelerle çakışması
* Profilde ikinci bir mavi tonu

## 7. Bilinen kısıtlar

- **Simülatörde test edilemeyenler:** kamera ile fotoğraf ve QR okutma (gerçek cihazda çalışır; simülatörde galeri ve elle giriş kullanılır) ve FCM push (APNs yok; yerel bildirimler çalışır).
- **Uygulama kapalıyken push bildirimi:** Cloud Function'ın dağıtılması gerekir, bu da Blaze planı ister. Spark planında bildirimler uygulama açıkken ve açılışta gelir.
- **Fotoğraf saklama:** Spark planında Cloud Storage kovası açılamadığı için fotoğraflar gerçek projede sıkıştırılarak Firestore'da saklanır.
- **Android:** Kodda Android izinleri ve derin bağlantı tanımlı, ancak bu makinede Android SDK olmadığı için Android cihazda test edilmedi.
