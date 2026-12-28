import { InjectionToken, type Signal } from '@angular/core';

import type { StoreCartItem } from '../store-cart-panel';

export type OrderStatus = 'pending' | 'review' | 'rejected' | 'approved' | 'cancelled';

export interface DeliveryDetails {
  readonly name: string;
  readonly phone: string;
  /** Provincia, estado o departamento. */
  readonly region: string;
  readonly city: string;
  readonly address: string;
}

/** Una dirección guardada; la predeterminada es la que sale puesta al pedir. */
export interface SavedAddress extends DeliveryDetails {
  readonly id: string;
  readonly isDefault: boolean;
}

export interface Order extends DeliveryDetails {
  readonly id: string;
  readonly number: number;
  readonly status: OrderStatus;
  readonly total: number;
  /** Lo que cuesta llevarlo, una vez acordado. */
  readonly shippingCost?: number | null;
  readonly email: string;
  readonly createdAt: string;
  readonly expiresAt: string | null;
  readonly receiptPath: string | null;
  readonly rejectionReason: string | null;
  readonly cancelReason: 'expired' | 'customer' | 'admin' | null;
  readonly items: readonly { readonly productId: string | null; readonly name: string; readonly size: string; readonly image: string; readonly unitPrice: number; readonly quantity: number }[];
}

export interface AccountHint {
  readonly orders: number;
  readonly profile: boolean;
  readonly addresses?: number;
}

export interface BankAccount {
  readonly bank: string;
  readonly kind: string;
  readonly number: string;
  readonly holder: string;
}

export interface StoreCustomer {
  /** La foto de su cuenta de Google, si entra con ella. */
  readonly googlePhoto?: string;
  readonly id: string;
  readonly email: string;
  readonly name?: string;
}

/**
 * De dónde sacan sus datos las pantallas de la cuenta y del pedido. La tienda pone los de verdad; la vista previa del
 * backoffice, unos de muestra: así las dos dibujan el mismo componente.
 */
export interface StoreAccountPort {
  readonly customer: Signal<StoreCustomer | null | undefined>;
  signOut(): Promise<void>;
  addresses(): Promise<readonly SavedAddress[]>;
  /** Sin `id` es una nueva. Todas devuelven la lista como quedó. */
  saveAddress(details: DeliveryDetails, id: string | null): Promise<readonly SavedAddress[]>;
  setDefaultAddress(id: string): Promise<readonly SavedAddress[]>;
  deleteAddress(id: string): Promise<readonly SavedAddress[]>;
  /** Un enlace a su foto, o `null` si no ha subido. */
  photoUrl(): Promise<string | null>;
  uploadPhoto(file: File): Promise<void>;
  removePhoto(): Promise<void>;
  mine(): Promise<{ readonly orders: readonly Order[]; readonly bankAccounts: readonly BankAccount[] }>;
  watch(listener: () => void): () => void;
  receiptUrl(path: string): Promise<string>;
  uploadReceipt(orderId: string, file: File): Promise<Order>;
  cancel(orderId: string): Promise<Order>;
  readonly cart: {
    readonly count: Signal<number>;
    readonly items: Signal<readonly StoreCartItem[]>;
    readonly total: Signal<number>;
    readonly ready: Signal<boolean>;
    refresh(): Promise<void>;
    open(): void;
  };
  /** Confirma lo que hay en el carrito y lo vacía. */
  place(details: DeliveryDetails): Promise<Order>;
  go(path: string, query?: Readonly<Record<string, string | number>>): void;
  /** Para volver aquí después de entrar. */
  rememberReturn(path: string): void;
}

export const STORE_ACCOUNT = new InjectionToken<StoreAccountPort>('STORE_ACCOUNT');
