/**
 * La espera de un servidor de verdad, para los servicios de ejemplo (`in-memory-*.service.ts`): así se ven los skeletons
 * y los estados de carga antes de conectar tu API. Sin efecto en las pruebas.
 */
export function sampleDelay(ms = 350): Promise<void> {
  const testing = typeof (globalThis as { vi?: unknown }).vi !== 'undefined';
  return new Promise((resolve) => setTimeout(resolve, testing ? 0 : ms));
}

/** Una copia que el llamador puede guardar sin tocar los datos de ejemplo. */
export const clone = <T>(value: T): T => structuredClone(value);

/** Un identificador para lo que se crea en los datos de ejemplo. */
export const sampleId = (prefix: string): string => `${prefix}-${Date.now().toString(36)}${Math.random().toString(36).slice(2, 6)}`;

/** Una fecha relativa a ahora, para que los datos de ejemplo siempre parezcan recientes. */
export const ago = (minutes: number): string => new Date(Date.now() - minutes * 60_000).toISOString();
