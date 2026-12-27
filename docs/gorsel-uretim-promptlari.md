# Görsel Üretim Prompt'ları (Higgsfield)

Bu dosya logo ve illüstrasyonların hangi modelle, hangi ayarla ve hangi prompt'la üretildiğini kaydeder. Kurallar [gorsel-kimlik.md](gorsel-kimlik.md) dosyasındadır. Görsellerin tamamı 14 Aralık 2026'da onaydan sonra üretildi. Aşağıdaki tablo ve prompt'lar üretim öncesi plandır; plandan ayrılan noktalar [Üretim sonucu](#üretim-sonucu-14-aralık-2026) bölümündedir.

## Modeller ve maliyet

Fiyatlar 14 Aralık 2026'da Higgsfield maliyet tahmininden alındı (bakiye: 1.131 kredi).

| Görsel | Model | Ayarlar | Görsel başına |
| --- | --- | --- | --- |
| Logo / uygulama ikonu | Recraft V4.1 | `model_type: vector`, 1k, 1:1, palet `#2563EB`, `#FFFFFF` | 2,5 kredi |
| İllüstrasyonlar | GPT Image 2.6 | `quality: high`, 1k, `background: transparent`, PNG | 1,25 kredi |

**Önerilen plan (yaklaşık 21 kredi):**

1. Logo: Recraft ile 2 varyant (5 kredi). Beğenilen, 1024 px uygulama ikonu ve `assets/illustrations/logo.png` olur.
2. Stil çapası: `onboarding_match` illüstrasyonu tek başına üretilir (1,25 kredi) ve onaylanır.
3. Kalan 11 illüstrasyon, tutarlılık için stil çapası **referans görsel** verilerek üretilir (13,75 kredi).
4. Beğenilmeyen görseller için 1–2 tekrar payı (~2,5 kredi).

## Ortak stil eki

Her illüstrasyon prompt'unun sonuna aynen eklenir:

> Flat vector spot illustration for an iOS app, in the restrained visual language of Apple's own system illustrations: simple geometric shapes, clean silhouettes, each object rendered with two flat tones for light and shade (light from upper left). No outlines, no gradients, no texture, no 3D render, no clay or glossy look. No people, no hands, no faces, no text, no letters, no numbers, no logos. Strict palette: blue #2563EB, indigo #4F46E5, orange #F28C38, teal #1FA2C4, green #34C759, gray #8E8E93, light gray #D1D1D6, off-white #F2F2F7, ink #1C1C1E; use at most three accent colors. One centered object group filling about 70% of the frame with generous empty margin, a soft flat ellipse contact shadow in #E5E5EA, transparent background.

## Logo

**Dosya:** `app/assets/illustrations/logo.png` + iOS/Android uygulama ikonu
**Model:** Recraft V4.1 · `vector` · 1:1 · palet `#2563EB`, `#FFFFFF` · arka plan `#2563EB`

**Varyant A (önerilen):**

> App icon for "Bul-Getir", a campus lost-and-found app. A single bold white glyph perfectly centered on a full-bleed solid blue #2563EB square: a map pin whose round head is the lens of a magnifying glass, with the magnifier handle angled toward the lower right. Flat geometric construction, even stroke weight, generous padding (the glyph spans about 55% of the square), no text, no gradients, no shadows, no outlines, no rounded-corner frame, Apple-like simplicity.

**Varyant B:**

> App icon for "Bul-Getir", a campus lost-and-found app. A full-bleed solid blue #2563EB square with a single white geometric glyph: two overlapping map pins, the left one drawn as an outline and the right one solid, overlapping like a matched pair. Flat, balanced, glyph spans about 55% of the square, no text, no gradients, no shadows, no rounded-corner frame, Apple-like simplicity.

## İllüstrasyonlar

