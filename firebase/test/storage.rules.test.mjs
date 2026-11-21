// Cloud Storage güvenlik kuralları testleri.
// Çalıştırma (depo kökünden):
//   firebase emulators:exec --only firestore,storage --project demo-bul-getir "npm test --prefix firebase/test"
import { after, before, beforeEach, describe, it } from 'node:test';
import { readFileSync } from 'node:fs';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { deleteObject, getBytes, ref, uploadBytes } from 'firebase/storage';

const PROJECT_ID = 'demo-bul-getir';
let env;

const jpeg = (size = 64) => {
  const bytes = new Uint8Array(size);
  bytes.set([0xff, 0xd8, 0xff, 0xe0]);
  return bytes;
};
const meta = (ownerId, contentType = 'image/jpeg') => ({ contentType, customMetadata: { ownerId } });

const storageOf = (uid) =>
  (uid ? env.authenticatedContext(uid) : env.unauthenticatedContext()).storage();

before(async () => {
  env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    storage: { rules: readFileSync(new URL('../storage.rules', import.meta.url), 'utf8') },
  });
});

after(async () => {
  await env?.cleanup();
});

beforeEach(async () => {
  await env.clearStorage();
});

describe('items/<id>.jpg', () => {
  it('oturum açan kullanıcı kendi adına fotoğraf yükler ve herkes okur', async () => {
    await assertSucceeds(uploadBytes(ref(storageOf('ayse'), 'items/abc-123.jpg'), jpeg(), meta('ayse')));
    await assertSucceeds(getBytes(ref(storageOf('mehmet'), 'items/abc-123.jpg')));
    await assertFails(getBytes(ref(storageOf(null), 'items/abc-123.jpg')));
  });

  it('oturumsuz, sahipsiz veya başkası adına yükleme reddedilir', async () => {
    await assertFails(uploadBytes(ref(storageOf(null), 'items/a.jpg'), jpeg(), meta('ayse')));
    await assertFails(uploadBytes(ref(storageOf('ayse'), 'items/b.jpg'), jpeg(), { contentType: 'image/jpeg' }));
    await assertFails(uploadBytes(ref(storageOf('ayse'), 'items/c.jpg'), jpeg(), meta('mehmet')));
  });

  it('yalnızca 5 MB altındaki görseller kabul edilir', async () => {
    await assertFails(uploadBytes(ref(storageOf('ayse'), 'items/d.jpg'), jpeg(), meta('ayse', 'text/plain')));
    await assertFails(uploadBytes(ref(storageOf('ayse'), 'items/e.jpg'), jpeg(5 * 1024 * 1024), meta('ayse')));
    await assertSucceeds(uploadBytes(ref(storageOf('ayse'), 'items/f.jpg'), jpeg(5 * 1024 * 1024 - 1),
      meta('ayse')));
  });

  it('yalnızca .jpg ve items/ klasörü', async () => {
    await assertFails(uploadBytes(ref(storageOf('ayse'), 'items/g.png'), jpeg(), meta('ayse')));
    await assertFails(uploadBytes(ref(storageOf('ayse'), 'baska/h.jpg'), jpeg(), meta('ayse')));
  });

  it('üzerine yazma ve silme yalnızca yükleyene açıktır', async () => {
    await assertSucceeds(uploadBytes(ref(storageOf('ayse'), 'items/a.jpg'), jpeg(), meta('ayse')));
    await assertFails(uploadBytes(ref(storageOf('mehmet'), 'items/a.jpg'), jpeg(), meta('mehmet')));
    await assertFails(deleteObject(ref(storageOf('mehmet'), 'items/a.jpg')));
    await assertSucceeds(uploadBytes(ref(storageOf('ayse'), 'items/a.jpg'), jpeg(128), meta('ayse')));
    await assertSucceeds(deleteObject(ref(storageOf('ayse'), 'items/a.jpg')));
  });
});
