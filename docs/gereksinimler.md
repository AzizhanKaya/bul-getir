# Bul-Getir: Gereksinimler, İş Takip Çizelgesi ve B Planı

Bu belge uygulamanın gereksinimlerini, işlerin plana göre durumunu ve risklere karşı hazırlanan B planlarını içerir. Özelliklerin kapsamı ve haftalık plan [kapsam-ve-is-plani.md](kapsam-ve-is-plani.md), sonuçlar [final-raporu.md](final-raporu.md) dosyasındadır.

## 1. Fonksiyonel gereksinimler

Tamamı uygulandı.

| No | Gereksinim | Açıklama | Öncelik |
| --- | --- | --- | --- |
| FG-01 | Kayıt ve giriş | Kullanıcı okul e-postası (`…edu.tr`) ve şifreyle hesap açar, giriş ve çıkış yapar, şifresini sıfırlar. | Temel |
| FG-02 | İlan oluşturma | Kullanıcı başlık, kategori, açıklama ve tarihle Kayıp ya da Bulundu ilanı yayınlar; kendi ilanını düzenler ve siler. | Temel |
| FG-03 | Taslak | Yarım kalan ilan cihazda taslak olarak saklanır ve sonra tamamlanır. | Temel |
| FG-04 | Fotoğraf | İlana kameradan ya da galeriden fotoğraf eklenir. | Temel |
| FG-05 | Konum | İlanın yeri kampüs binalarından seçilir, haritada işaretlenir ya da cihaz konumundan alınır. | Temel |
| FG-06 | Liste, arama ve filtre | İlanlar kategori, tür, tarih ve duruma göre süzülür; arama Türkçe karakterden bağımsız çalışır. | Temel |
| FG-07 | Çevrimdışı kullanım | İnternet yokken ilanlar görüntülenir ve yeni ilan açılır; bağlantı gelince otomatik gönderilir. | Temel |
| FG-08 | Bildirim | Benzer ilan, yeni mesaj ve okutulan QR etiket için bildirim gösterilir; geçmişi bildirim ekranında tutulur. | Temel |
| FG-09 | Mesajlaşma | Kullanıcılar telefon numarası paylaşmadan uygulama içinden gerçek zamanlı yazışır. | Temel |
| FG-10 | Teslim | Eşya sahibine ulaşınca ilan "Teslim edildi" olarak kapatılır, gerekirse yeniden açılır. | Temel |
| FG-11 | Akıllı eşleştirme | Kayıp ve Bulundu ilanları kategori, ortak kelime, tarih ve konuma göre puanlanır; 0,55 ve üstü iki tarafa önerilir. | Ek |
| FG-12 | QR etiket | Kullanıcı eşyası için QR etiket oluşturur; etiketi okutan kişi sahibine haber verir ve sohbet başlar. | Ek |
| FG-13 | İlan haritası | Açık ilanlar kampüs haritasında türüne göre renkli iğnelerle gösterilir. | Ek |
| FG-14 | Favori, paylaşma, şikâyet | İlan favorilere eklenir, paylaşılır ya da uygunsuzsa şikâyet edilir. | Ek |
| FG-15 | Ayarlar | Tema (Sistem, Açık, Koyu), bildirim tercihleri ve kullanıcı adı değiştirilir. | Ek |

## 2. Fonksiyonel olmayan gereksinimler

| No | Nitelik | Gereksinim | Nasıl karşılandı |
| --- | --- | --- | --- |
| OG-01 | Çevrimdışı çalışma | Ekranlar internet olmadan da açılmalı. | Listeler SQLite'tan okunur; bekleyen kayıtlar kuyrukta tutulur. |
| OG-02 | Güvenilirlik | Bağlantı koptuğunda veri kaybolmamalı. | Başarısız gönderim 2, 5, 15 saniye gibi artan aralıklarla yinelenir; her ağ isteğinin zaman aşımı vardır. |
| OG-03 | Güvenlik | Kullanıcı yalnızca kendi verisini değiştirebilmeli. | Firestore ve Storage güvenlik kuralları; 34 otomatik kural testi. |
| OG-04 | Gizlilik | Kişisel bilgi başkasına görünmemeli. | Telefon numarası istenmez; QR kodda yalnızca rastgele etiket numarası vardır; fotoğraftaki GPS bilgisi silinir. |
| OG-05 | Performans | Ağır işler arayüzü dondurmamalı, gereksiz veri çekilmemeli. | Fotoğraf ayrı bir isolate'te küçültülür; yalnızca son eşitlemeden sonra değişen ilanlar çekilir. |
| OG-06 | Kullanılabilirlik | Arayüz Türkçe, tutarlı ve erişilebilir olmalı. | iOS tasarım dili, 44 pt dokunma alanı, koyu tema, ekran okuyucu etiketleri, hareketi azaltma desteği. |
| OG-07 | Test edilebilirlik | Kritik kurallar otomatik sınanmalı. | 331 birim ve widget testi, 1 uçtan uca test, 5 Cloud Functions testi. |
| OG-08 | Taşınabilirlik | Tek kod tabanı iki platformu desteklemeli. | Flutter ile yazıldı. iOS simülatöründe test edildi; Android yapılandırması hazır, Android cihazda test edilmedi. |
| OG-09 | Maliyet | Proje ücretsiz servislerle çalışmalı. | Firebase Spark planı ve OpenStreetMap kullanılır. |

## 3. İş takip çizelgesi

İşaretli hücreler iş **planındaki** haftaları gösterir, işin fiilen yapıldığı tarihi değil. "Durum" sütunu 27 Aralık 2026 tarihindeki durumdur.

