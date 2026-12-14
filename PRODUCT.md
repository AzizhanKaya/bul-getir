# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

Yalnızca iPhone (iPad hedeflenmez; iPad'de uyumluluk modunda çalışır). Android'e aynı kodla çıkar.

## Users

İstanbul Üniversitesi-Cerrahpaşa Avcılar Yerleşkesi'ndeki öğrenciler, akademik ve idari personel ile kampüs güvenlik birimi.

İki ana durum vardır:

- **Kaybeden:** Eşyasını az önce kaybetmiştir (kulaklık, öğrenci kartı, cüzdan, anahtar). Telefonundan, çoğu zaman binalar arasında yürürken ve tedirgin hâlde ilan açar ya da bulunan eşyalara bakar.
- **Bulan:** Bir eşya bulmuştur; yardım etmek ister ama vakti azdır. Fotoğrafı çekip yeri işaretler ve birkaç saniyede ilan girer.

Sonrasında iki taraf uygulama içinden yazışır ve kampüste buluşup eşyayı teslim eder.

## Product Purpose

Kaybolan eşyanın sahibine tek bir uygulamadan, en kısa sürede ulaşması. Bugün WhatsApp grupları, Instagram hesapları, panolar ve güvenlik birimi arasında dağınık duran, aranamayan duyuruları aranabilir ve eşleştirilebilir ilanlara dönüştürür.

Başarı ölçüsü: eşyanın sahibine dönmesi ve ilanın "Teslim edildi" olarak kapanması.

## Positioning

- Yalnızca kampüs topluluğu: `…edu.tr` okul e-postası zorunlu.
- Akıllı eşleştirme: yeni bir Bulundu ilanı, benzer Kayıp ilanının sahibine kendiliğinden bildirim olarak gider (ve tersi).
- İletişim telefon numarası paylaşmadan, yalnızca uygulama içi mesajlaşmayla.
- QR etiket: eşyaya önceden yapıştırılan kod, bulan kişiyi doğrudan sahibine bağlar.

## Operating Context

- Tek elle, yürürken, kampüs içinde ve dışında; derslik, kütüphane, yemekhane, spor salonu gibi yerlerde.
- Bazı binalarda bağlantı zayıf; uygulama çevrimdışı çalışır ve bağlantı gelince eşitler.
- Teslim, kampüste kalabalık bir noktada yüz yüze yapılır (yemekhane girişi, güvenlik noktası).
- Demo ve final sunumu iPhone simülatöründe ve ekran kaydıyla yapılır.

## Capabilities and Constraints

- **Özellikler:**
  - Giriş/kayıt, şifre sıfırlama
  - Kayıp/Bulundu ilanı (fotoğraf, kategori, tarih, kampüs yeri veya harita konumu), taslak
  - Liste, arama, filtre, ilan haritası
  - İlan detayı, benzer ilanlar, favori, şikâyet, "Teslim edildi"
  - Mesajlaşma, bildirim merkezi
  - QR etiket oluşturma ve okutma
  - Profil, ayarlar (tema: sistem/açık/koyu)
- **Teknik:**
  - Flutter 3.50 (`material_ui` paketi), SQLite + Firebase (Spark planı).
  - Harita OpenStreetMap karolarıyla gösterilir.
  - Arayüz dili yalnızca Türkçe.
- **Terimler:** "Kayıp", "Bulundu", "İlan", "Teslim edildi", "QR etiket", "Benzer ilanlar".

## Brand Commitments

- Ad: **Bul-Getir**.
- Ana yapı: üç alt sekme, **Kayıp / Bulundu / Profil** (1. sunumdaki ekran taslağı).
- Hitap: **"siz"** (resmî, kurumsal ama sıcak). Öğrenciler kadar personel ve güvenlik birimine de uygun.
- Önceki renkler (lacivert, turuncu, mavi) bağlayıcı değildir; görsel kimlik sıfırdan kurulur.
- **Görsel yön tercihi (kalıcı):** Kategorinin standardı, kusursuz işçilikle. Uygulama, iPhone'un kendi uygulamalarının yanında yabancı durmamalı. Kalite çıtası: Apple'ın kendi uygulamaları (Bul, Hatırlatıcılar, Cüzdan) ve Türk ilan uygulamaları (Sahibinden, letgo).
- Tasarım şunlar gibi görünmemeli: çocuksu/oyuncak gibi, devlet dairesi gibi soğuk, sıradan şablon uygulama, süslü ve okunması zor.
- Ürünün akılda kalacak anı **eşleşme anıdır**.
- Varsayılan kullanım sahnesi gündüz, dışarıda (kampüste); açık görünüm öncelikli, koyu görünüm tam desteklenir.
- İllüstrasyonlar ve logo Higgsfield ile üretilecek. Tasarım prompt'ları ve yer tutucuları sağlar. Üretim en sona bırakılır: her görsel için model, prompt ve kredi maliyeti kullanıcıya sunulur, onay almadan üretilmez.

## Evidence on Hand

- Gerçek kullanıcı verisi, referans veya istatistik yoktur; uydurulmaz.
- Emülatördeki örnek ilanlar ve kişiler (Ayşe, Mehmet, Zeynep) sentetik demo verisidir.
- Kampüs bina adları ve koordinatları OpenStreetMap'ten alınmıştır.

## Product Principles

1. **Bir dakikada ilan.** Bulan kişinin zamanı azdır: fotoğraf, yer, gönder.
2. **Güven önce gelir.** Okul e-postası, gizli telefon numarası, şikâyet; arayüz güvenilir ve resmî durur.
3. **Eşleşmeyi uygulama yapar.** Kullanıcı aramak zorunda kalmadan benzer ilan ona gelir.
4. **Her koşulda çalışır.** Bağlantı yokken de ilan açılır, okunur ve kuyruğa alınır.

## Accessibility & Inclusion

- Dinamik yazı boyutu ve VoiceOver etiketleri (Türkçe).
- Açık ve koyu görünüm eşit önemde.
- Kayıp/Bulundu ayrımı yalnızca renkle değil, ikon ve etiketle de taşınır.
- Dokunma hedefleri en az 44 pt.
