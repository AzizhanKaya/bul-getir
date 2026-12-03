// Firestore güvenlik kuralları testleri.
// Çalıştırma (depo kökünden):
//   firebase emulators:exec --only firestore,storage --project demo-bul-getir "npm test --prefix firebase/test"
import { after, before, beforeEach, describe, it } from 'node:test';
import { readFileSync } from 'node:fs';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  orderBy,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

const PROJECT_ID = 'demo-bul-getir';
let env;

const ayse = () => env.authenticatedContext('ayse', { email: 'ayse@ogr.iuc.edu.tr' }).firestore();
const mehmet = () => env.authenticatedContext('mehmet', { email: 'mehmet@ogr.iuc.edu.tr' }).firestore();
const anon = () => env.unauthenticatedContext().firestore();

/** Rules'u devre dışı bırakarak başlangıç verisi yazar. */
async function seed(path, data) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), path), data);
  });
}

/** `Item.toFirestore()` ile aynı alanlar. */
function item(id, overrides = {}) {
  const now = Timestamp.fromDate(new Date('2026-12-10T10:00:00Z'));
  return {
    id,
    type: 'lost',
    title: 'Kulaklık',
    description: 'Siyah kablosuz kulaklık',
    category: 'electronics',
    eventDate: now,
    locationName: 'Kütüphane 2. kat',
    lat: 40.9909,
    lng: 28.7268,
    photoUrl: null,
    status: 'open',
    ownerId: 'ayse',
    ownerName: 'Ayşe Yılmaz',
    createdAt: now,
    updatedAt: serverTimestamp(),
    deleted: false,
    keywords: ['kablosuz', 'kat', 'kulaklik', 'kutuphane', 'siyah'],
    ...overrides,
  };
}

const conversationId = 'item1_ayse_mehmet';
function conversation(overrides = {}) {
  return {
    id: conversationId,
    subjectId: 'item1',
    subjectType: 'item',
    subjectTitle: 'Kulaklık',
    participants: ['ayse', 'mehmet'],
    participantNames: { ayse: 'Ayşe Yılmaz', mehmet: 'Mehmet Demir' },
    lastMessage: '',
    lastMessageAt: null,
    lastSenderId: null,
    unread: {},
    ...overrides,
  };
}

function message(id, overrides = {}) {
  return {
    id,
    conversationId,
    senderId: 'ayse',
    text: 'Merhaba, kulaklık bende olabilir.',
    createdAt: Timestamp.now(),
    ...overrides,
  };
}

before(async () => {
  env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
});

after(async () => {
  await env?.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
});

describe('genel', () => {
  it('oturum açmamış kullanıcı hiçbir şeyi okuyamaz', async () => {
    await seed('items/a', item('a', { updatedAt: Timestamp.now() }));
    await assertFails(getDoc(doc(anon(), 'items/a')));
    await assertFails(getDoc(doc(anon(), 'users/ayse')));
    await assertFails(setDoc(doc(anon(), 'items/b'), item('b')));
  });

  it('tanımsız koleksiyonlar kapalıdır', async () => {
    await assertFails(setDoc(doc(ayse(), 'misc/x'), { a: 1 }));
    await assertFails(getDoc(doc(ayse(), 'misc/x')));
  });
});

describe('users', () => {
  it('herkes profili okuyabilir, yalnızca sahibi yazabilir', async () => {
    const profile = { id: 'ayse', name: 'Ayşe Yılmaz', email: 'ayse@ogr.iuc.edu.tr', photoUrl: null,
      createdAt: serverTimestamp() };
    await assertSucceeds(setDoc(doc(ayse(), 'users/ayse'), profile));
    await assertSucceeds(getDoc(doc(mehmet(), 'users/ayse')));
    await assertFails(setDoc(doc(mehmet(), 'users/ayse'), { ...profile, name: 'Sahte' }));
    await assertSucceeds(setDoc(doc(ayse(), 'users/ayse'), { name: 'Ayşe Y.' }, { merge: true }));
    await assertSucceeds(updateDoc(doc(ayse(), 'users/ayse'), { fcmTokens: ['token-1'] }));
  });

  it('başka bir e-posta veya id yazılamaz; e-posta büyük/küçük harf duyarsız', async () => {
    await assertFails(setDoc(doc(ayse(), 'users/ayse'), { id: 'ayse', name: 'A', email: 'baska@ogr.iuc.edu.tr' }));
    await assertFails(setDoc(doc(ayse(), 'users/ayse'), { id: 'mehmet', name: 'A' }));
    await assertSucceeds(setDoc(doc(ayse(), 'users/ayse'), { id: 'ayse', name: 'A', email: 'Ayse@ogr.iuc.edu.tr' }));
  });
});

