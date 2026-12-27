# 7–14. Hafta Toplu İlerleme Raporu

**Proje:** Bul-Getir: Kampüs Kayıp Eşya İlan Uygulaması
**Proje yürütücüsü:** Azizhan Kaya (1306220029)
**Aşama:** Altyapı, temel özellikler, bildirim ve mesajlaşma, test ve teslim (iş planındaki 7–14. hafta işleri)

> Bu haftalar için ayrı ayrı rapor yazılmadı. Bu toplu rapor 27 Aralık 2026'da, commit'lerin ilk atıldığı tarihlere bakılarak hazırlandı.

## Çalışma takvimi

| Tarih | Commit | Yapılan iş |
| --- | --- | --- |
| 21 Ekim 2026 | 3 | Tanıtım planı ve performans kaydı tablosu güncellendi |
| 14 Aralık 2026 | 84 | Uygulamanın geliştirilmesi, testler, dokümanlar ve görsel kimlik (aşağıda) |
| 27 Aralık 2026 | 2 | İnternet erişim denetimi, yeni örnek ilanlar ve fotoğraflar |

Kodlama iş planındaki gibi haftalara yayılmadı, 14 Aralık'ta yoğunlaştı. İşlerin sırası ise plana uydu.

## Yapılanlar (iş sırasıyla)

1. **Altyapı:** Flutter projesi, tema ve üç sekmeli yapı; SQLite şeması (10 tablo); Firebase emülatörü ve gerçek proje (`bul-getir-app`).
2. **Hesap ve profil:** Giriş, kayıt, şifre sıfırlama, tanıtım, profil, favoriler, taslaklar ve ayarlar ekranları.
3. **QR etiket:** Etiket oluşturma, paylaşma, okutma ve sahibine haber verme.
4. **Bildirim ve mesajlaşma:** Yerel bildirimler, bildirim merkezi, sohbet ekranları, benzer ilan bildirimi.
5. **İlanlar:** Kayıp ve Bulundu listeleri, arama ve filtre, ilan haritası, ilan formu, haritadan konum seçme, ilan detayı, şikâyet.
6. **Eşitleme ve sunucu:** Fotoğraf yükleme, SQLite–Firestore eşitleme motoru, güvenlik kuralları, Cloud Functions, örnek veri betiği.
7. **Test ve belgeler:** Uçtan uca test, simülatör denemelerinde çıkan hataların düzeltilmesi, mimari dokümanı, test raporu, final raporu.
8. **Kod incelemesi:** Oturum, sohbet, fotoğraf ve bildirim jetonu hatalarının düzeltilmesi.
9. **Görsel kimlik:** Bütün ekranların yeni iOS tasarımına taşınması, eşleşme ekranı, iki inceleme turu, logo ve 12 illüstrasyon.
10. **Son düzeltmeler (27 Aralık):** Çevrimdışı durumunun gerçek internet erişimiyle belirlenmesi, 15 örnek ilan, tanıtım ve anlatım videoları.

## Test durumu (27 Aralık 2026)

331 birim ve widget testi, 34 güvenlik kuralı testi, 5 Cloud Functions testi ve 1 uçtan uca test var. Ayrıntılar: [test-raporu.md](../test-raporu.md).

## Performans kaydı

| Hafta | Rol | Yapan | Tamamlanan görev | Durum |
| --- | --- | --- | --- | --- |
| 7–14 | Proje yönetimi | Azizhan Kaya | Tanıtım planı ve performans kaydı düzeni, final raporu | Tamamlandı |
| 7–14 | Mobil geliştirme | Azizhan Kaya | Flutter projesi, tema, 3 sekmeli kabuk, 24 ekran | Tamamlandı |
| 7–14 | Mobil geliştirme | Azizhan Kaya | İlan formu, kamera/galeri, harita ile konum seçimi | Tamamlandı |
| 7–14 | Mobil geliştirme | Azizhan Kaya | Liste, arama, filtreler, ilan haritası | Tamamlandı |
| 7–14 | Mobil geliştirme | Azizhan Kaya | Mesajlaşma, bildirimler, akıllı eşleştirme, QR etiket | Tamamlandı |
| 7–14 | Mobil geliştirme | Azizhan Kaya | Görsel kimlik ve iOS arayüz yenilemesi | Tamamlandı |
| 7–14 | Veri ve sunucu | Azizhan Kaya | SQLite şeması ve SQLite–Firestore eşitleme motoru | Tamamlandı |
| 7–14 | Veri ve sunucu | Azizhan Kaya | Firebase projesi, güvenlik kuralları, indeksler, Cloud Functions | Tamamlandı |
| 7–14 | Test ve dokümantasyon | Azizhan Kaya | 370 otomatik test ve 1 uçtan uca test, iki simülatörle elle test | Tamamlandı |
| 7–14 | Test ve dokümantasyon | Azizhan Kaya | README, mimari, test raporu, ekran görüntüleri | Tamamlandı |
| 7–14 | Halkla ilişkiler | Azizhan Kaya | Tanıtım ve anlatım videoları, LinkedIn paylaşım taslağı | Tamamlandı |

## Karşılaşılan sorunlar

- **Material paketi:** Flutter 3.50'de Material ayrı pakete (`material_ui`) taşındı. Uygulama yeni pakete göre yazıldı, henüz geçmemiş paketler için uyumluluk köprüsü kullanıldı.
- **Storage:** Ücretsiz Spark planında Cloud Storage kovası açılamıyor. Fotoğraflar sıkıştırılıp Firestore'da saklanıyor.
- **Harita:** Google Maps faturalandırma hesabı istediği için OpenStreetMap (`flutter_map`) kullanıldı.
- **Push bildirimi:** Uygulama kapalıyken push için Cloud Function hazır, ancak dağıtımı Blaze planı istiyor. Uygulama açıkken bildirimler yerel olarak gösteriliyor.

## Kalan işler

- Gerçek iPhone'da kamera, QR okutma ve bildirim testi
- Final sunumu
- LinkedIn tanıtım paylaşımı ([taslak](../tanitim/linkedin-paylasimi.md))
