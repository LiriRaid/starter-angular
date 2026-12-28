import { Component, PLATFORM_ID, signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { SaSkeletonRegion } from './sa-skeleton-region';

@Component({
  imports: [SaSkeletonRegion],
  template: `
    <section [saSkeletonRegion]="loading()">
      <h2>Título</h2>
      <ul>
        <li data-sk-row><span data-sk-dynamic>uno</span></li>
        <li data-sk-row><span data-sk-dynamic>dos</span></li>
      </ul>
    </section>
  `,
})
class Host {
  readonly loading = signal(true);
}

describe('SaSkeletonRegion', () => {
  afterEach(() => vi.useRealTimers());

  it('marks the region as busy while it loads and reveals the rows one after another', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const region = fixture.nativeElement.querySelector('section') as HTMLElement;
    expect(region.classList).toContain('sa-skr-loading');
    expect(region.getAttribute('aria-busy')).toBe('true');

    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] });
    fixture.componentInstance.loading.set(false);
    fixture.detectChanges();
    expect(region.classList).not.toContain('sa-skr-loading');
    expect(region.getAttribute('aria-busy')).toBeNull();
    expect(region.classList).toContain('sa-skr-reveal');
    const steps = Array.from(region.querySelectorAll<HTMLElement>('[data-sk-row]')).map((row) => row.style.getPropertyValue('--sk-i'));
    expect(steps).toEqual(['0', '1']);
    vi.advanceTimersByTime(1000);
    expect(region.classList).not.toContain('sa-skr-reveal');
  });

  // Lo que manda el servidor ya sale dibujado: con la marca, el navegador volvería a animarlo al abrir.
  it('never reveals on the server', () => {
    TestBed.configureTestingModule({ providers: [{ provide: PLATFORM_ID, useValue: 'server' }] });
    const fixture = TestBed.createComponent(Host);
    fixture.detectChanges();
    fixture.componentInstance.loading.set(false);
    fixture.detectChanges();
    expect((fixture.nativeElement.querySelector('section') as HTMLElement).classList).not.toContain('sa-skr-reveal');
  });
});

describe('a photo under the skeleton', () => {
  // Si la foto tarda más que los datos, sigue la misma barra: su propio hueco no se suma encima ni detrás.
  it('keeps the bar of the region until it arrives, instead of starting a second one', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const styles = Array.from(document.querySelectorAll('style')).map((style) => style.textContent ?? '').join('\n');
    expect(styles).toMatch(/\.sa-skr \[data-sk-dynamic\]:is\(\.is-photo-loading, :has\(\.is-photo-loading\)\)::before\s*\{[^}]*opacity: 1/);
    expect(styles).toMatch(/\.sa-skr \[data-sk-dynamic\] \.is-photo-loading::before\s*\{[^}]*content: none/);
    // El botón redondo mide su caja: si no, su silueta sale ovalada.
    expect(styles).toMatch(/\.sa-skr sa-button\[data-sk-round\]\s*\{[^}]*display: inline-flex/);
    // Debajo de lo que va sobre la foto (existencias, corazón, tallas).
    expect(styles).toMatch(/:has\(\.is-photo-loading\)\)::before\s*\{[^}]*z-index: 0/);
  });
});
