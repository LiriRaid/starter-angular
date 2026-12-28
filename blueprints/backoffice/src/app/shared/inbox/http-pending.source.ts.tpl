import { Injectable } from '@angular/core';

import { apiRequest } from '@core/http/api-request';
import { PendingSource, type Pending } from './pending.source';

/**
 * Los avisos contra tu API: `GET /api/pending` → `Pending` (las cifras que esta persona puede ver y la semana de avisos);
 * `PUT /api/pending` los marca vistos.
 */
@Injectable()
export class HttpPendingSource extends PendingSource {
  private readonly listeners = new Set<() => void>();

  override fetch(): Promise<Pending> {
    return apiRequest<Pending>('/api/pending', { messages: () => 'No se pudo leer lo pendiente.' });
  }

  override async markSeen(): Promise<void> {
    await apiRequest('/api/pending', { method: 'PUT', messages: () => 'No se pudo marcar como visto.' });
  }

  /** Conecta aquí tu canal en tiempo real (pedidos, mensajes, «me gusta») y llama a cada `listener` cuando algo llegue. */
  override watch(listener: () => void): () => void {
    this.listeners.add(listener);
    return () => void this.listeners.delete(listener);
  }
}
