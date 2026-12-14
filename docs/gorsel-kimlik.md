# Bul-Getir: Görsel Kimlik

## 1. Yön

**Kategorinin standardı, kusursuz işçilikle.** Bul-Getir, iPhone'daki Bul (Find My), Hatırlatıcılar ve Cüzdan uygulamalarının yanında yabancı durmayan bir iOS uygulamasıdır. İlan listeleri ise Sahibinden ve letgo kadar yoğun ve hızlı okunur.

Bu yön, 1. sunum sonrası yapılan tasarım turunda üç seçenek arasından seçildi: "Kargo etiketi", "Vestiyer fişi" ve "Alışılmış". Seçim sırasında konulan sınırlar:

| İstenen | İstenmeyen |
| --- | --- |
| Güvenilir, resmî ama sıcak ("siz" hitabı) | Çocuksu, oyuncak gibi |
| iPhone'un kendi uygulamaları kadar tanıdık | Devlet dairesi gibi soğuk |
| Gündüz, dışarıda okunaklı (açık görünüm öncelikli) | Sıradan şablon uygulama |
| Akılda kalan an: **eşleşme** | Süslü, okunması zor |

## 2. Renk

Tek vurgu rengi vardır; dört anlam rengi yalnızca durum yazılarında (Kayıp, Bulundu, Teslim edildi, %benzer) kullanılır. Ekranlar renkleri `AppPalette.of(context)` üzerinden alır (`app/lib/core/theme/app_theme.dart`).

| Rol | Açık | Koyu | Kullanım |
| --- | --- | --- | --- |
| Vurgu (tint) | `#2563EB` | `#4A8CFF` | Düğmeler, bağlantılar, seçili sekme, kendi mesaj balonlarınız |
| Kayıp | `#C2410C` / zemin `#FFF0E5` | `#FF9F0A` / `#3A2510` | "Kayıp" yazısı |
| Bulundu | `#0E7490` / zemin `#E2F5F9` | `#5AC8E0` / `#0F2E36` | "Bulundu" yazısı |
| Teslim edildi | `#15803D` / zemin `#E6F5EB` | `#30D158` / `#10301B` | "Teslim edildi" yazısı |
| Eşleşme | `#4F46E5` / zemin `#EEEFFE` | `#8E8BFF` / `#221F4D` | Yalnızca eşleşme bandı, eşleşme ekranı ve eşleşme bildirimi |
| Gruplu zemin | `#F2F2F7` | `#000000` | Profil, ayarlar, formlar |
| Düz zemin | `#FFFFFF` | `#000000` | İlan listeleri, sohbet |
| Hücre | `#FFFFFF` | `#1C1C1E` | Gruplu liste hücreleri |
| Birincil metin | `#000000` | `#FFFFFF` | |
| İkincil metin | `#6B6B70` | `#A1A1A8` | Yer, tarih, açıklamalar (beyaz zeminde 5,1:1 kontrast) |
| Ayırıcı | `#C6C6C8` | `#38383A` | 0,5 pt çizgiler |

**Kural:** Renk süs için kullanılmaz. Kartlarda gölge, gradyan, cam efekti yoktur. Kayıp/Bulundu ayrımı yalnızca renkle değil, kelimenin kendisiyle de taşınır. Durum kutu (rozet), zemin rengi ya da ikonla süslenmez: "Kayıp · Dün" gibi tek satır, renkli ve yarı kalın yazıdır. Tek türün listelendiği sekmede tür hiç yazılmaz. Yıldız (sparkles) ikonu ve motifi kullanılmaz; yapay zekâ özelliği çağrışımı yapar.

## 3. Yazı