| # | Dosya adı | Nerede | Oran | Prompt (sonuna ortak stil eki gelir) |
| --- | --- | --- | --- | --- |
| 1 | `onboarding_match.png` | Tanıtım 3. sayfa · **stil çapası** | 4:3 | Two identical brown leather wallets facing each other, the left one drawn with a dashed orange contour as a lost item, the right one solid with a small teal tag as a found item, joined by a short indigo arc with three small sparkles above the middle. |
| 2 | `onboarding_lost.png` | Tanıtım 1. sayfa | 4:3 | A pair of white wireless earbuds in an open charging case lying on the corner of a library desk next to a closed blue notebook; a small orange map pin floats above the earbuds. |
| 3 | `onboarding_found.png` | Tanıtım 2. sayfa | 4:3 | A student ID card with an abstract photo square and a ring of two keys resting on a light gray cafeteria tray; a small teal map pin floats above them and four rounded blue corner brackets frame the card like a camera viewfinder. |
| 4 | `match.png` | Eşleşme ekranı | 1:1 | A navy umbrella and its small teal luggage-style tag side by side, with an indigo cluster of three sparkles between them. |
| 5 | `empty_lost.png` | Kayıp listesi boş | 1:1 | An empty wooden campus bench seen from a three-quarter angle with a blue magnifying glass leaning against its leg. |
| 6 | `empty_found.png` | Bulundu listesi boş | 1:1 | An open, empty cardboard lost-and-found box with its four flaps up, seen from a three-quarter angle. |
| 7 | `empty_search.png` | Arama sonucu yok | 1:1 | A blue magnifying glass hovering over a small empty sheet of light gray paper with a dotted outline. |
| 8 | `empty_messages.png` | Mesaj yok | 1:1 | Two empty speech bubbles slightly overlapping, a blue one in front and a light gray one behind. |
| 9 | `empty_notifications.png` | Bildirim yok | 1:1 | A blue notification bell resting quietly on its side with three small gray dots floating above it. |
| 10 | `empty_tags.png` | QR etiket yok | 1:1 | The zipper pull of a dark gray backpack with a blank white square sticker tag hanging from it on a short teal strap. |
| 11 | `empty_favorites.png` | Favori yok | 1:1 | A blue bookmark ribbon standing upright with a small heart-shaped cut-out near its top. |
| 12 | `tag_found.png` | QR etiket bulundu | 4:3 | A teal backpack lying on a bench with a white square sticker showing an abstract black block pattern on its front pocket, small indigo sparkles next to the sticker. |

## Üretim sonucu (14 Aralık 2026)

Onaylanan plan dokümandakinden iki noktada ayrıldı. Kararlar kullanıcıyla birlikte verildi:

* **Model ve sıra:** İllüstrasyonlar GPT Image 2.6 yerine **Recraft V4.1** ile üretildi (`model_type: vector`, 1k). Tüm set tek seferde üretildi.
* **Kredi:** 14 görsel × 2,5 = **35 kredi** (2 logo varyantı ve 12 illüstrasyon). Tekrar üretim yapılmadı.
* **Logo:** Varyant A seçildi: büyüteç camı başlıklı iğne. Hem uygulama ikonu hem `logo.png` oldu.
* **Prompt değişiklikleri:** Recraft şeffaf zemin vermediği için illüstrasyon prompt'larının sonuna "plain solid flat magenta background" eklendi ve `background_color: #FF00FF` verildi. Zemin gölgesi ifadesi çıkarıldı.
* **Palete uyarlama:** Çıktılar vektör olduğu için zemin ve renkler SVG içinde düzeltildi ([`app/tool/illustration_palette.py`](../app/tool/illustration_palette.py)):
  * Zemin dikdörtgeni silindi.
  * Her dolgu tonuna göre en yakın palet ailesine, açıklığına göre o ailenin ana ya da gölge tonuna eşlendi.
  * Çivit yalnızca eşleşme görsellerinde kaldı; diğerlerinde maviye çevrildi.
  * Görsel başına renk ailesi sadeleştirildi: kutu ve bildirim zili tek mavi aile, bank ahşap tonu, sırt çantası gri.
  * `onboarding_match` görselinde yüz gibi okunan üç nokta, eşleşme yıldızlarıyla değiştirildi.
* **PNG boyutları:** Tanıtım 840 px yükseklik, boş durumlar 480 px, `tag_found` 360 px yükseklik, logo 512 px, iOS ikonu 1024 px (alfasız).

## Üretimden sonra

1. Logo: SVG kaynağı `app/assets/branding/icon.svg`. Buradan iOS ikonu (1024 px) ve Android mipmap'leri (48–192 px) üretildi. Aynı kaynaktan `app/assets/illustrations/logo.png` (512 px) üretildi.
2. İllüstrasyonlar: `app/assets/illustrations/<dosya adı>` (şeffaf PNG). Uygulama, dosya varsa onu, yoksa yer tutucu ikonu gösterir.
3. Her görselin prompt'u ve modeli bu dosyada kayıtlı kalır (görsel kaynağı/provenance).
