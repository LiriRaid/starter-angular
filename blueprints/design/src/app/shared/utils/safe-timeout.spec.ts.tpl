import { describe, expect, it, vi, beforeEach, afterEach } from 'vitest';
import { DestroyRef } from '@angular/core';
import { safeTimeout, createTimer } from './safe-timeout';

/** Simulacro mínimo de DestroyRef: guarda los callbacks registrados para que las pruebas disparen la destrucción. */
function makeDestroyRef(): { ref: DestroyRef; triggerDestroy: () => void } {
  const callbacks: (() => void)[] = [];
  const ref = {
    onDestroy(fn: () => void) {
      callbacks.push(fn);
      return () => {};
    },
  } as unknown as DestroyRef;
  return {
    ref,
    triggerDestroy: () => callbacks.forEach((fn) => fn()),
  };
}

describe('safeTimeout', () => {
  beforeEach(() => vi.useFakeTimers());
  afterEach(() => vi.useRealTimers());

  it('ejecuta el manejador tras la espera indicada', () => {
    const handler = vi.fn();
    const { ref } = makeDestroyRef();

    safeTimeout(handler, 300, ref);
    expect(handler).not.toHaveBeenCalled();

    vi.advanceTimersByTime(300);
    expect(handler).toHaveBeenCalledTimes(1);
  });

  it('no ejecuta el manejador antes de que pase la espera', () => {
    const handler = vi.fn();
    const { ref } = makeDestroyRef();

    safeTimeout(handler, 500, ref);
    vi.advanceTimersByTime(499);
    expect(handler).not.toHaveBeenCalled();
  });

  it('la función de cancelar devuelta impide que el manejador se ejecute', () => {
    const handler = vi.fn();
    const { ref } = makeDestroyRef();

    const cancel = safeTimeout(handler, 300, ref);
    cancel();

    vi.advanceTimersByTime(300);
    expect(handler).not.toHaveBeenCalled();
  });

  it('se cancela solo cuando destroyRef.onDestroy salta antes que el temporizador', () => {
    const handler = vi.fn();
    const { ref, triggerDestroy } = makeDestroyRef();

    safeTimeout(handler, 300, ref);
    triggerDestroy();

    vi.advanceTimersByTime(300);
    expect(handler).not.toHaveBeenCalled();
  });

  it('registra una limpieza en destroyRef', () => {
    const onDestroySpy = vi.fn().mockReturnValue(() => {});
    const ref = { onDestroy: onDestroySpy } as unknown as DestroyRef;

    safeTimeout(() => {}, 100, ref);
    expect(onDestroySpy).toHaveBeenCalledTimes(1);
    expect(typeof onDestroySpy.mock.calls[0][0]).toBe('function');
  });
});

describe('createTimer', () => {
  beforeEach(() => vi.useFakeTimers());
  afterEach(() => vi.useRealTimers());

  it('set ejecuta el manejador tras la espera indicada', () => {
    const handler = vi.fn();
    const { ref } = makeDestroyRef();

    const timer = createTimer(ref);
    timer.set(handler, 200);

    vi.advanceTimersByTime(200);
    expect(handler).toHaveBeenCalledTimes(1);
  });

  it('set cancela un manejador pendiente antes de programar el nuevo', () => {
    const first = vi.fn();
    const second = vi.fn();
    const { ref } = makeDestroyRef();

    const timer = createTimer(ref);
    timer.set(first, 300);
    timer.set(second, 300); // reemplaza al primero

    vi.advanceTimersByTime(300);
    expect(first).not.toHaveBeenCalled();
    expect(second).toHaveBeenCalledTimes(1);
  });

  it('clear impide que un manejador pendiente se ejecute', () => {
    const handler = vi.fn();
    const { ref } = makeDestroyRef();

    const timer = createTimer(ref);
    timer.set(handler, 200);
    timer.clear();

    vi.advanceTimersByTime(200);
    expect(handler).not.toHaveBeenCalled();
  });

  it('clear no hace nada cuando no hay temporizador pendiente', () => {
    const { ref } = makeDestroyRef();
    const timer = createTimer(ref);
    // no debe lanzar
    expect(() => timer.clear()).not.toThrow();
  });

  it('se cancela solo con destroyRef.onDestroy', () => {
    const handler = vi.fn();
    const { ref, triggerDestroy } = makeDestroyRef();

    const timer = createTimer(ref);
    timer.set(handler, 300);
    triggerDestroy();

    vi.advanceTimersByTime(300);
    expect(handler).not.toHaveBeenCalled();
  });

  it('registra una limpieza onDestroy al crearse', () => {
    const onDestroySpy = vi.fn().mockReturnValue(() => {});
    const ref = { onDestroy: onDestroySpy } as unknown as DestroyRef;

    createTimer(ref);
    expect(onDestroySpy).toHaveBeenCalledTimes(1);
  });
});
