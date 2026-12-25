import { DOCUMENT, inject } from '@angular/core';

import type { CartLine } from '@shared/cart/cart.service';
import type { AccountHint, BankAccount, DeliveryDetails, Order, SavedAddress } from '@shared/store-sections/account/account-port';

export type { AccountHint, BankAccount, DeliveryDetails, Order, SavedAddress } from '@shared/store-sections/account/account-port';

const RECEIPT_TYPES: Readonly<Record<string, string>> = { 'image/jpeg': 'jpg', 'image/png': 'png', 'image/webp': 'webp', 'application/pdf': 'pdf' };
const MAX_RECEIPT_BYTES = 5_242_880;

/**
 * Los pedidos del cliente que entró y sus direcciones. Tu backend comprueba cada llamada: aquí no se decide precio ni
 * existencias. Mientras no conectas tu API, los de ejemplo (`InMemoryOrdersService`); con ella, `HttpOrdersService`. Se
 * elige en `data.providers.ts`. El pago de ejemplo es una transferencia con comprobante: cámbialo por el tuyo.
 */
export abstract class OrdersService {
  protected readonly document = inject(DOCUMENT);

  /** Cuántos pedidos tiene y si guardó sus datos: con eso se dibuja el skeleton de la cuenta, sin inventar nada. */
  abstract hint(): Promise<AccountHint>;
  abstract addresses(): Promise<readonly SavedAddress[]>;
  /** Guarda una dirección (sin `id`, nueva). Devuelve la lista como quedó. */
  abstract saveAddress(details: DeliveryDetails, id: string | null): Promise<readonly SavedAddress[]>;
  abstract setDefaultAddress(id: string): Promise<readonly SavedAddress[]>;
  abstract deleteAddress(id: string): Promise<readonly SavedAddress[]>;
  /** Los datos de entrega predeterminados, o `null` si no hay. */
  abstract profile(): Promise<DeliveryDetails | null>;
  /** Confirma las líneas del carrito; el precio y las unidades los pone el servidor. */
  abstract place(details: DeliveryDetails, lines: readonly CartLine[]): Promise<Order>;
  /** Sus pedidos, del más nuevo al más viejo, y las cuentas a las que puede transferir. */
  abstract mine(): Promise<{ readonly orders: readonly Order[]; readonly bankAccounts: readonly BankAccount[] }>;
  abstract cancel(orderId: string): Promise<Order>;
  /** El comprobante que subió, para que lo vea. */
  abstract receiptUrl(path: string): Promise<string>;
  /** Avisa cuando un pedido propio cambia de estado; devuelve cómo dejar de escuchar. El aviso no trae datos. */
  abstract watch(listener: () => void): () => void;
  protected abstract sendReceipt(orderId: string, file: File): Promise<Order>;

  /** Sube el comprobante de pago: una foto o un PDF de hasta 5 MB. Las fotos se reducen antes. */
  async uploadReceipt(orderId: string, chosen: File): Promise<Order> {
    if (!RECEIPT_TYPES[chosen.type]) throw new Error('El comprobante debe ser una foto o un PDF.');
    const file = await this.lighter(chosen);
    if (file.size > MAX_RECEIPT_BYTES) throw new Error('El archivo pesa más de 5 MB. Envía una captura más liviana.');
    return this.sendReceipt(orderId, file);
  }

  /**
   * Una foto de teléfono pesa varios MB y tarda en abrirse: se sube reducida a 1600 px, en JPEG. Un PDF, o lo que el
   * navegador no sepa leer, va como está.
   */
  private async lighter(file: File): Promise<File> {
    if (!file.type.startsWith('image/')) return file;
    try {
      const bitmap = await createImageBitmap(file);
      const scale = Math.min(1, 1600 / Math.max(bitmap.width, bitmap.height));
      const canvas = this.document.createElement('canvas');
      canvas.width = Math.round(bitmap.width * scale);
      canvas.height = Math.round(bitmap.height * scale);
      const context = canvas.getContext('2d')!;
      // Lo transparente de una captura queda en blanco, no en negro.
      context.fillStyle = '#fff';
      context.fillRect(0, 0, canvas.width, canvas.height);
      context.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
      bitmap.close();
      const blob = await new Promise<Blob | null>((done) => canvas.toBlob(done, 'image/jpeg', 0.82));
      return blob && blob.size < file.size ? new File([blob], 'comprobante.jpg', { type: 'image/jpeg' }) : file;
    } catch {
      return file;
    }
  }
}
