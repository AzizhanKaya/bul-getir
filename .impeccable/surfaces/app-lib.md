---
version: 1
slug: "app-lib"
primary_target: "app/lib"
related_targets: []
---

# Surface brief: Bul-Getir iOS uygulaması (tüm ekranlar)

- **Kapsam:** Flutter uygulamasının tüm ekranları (`app/lib`): sekmeler, ilan akışı, mesajlaşma, bildirimler, QR etiket, profil, ayarlar, giriş.
- **Mod:** Operate (iOS, uygulama).
- **Kitle ve iş:** PRODUCT.md'deki kaybeden/bulan; tek elle, gündüz, dışarıda.
- **Kısıtlar:** "siz" hitabı; Kayıp/Bulundu/Profil sekmeleri; illüstrasyon ve logo Higgsfield ile en sonda, onaylı üretilecek (yer tutucular hazır olacak).
- **Kalite çıtası:** Apple'ın kendi uygulamaları (Bul, Hatırlatıcılar, Cüzdan) + Sahibinden/letgo liste yoğunluğu.

## Direction contract

**THESIS:** Bul-Getir, Apple'ın Bul (Find My) uygulamasının yanında yerli bir iOS uygulaması gibi durur: gruplu listeler, SF yazı ailesi, tek bir mavi vurgu. Kategorinin reddettiği iki hâli reddeder: özel fontlu, gölgeli kartlı, maskotlu "girişim şablonu" ve gri formlu devlet dairesi ekranı.

**OWN-WORLD:** iOS sistem zeminleri (#F2F2F7 / siyah), içe gömülü gruplu beyaz hücreler ve 0,5 pt ayırıcılar, SF Pro metin stilleri (Large Title 34 → Caption 11), her etkileşimde tek vurgu mavisi #2563EB. Üç anlam rengi etiket olarak: Kayıp turuncu, Bulundu camgöbeği, Teslim yeşil; çivit mavisi yalnızca eşleşmeye ayrılır. İkonlar SF Symbols çizgisinde (CupertinoIcons) tek ağırlıkta; illüstrasyonlar aynı paletten düz, insansız nesne çizimleri.

**STORY:** Ziyaretçi açık ilanları yoğun, fotoğraf öncelikli bir listede görür, arar ve süzer; bir dakikada ilan verir. Eşleşme geldiğinde kaçırılamaz: listenin tepesinde çivit eşleşme bandı ve iki ilanı yan yana gösteren eşleşme sayfası. Ardından mesajlaşıp teslimi tamamlar.

**FIRST VIEWPORT:** Kayıp sekmesi: büyük başlık "Kayıp" ve altında ilan sayısı; sağ üstte harita, zil ve vurgu renginde artı; iOS arama alanı; kaydırılabilir kategori çipleri; varsa çivit eşleşme bandı; 80 pt küçük resimli yoğun ilan satırları (başlık, yer, göreli tarih, tür etiketi); yarı saydam iOS sekme çubuğu (Kayıp / Bulundu / Profil). Birincil eylem (artı) gezinme çubuğunda.

**FORM:** Kategori standardı (kanon kartı "Alışılmış"); kullanıcı, zarın atadığı 4. sıradaki "Kargo etiketi" yerine bunu seçti. seed:a596c6f3e542eb13

**FINISH:** "unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance"
