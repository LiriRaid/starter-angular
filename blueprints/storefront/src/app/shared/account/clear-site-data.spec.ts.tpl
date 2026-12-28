import { CART_STORAGE_KEY } from '@shared/cart/cart.service';
import { LIKES_STORAGE_KEY, VISITOR_STORAGE_KEY } from '@shared/catalog/catalog.service';
import { RETURN_KEY } from './account.service';
import { clearSiteData } from './clear-site-data';

describe('clearSiteData', () => {
  // Se parte de un navegador vacío: lo que dejó otra prueba no puede contar.
  beforeEach(() => {
    localStorage.clear();
    sessionStorage.clear();
  });
  afterEach(() => {
    vi.unstubAllGlobals();
    localStorage.clear();
  });

  it('vacía todo lo que guarda la tienda salvo el carrito, los me gusta y el id de visitante con el que cuentan', async () => {
    localStorage.setItem(CART_STORAGE_KEY, '[{"id":"a"}]');
    localStorage.setItem(LIKES_STORAGE_KEY, '["a"]');
    localStorage.setItem(VISITOR_STORAGE_KEY, 'abc');
    localStorage.setItem('store-mode', 'dark');
    sessionStorage.setItem(RETURN_KEY, '/orders');
    const remove = vi.fn(async () => true);
    vi.stubGlobal('caches', { keys: async () => ['v1'], delete: remove });
    await clearSiteData();
    expect(localStorage.getItem(CART_STORAGE_KEY)).toBe('[{"id":"a"}]');
    expect(localStorage.getItem(LIKES_STORAGE_KEY)).toBe('["a"]');
    expect(localStorage.getItem(VISITOR_STORAGE_KEY)).toBe('abc');
    expect(localStorage.length).toBe(3);
    expect(sessionStorage.length).toBe(0);
    expect(remove).toHaveBeenCalledWith('v1');
  });
});