| İş | Sorumlu rol | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | Durum |
| --- | --- | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | --- |
| Kapsam ve iş planı belgesi | Proje yönetimi | ■ | ■ | ■ | ■ | ■ | ■ |   |   |   |   |   |   |   |   | Tamamlandı |
| Organizasyon şeması, GitHub deposu | Proje yönetimi |   |   |   |   | ■ | ■ |   |   |   |   |   |   |   |   | Tamamlandı |
| Flutter projesi, tema, sekmeli yapı | Mobil geliştirme |   |   |   |   |   |   | ■ | ■ |   |   |   |   |   |   | Tamamlandı |
| SQLite şeması (10 tablo) | Veri ve sunucu |   |   |   |   |   |   | ■ | ■ |   |   |   |   |   |   | Tamamlandı |
| Firebase kurulumu, giriş ve kayıt | Veri ve sunucu |   |   |   |   |   |   | ■ | ■ |   |   |   |   |   |   | Tamamlandı |
| İlan formu, fotoğraf, konum | Mobil geliştirme |   |   |   |   |   |   |   | ■ | ■ | ■ |   |   |   |   | Tamamlandı |
| Liste, arama, filtre, ilan haritası | Mobil geliştirme |   |   |   |   |   |   |   |   | ■ | ■ |   |   |   |   | Tamamlandı |
| SQLite–Firestore eşitleme motoru | Veri ve sunucu |   |   |   |   |   |   |   |   | ■ | ■ |   |   |   |   | Tamamlandı |
| Bildirimler ve mesajlaşma | Mobil geliştirme |   |   |   |   |   |   |   |   |   |   | ■ | ■ |   |   | Tamamlandı |
| Eşleştirme, QR etiket, koyu tema | Mobil geliştirme |   |   |   |   |   |   |   |   |   |   | ■ | ■ |   |   | Tamamlandı |
| Güvenlik kuralları, Cloud Functions | Veri ve sunucu |   |   |   |   |   |   |   |   |   |   | ■ | ■ |   |   | Tamamlandı |
| Görsel kimlik ve arayüz yenileme | Mobil geliştirme |   |   |   |   |   |   |   |   |   |   |   | ■ | ■ |   | Tamamlandı |
| Otomatik testler ve hata düzeltme | Test ve dokümantasyon |   |   |   |   |   |   |   |   | ■ | ■ | ■ | ■ | ■ | ■ | Tamamlandı |
| Tanıtım ve anlatım videoları | Halkla ilişkiler |   |   |   |   |   |   |   |   |   |   |   |   | ■ | ■ | Tamamlandı |
| Final raporu | Proje yönetimi |   |   |   |   |   |   |   |   |   |   |   |   | ■ | ■ | Tamamlandı |

## 4. Risk analizi ve B planı

| Risk | Olasılık | Etki | Önlem | B planı | Sonuç |
| --- | --- | --- | --- | --- | --- |
| Zamanın yetmemesi | Orta | Yüksek | Özellikler temel ve ek olarak ayrıldı, önce temel özellikler yapıldı. | Ek özellikler (eşleştirme, QR etiket, koyu tema) çıkarılıp temel özelliklerle teslim etmek. | Gerçekleşmedi |
| Tek kişilik ekipte iş gücü kaybı | Orta | Yüksek | Belgelenmiş mimari, açık görev listesi, otomatik testler. | Kapsamı temel özelliklere indirmek, tasarım işlerini ertelemek. | Gerçekleşmedi |
| SQLite–Firebase eşitleme hatası | Yüksek | Yüksek | Her kayıtta `sync_status` tutulur; çakışma kuralları birim testlidir. | Uygulamayı yalnızca SQLite ile yerel çalıştırmak. Eşitleme katmanı soyut olduğu için değiştirilebilir. | Testte çıkan hatalar düzeltildi |
| Harita servisinin ücretli olması | Orta | Orta | Harita adresi tek ayar dosyasında tutulur, kolayca değiştirilebilir. | Google Maps yerine OpenStreetMap kullanmak. | **Gerçekleşti**, B planı uygulandı |
| Ücretsiz planda Cloud Storage olmaması | Orta | Yüksek | Fotoğraf servisi iki saklama yerini de destekler. | Fotoğrafı sıkıştırıp Firestore'da saklamak. | **Gerçekleşti**, B planı uygulandı |
| Uygulama kapalıyken push için ücretli plan gerekmesi | Yüksek | Orta | Cloud Function yazıldı ve test edildi. | Uygulama açıkken gelen kutusunu dinleyip yerel bildirim göstermek. | **Gerçekleşti**, B planı uygulandı |
| Firebase ücretsiz kotasının dolması | Düşük | Yüksek | Fotoğraflar küçültülür, yalnızca değişen ilanlar çekilir. | SQLite önbelleğiyle çalışmayı sürdürüp ücretli plana geçmek. | Gerçekleşmedi |
| Sahte ya da uygunsuz ilan | Orta | Orta | Okul e-postası zorunlu, ilan şikâyet edilebilir. | Şikâyet edilen ilanı Firebase konsolundan kaldırmak. | Önlem uygulandı |
| Kişisel verinin görünmesi | Orta | Yüksek | Telefon numarası istenmez, fotoğraftaki GPS bilgisi silinir. | İlgili ilanı ve sohbeti sunucudan silmek, güvenlik kurallarını daraltmak. | Önlem uygulandı |
| Simülatörde kamera ve push olmaması | Yüksek | Düşük | Kamera gerektirmeyen yollar tasarlandı. | Fotoğrafı galeriden seçmek, QR kodunu elle girmek. | **Gerçekleşti**, B planı uygulandı |
