#!/usr/bin/env node
// Firebase Emulator Suite'e örnek veri yükler: 5 test kullanıcısı ve kampüste
// 15 Kayıp/Bulundu ilanı (fotoğraflarıyla). Yalnızca emülatöre ve `demo-*`
// projesine yazar. Fotoğraflar `seed_photos/` klasöründedir (kaynaklar:
// seed_photos/KAYNAKLAR.md) ve uygulamanın Spark planındaki biçimiyle
// `photos/<ilanId>` belgesine base64 olarak yazılır.
//
// Kullanım (depo kökünden, emülatörler çalışırken):
//   npm install --prefix scripts
//   node scripts/seed_emulator.mjs            # ekle/güncelle
//   node scripts/seed_emulator.mjs --reset    # önce emülatör verisini sil
//
// Ayrıntılar: scripts/README.md
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, Timestamp, getFirestore } from 'firebase-admin/firestore';
import { existsSync } from 'node:fs';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const PHOTO_DIR = path.join(path.dirname(fileURLToPath(import.meta.url)), 'seed_photos');

const PROJECT_ID = process.env.GCLOUD_PROJECT || process.env.FIREBASE_PROJECT || 'demo-bul-getir';
process.env.FIRESTORE_EMULATOR_HOST ||= '127.0.0.1:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST ||= '127.0.0.1:9099';

const PASSWORD = 'bulgetir123';
const RESET = process.argv.includes('--reset');

if (!PROJECT_ID.startsWith('demo-')) {
  console.error(`Güvenlik: yalnızca demo-* projelerine yazılır (verilen: ${PROJECT_ID}).`);
  process.exit(1);
}

// ------------------------------------------------------------------ Yardımcılar

/** `Item.normalize` ile aynı: küçük harf + Türkçe karakterleri sadeleştirme. */
const TR_MAP = {
  ç: 'c', Ç: 'c', ğ: 'g', Ğ: 'g', ı: 'i', I: 'i', İ: 'i',
  ö: 'o', Ö: 'o', ş: 's', Ş: 's', ü: 'u', Ü: 'u', â: 'a', î: 'i', û: 'u',
};
function normalize(text) {
  let out = '';
  for (const ch of text.split('')) out += TR_MAP[ch] ?? ch.toLowerCase();
  return out;
}

/** `Item.keywordsFor` ile aynı: en az 2 harfli, tekrarsız, sıralı kelimeler. */
function keywordsFor(text) {
  const words = normalize(text).split(/[^a-z0-9]+/).filter((w) => w.length >= 2);
  return [...new Set(words)].sort();
}

/** `daysAgo` gün önce, yerel saatle `hour:minute`. */
function at(daysAgo, hour, minute = 0) {
  const d = new Date();
  d.setDate(d.getDate() - daysAgo);
  d.setHours(hour, minute, 0, 0);
  return d;
}

/** `CampusPlace.all` (app/lib/data/models/category.dart) koordinatları. */
const PLACES = {
  kutuphane: [40.98638, 28.72801],
  yemekhane: [40.98790, 28.72560],
  aBlok: [40.99002, 28.72455],
  bBlok: [40.98907, 28.72524],
  kantin: [40.98955, 28.72490],
  sporSalonu: [40.98474, 28.72720],
  rektorluk: [40.98708, 28.72657],
  anaGiris: [40.98663, 28.72638],
};

async function emulatorReachable(hostPort) {
  try {
    const res = await fetch(`http://${hostPort}/`, { signal: AbortSignal.timeout(3000) });
    return res.status < 500;
  } catch {
    return false;
  }
}

async function resetEmulators() {
  const fs = process.env.FIRESTORE_EMULATOR_HOST;
  const auth = process.env.FIREBASE_AUTH_EMULATOR_HOST;
  const r1 = await fetch(
    `http://${fs}/emulator/v1/projects/${PROJECT_ID}/databases/(default)/documents`, { method: 'DELETE' });
  const r2 = await fetch(`http://${auth}/emulator/v1/projects/${PROJECT_ID}/accounts`, { method: 'DELETE' });
  if (!r1.ok || !r2.ok) throw new Error(`Emülatör verisi silinemedi (${r1.status}/${r2.status})`);
  console.log('✓ Emülatör verisi silindi (Firestore + Auth)');
}

// ------------------------------------------------------------------ Kullanıcılar

const USERS = [
  { key: 'ayse', email: 'ayse@ogr.iuc.edu.tr', name: 'Ayşe Yılmaz' },
  { key: 'mehmet', email: 'mehmet@ogr.iuc.edu.tr', name: 'Mehmet Demir' },
  { key: 'zeynep', email: 'zeynep@ogr.iuc.edu.tr', name: 'Zeynep Kaya' },
  { key: 'elif', email: 'elif@ogr.iuc.edu.tr', name: 'Elif Şahin' },
  { key: 'burak', email: 'burak@ogr.iuc.edu.tr', name: 'Burak Aydın' },
];