describe('users/{uid}/inbox', () => {
  const note = (overrides = {}) => ({
    id: 'n1', kind: 'match', title: 'Benzer ilan bulundu', body: 'Kulaklık ilanınıza benzer bir ilan var.',
    createdAt: Timestamp.now(), itemId: 'i1', relatedItemId: 'i2', conversationId: null, tagId: null,
    senderId: 'mehmet', ...overrides,
  });

  it('başkası bildirim bırakabilir; gönderen kendisi olmalı', async () => {
    await assertSucceeds(setDoc(doc(mehmet(), 'users/ayse/inbox/n1'), note()));
    await assertFails(setDoc(doc(mehmet(), 'users/ayse/inbox/n2'), note({ id: 'n2', senderId: 'ayse' })));
    await assertFails(setDoc(doc(mehmet(), 'users/ayse/inbox/n3'), note({ id: 'n3', kind: 'spam' })));
    await assertFails(setDoc(doc(mehmet(), 'users/ayse/inbox/n4'), note({ id: 'n4', title: '' })));
  });

  it('yalnızca sahibi okur, okundu işaretler ve siler', async () => {
    await seed('users/ayse/inbox/n1', note());
    await assertSucceeds(getDoc(doc(ayse(), 'users/ayse/inbox/n1')));
    await assertSucceeds(getDocs(collection(ayse(), 'users/ayse/inbox')));
    await assertFails(getDoc(doc(mehmet(), 'users/ayse/inbox/n1')));
    await assertFails(getDocs(collection(mehmet(), 'users/ayse/inbox')));

    await assertSucceeds(updateDoc(doc(ayse(), 'users/ayse/inbox/n1'), { read: true }));
    await assertFails(updateDoc(doc(ayse(), 'users/ayse/inbox/n1'), { title: 'Değişti' }));
    await assertFails(updateDoc(doc(mehmet(), 'users/ayse/inbox/n1'), { read: true }));

    await assertFails(deleteDoc(doc(mehmet(), 'users/ayse/inbox/n1')));
    await assertSucceeds(deleteDoc(doc(ayse(), 'users/ayse/inbox/n1')));
  });
});

