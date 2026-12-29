import { TestBed } from '@angular/core/testing';

import { HttpChatService } from './http-chat.service';

describe('HttpChatService', () => {
  const session = { id: 'c1', token: 'llave' };
  const answer = (body: unknown) => new Response(JSON.stringify(body), { status: 200 });

  afterEach(() => vi.unstubAllGlobals());

  it('envía la clave de la conversación en una cabecera, nunca en la dirección', async () => {
    const fetcher = vi.fn(async () => answer({ url: 'https://files.test/a', path: 'c1/a' }));
    vi.stubGlobal('fetch', fetcher);
    TestBed.configureTestingModule({ providers: [HttpChatService] });
    const chat = TestBed.inject(HttpChatService);
    await chat.history(session);
    await chat.upload(session, new File(['a'], 'a.png', { type: 'image/png' }));
    expect(await chat.fileUrl(session, 'c1/a')).toBe('https://files.test/a');
    for (const [url, init] of fetcher.mock.calls as unknown as [string, RequestInit][]) {
      expect(url).not.toContain('llave');
      expect(init.headers).toMatchObject({ 'x-chat-token': 'llave' });
    }
    expect((fetcher.mock.calls as unknown as [string][])[2]![0]).toContain('/api/chat/c1/file?path=c1%2Fa');
  });
});
