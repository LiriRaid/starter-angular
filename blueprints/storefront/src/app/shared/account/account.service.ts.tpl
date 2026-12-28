import { DOCUMENT, PLATFORM_ID, inject, signal } from '@angular/core';
import { isPlatformBrowser } from '@angular/common';

import { CHAT_KEY } from '@shared/chat/chat-key';
import { AlertService } from '@shared/services/alert.service';
import { squarePhoto } from './square-photo';

export interface Customer {
  /** La foto de su cuenta de Google, si entra con ella. */
  readonly googlePhoto?: string;
  readonly id: string;
  readonly email: string;
  /** El nombre con el que se registró (Google); con código por correo no hay hasta que lo escribe. */
  readonly name?: string;
}

/** Donde se recuerda a dónde volver después de entrar, también a través de la vuelta de Google. */
export const RETURN_KEY = '__PROJECT_NAME__:return';
/** Anota a dónde volver después de entrar; sin almacenamiento, después de entrar se queda en el perfil. */
export function rememberReturn(path: string): void {
  try {
    sessionStorage.setItem(RETURN_KEY, path);
  } catch {
    // El navegador no deja guardar nada.
  }
}
/** La marca de que se salió a entrar con Google. */
const WELCOME_KEY = '__PROJECT_NAME__:welcome';

const PHOTO_TYPES = ['image/jpeg', 'image/png', 'image/webp'];
const MAX_PHOTO_BYTES = 3 * 1024 * 1024;

/**
 * Quién está comprando. Tu backend decide qué puede hacer cada cuenta; aquí solo se entra, se sale y se cuida la foto.
 * Mientras no conectas tu autenticación, la cuenta de ejemplo (`InMemoryAccountService`); con ella, `HttpAccountService`.
 * Se elige en `data.providers.ts`. La sesión solo existe en el navegador: el servidor nunca la lee.
 */
export abstract class AccountService {
  protected readonly document = inject(DOCUMENT);
  protected readonly alerts = inject(AlertService);
  protected readonly onBrowser = isPlatformBrowser(inject(PLATFORM_ID));
  protected readonly state = signal<Customer | null | undefined>(undefined);
  private starting: Promise<void> | null = null;

  /** `undefined` mientras no se ha leído la sesión guardada; `null` si nadie ha entrado. */
  readonly customer = this.state.asReadonly();

  /** La sesión guardada, o `null`. */
  protected abstract readSession(): Promise<Customer | null>;
  /** Manda un código de un solo uso al correo. */
  abstract requestCode(email: string): Promise<void>;
  /** Entra con el código que escribió; la sesión queda en `customer`. */
  abstract verifyCode(email: string, code: string): Promise<void>;
  /** El nombre de una cuenta que entró sin él: es el que ven la tienda y el backoffice. */
  abstract saveName(name: string): Promise<void>;
  /** Sale a entrar con Google y vuelve a `/sign-in`. */
  abstract signInWithGoogle(): Promise<void>;
  /** Cierra la sesión de este navegador en el servidor. */
  protected abstract closeSession(): Promise<void>;
  /** Un enlace a su foto, o `null` si no ha subido. */
  abstract photoUrl(): Promise<string | null>;
  protected abstract savePhoto(photo: Blob): Promise<void>;
  abstract removePhoto(): Promise<void>;

  /** Lee la sesión guardada, una sola vez. */
  start(): Promise<void> {
    if (!this.onBrowser) return Promise.resolve();
    return (this.starting ??= this.readSession()
      .then((customer) => {
        this.state.set(customer);
        this.greet();
      })
      .catch(() => this.state.set(null)));
  }

  /** La foto recortada al cuadrado y reducida: lo que se ve es un círculo pequeño. */
  async uploadPhoto(file: File): Promise<void> {
    if (!PHOTO_TYPES.includes(file.type)) throw new Error('La foto debe ser JPG, PNG o WebP.');
    const photo = await squarePhoto(file, this.document);
    if (photo.size > MAX_PHOTO_BYTES) throw new Error('La foto pesa demasiado. Elige una más liviana.');
    await this.savePhoto(photo);
  }

  async signOut(): Promise<void> {
    await this.closeSession();
    // En un equipo compartido, quien entre después no ve su conversación.
    try {
      this.document.defaultView?.localStorage.removeItem(CHAT_KEY);
    } catch {
      // Sin almacenamiento no había nada guardado.
    }
    this.state.set(null);
  }

  /** Recuerda, hasta la vuelta, que se salió a entrar con Google. */
  protected markGoogle(expected: boolean): void {
    try {
      if (expected) sessionStorage.setItem(WELCOME_KEY, '1');
      else sessionStorage.removeItem(WELCOME_KEY);
    } catch {
      // Sin almacenamiento no hay saludo; lo demás funciona igual.
    }
  }

  private greet(): void {
    try {
      if (sessionStorage.getItem(WELCOME_KEY) !== '1') return;
    } catch {
      return;
    }
    this.markGoogle(false);
    if (this.state()) this.alerts.showSuccess('Entraste a tu cuenta', 'Ya puedes confirmar tus pedidos.');
  }
}
