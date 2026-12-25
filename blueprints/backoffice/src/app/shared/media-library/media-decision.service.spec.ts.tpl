import { TestBed } from '@angular/core/testing';
import { uploaded } from './media-uploader.testing';
import { MediaDecisionService } from './media-decision.service';

describe('MediaDecisionService', () => {
  const ask = (service: MediaDecisionService, kind: 'exists' | 'name_conflict' = 'exists') => service.ask({ kind, asset: uploaded('https://cdn.test/a.webp').asset });

  it('has nothing pending until someone asks', () => {
    expect(TestBed.inject(MediaDecisionService).pending()).toBeNull();
  });

  it('keeps the question open until it is answered, and resolves with the answer', async () => {
    const service = TestBed.inject(MediaDecisionService);
    const answer = ask(service, 'name_conflict');
    expect(service.pending()?.request.kind).toBe('name_conflict');
    service.answer(true);
    await expect(answer).resolves.toBe(true);
    expect(service.pending()).toBeNull();
  });

  it('cancels the question that was open when a new one arrives', async () => {
    const service = TestBed.inject(MediaDecisionService);
    const first = ask(service);
    const second = ask(service, 'name_conflict');
    await expect(first).resolves.toBe(false);
    service.answer(true);
    await expect(second).resolves.toBe(true);
  });

  it('ignores an answer when nothing is pending', () => {
    expect(() => TestBed.inject(MediaDecisionService).answer(true)).not.toThrow();
  });
});
