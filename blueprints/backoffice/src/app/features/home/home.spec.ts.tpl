import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { NAV_APP_NAME_TOKEN, NAV_TREE_TOKEN } from '@core/navigation/navigation.tokens';
import type { NavigationGroup } from '@core/navigation/navigation.types';
import { provideSampleData } from '../../data.providers';
import { cardsInRow, Home } from './home';

const TREE: readonly NavigationGroup[] = [
  { label: 'General', items: [{ id: 'home', title: 'Inicio', link: '/home', icon: 'House' }, { id: 'metrics', title: 'Métricas', link: '/metrics', icon: 'LayoutGrid', description: 'Ventas e inventario.' }] },
  { label: 'Sistema', items: [{ id: 'preference-design', title: 'Preferencias', link: '/preference-design', hidden: () => true }] },
];

describe('Home', () => {
  const render = async () => {
    TestBed.configureTestingModule({
      imports: [Home],
      providers: [provideSampleData(), provideRouter([]), { provide: NAV_TREE_TOKEN, useValue: TREE }, { provide: NAV_APP_NAME_TOKEN, useValue: 'Mi proyecto' }],
    });
    const fixture = TestBed.createComponent(Home);
    await fixture.whenStable();
    return fixture.nativeElement as HTMLElement;
  };

  it('da la bienvenida al proyecto por su nombre', async () => {
    expect((await render()).querySelector('h1')?.textContent).toContain('Bienvenido a Mi proyecto');
  });

  it('muestra una tarjeta por cada módulo visible del menú, con su grupo, y deja fuera el inicio y los ocultos', async () => {
    const cards = Array.from((await render()).querySelectorAll<HTMLAnchorElement>('.home-module'));
    expect(cards.map((card) => card.textContent?.trim())).toEqual([expect.stringContaining('Métricas')]);
    expect(cards[0]?.textContent).toContain('General');
    expect(cards[0]?.getAttribute('href')).toBe('/metrics');
  });

  it('reparte las tarjetas en filas parejas, con las de más abajo', () => {
    const rows = (total: number, max: number) => Array.from({ length: total }, (_, index) => cardsInRow(index, total, max));
    expect(rows(13, 7)).toEqual([...Array(6).fill(6), ...Array(7).fill(7)]);
    expect(rows(13, 5)).toEqual([...Array(8).fill(4), ...Array(5).fill(5)]);
    expect(rows(11, 7)).toEqual([...Array(5).fill(5), ...Array(6).fill(6)]);
    expect(rows(3, 7)).toEqual([3, 3, 3]);
  });

  it('dibuja el icono de cada paso, no su nombre', async () => {
    for (const icon of Array.from((await render()).querySelectorAll('.home-step sa-icon'))) expect(icon.querySelector('svg')).not.toBeNull();
  });

  it('lista lo que falta por conectar, archivo por archivo, y los enlaces de Starter Angular', async () => {
    const element = await render();
    expect(element.querySelectorAll('.home-step').length).toBeGreaterThan(3);
    expect(element.textContent).toContain('src/app/data.providers.ts');
    expect(Array.from(element.querySelectorAll('.home-link')).map((link) => link.getAttribute('href'))).toContain('https://github.com/LiriRaid/starter-angular');
  });
});
