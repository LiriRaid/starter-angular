import { Injectable } from '@angular/core';

import { sampleDelay } from '@shared/data/sample-delay';
import { AccountService, type Customer } from './account.service';

/** Donde la cuenta de ejemplo recuerda quién entró, mientras dure la pestaña. */
const SESSION_KEY = '__PROJECT_NAME__:sample-customer';
const EMAIL = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

/**
 * La cuenta de ejemplo: cualquier correo recibe un código y cualquier código entra; Google entra al momento como una
 * clienta de ejemplo. Nada sale del navegador. Conecta tu autenticación con `HttpAccountService` (o la tuya) en
 * `data.providers.ts`.
 */
@Injectable()
export class InMemoryAccountService extends AccountService {
  private photo: string | null = null;

  protected override async readSession(): Promise<Customer | null> {
    await sampleDelay(150);
    try {
      return JSON.parse(sessionStorage.getItem(SESSION_KEY) ?? 'null') as Customer | null;
    } catch {
      return null;
    }
  }

  override async requestCode(email: string): Promise<void> {
    await sampleDelay();
    if (!EMAIL.test(email.trim())) throw new Error('Revisa el correo: no parece válido.');
  }

  override async verifyCode(email: string, code: string): Promise<void> {
    await sampleDelay();
    if (!code.replace(/\s/g, '')) throw new Error('El código no es correcto o ya venció.');
    // Entrar con código no trae nombre: la tienda lo pide antes de seguir.
    this.keep({ id: 'cliente-ejemplo', email: email.trim().toLowerCase(), name: '' });
  }

  override async saveName(name: string): Promise<void> {
    await sampleDelay();
    const customer = this.customer();
    if (customer) this.keep({ ...customer, name: name.slice(0, 80) });
  }

  override async signInWithGoogle(): Promise<void> {
    await sampleDelay();
    this.keep({ id: 'cliente-ejemplo', email: 'clienta@ejemplo.com', name: 'Clienta de ejemplo' });
    this.alerts.showSuccess('Entraste a tu cuenta', 'Ya puedes confirmar tus pedidos.');
  }

  protected override async closeSession(): Promise<void> {
    await sampleDelay(150);
    try {
      sessionStorage.removeItem(SESSION_KEY);
    } catch {
      // Sin almacenamiento no había nada guardado.
    }
  }

  override async photoUrl(): Promise<string | null> {
    return this.photo;
  }

  protected override async savePhoto(photo: Blob): Promise<void> {
    await sampleDelay();
    if (this.photo) URL.revokeObjectURL(this.photo);
    this.photo = URL.createObjectURL(photo);
  }

  override async removePhoto(): Promise<void> {
    await sampleDelay();
    if (this.photo) URL.revokeObjectURL(this.photo);
    this.photo = null;
  }

  private keep(customer: Customer): void {
    try {
      sessionStorage.setItem(SESSION_KEY, JSON.stringify(customer));
    } catch {
      // Sin almacenamiento la sesión dura lo que la página.
    }
    this.state.set(customer);
  }
}
