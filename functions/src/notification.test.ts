import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import { dataPayload, displayText, invalidTokens, routeFor, tokensFrom } from './notification.js';

describe('routeFor', () => {
  it('uygulamadaki rotalarla aynı', () => {
    assert.equal(routeFor({ kind: 'message', conversationId: 'c1' }), '/chats/c1');
    assert.equal(routeFor({ kind: 'message' }), '/chats');
    assert.equal(routeFor({ kind: 'match', relatedItemId: 'i2' }), '/items/i2');
    assert.equal(routeFor({ kind: 'match' }), '/notifications');
    assert.equal(routeFor({ kind: 'tag_scan', conversationId: 'c2' }), '/chats/c2');
    assert.equal(routeFor({ kind: 'tag_scan' }), '/tags');
    assert.equal(routeFor({ kind: 'system' }), '/notifications');
    assert.equal(routeFor({ kind: 'match', route: '/items/x' }), '/items/x');
  });
});

describe('dataPayload', () => {
  it('yalnızca dolu metin alanlarını içerir', () => {
    assert.deepEqual(dataPayload('n1', { kind: 'message', conversationId: 'c1', itemId: null, senderId: 'u2' }), {
      route: '/chats/c1',
      kind: 'message',
      id: 'n1',
      notificationId: 'n1',
      conversationId: 'c1',
      senderId: 'u2',
    });
  });
});

describe('tokensFrom', () => {
  it('geçersiz ve tekrarlanan jetonları ayıklar', () => {
    assert.deepEqual(tokensFrom(['a', 'b', 'a', '', 3, null, ' ']), ['a', 'b']);
    assert.deepEqual(tokensFrom(undefined), []);
    assert.deepEqual(tokensFrom('a'), []);
  });
});

describe('invalidTokens', () => {
  it('yalnızca kaydı silinmiş jetonları döndürür', () => {
    const tokens = ['ok', 'gone', 'bad', 'busy'];
    const responses = [
      { success: true },
      { success: false, error: { code: 'messaging/registration-token-not-registered' } },
      { success: false, error: { code: 'messaging/invalid-registration-token' } },
      { success: false, error: { code: 'messaging/internal-error' } },
    ];
    assert.deepEqual(invalidTokens(tokens, responses), ['gone', 'bad']);
  });
});

describe('displayText', () => {
  it('boş başlıkta uygulama adını kullanır ve uzun metni kısaltır', () => {
    assert.deepEqual(displayText({ title: '  ', body: undefined }), { title: 'Bul-Getir', body: '' });
    assert.equal(displayText({ title: 'x', body: 'y'.repeat(500) }).body.length, 300);
  });
});