describe('items', () => {
  it('oturum açan herkes ilanları okuyabilir ve sorgulayabilir', async () => {
    await seed('items/a', item('a', { updatedAt: Timestamp.now() }));
    await assertSucceeds(getDoc(doc(mehmet(), 'items/a')));
    await assertSucceeds(getDocs(query(collection(mehmet(), 'items'),
      where('updatedAt', '>', Timestamp.fromMillis(0)), orderBy('updatedAt'))));
    await assertSucceeds(getDocs(query(collection(mehmet(), 'items'),
      where('type', '==', 'lost'), where('category', '==', 'electronics'),
      where('status', '==', 'open'), where('deleted', '==', false))));
  });

  it('geçerli ilan yalnızca kendi adına oluşturulabilir', async () => {
    await assertSucceeds(setDoc(doc(ayse(), 'items/a'), item('a')));
    await assertFails(setDoc(doc(mehmet(), 'items/b'), item('b')));
    await assertFails(setDoc(doc(ayse(), 'items/c'), item('farkli-id')));
  });

  it('alan doğrulaması: tür, durum, başlık uzunluğu, sunucu saati', async () => {
    await assertSucceeds(setDoc(doc(ayse(), 'items/ok80'), item('ok80', { title: 'x'.repeat(80) })));
    await assertFails(setDoc(doc(ayse(), 'items/a1'), item('a1', { type: 'stolen' })));
    await assertFails(setDoc(doc(ayse(), 'items/a2'), item('a2', { status: 'closed' })));
    await assertFails(setDoc(doc(ayse(), 'items/a3'), item('a3', { title: '' })));
    await assertFails(setDoc(doc(ayse(), 'items/a4'), item('a4', { title: 'x'.repeat(81) })));
    await assertFails(setDoc(doc(ayse(), 'items/a5'), item('a5', { updatedAt: Timestamp.now() })));
    await assertFails(setDoc(doc(ayse(), 'items/a6'), item('a6', { deleted: 'hayir' })));
    await assertFails(setDoc(doc(ayse(), 'items/a7'), item('a7', { lat: '40.99' })));
    const { category, ...withoutCategory } = item('a8');
    await assertFails(setDoc(doc(ayse(), 'items/a8'), withoutCategory));
  });

  it('yalnızca sahibi günceller; sahiplik devredilemez', async () => {
    await seed('items/a', item('a', { updatedAt: Timestamp.now() }));
    await assertSucceeds(setDoc(doc(ayse(), 'items/a'), item('a', { status: 'resolved' })));
    await assertFails(setDoc(doc(mehmet(), 'items/a'), item('a', { status: 'resolved' })));
    await assertFails(setDoc(doc(ayse(), 'items/a'), item('a', { ownerId: 'mehmet' })));
  });

  it('silme işareti (tombstone) yalnızca sahibi tarafından yazılır', async () => {
    await seed('items/a', item('a', { updatedAt: Timestamp.now() }));
    await assertFails(updateDoc(doc(mehmet(), 'items/a'), { deleted: true, updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(doc(ayse(), 'items/a'), { deleted: true, updatedAt: Timestamp.now() }));
    await assertSucceeds(updateDoc(doc(ayse(), 'items/a'), { deleted: true, updatedAt: serverTimestamp() }));
  });

  it('yalnızca sahibi belgeyi tamamen silebilir', async () => {
    await seed('items/a', item('a', { updatedAt: Timestamp.now() }));
    await assertFails(deleteDoc(doc(mehmet(), 'items/a')));
    await assertSucceeds(deleteDoc(doc(ayse(), 'items/a')));
  });
});

describe('photos', () => {
  const photo = (ownerId = 'ayse') => ({
    data: Buffer.from('jpeg-bytes').toString('base64'), contentType: 'image/jpeg',
    width: 900, height: 675, ownerId, createdAt: serverTimestamp(),
  });

  it('kendi (veya henüz yazılmamış) ilanına fotoğraf yazılır', async () => {
    await assertSucceeds(setDoc(doc(ayse(), 'photos/yeni-ilan'), photo()));
    await seed('items/a', item('a', { updatedAt: Timestamp.now() }));
    await assertSucceeds(setDoc(doc(ayse(), 'photos/a'), photo()));
    await assertSucceeds(getDoc(doc(mehmet(), 'photos/a')));
  });

  it('başkasının ilanına veya başkası adına fotoğraf yazılamaz', async () => {
    await seed('items/a', item('a', { updatedAt: Timestamp.now() }));
    await assertFails(setDoc(doc(mehmet(), 'photos/a'), photo('mehmet')));
    await assertFails(setDoc(doc(mehmet(), 'photos/b'), photo('ayse')));
    await assertFails(setDoc(doc(ayse(), 'photos/c'), { ...photo(), contentType: 'text/html' }));
  });

  it('yalnızca sahibi değiştirir ve siler', async () => {
    await seed('photos/a', { ...photo(), createdAt: Timestamp.now() });
    await assertFails(setDoc(doc(mehmet(), 'photos/a'), photo('mehmet')));
    await assertFails(deleteDoc(doc(mehmet(), 'photos/a')));
    await assertSucceeds(setDoc(doc(ayse(), 'photos/a'), photo()));
    await assertSucceeds(deleteDoc(doc(ayse(), 'photos/a')));
  });
});

describe('conversations', () => {
  it('iki kişilik ve kendini içeren sohbet oluşturulur', async () => {
    await assertSucceeds(setDoc(doc(ayse(), `conversations/${conversationId}`), conversation()));
    await assertFails(setDoc(doc(ayse(), 'conversations/x1'), conversation({ participants: ['mehmet', 'zeynep'] })));
    await assertFails(setDoc(doc(ayse(), 'conversations/x2'),
      conversation({ participants: ['ayse', 'mehmet', 'zeynep'] })));
    await assertFails(setDoc(doc(ayse(), 'conversations/x3'), conversation({ participants: ['ayse', 'ayse'] })));
  });

  it('katılımcılar ve konu sohbet kimliğiyle eşleşmeli', async () => {
    // Başka bir çiftin sohbet kimliği önceden kapatılamaz.
    await assertFails(setDoc(doc(ayse(), 'conversations/item1_mehmet_zeynep'), conversation({ id: 'item1_mehmet_zeynep' })));
    await assertFails(setDoc(doc(ayse(), 'conversations/item2_ayse_mehmet'), conversation({ id: 'item2_ayse_mehmet' })));
    await assertFails(setDoc(doc(ayse(), 'conversations/rastgele'), conversation({ id: 'rastgele' })));
    await assertSucceeds(setDoc(doc(ayse(), `conversations/${conversationId}`),
      conversation({ participants: ['mehmet', 'ayse'] })));
  });

  it('yalnızca taraflar okur; listelemede katılımcı filtresi gerekir', async () => {
    await seed(`conversations/${conversationId}`, conversation());
    await assertSucceeds(getDoc(doc(mehmet(), `conversations/${conversationId}`)));
    const zeynep = env.authenticatedContext('zeynep').firestore();
    await assertFails(getDoc(doc(zeynep, `conversations/${conversationId}`)));
    await assertSucceeds(getDocs(query(collection(ayse(), 'conversations'),
      where('participants', 'array-contains', 'ayse'), orderBy('lastMessageAt', 'desc'))));
    await assertFails(getDocs(collection(ayse(), 'conversations')));
    await assertFails(getDocs(query(collection(zeynep, 'conversations'),
      where('participants', 'array-contains', 'ayse'))));
  });

  it('henüz olmayan sohbetin varlığını yalnızca taraflar sorgulayabilir', async () => {
    await assertSucceeds(getDoc(doc(ayse(), 'conversations/item9_ayse_mehmet')));
    const zeynep = env.authenticatedContext('zeynep').firestore();
    await assertFails(getDoc(doc(zeynep, 'conversations/item9_ayse_mehmet')));
  });

  it('taraflar günceller ama katılımcıları değiştiremez', async () => {
    await seed(`conversations/${conversationId}`, conversation());
    await assertSucceeds(updateDoc(doc(mehmet(), `conversations/${conversationId}`),
      { lastMessage: 'Selam', lastMessageAt: serverTimestamp(), lastSenderId: 'mehmet', 'unread.ayse': 1 }));
    await assertFails(updateDoc(doc(mehmet(), `conversations/${conversationId}`),
      { participants: ['mehmet', 'zeynep'] }));
    const zeynep = env.authenticatedContext('zeynep').firestore();
    await assertFails(updateDoc(doc(zeynep, `conversations/${conversationId}`), { lastMessage: 'x' }));
  });
});

describe('conversations/{id}/messages', () => {
  const path = (id) => `conversations/${conversationId}/messages/${id}`;

  it('taraflar mesaj gönderir; gönderen kendisi olmalı', async () => {
    await seed(`conversations/${conversationId}`, conversation());
    await assertSucceeds(setDoc(doc(ayse(), path('m1')), message('m1')));
    await assertFails(setDoc(doc(mehmet(), path('m2')), message('m2', { senderId: 'ayse' })));
    const zeynep = env.authenticatedContext('zeynep').firestore();
    await assertFails(setDoc(doc(zeynep, path('m3')), message('m3', { senderId: 'zeynep' })));
  });

  it('metin 1–2000 karakter olmalı', async () => {
    await seed(`conversations/${conversationId}`, conversation());
    await assertSucceeds(setDoc(doc(ayse(), path('m1')), message('m1', { text: 'x'.repeat(2000) })));
    await assertFails(setDoc(doc(ayse(), path('m2')), message('m2', { text: '' })));
    await assertFails(setDoc(doc(ayse(), path('m3')), message('m3', { text: 'x'.repeat(2001) })));
    await assertFails(setDoc(doc(ayse(), path('m4')), message('m4', { text: 42 })));
  });

  it('mesajlar düzenlenemez ve silinemez', async () => {
    await seed(`conversations/${conversationId}`, conversation());
    await seed(path('m1'), message('m1'));
    await assertFails(updateDoc(doc(ayse(), path('m1')), { text: 'düzeltme' }));
    await assertFails(deleteDoc(doc(ayse(), path('m1'))));
  });

  it('yalnızca taraflar okur', async () => {
    await seed(`conversations/${conversationId}`, conversation());
    await seed(path('m1'), message('m1'));
    await assertSucceeds(getDocs(query(collection(mehmet(), `conversations/${conversationId}/messages`),
      orderBy('createdAt'))));
    const zeynep = env.authenticatedContext('zeynep').firestore();
    await assertFails(getDoc(doc(zeynep, path('m1'))));
    await assertFails(getDocs(collection(zeynep, `conversations/${conversationId}/messages`)));
  });

  it('sohbet belgesi henüz yokken taraflar mesajları dinleyebilir', async () => {
    const messages = 'conversations/item9_ayse_mehmet/messages';
    await assertSucceeds(getDocs(query(collection(ayse(), messages), orderBy('createdAt'))));
    await assertSucceeds(getDocs(query(collection(mehmet(), messages), orderBy('createdAt'))));
    const zeynep = env.authenticatedContext('zeynep').firestore();
    await assertFails(getDocs(query(collection(zeynep, messages), orderBy('createdAt'))));
    await assertFails(getDoc(doc(zeynep, `${messages}/m1`)));
  });

  it('id biçimi farklı sohbette katılımcı listesi geçerlidir', async () => {
    await seed('conversations/eski1', conversation({ id: 'eski1' }));
    await seed('conversations/eski1/messages/m1', message('m1', { conversationId: 'eski1' }));
    await assertSucceeds(getDocs(query(collection(mehmet(), 'conversations/eski1/messages'), orderBy('createdAt'))));
    const zeynep = env.authenticatedContext('zeynep').firestore();
    await assertFails(getDocs(collection(zeynep, 'conversations/eski1/messages')));
  });

  it('sohbet ve ilk mesaj aynı toplu yazmada oluşturulabilir', async () => {
    const db = ayse();
    const batch = writeBatch(db);
    batch.set(doc(db, `conversations/${conversationId}`), conversation());
    batch.set(doc(db, path('m1')), message('m1'));
    await assertSucceeds(batch.commit());
  });
});

describe('tags', () => {
  const tag = (ownerId = 'ayse', overrides = {}) => ({
    id: 't1', ownerId, ownerName: 'Ayşe Yılmaz', label: 'Siyah sırt çantası',
    note: 'Bulursanız uygulamadan yazın.', category: 'bag', createdAt: Timestamp.now(),
    active: true, deleted: false, ...overrides,
  });

  it('herkes okur (QR okutan kişi), yalnızca sahibi yazar', async () => {
    await assertSucceeds(setDoc(doc(ayse(), 'tags/t1'), tag()));
    await assertSucceeds(getDoc(doc(mehmet(), 'tags/t1')));
    await assertSucceeds(getDoc(doc(mehmet(), 'tags/olmayan')));
    await assertFails(setDoc(doc(mehmet(), 'tags/t1'), tag('mehmet')));
    await assertFails(setDoc(doc(mehmet(), 'tags/t2'), tag('ayse')));
    await assertFails(setDoc(doc(ayse(), 'tags/t3'), tag('ayse', { label: '' })));
    await assertSucceeds(updateDoc(doc(ayse(), 'tags/t1'), { active: false }));
    await assertFails(updateDoc(doc(ayse(), 'tags/t1'), { ownerId: 'mehmet' }));
    await assertFails(deleteDoc(doc(mehmet(), 'tags/t1')));
    await assertSucceeds(deleteDoc(doc(ayse(), 'tags/t1')));
  });
});

describe('reports', () => {
  it('yalnızca kendi adına şikâyet oluşturulur, tekrar gönderilebilir ve okunamaz', async () => {
    const report = { reporterId: 'mehmet', itemId: 'a', reason: 'Uygunsuz içerik', createdAt: serverTimestamp() };
    await assertSucceeds(setDoc(doc(mehmet(), 'reports/a_mehmet'), report));
    // Aynı kişi aynı ilanı tekrar şikâyet ederse kendi kaydının üzerine yazar.
    await assertSucceeds(setDoc(doc(mehmet(), 'reports/a_mehmet'), { ...report, reason: 'Sahte ilan' }));
    await assertFails(setDoc(doc(mehmet(), 'reports/a_ayse'), { ...report, reporterId: 'ayse' }));
    await assertFails(setDoc(doc(mehmet(), 'reports/r2'), report));
    await assertFails(getDoc(doc(mehmet(), 'reports/a_mehmet')));
    await assertFails(setDoc(doc(ayse(), 'reports/a_mehmet'), { ...report, reporterId: 'ayse' }));
    await assertFails(deleteDoc(doc(mehmet(), 'reports/a_mehmet')));
  });
});
