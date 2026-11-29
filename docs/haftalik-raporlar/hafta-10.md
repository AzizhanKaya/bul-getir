# 10. Hafta İlerleme Raporu

**Proje:** Bul-Getir: Kampüs Kayıp Eşya İlan Uygulaması
**Proje yürütücüsü:** Azizhan Kaya (1306220029)
**Aşama:** Altyapı, temel özellikler, bildirim ve mesajlaşma (iş planındaki 7–12. hafta işleri)

## Bu hafta yapılanlar

- Flutter 3.50 projesi `app/` klasörüne eklendi. Sunumdaki renk diliyle (lacivert, Kayıp turuncu, Bulundu mavi) açık ve koyu tema, uygulama ikonu ve açılış ekranı hazırlandı.
- SQLite şeması (10 tablo) ve Repository katmanı yazıldı. Arayüz verileri yalnızca SQLite'tan okuyor.
- Firebase projesi (`bul-getir-app`) kuruldu:
  - E-posta/şifre girişi etkinleştirildi, Firestore veritabanı eur3 bölgesinde açıldı.
  - Güvenlik kuralları ve indeksler yüklendi.
- SQLite–Firestore eşitleme motoru tamamlandı: çevrimdışı oluşturulan ilanlar bağlantı gelince gönderiliyor.
- Temel özellikler tamamlandı:
  - Giriş/kayıt
  - İlan oluşturma (kamera/galeri, harita ile konum)
  - Liste, arama, filtreler ve ilan haritası
  - Mesajlaşma ve bildirimler
- Ek özellikler tamamlandı: akıllı eşleştirme, QR etiket, karanlık tema.
- Testler:
  - 266 birim/widget testi ve 1 uçtan uca test yazıldı.
  - 31 güvenlik kuralı testi ve 5 Cloud Functions testi yazıldı.
  - İki iOS simülatörüyle mesajlaşma ve bildirim akışı elle test edildi.
- README, mimari dokümanı, test raporu ve final raporu taslağı yazıldı.

## Performans kaydı

| Hafta | Rol | Yapan | Tamamlanan görev | Durum |
| --- | --- | --- | --- | --- |
| 10 | Mobil geliştirme | Azizhan Kaya | Flutter projesi, tema, 3 sekmeli kabuk, 23 ekran | Tamamlandı |
| 10 | Mobil geliştirme | Azizhan Kaya | İlan formu, kamera/galeri, harita ile konum seçimi | Tamamlandı |
| 10 | Mobil geliştirme | Azizhan Kaya | Liste, arama, filtreler, ilan haritası | Tamamlandı |
| 10 | Mobil geliştirme | Azizhan Kaya | Mesajlaşma, bildirimler, akıllı eşleştirme, QR etiket | Tamamlandı |
| 10 | Veri ve sunucu | Azizhan Kaya | SQLite şeması ve SQLite–Firestore eşitleme motoru | Tamamlandı |
| 10 | Veri ve sunucu | Azizhan Kaya | Firebase projesi, güvenlik kuralları, indeksler, Cloud Functions | Tamamlandı |
| 10 | Test ve dokümantasyon | Azizhan Kaya | 303 otomatik test, iki simülatörle uçtan uca test | Tamamlandı |
| 10 | Test ve dokümantasyon | Azizhan Kaya | README, mimari, test raporu, final raporu | Tamamlandı |
| 10 | Halkla ilişkiler | Azizhan Kaya | LinkedIn paylaşım taslağı | Tamamlandı (yayın finalde) |

## Karşılaşılan sorunlar

- **Material paketi:** Flutter 3.50'de Material ayrı pakete (`material_ui`) taşındı. Uygulama yeni pakete göre yazıldı, henüz geçmemiş paketler için uyumluluk köprüsü kullanıldı.
- **Storage:** Ücretsiz Spark planında Cloud Storage kovası açılamıyor. Fotoğraflar sıkıştırılıp Firestore'da saklanıyor.
- **Harita:** Google Maps faturalandırma hesabı istediği için OpenStreetMap (`flutter_map`) kullanıldı. Kampüs binalarının koordinatları OpenStreetMap'ten alındı.
- **Push bildirimi:** Uygulama kapalıyken push için Cloud Function hazır, ancak dağıtımı Blaze planı istiyor. Uygulama açıkken bildirimler yerel olarak gösteriliyor.

## Gelecek hafta hedefleri

- Gerçek iPhone'da kamera, QR okutma ve bildirim testi
- Final sunumunun hazırlanması
- Demo videosunun çekilmesi
- LinkedIn tanıtım paylaşımı

## Tanıtım

- LinkedIn paylaşım taslağı hazırlandı ([taslak](../tanitim/linkedin-paylasimi.md)). Paylaşım final sürümüyle birlikte yapılacak.
