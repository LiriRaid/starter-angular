import { signal } from '@angular/core';
import { DEFAULT_DESIGN_PREFERENCES } from './design-preferences.service';
import { HttpDesignPreferencesStore } from './http-design-preferences.store';

const answer = (status: number, body?: unknown): Response =>
  new Response(body === undefined ? null : JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json' },
  });

describe('HttpDesignPreferencesStore', () => {
  const url = '/api/design-preferences';
  let fetchSpy: ReturnType<typeof vi.fn<typeof fetch>>;

  const create = (
    options: Partial<ConstructorParameters<typeof HttpDesignPreferencesStore>[0]> = {},
  ) => new HttpDesignPreferencesStore({ url, fetch: fetchSpy, ...options });

  beforeEach(() => {
    fetchSpy = vi.fn<typeof fetch>();
  });

  describe('load', () => {
    it('pide el documento de la plataforma con las credenciales y cabeceras del proyecto', async () => {
      fetchSpy.mockResolvedValue(answer(200, { version: 'v3', preferences: { radius: 'sharp' } }));
      const document = await create({ headers: () => ({ authorization: 'Bearer token' }) }).load();
      expect(document).toEqual({ version: 'v3', preferences: { radius: 'sharp' } });
      const [address, init] = fetchSpy.mock.calls[0];
      expect(address).toBe(url);
      expect(init?.credentials).toBe('include');
      expect(new Headers(init?.headers).get('authorization')).toBe('Bearer token');
    });

    it('no tiene documento mientras nadie haya guardado uno (404 o 204)', async () => {
      fetchSpy.mockResolvedValueOnce(answer(404)).mockResolvedValueOnce(answer(204));
      expect(await create().load()).toBeNull();
      expect(await create().load()).toBeNull();
    });

    it('rechaza cuando el servidor falla o responde con algo que no es un documento', async () => {
      fetchSpy
        .mockResolvedValueOnce(answer(500))
        .mockResolvedValueOnce(answer(200, { preferences: {} }));
      await expect(create().load()).rejects.toThrow();
      await expect(create().load()).rejects.toThrow();
    });
  });

  describe('save', () => {
    it('envía las preferencias con PUT y responde con la versión nueva', async () => {
      fetchSpy.mockResolvedValue(
        answer(200, { version: 'v4', preferences: DEFAULT_DESIGN_PREFERENCES }),
      );
      const document = await create().save(DEFAULT_DESIGN_PREFERENCES);
      expect(document.version).toBe('v4');
      const [address, init] = fetchSpy.mock.calls[0];
      expect(address).toBe(url);
      expect(init?.method).toBe('PUT');
      expect(new Headers(init?.headers).get('content-type')).toBe('application/json');
      expect(JSON.parse(String(init?.body))).toEqual({ preferences: DEFAULT_DESIGN_PREFERENCES });
    });

    it('envía los valores de los componentes en el mismo cuerpo, y los recupera del mismo documento', async () => {
      const componentDefaults = {
        button: { size: 'small', severity: 'danger' },
        popover: { position: 'bottom' },
      };
      fetchSpy.mockResolvedValue(
        answer(200, {
          version: 'v5',
          preferences: { ...DEFAULT_DESIGN_PREFERENCES, componentDefaults },
        }),
      );
      const document = await create().save({ ...DEFAULT_DESIGN_PREFERENCES, componentDefaults });
      expect(JSON.parse(String(fetchSpy.mock.calls[0][1]?.body))).toEqual({
        preferences: { ...DEFAULT_DESIGN_PREFERENCES, componentDefaults },
      });
      expect(document.preferences).toMatchObject({ componentDefaults });
      fetchSpy.mockResolvedValue(
        answer(200, { version: 'v5', preferences: { componentDefaults } }),
      );
      expect((await create().load())?.preferences).toEqual({ componentDefaults });
    });

    it('rechaza cuando el servidor no lo acepta (403, 500)', async () => {
      fetchSpy.mockResolvedValueOnce(answer(403)).mockResolvedValueOnce(answer(500));
      await expect(create().save(DEFAULT_DESIGN_PREFERENCES)).rejects.toThrow();
      await expect(create().save(DEFAULT_DESIGN_PREFERENCES)).rejects.toThrow();
    });
  });

  describe('canSave', () => {
    it('deja intentarlo a todos, el servidor decide', () => {
      expect(create().canSave()).toBe(true);
    });

    it('es la señal del proyecto cuando la tiene', () => {
      const allowed = signal(false);
      const store = create({ canSave: allowed });
      expect(store.canSave()).toBe(false);
      allowed.set(true);
      expect(store.canSave()).toBe(true);
    });
  });
});
