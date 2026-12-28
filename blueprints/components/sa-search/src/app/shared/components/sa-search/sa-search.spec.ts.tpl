import { FormControl } from '@angular/forms';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { By } from '@angular/platform-browser';
import { of } from 'rxjs';
import { SaTooltip } from '../sa-tooltip/sa-tooltip.directive';
import { SaSearch, type SaSearchResult, type SaSearchSource } from './sa-search';

describe('SaSearch', () => {
  let fixture: ComponentFixture<SaSearch>;
  let component: SaSearch;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [SaSearch],
    }).compileComponents();

    fixture = TestBed.createComponent(SaSearch);
    component = fixture.componentInstance;
    fixture.componentRef.setInput('control', new FormControl<string | null>(''));
    fixture.detectChanges();
  });

  it('emits the collapsed search event when used in collapsed mode', () => {
    vi.useFakeTimers();

    fixture.componentRef.setInput('mode', 'collapsed');
    fixture.detectChanges();
    vi.advanceTimersByTime(400);
    fixture.detectChanges();

    const emitSpy = vi.spyOn(component.collapsedSearchClick, 'emit');
    const button = fixture.nativeElement.querySelector(
      'button[aria-label="Buscar"]',
    ) as HTMLButtonElement;

    button.click();

    expect(emitSpy).toHaveBeenCalled();

    vi.useRealTimers();
  });

  it('names the collapsed search button in a tooltip on hover', () => {
    vi.useFakeTimers();
    try {
      fixture.componentRef.setInput('mode', 'collapsed');
      fixture.detectChanges();
      vi.advanceTimersByTime(400);
      fixture.detectChanges();
      const tips = fixture.debugElement.queryAll(By.directive(SaTooltip)).map((node) => node.injector.get(SaTooltip).content())
        // El botón de solo icono trae la suya vacía cuando quien lo usa ya puso una.
        .filter(Boolean);
      expect(tips).toEqual(['Buscar']);
    } finally {
      vi.useRealTimers();
    }
  });

  describe('opening from the collapsed button', () => {
    // Los frames se avanzan a mano: esperar el requestAnimationFrame real de jsdom caducaba en CI.
    const nextFrames = async (): Promise<void> => {
      await vi.advanceTimersByTimeAsync(100);
      fixture.detectChanges();
    };
    const collapsedFixture = (): HTMLButtonElement => {
      fixture.destroy();
      fixture = TestBed.createComponent(SaSearch);
      component = fixture.componentInstance;
      document.body.append(fixture.nativeElement);
      fixture.componentRef.setInput('control', new FormControl<string | null>(''));
      fixture.componentRef.setInput('mode', 'collapsed');
      fixture.detectChanges();
      return fixture.nativeElement.querySelector(
        'button[aria-label="Buscar"]',
      ) as HTMLButtonElement;
    };
    const field = (): HTMLInputElement =>
      fixture.nativeElement.querySelector('input') as HTMLInputElement;

    beforeEach(() => {
      vi.useFakeTimers({ toFake: ['requestAnimationFrame', 'cancelAnimationFrame', 'setTimeout', 'clearTimeout'] });
    });

    afterEach(() => {
      fixture.nativeElement.remove();
      vi.useRealTimers();
    });

    it('puts the cursor in the field once the parent expands it after the click', async () => {
      collapsedFixture().click();
      fixture.componentRef.setInput('mode', 'input');
      fixture.detectChanges();
      await nextFrames();

      expect(field()).not.toBeNull();
      expect(document.activeElement).toBe(field());
    });

    it('focuses the field without scrolling its container, which is still narrower than the field while it widens', async () => {
      const focus = vi.spyOn(HTMLInputElement.prototype, 'focus');
      collapsedFixture().click();
      fixture.componentRef.setInput('mode', 'input');
      fixture.detectChanges();
      await nextFrames();

      expect(focus).toHaveBeenCalledWith({ preventScroll: true });
      focus.mockRestore();
    });

    it('does the same when it expands into chat mode', async () => {
      collapsedFixture().click();
      fixture.componentRef.setInput('mode', 'chat');
      fixture.detectChanges();
      await nextFrames();

      expect(document.activeElement).toBe(field());
    });

    it('forgets the request when the parent does not expand it in time, so a later change does not steal the focus', async () => {
      collapsedFixture().click();
      vi.advanceTimersByTime(2000);
      fixture.componentRef.setInput('mode', 'input');
      fixture.detectChanges();
      await nextFrames();

      expect(field()).not.toBeNull();
      expect(document.activeElement).not.toBe(field());
    });

    it('does not steal focus when the parent changes the mode without a click on the collapsed button', async () => {
      collapsedFixture();
      fixture.componentRef.setInput('mode', 'input');
      fixture.detectChanges();
      await nextFrames();

      expect(field()).not.toBeNull();
      expect(document.activeElement).not.toBe(field());
    });
  });

  it('emits the search term when Enter is pressed', () => {
    const emitSpy = vi.spyOn(component.searchEnter, 'emit');
    component.control().setValue('  inbox  ');

    component.onKeyup(new KeyboardEvent('keyup', { key: 'Enter' }));

    expect(emitSpy).toHaveBeenCalledWith('inbox');
  });

  it('emits backClick in chat mode', () => {
    fixture.componentRef.setInput('mode', 'chat');
    fixture.detectChanges();

    const emitSpy = vi.spyOn(component.backClick, 'emit');
    const button = fixture.nativeElement.querySelector(
      'button[aria-label="Cerrar búsqueda"]',
    ) as HTMLButtonElement;

    button.click();

    expect(emitSpy).toHaveBeenCalled();
  });

  it('delays the collapsed render when switching from input to collapsed mode', () => {
    vi.useFakeTimers();

    fixture.componentRef.setInput('mode', 'input');
    fixture.detectChanges();

    fixture.componentRef.setInput('mode', 'collapsed');
    fixture.detectChanges();

    expect(component.renderCollapsed()).toBe(false);
    expect((fixture.nativeElement as HTMLElement).classList.contains('sa-search--input')).toBe(
      true,
    );

    vi.advanceTimersByTime(400);
    fixture.detectChanges();

    expect(component.renderCollapsed()).toBe(true);

    vi.useRealTimers();
  });

  it('allows the expanded width to be configured in rem', () => {
    fixture.componentRef.setInput('widthRem', 22);
    fixture.detectChanges();
    expect((fixture.nativeElement as HTMLElement).style.getPropertyValue('--sa-search-width')).toBe(
      '22rem',
    );
  });

  describe('the results popover', () => {
    const RESULTS: readonly SaSearchResult[] = [
      { id: 'users', title: 'Usuarios', subtitle: 'Gestión', icon: 'Users', link: '/users' },
      { id: 'reports', title: 'Reportes', link: '/reports' },
      { id: 'reports', title: 'Configuración', link: '/reports' },
    ];
    const byTitle: SaSearchSource = (term) =>
      RESULTS.filter((result) => result.title.toLowerCase().includes(term.toLowerCase()));

    const host = (): HTMLElement => fixture.nativeElement as HTMLElement;
    const field = (): HTMLInputElement => host().querySelector('input') as HTMLInputElement;
    const options = (): HTMLElement[] =>
      Array.from(host().querySelectorAll<HTMLElement>('[role="option"]'));
    const key = (name: string): void => {
      field().dispatchEvent(
        new KeyboardEvent('keydown', { key: name, bubbles: true, cancelable: true }),
      );
      fixture.detectChanges();
    };
    const settle = async (): Promise<void> => {
      await new Promise((resolve) => setTimeout(resolve, 5));
      await fixture.whenStable();
      fixture.detectChanges();
    };
    const type = async (text: string): Promise<void> => {
      field().dispatchEvent(new FocusEvent('focusin', { bubbles: true }));
      component.control().setValue(text);
      await settle();
    };

    beforeEach(() => {
      fixture.componentRef.setInput('source', byTitle);
      fixture.componentRef.setInput('debounceMs', 0);
      fixture.detectChanges();
    });

    it('opens under the field with what the source returns for the trimmed term', async () => {
      const source = vi.fn(byTitle);
      fixture.componentRef.setInput('source', source);
      await type('  re  ');

      expect(source).toHaveBeenCalledWith('re');
      expect(options().map((option) => option.textContent?.trim())).toEqual(['Reportes']);
    });

    it('shows the subtitle under the title', async () => {
      await type('usu');
      expect(options()[0].textContent).toContain('Gestión');
    });

    it('takes the results of a promise or an observable as well', async () => {
      fixture.componentRef.setInput('source', (term: string) => Promise.resolve(byTitle(term)));
      await type('conf');
      expect(options()).toHaveLength(1);

      fixture.componentRef.setInput('source', (term: string) => of(byTitle(term)));
      await type('usu');
      expect(options()).toHaveLength(1);
    });

    it('says it is searching while the source answers, and "Sin resultados" when nothing matches', async () => {
      let answer: (results: readonly SaSearchResult[]) => void = () => undefined;
      fixture.componentRef.setInput(
        'source',
        () => new Promise<readonly SaSearchResult[]>((resolve) => (answer = resolve)),
      );
      await type('zzz');
      expect(host().textContent).toContain('Buscando…');

      answer([]);
      await settle();
      expect(host().textContent).toContain('Sin resultados');
      expect(host().querySelector('[role="listbox"]')).toBeNull();
    });

    it('stays closed without a source, and while the field is empty or not focused', async () => {
      component.control().setValue('re');
      await settle();
      expect(host().querySelector('.sa-search-panel')).toBeNull();

      fixture.componentRef.setInput('source', null);
      await type('re');
      expect(host().querySelector('.sa-search-panel')).toBeNull();
      expect(field().getAttribute('role')).toBeNull();
    });

    it('marks the field as a combobox that points at the active option', async () => {
      await type('r');
      expect(field().getAttribute('role')).toBe('combobox');
      expect(field().getAttribute('aria-expanded')).toBe('true');
      expect(field().getAttribute('aria-controls')).toBe(
        host().querySelector('[role="listbox"]')?.id,
      );
      expect(field().getAttribute('aria-activedescendant')).toBe(options()[0].id);

      key('ArrowDown');
      await settle();
      expect(field().getAttribute('aria-activedescendant')).toBe(options()[1].id);
      expect(options()[1].getAttribute('aria-selected')).toBe('true');
    });

    it('moves with the arrows, wrapping at both ends, and chooses with Enter', async () => {
      const chosen = vi.spyOn(component.resultSelect, 'emit');
      await type('r');
      expect(options()).toHaveLength(3);

      key('ArrowUp');
      key('Enter');

      expect(chosen).toHaveBeenCalledWith(RESULTS[2]);
      expect(component.control().value).toBe('');
      await settle();
      expect(host().querySelector('[role="listbox"]')).toBeNull();
    });

    it('does not choose with Enter while the source has not answered the new term', async () => {
      const chosen = vi.spyOn(component.resultSelect, 'emit');
      await type('usu');
      fixture.componentRef.setInput('debounceMs', 1000);
      component.control().setValue('usux');
      fixture.detectChanges();

      key('Enter');
      expect(chosen).not.toHaveBeenCalled();
    });

    it('chooses with a click', async () => {
      const chosen = vi.spyOn(component.resultSelect, 'emit');
      await type('usu');
      options()[0].click();
      expect(chosen).toHaveBeenCalledWith(RESULTS[0]);
    });

    it('closes and clears the field with Escape', async () => {
      await type('usu');
      key('Escape');
      await settle();
      expect(component.control().value).toBe('');
      expect(host().querySelector('.sa-search-panel')).toBeNull();
    });

    it('opens again when typing goes on in the field after Escape', async () => {
      document.body.append(fixture.nativeElement);
      field().focus();
      await type('usu');
      key('Escape');
      await settle();

      component.control().setValue('rep');
      await settle();
      expect(options().map((option) => option.textContent?.trim())).toEqual(['Reportes']);
      fixture.nativeElement.remove();
    });

    it('closes when the focus leaves the search', async () => {
      await type('usu');
      field().dispatchEvent(
        new FocusEvent('focusout', { bubbles: true, relatedTarget: document.body }),
      );
      await settle();
      expect(host().querySelector('.sa-search-panel')).toBeNull();
    });
  });
});
