import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { DesignPreferencesService } from '../../core/design-preferences/design-preferences.service';
import { Settings } from './settings';

describe('Settings', () => {
  const layoutTraits = signal({ compact: false, floating: false, transparent: false });

  beforeEach(async () => {
    layoutTraits.set({ compact: false, floating: false, transparent: false });
    await TestBed.configureTestingModule({
      imports: [Settings],
      providers: [
        provideRouter([]),
        { provide: DesignPreferencesService, useValue: { layoutTraits } },
      ],
    }).compileComponents();
  });

  it('shows the title and a place for its sections in the floating-wide shell', async () => {
    const fixture = TestBed.createComponent(Settings);
    await fixture.whenStable();
    const compiled = fixture.nativeElement as HTMLElement;
    expect(compiled.querySelector('h1')?.textContent).toContain('Settings');
    expect(compiled.querySelector('router-outlet')).not.toBeNull();
    expect(compiled.querySelector('nav[aria-label="Settings sections"]')).toBeNull();
  });

  it('shows the section panel only in the compact shell', async () => {
    layoutTraits.set({ compact: true, floating: false, transparent: false });
    const fixture = TestBed.createComponent(Settings);
    await fixture.whenStable();
    const compiled = fixture.nativeElement as HTMLElement;
    const links = Array.from(compiled.querySelectorAll('nav[aria-label="Settings sections"] a'));

    expect(links.map((link) => link.textContent?.trim())).toEqual(['General', 'Notifications']);
    expect(links.map((link) => link.getAttribute('href'))).toEqual([
      '/settings/general',
      '/settings/notifications',
    ]);
    expect(compiled.querySelector('router-outlet')).not.toBeNull();
  });
});
