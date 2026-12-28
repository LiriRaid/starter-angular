import { Injectable } from '@angular/core';

import { sampleDelay } from '@shared/data/sample-delay';
import { NewsletterService } from './newsletter.service';

/** El boletín de ejemplo: recuerda los correos de esta página y avisa si uno ya estaba. No manda nada. */
@Injectable()
export class InMemoryNewsletterService extends NewsletterService {
  private readonly emails = new Set<string>();

  override async subscribe(email: string): Promise<void> {
    await sampleDelay();
    const address = email.trim().toLowerCase();
    if (this.emails.has(address)) throw new Error('Ese correo ya está suscrito.');
    this.emails.add(address);
  }
}
