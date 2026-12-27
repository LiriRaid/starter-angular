import { TestBed } from '@angular/core/testing';

import { ChatsService } from '@shared/inbox/chats.service';
import { SaPopover } from '@shared/components/sa-popover/sa-popover';
import { SaComposer } from './sa-composer';

describe('SaComposer, a mail nobody reads', () => {
  it('changes its help text with the thread, to the one of a note and back', async () => {
    TestBed.configureTestingModule({ imports: [SaComposer], providers: [{ provide: ChatsService, useValue: { team: async () => [], replies: async () => [] } }] });
    const fixture = TestBed.createComponent(SaComposer);
    fixture.componentRef.setInput('mode', 'email');
    await fixture.whenStable();
    const help = () => (fixture.nativeElement as HTMLElement).querySelector('.composer-editor [data-placeholder]')?.getAttribute('data-placeholder');
    expect(help()).toContain('respuesta del correo');
    fixture.componentRef.setInput('noReply', true);
    await fixture.whenStable();
    expect(help()).toContain('nota para tu equipo');
    fixture.componentRef.setInput('noReply', false);
    await fixture.whenStable();
    expect(help()).toContain('respuesta del correo');
  });
});

describe('SaComposer, the list of people to mention', () => {
  afterEach(() => vi.unstubAllGlobals());

  // La caja que lo contiene (con `container-type`) cambia el origen de lo fijo: la lista salía corrida hacia abajo y a la derecha.
  it('opens at the cursor even inside a box that moves the origin of fixed things', async () => {
    // jsdom no tiene la API de popover.
    vi.spyOn(SaPopover.prototype, 'show').mockImplementation(() => undefined);
    vi.spyOn(SaPopover.prototype, 'hide').mockImplementation(() => undefined);
    TestBed.configureTestingModule({ imports: [SaComposer], providers: [{ provide: ChatsService, useValue: { team: async () => [], replies: async () => [] } }] });
    const fixture = TestBed.createComponent(SaComposer);
    await fixture.whenStable();
    const anchor = (fixture.nativeElement as HTMLElement).querySelector<HTMLElement>('.composer-anchor')!;
    anchor.getBoundingClientRect = () => ({ left: 100, top: 50 }) as DOMRect;
    vi.stubGlobal('requestAnimationFrame', (run: FrameRequestCallback) => (run(0), 0));
    getSelection()?.removeAllRanges();
    const composer = fixture.componentInstance as unknown as { showPeople(people: unknown[], command: () => void, caret: unknown): void };
    composer.showPeople([], () => undefined, { left: 300, top: 400, height: 18 });
    expect([anchor.style.left, anchor.style.top]).toEqual(['200px', '350px']);
  });
  it('writes «Guardar nota» in white over its amber', async () => {
    TestBed.configureTestingModule({ providers: [{ provide: ChatsService, useValue: { team: async () => [], replies: async () => [] } }] });
    TestBed.createComponent(SaComposer);
    const styles = Array.from(document.querySelectorAll('style'), (style) => style.textContent ?? '').join('\n');
    expect(styles).toMatch(/\.composer-save-note\.sa-btn:not\(:disabled\)\s*\{[^}]*color: #fff/);
    expect(styles).toMatch(/\.composer-save-note\.sa-btn:disabled\s*\{[^}]*color: #fff/);
  });
});