/** Kullanıcı varsa günceller, yoksa oluşturur; uid döndürür. */
async function ensureUser(auth, { email, name }) {
  try {
    const existing = await auth.getUserByEmail(email);
    await auth.updateUser(existing.uid, { password: PASSWORD, displayName: name, emailVerified: true });
    return existing.uid;
  } catch (e) {
    if (e?.code !== 'auth/user-not-found') throw e;
  }
  const created = await auth.createUser({ email, password: PASSWORD, displayName: name, emailVerified: true });
  return created.uid;
}

// ---------------------------------------------------------------------- İlanlar

/**
 * Örnek ilanlar. `owner` USERS içindeki anahtar,
 * `event` olay zamanı, `postedAfterMin` ilanın olaydan kaç dakika sonra
 * verildiği.
 */
const ITEMS = [
  // ------------------------------------------------------------- Kayıp
  {
    id: 'seed-kayip-kulaklik', type: 'lost', owner: 'ayse', category: 'electronics',
    title: 'Beyaz kablosuz kulaklık',
    description: 'Beyaz kablosuz kulaklık, şarj kutusuyla birlikte. Sessiz çalışma alanında pencere '
      + 'kenarındaki masada unuttum. Kutunun arkasında küçük bir çizik var.',
    locationName: 'Kütüphane 2. kat', place: PLACES.kutuphane, offset: [0.00004, -0.00003],
    event: at(1, 15, 30), postedAfterMin: 40,
  },
  {
    id: 'seed-kayip-sirt-cantasi', type: 'lost', owner: 'burak', category: 'bag',
    title: 'Gri sırt çantası',
    description: 'Gri laptop çantası, ön gözünün fermuar ucu turuncu. İçinde ders notlarım ve '
      + 'kalemliğim var. Öğle arasında kantinde sandalyede bırakmıştım.',
    locationName: 'Kantin', place: PLACES.kantin, offset: [0.00007, -0.00005],
    event: at(1, 13, 10), postedAfterMin: 95,
  },
  {
    id: 'seed-kayip-cuzdan', type: 'lost', owner: 'zeynep', category: 'wallet',
    title: 'Kahverengi deri cüzdan',
    description: 'Çıtçıtlı, kahverengi deri cüzdan; köşeleri biraz yıpranmış. İçinde öğrenci kartım '
      + 've İstanbulkart var. Yemekten çıkarken düşürmüş olabilirim.',
    locationName: 'Yemekhane önü', place: PLACES.yemekhane, offset: [-0.00008, 0.00005],
    event: at(2, 12, 45), postedAfterMin: 75,
  },
  {
    id: 'seed-kayip-hesap-makinesi', type: 'lost', owner: 'elif', category: 'books',
    title: 'Bilimsel hesap makinesi',
    description: 'Siyah bilimsel hesap makinesi, arkasında ismimin baş harfleri yazıyor. Vize '
      + 'sınavından sonra sırada kaldı, haftaya finalim var.',
    locationName: 'B Blok, 105 numaralı amfi', place: PLACES.bBlok, offset: [0.00006, 0.00007],
    event: at(2, 16, 40), postedAfterMin: 50,
  },
  {
    id: 'seed-kayip-semsiye', type: 'lost', owner: 'mehmet', category: 'accessory',
    title: 'Lacivert şemsiye',
    description: 'Lacivert, otomatik açılan büyük şemsiye. Sapında beyaz bant sarılı. Sabah dersinden '
      + 'önce girişteki şemsiyelikte bırakmıştım.',
    locationName: 'A Blok girişi', place: PLACES.aBlok, offset: [-0.00006, 0.00002],
    event: at(3, 8, 50), postedAfterMin: 210,
  },
  {
    id: 'seed-kayip-termos', type: 'lost', owner: 'elif', category: 'other',
    title: 'Mavi çelik termos',
    description: 'Yarım litrelik mavi termos, siyah kapaklı. Gövdesinde iki küçük göçük var. '
      + 'Antrenmandan sonra tribünde unuttum.',
    locationName: 'Spor Salonu, tribün', place: PLACES.sporSalonu, offset: [-0.00005, -0.00006],
    event: at(4, 19, 15), postedAfterMin: 120,
  },
  {
    id: 'seed-kayip-sarj-aleti', type: 'lost', owner: 'ayse', category: 'electronics',
    title: 'Laptop adaptörü',
    description: '65W USB-C laptop adaptörü, kablosunda bant var. Son dersten sonra prizde takılı '
      + 'kalmış olmalı.',
    locationName: 'B Blok, 204 numaralı derslik', place: PLACES.bBlok, offset: [0, 0],
    event: at(9, 16, 10), postedAfterMin: 300,
  },
  {
    id: 'seed-kayip-gozluk', type: 'lost', owner: 'mehmet', category: 'accessory',
    title: 'Siyah çerçeveli gözlük', status: 'resolved',
    description: 'Siyah çerçeveli numaralı gözlük, kahverengi kılıfında. Seminerden sonra koltukta '
      + 'kalmış olabilir. (Bulundu, teşekkürler!)',
    locationName: 'Konferans Salonu', place: null,
    event: at(8, 14, 0), postedAfterMin: 180,
  },
  // ----------------------------------------------------------- Bulundu
  {
    id: 'seed-bulundu-ogrenci-karti', type: 'found', owner: 'mehmet', category: 'card',
    title: 'Öğrenci kartı',
    description: 'Mavi boyun askılı, şeffaf kılıfında bir öğrenci kartı. Tepsi bıraktığım masadaydı. '
      + 'Adınızı ve bölümünüzü yazarsanız teslim ederim.',
    locationName: 'Yemekhane', place: PLACES.yemekhane, offset: [0.00003, -0.00004],
    event: at(0, 9, 20), postedAfterMin: 15,
  },
  {
    id: 'seed-bulundu-kulaklik-kutusu', type: 'found', owner: 'zeynep', category: 'electronics',
    title: 'Beyaz kulaklık kutusu',
    description: 'Beyaz kablosuz kulaklık şarj kutusu, içinde kulaklıklar da var. Kütüphanede çalışma '
      + 'masalarından birinde buldum.',
    locationName: 'Kütüphane', place: PLACES.kutuphane, offset: [-0.00003, 0.00002],
    event: at(1, 17, 40), postedAfterMin: 20,
  },
  {
    id: 'seed-bulundu-saat', type: 'found', owner: 'burak', category: 'accessory',
    title: 'Çelik kol saati',
    description: 'Metal kordonlu, koyu mavi kadranlı kol saati. Zemin kattaki lavabonun kenarında '
      + 'unutulmuş. Arkasındaki yazıyı söyleyen sahibine veririm.',
    locationName: 'A Blok, zemin kat', place: PLACES.aBlok, offset: [0.00005, -0.00006],
    event: at(5, 11, 5), postedAfterMin: 30,
  },
  {
    id: 'seed-bulundu-atki', type: 'found', owner: 'elif', category: 'clothing',
    title: 'Kırmızı yün atkı',
    description: 'Kırmızı örgü atkı, ikinci kattaki merdiven korkuluğunda asılıydı. Kaybolmasın diye '
      + 'yanıma aldım.',
    locationName: 'B Blok, 2. kat', place: PLACES.bBlok, offset: [-0.00007, -0.00005],
    event: at(3, 17, 25), postedAfterMin: 45,
  },
  {
    id: 'seed-bulundu-anahtar', type: 'found', owner: 'zeynep', category: 'keys',
    title: 'Mavi ipli anahtarlık',
    description: 'Mavi örgü ipli anahtarlıkta üç anahtar. Soyunma odasındaki bankın üzerindeydi.',
    locationName: 'Spor Salonu', place: PLACES.sporSalonu, offset: [0.00005, 0.00004],
    event: at(4, 18, 30), postedAfterMin: 25,
  },
  {
    id: 'seed-bulundu-mont', type: 'found', owner: 'ayse', category: 'clothing',
    title: 'Koyu gri şişme mont',
    description: 'Koyu gri, kapüşonlu şişme mont (M beden). Cam kenarındaki sandalyede sahipsiz '
      + 'kalmıştı, bende duruyor.',
    locationName: 'Kantin', place: PLACES.kantin, offset: [-0.00002, 0.00006],
    event: at(6, 13, 15), postedAfterMin: 60,
  },
  {
    id: 'seed-bulundu-siyah-cuzdan', type: 'found', owner: 'mehmet', category: 'wallet',
    title: 'Siyah fermuarlı cüzdan',
    description: 'Kaldırım kenarında siyah, fermuarlı bir cüzdan buldum. İçinde birkaç kart var; '
      + 'sahibi içeriğini tarif ederse teslim ederim.',
    locationName: 'Otopark girişi', place: null,
    event: at(9, 8, 5), postedAfterMin: 90,
  },
];

