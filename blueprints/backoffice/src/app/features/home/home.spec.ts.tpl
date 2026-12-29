import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { NAV_APP_NAME_TOKEN, NAV_TREE_TOKEN } from '@core/navigation/navigation.tokens';
import type { NavigationGroup } from '@core/navigation/navigation.types';
import { provideSampleData } from '../../data.providers';
import { Home } from './home';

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

  it('lista lo que falta por conectar, archivo por archivo, y los enlaces de Starter Angular', async () => {
    const element = await render();
    expect(element.querySelectorAll('.home-step').length).toBeGreaterThan(3);
    expect(element.textContent).toContain('src/app/data.providers.ts');
    expect(Array.from(element.querySelectorAll('.home-link')).map((link) => link.getAttribute('href'))).toContain('https://github.com/LiriRaid/starter-angular');
  });
});
