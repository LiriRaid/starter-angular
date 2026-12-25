import { signal } from '@angular/core';
import { provideHttpData } from '../../data.providers';
import { TestBed } from '@angular/core/testing';

import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import { StoreDesignService } from '@shared/store-design/store-design.service';
import { AlertService } from '@shared/services/alert.service';
import type { IAsToastAction } from '@shared/components/sa-toast/sa-toast.types';
import { StoreAppearance } from './store-appearance';

describe('StoreAppearance · Restablecer', () => {
  // El catálogo de estas pruebas es el adaptador HTTP: `fetch` contesta como tu API.
  beforeEach(() => TestBed.configureTestingModule({ providers: [provideHttpData()] }));
  const canUndo = signal(true);
  const design = { canUndo, undo: vi.fn(), redo: vi.fn() };
  const preferences = { reset: vi.fn(), save: vi.fn() };
  const alerts = { showInfo: vi.fn(), clear: vi.fn() };

  const create = (): StoreAppearance => {
    TestBed.configureTestingModule({
      providers: [
        { provide: StoreDesignService, useValue: design },
        { provide: DesignPreferencesService, useValue: preferences },
        { provide: AlertService, useValue: alerts },
      ],
    });
    return TestBed.runInInjectionContext(() => new StoreAppearance());
  };

  beforeEach(() => {
    vi.clearAllMocks();
    canUndo.set(true);
  });

  it('undoes the last action and says which one, with a button to take it back', () => {
    design.undo.mockReturnValue('Agregar sección');
    create().restore();

    expect(design.undo).toHaveBeenCalledOnce();
    expect(alerts.showInfo).toHaveBeenCalledOnce();
    const [title, message, action] = alerts.showInfo.mock.calls[0] as [string, string, IAsToastAction];
    expect(title).toBe('Acción restablecida');
    expect(message).toContain('Agregar sección');
    expect(action.label).toBe('Deshacer');
    action.execute();
    expect(design.redo).toHaveBeenCalledOnce();
  });

  it('keeps a single "Deshacer" on screen, the one of the last restore', () => {
    design.undo.mockReturnValueOnce('Agregar sección').mockReturnValueOnce('Eliminar sección');
    const page = create();
    page.restore();
    page.restore();
    expect(alerts.clear).toHaveBeenCalledTimes(2);
    expect(alerts.clear.mock.invocationCallOrder[1]).toBeLessThan(alerts.showInfo.mock.invocationCallOrder[1]!);
  });

  it('never empties the store or publishes anything', () => {
    design.undo.mockReturnValue('Eliminar sección');
    create().restore();
    expect(preferences.reset).not.toHaveBeenCalled();
    expect(preferences.save).not.toHaveBeenCalled();
  });

  it('says nothing when there is nothing to undo', () => {
    design.undo.mockReturnValue(null);
    create().restore();
    expect(alerts.showInfo).not.toHaveBeenCalled();
  });
});