/** JPEG başlığından genişlik ve yükseklik (SOF işaretçisi). */
function jpegSize(buf) {
  let i = 2;
  while (i + 9 < buf.length) {
    if (buf[i] !== 0xff) { i++; continue; }
    const marker = buf[i + 1];
    const len = buf.readUInt16BE(i + 2);
    if (marker >= 0xc0 && marker <= 0xcf && ![0xc4, 0xc8, 0xcc].includes(marker)) {
      return { height: buf.readUInt16BE(i + 5), width: buf.readUInt16BE(i + 7) };
    }
    i += 2 + len;
  }
  return null;
}

/** `seed_photos/<id>.jpg` varsa okur (id'deki `seed-` öneki dosya adında yok). */
async function loadPhoto(spec) {
  const file = path.join(PHOTO_DIR, `${spec.id.replace(/^seed-/, '')}.jpg`);
  if (!existsSync(file)) return null;
  const bytes = await readFile(file);
  return { bytes, size: jpegSize(bytes) };
}

/** `Item.toFirestore()` ile birebir aynı alan adları ve türleri. */
function itemDoc(spec, uids, names, photoUrl) {
  const created = new Date(spec.event.getTime() + spec.postedAfterMin * 60_000);
  const [lat, lng] = spec.place
    ? [spec.place[0] + (spec.offset?.[0] ?? 0), spec.place[1] + (spec.offset?.[1] ?? 0)]
    : [null, null];
  return {
    id: spec.id,
    type: spec.type,
    title: spec.title,
    description: spec.description,
    category: spec.category,
    eventDate: Timestamp.fromDate(spec.event),
    locationName: spec.locationName,
    lat,
    lng,
    photoUrl,
    status: spec.status ?? 'open',
    ownerId: uids[spec.owner],
    ownerName: names[spec.owner],
    createdAt: Timestamp.fromDate(created),
    // Sunucu saati: uygulamanın artımlı eşitlemesi (`updatedAt > sonÇekim`)
    // yeni yüklenen örnek verileri de görsün.
    updatedAt: FieldValue.serverTimestamp(),
    deleted: false,
    keywords: keywordsFor(`${spec.title} ${spec.description} ${spec.locationName}`),
  };
}

