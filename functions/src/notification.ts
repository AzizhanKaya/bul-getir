/**
 * Gelen kutusu belgesinden FCM iletisi üretmek için saf yardımcılar
 * (Firebase'e bağımlı değil; birim testi: notification.test.ts).
 */

/** `users/{uid}/inbox/{id}` belgesi (`AppNotification.toFirestore` ile aynı). */
export interface InboxNotification {
  id?: string;
  kind?: string;
  title?: string;
  body?: string;
  itemId?: string | null;
  relatedItemId?: string | null;
  conversationId?: string | null;
  tagId?: string | null;
  senderId?: string | null;
  /** İsteğe bağlı: açılacak rota doğrudan verilebilir. */
  route?: string | null;
}

/**
 * Bildirime dokununca açılacak uygulama içi rota.
 * Uygulamadaki `NotificationRepository.routeFor` ile aynı eşleme.
 */
export function routeFor(n: InboxNotification): string {
  if (typeof n.route === 'string' && n.route.startsWith('/')) return n.route;
  switch (n.kind) {
    case 'message':
      return n.conversationId ? `/chats/${n.conversationId}` : '/chats';
    case 'match':
      return n.relatedItemId ? `/items/${n.relatedItemId}` : '/notifications';
    case 'tag_scan':
      return n.conversationId ? `/chats/${n.conversationId}` : '/tags';
    default:
      return '/notifications';
  }
}

/**
 * FCM `data` alanı: yalnızca metin değerler. Uygulama bildirim id'sini `id`
 * anahtarından okur (gelen kutusu kaydıyla tekilleştirme); `notificationId`
 * eski sürümler için korunur.
 */
export function dataPayload(notificationId: string, n: InboxNotification): Record<string, string> {
  const data: Record<string, string> = {
    route: routeFor(n),
    kind: n.kind ?? 'system',
    id: notificationId,
    notificationId,
  };
  for (const key of ['itemId', 'relatedItemId', 'conversationId', 'tagId', 'senderId'] as const) {
    const value = n[key];
    if (typeof value === 'string' && value.length > 0) data[key] = value;
  }
  return data;
}

/** Belgedeki `fcmTokens` dizisinden geçerli, tekrarsız jetonlar. */
export function tokensFrom(value: unknown): string[] {
  if (!Array.isArray(value)) return [];
  const tokens = value.filter((t): t is string => typeof t === 'string' && t.trim().length > 0);
  return [...new Set(tokens)];
}

/** Bu hata kodları jetonun artık geçersiz olduğunu gösterir; jeton silinir. */
export const INVALID_TOKEN_CODES = new Set([
  'messaging/invalid-registration-token',
  'messaging/registration-token-not-registered',
]);

/** Gönderim sonuçlarına göre silinmesi gereken jetonlar. */
export function invalidTokens(
  tokens: string[],
  responses: { success: boolean; error?: { code: string } }[],
): string[] {
  return tokens.filter((_, i) => {
    const r = responses[i];
    return r !== undefined && !r.success && r.error !== undefined && INVALID_TOKEN_CODES.has(r.error.code);
  });
}

/** Bildirim başlığı ve metni; FCM sınırlarına göre kısaltılır. */
export function displayText(n: InboxNotification): { title: string; body: string } {
  const clip = (s: string, max: number) => (s.length > max ? `${s.slice(0, max - 1)}…` : s);
  const title = typeof n.title === 'string' && n.title.trim() ? n.title.trim() : 'Bul-Getir';
  const body = typeof n.body === 'string' ? n.body.trim() : '';
  return { title: clip(title, 100), body: clip(body, 300) };
}
