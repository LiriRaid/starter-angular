import { Injectable } from '@angular/core';

import { chime } from '@shared/utils/attention';

@Injectable({ providedIn: 'root' })
export class NotificationSound {
  play(): void {
    chime();
  }
}
