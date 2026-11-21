/**
 * Bul-Getir Cloud Functions (2. nesil).
 *
 * Uygulama bildirimleri Firestore üzerinden taşır: gönderen cihaz alıcının
 * `users/{uid}/inbox/{id}` koleksiyonuna belge yazar; alıcı cihaz uygulama
 * açıkken bu koleksiyonu dinleyip yerel bildirim gösterir. Bu fonksiyon aynı
 * belge için FCM push gönderir, böylece uygulama kapalıyken de bildirim
 * ulaşır. Cloud Functions yalnızca Blaze planında dağıtılabilir; uygulama
 * bu fonksiyon olmadan da (yalnızca uygulama içi bildirimlerle) çalışır.
 */
import { initializeApp } from 'firebase-admin/app';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import * as logger from 'firebase-functions/logger';
import { setGlobalOptions } from 'firebase-functions/v2';
import { onDocumentCreated } from 'firebase-functions/v2/firestore';

import { dataPayload, displayText, InboxNotification, invalidTokens, tokensFrom } from './notification.js';

initializeApp();
setGlobalOptions({ maxInstances: 10 });

/**
 * Gelen kutusuna yeni bildirim düşünce alıcının cihazlarına FCM push gönderir.
 * Jetonlar `users/{uid}.fcmTokens` dizisindedir; geçersiz olanlar silinir.
 */
export const onInboxCreated = onDocumentCreated('users/{uid}/inbox/{notificationId}', async (event) => {
  const snap = event.data;
  if (!snap) return;
  const { uid, notificationId } = event.params;
  const notification = snap.data() as InboxNotification;

  const userRef = getFirestore().doc(`users/${uid}`);
  const user = await userRef.get();
  const tokens = tokensFrom(user.get('fcmTokens'));
  if (tokens.length === 0) {
    logger.info('Kullanıcının kayıtlı cihazı yok, push gönderilmedi', { uid, notificationId });
    return;
  }

  const { title, body } = displayText(notification);
  const data = dataPayload(notificationId, notification);
  if (process.env.FUNCTIONS_EMULATOR === 'true') {
    // Emülatörde FCM yoktur (demo projesinin kimlik bilgisi yok); iletiyi günlüğe yaz.
    logger.info('Emülatör: push gönderilmedi, ileti hazır', { uid, tokens: tokens.length, title, body, data });
    return;
  }

  const response = await getMessaging().sendEachForMulticast({
    tokens,
    notification: { title, body },
    data,
    android: { priority: 'high', notification: { sound: 'default', tag: notificationId } },
    apns: { payload: { aps: { sound: 'default', threadId: notification.conversationId ?? undefined } } },
  });

  const stale = invalidTokens(tokens, response.responses);
  if (stale.length > 0) {
    await userRef.update({ fcmTokens: FieldValue.arrayRemove(...stale) });
  }
  logger.info('Push gönderildi', {
    uid,
    notificationId,
    success: response.successCount,
    failure: response.failureCount,
    removedTokens: stale.length,
  });
});
