import { Component } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { SaPageHero } from './sa-page-hero';

@Component({
  imports: [SaPageHero],
  template: `
    <sa-page-hero eyebrow="Administración" heading="Órdenes" description="Pedidos de la tienda">
      <button hero-actions type="button">Nueva</button>
      <p class="kpis">Cifras</p>
    </sa-page-hero>
  `,
})
class Host {}

describe('SaPageHero', () => {
  it('shows the section, the title and the description, with the action and the content in their places', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const hero = fixture.nativeElement as HTMLElement;
    expect(hero.querySelector('.admin-eyebrow')?.textContent).toBe('Administración');
    expect(hero.querySelector('h1')?.textContent).toBe('Órdenes');
    expect(hero.querySelector('p')?.textContent).toBe('Pedidos de la tienda');
    const [top, bottom] = Array.from(hero.querySelectorAll('.admin-hero__content'));
    expect(top?.querySelector('[hero-actions]')?.textContent).toBe('Nueva');
    expect(bottom?.querySelector('.kpis')?.textContent).toBe('Cifras');
  });
});