// ------------------------------------------------------------------------- Ana

async function main() {
  const fsHost = process.env.FIRESTORE_EMULATOR_HOST;
  const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST;
  if (!(await emulatorReachable(fsHost)) || !(await emulatorReachable(authHost))) {
    console.error(`Emülatörlere ulaşılamadı (Firestore ${fsHost}, Auth ${authHost}).\n`
      + `Önce depo kökünde çalıştırın:  firebase emulators:start --project ${PROJECT_ID}`);
    process.exit(1);
  }

  initializeApp({ projectId: PROJECT_ID });
  const auth = getAuth();
  const db = getFirestore();

  if (RESET) await resetEmulators();

  const uids = {};
  const names = {};
  const batch = db.batch();
  for (const u of USERS) {
    const uid = await ensureUser(auth, u);
    uids[u.key] = uid;
    names[u.key] = u.name;
    // `AppUser.toFirestore()` ile aynı alanlar.
    batch.set(db.doc(`users/${uid}`), {
      id: uid,
      name: u.name,
      email: u.email,
      photoUrl: null,
      createdAt: Timestamp.fromDate(at(30, 10)),
    }, { merge: true });
  }

  let photoCount = 0;
  for (const spec of ITEMS) {
    const photo = await loadPhoto(spec);
    let photoUrl = null;
    if (photo) {
      // `FirebasePhotoService._uploadInline` ile aynı belge ve adres biçimi.
      batch.set(db.doc(`photos/${spec.id}`), {
        data: photo.bytes.toString('base64'),
        contentType: 'image/jpeg',
        ...(photo.size ?? {}),
        ownerId: uids[spec.owner],
        createdAt: FieldValue.serverTimestamp(),
      });
      photoUrl = `firestore://photos/${spec.id}?v=${photo.bytes.length}`;
      photoCount++;
    }
    batch.set(db.doc(`items/${spec.id}`), itemDoc(spec, uids, names, photoUrl));
  }
  await batch.commit();

  console.log(`✓ ${USERS.length} kullanıcı (şifre: ${PASSWORD})`);
  for (const u of USERS) console.log(`    ${u.email.padEnd(24)} ${u.name.padEnd(14)} uid=${uids[u.key]}`);
  console.log(`✓ ${ITEMS.length} ilan (${photoCount} fotoğraflı)`);
  for (const s of ITEMS) {
    const tag = s.type === 'lost' ? 'Kayıp  ' : 'Bulundu';
    const status = s.status === 'resolved' ? ' (teslim edildi)' : '';
    console.log(`    ${tag} ${s.title.padEnd(25)} ${s.locationName.padEnd(30)} ${names[s.owner]}${status}`);
  }
  console.log(`\nEmülatör arayüzü: http://127.0.0.1:4000/firestore`);
}

main().catch((e) => {
  console.error('Örnek veri yüklenemedi:', e);
  process.exit(1);
});
