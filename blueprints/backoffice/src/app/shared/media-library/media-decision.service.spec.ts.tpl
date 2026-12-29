import { TestBed } from '@angular/core/testing';
import { uploaded } from './media-uploader.testing';
import { MediaDecisionService } from './media-decision.service';

describe('MediaDecisionService', () => {
  const ask = (service: MediaDecisionService, kind: 'exists' | 'name_conflict' = 'exists') => service.ask({ kind, asset: uploaded('https://cdn.test/a.webp').asset });

  it('no tiene nada pendiente hasta que alguien pregunta', () => {
    expect(TestBed.inject(MediaDecisionService).pending()).toBeNull();
  });

  it('mantiene la pregunta abierta hasta que se responde, y resuelve con la respuesta', async () => {
    const service = TestBed.inject(MediaDecisionService);
    const answer = ask(service, 'name_conflict');
    expect(service.pending()?.request.kind).toBe('name_conflict');
    service.answer(true);
    await expect(answer).resolves.toBe(true);
    expect(service.pending()).toBeNull();
  });

  it('cancela la pregunta que estaba abierta cuando llega otra', async () => {
    const service = TestBed.inject(MediaDecisionService);
    const first = ask(service);
    const second = ask(service, 'name_conflict');
    await expect(first).resolves.toBe(false);
    service.answer(true);
    await expect(second).resolves.toBe(true);
  });

  it('ignora una respuesta cuando no hay nada pendiente', () => {
    expect(() => TestBed.inject(MediaDecisionService).answer(true)).not.toThrow();
  });
});