Sistem yazı ailesi **SF Pro** kullanılır (iOS'ta otomatik), iOS metin stilleriyle:

| Stil | Boyut / satır | Ağırlık | Nerede |
| --- | --- | --- | --- |
| Large Title | 34 / 41 | Bold | Sekme başlıkları (Kayıp, Bulundu, Profil) |
| Title 1–3 | 28 / 22 / 20 | Bold / Bold / Semibold | Ekran içi başlıklar, eşleşme yüzdesi |
| Headline | 17 / 22 | Semibold | İlan başlığı, liste başlıkları |
| Body | 17 / 22 | Regular | Gövde metni, form alanları |
| Subheadline | 15 / 20 | Regular | Yer adı, mesaj önizlemesi |
| Footnote | 13 / 18 | Regular | Tarih, bölüm başlıkları, açıklamalar |
| Caption 1 / 2 | 12 / 11 | Regular–Semibold | Sekme çubuğu, sayaçlar |

## 4. İkonlar

* Tüm arayüz ikonları **SF Symbols çizgisinde** `CupertinoIcons` setinden gelir; tek bir sözlükte tanımlıdır: `app/lib/core/widgets/app_icons.dart`. Material ikonları kullanılmaz.
* Sette olmayan dört kategori ikonu (anahtar, cüzdan, tişört, sırt çantası) aynı çizgi kalınlığında elle çizildi. Kaynak `app/tool/glyphs.py`; Flutter'da `GlyphIcon` ile çizilir.
* Fotoğrafı olmayan ilanda, başlıktaki kelimeye göre eşyanın ikonu gösterilir (şemsiye, şarj aleti, telefon…).

| Kategori | İkon | Kategori | İkon |
| --- | --- | --- | --- |
| Elektronik | kulaklık | Çanta | sırt çantası (özel) |
| Cüzdan | cüzdan (özel) | Kitap / Kırtasiye | kitap |
| Kart / Kimlik | kimlik kartı | Aksesuar | gözlük |
| Anahtar | anahtar (özel) | Diğer | kutu |
| Giyim | tişört (özel) | | |

Sekme ikonları: Kayıp = büyüteç, Bulundu = kayıp eşya kutusu, Profil = kişi.

## 5. Bileşenler

| Bileşen | Dosya | Not |
| --- | --- | --- |
| Büyük başlıklı sayfa | `core/widgets/ios_page.dart` (`LargeTitlePage`) | iOS gezinme çubuğu, kaydırınca küçülür, aşağı çekip yenileme |
| Satır içi başlıklı sayfa | `InlinePage` | Alt ekranlar, otomatik geri |
| Gruplu liste | `core/widgets/grouped.dart` | iOS Ayarlar gibi; renkli kare ikonlar |
| İlan satırı | `core/widgets/item_card.dart` | 80 pt fotoğraf, başlık, yer, "Tür · tarih" satırı |
| Durum yazıları | `core/widgets/badges.dart` | Kayıp, Bulundu, Teslim edildi, %benzer: kutusuz, ikonsuz, renkli yazı |
| Eşleşme bandı | `core/widgets/match_banner.dart` | Uygulamanın imza anı: nötr zemin, çivit başlık ve yüzde |
| İçerik yok | `core/widgets/empty_state.dart` | İllüstrasyon yuvası + başlık + eylem |
| Diyaloglar | `core/widgets/ios_dialogs.dart` | iOS uyarı ve eylem sayfası |
| Sekme çubuğu | `features/shell/home_shell.dart` | Yarı saydam iOS sekme çubuğu |

## 6. İllüstrasyon sistemi

İllüstrasyonlar yalnızca boş durumlarda, tanıtım ekranlarında ve eşleşme anında kullanılır. Listelerde ve formlarda kullanılmaz.

**Stil kuralları (her görselde aynı):**

* Düz vektör, Apple'ın kendi sistem illüstrasyonlarının sadeliğinde: geometrik formlar, temiz silüetler.
* Her nesnede iki düz ton (ışık sol üstten). Çizgi, gradyan, doku, 3B/kil/parlak görünüm yok.
* **İnsan, el, yüz, yazı, harf, logo yok.** Yalnızca kampüs nesneleri.
* Palet: mavi `#2563EB`, çivit `#4F46E5`, turuncu `#F28C38`, camgöbeği `#1FA2C4`, yeşil `#34C759`, gri `#8E8E93`, açık gri `#D1D1D6`, kırık beyaz `#F2F2F7`, mürekkep `#1C1C1E`. Bir görselde en fazla üç vurgu rengi.
* Ortalanmış tek nesne grubu, çerçevenin yaklaşık %70'i, bol boşluk, `#E5E5EA` düz elips gölge.
* Şeffaf arka plan (açık ve koyu görünümde aynı dosya çalışır).

Görseller `app/assets/illustrations/<ad>.png` dosyalarındadır. Recraft V4.1 vektör çıktısından palete uyarlanarak üretildi; ayrıntılar [gorsel-uretim-promptlari.md](gorsel-uretim-promptlari.md) dosyasında. Bir dosya eksik olursa aynı yerde sade bir ikon gösterilir.

## 7. Logo

* App Store ikonu: tam kare (köşeleri iOS yuvarlar), `#2563EB` zemin üzerinde beyaz, tek parça işaret. İşaret, başı büyüteç merceği olan bir konum iğnesidir: "kampüste bul".
* Uygulama içinde `AppLogo` bileşeni `assets/illustrations/logo.png` dosyasını yuvarlatılmış kare olarak gösterir.
* Yazı markası: "Bul-Getir", SF Pro Bold; ayrı bir logotip fontu yoktur.

Üretim prompt'ları, modeller ve kredi maliyetleri: [gorsel-uretim-promptlari.md](gorsel-uretim-promptlari.md).
