import { inject, signal } from '@angular/core';

import { STORE_ACCOUNT, type Order, type StoreAccountPort } from '@shared/store-sections/account/account-port';
import { STORE_PRODUCTS } from '@shared/store-sections/store-products';

const DETAILS = { name: 'María José Pérez López', phone: '+1 555 010 0123', region: 'Centro', city: 'Ciudad Norte', address: 'Calle 1 #23, casa azul' };
const ADDRESS = { ...DETAILS, id: 'muestra', isDefault: true };
const ORDER: Order = {
  ...DETAILS,
  id: 'muestra', number: 1, status: 'pending', total: 250, email: 'clienta@ejemplo.com', createdAt: '2026-12-20T15:00:00Z', expiresAt: '2026-12-21T15:00:00Z',
  receiptPath: null, rejectionReason: null, cancelReason: null,
  items: [{ productId: null, name: 'Producto de muestra', size: 'Única', image: '', unitPrice: 250, quantity: 1 }],
};

/**
 * Los datos de muestra de las pantallas de la cuenta y del pedido en la vista previa: nada se guarda ni se pide. Lo que
 * navega cambia de pantalla dentro de la vista previa.
 */
export function providePreviewAccount(go: () => (path: string) => void) {
  return {
    provide: STORE_ACCOUNT,
    useFactory: (): StoreAccountPort => {
      const navigate = go();
      // Con una foto del catálogo, si lo hay: así se ve como en la tienda.
      const catalog = inject(STORE_PRODUCTS, { optional: true });
      const photo = (): string => catalog?.()?.find((product) => product.images.length)?.images[0] ?? '';
      const order = (): Order => ({ ...ORDER, items: ORDER.items.map((item) => ({ ...item, image: photo() })) });
      return {
        customer: signal({ id: 'muestra', email: 'clienta@ejemplo.com', name: DETAILS.name }),
        signOut: async () => navigate('/sign-in'),
        addresses: async () => [ADDRESS],
        saveAddress: async () => [ADDRESS],
        setDefaultAddress: async () => [ADDRESS],
        deleteAddress: async () => [ADDRESS],
        photoUrl: async () => null,
        uploadPhoto: async () => undefined,
        removePhoto: async () => undefined,
        mine: async () => ({ orders: [order()], bankAccounts: [{ bank: 'Banco de ejemplo', kind: 'Ahorro', number: '0000-000000', holder: '__PROJECT_NAME__' }] }),
        watch: () => () => undefined,
        receiptUrl: async () => '',
        uploadReceipt: async () => ORDER,
        cancel: async () => ORDER,
        cart: {
          count: signal(1),
          items: signal([{ id: 'muestra', size: 'S', quantity: 1, name: 'Producto de muestra', image: photo(), price: 250, stock: 3, problem: '' }]),
          total: signal(250),
          ready: signal(true),
          refresh: async () => undefined,
          open: () => undefined,
        },
        place: async () => ORDER,
        go: (path) => navigate(path),
        rememberReturn: () => undefined,
      };
    },
  };
}
