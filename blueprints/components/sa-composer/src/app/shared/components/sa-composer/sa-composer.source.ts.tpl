import { InjectionToken } from '@angular/core';

/** Una persona del equipo que se puede mencionar en una nota. */
export interface SaComposerMember {
  readonly id: string;
  readonly name: string;
  readonly avatarUrl?: string | null;
  readonly role?: string | null;
  readonly presence?: 'online' | 'away' | 'busy' | 'invisible';
}

/** Una respuesta guardada; su cuerpo es HTML corto y puede llevar `{{cliente}}` y `{{marca}}`. */
export interface SaComposerSavedReply {
  readonly id: string;
  readonly title: string;
  readonly body: string;
}

/**
 * De dónde saca el composer el equipo y las respuestas guardadas. Lo da la pantalla que lo usa
 * (`providers: [{ provide: SA_COMPOSER_SOURCE, useExisting: … }]`); sin él no hay menciones ni respuestas guardadas.
 * Cada método que cambia algo devuelve la lista nueva, y un error con mensaje se muestra tal cual.
 */
export interface SaComposerSource {
  team(): Promise<readonly SaComposerMember[]>;
  replies(): Promise<readonly SaComposerSavedReply[]>;
  saveReply(id: string | null, title: string, body: string): Promise<readonly SaComposerSavedReply[]>;
  deleteReply(id: string): Promise<readonly SaComposerSavedReply[]>;
}

export const SA_COMPOSER_SOURCE = new InjectionToken<SaComposerSource>('SA_COMPOSER_SOURCE');
