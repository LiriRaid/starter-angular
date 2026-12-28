import { TestBed } from '@angular/core/testing';
import { beforeEach } from 'vitest';
import { LUCIDE_ICONS } from '@lucide/angular';
import { SA_LUCIDE_ICONS } from '@core/common/icons/lucide-icons.provider';

// jsdom no implementa ResizeObserver; varios componentes observan su host con él.
if (typeof globalThis.ResizeObserver === 'undefined') {
  globalThis.ResizeObserver = class {
    observe(): void {}
    unobserve(): void {}
    disconnect(): void {}
  };
}

if (typeof document.elementFromPoint !== 'function') {
  document.elementFromPoint = () => document.body;
}

Object.defineProperty(HTMLCanvasElement.prototype, 'getContext', {
  configurable: true,
  value: () => null,
});

// Los iconos que la aplicación registra al arrancar (app.config.ts), disponibles en todas las pruebas.
beforeEach(() => {
  TestBed.configureTestingModule({
    providers: [{ provide: LUCIDE_ICONS, useExisting: SA_LUCIDE_ICONS }],
  });
});
