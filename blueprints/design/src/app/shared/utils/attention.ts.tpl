/** Avisar a quien no está mirando: la campana y el aviso del sistema. Lo usan el panel y el chat de la tienda. */

/** La campana: «Bell 3» de BigSoundBank (CC0). */
const SOUND_URL = '/sounds/notification-bell.mp3';
const VOLUME = 0.6;
/** El archivo dura 6 s: suena este tiempo y se apaga en el último medio segundo. */
const PLAY_SECONDS = 1.8;
const FADE_SECONDS = 0.5;
/** Una ráfaga de avisos suena una sola vez. */
const MIN_GAP_MS = 1500;
let last = 0;

/** El navegador no deja sonar hasta que la persona haya hecho algún clic en la página: entonces solo queda el aviso. */
export function chime(): void {
  const now = Date.now();
  if (now - last < MIN_GAP_MS || typeof Audio === 'undefined') return;
  last = now;
  const audio = new Audio(SOUND_URL);
  audio.volume = VOLUME;
  // Se mide con el propio audio: una pestaña oculta frena los temporizadores y la campana sonaría entera.
  audio.addEventListener('timeupdate', () => {
    const left = PLAY_SECONDS - audio.currentTime;
    if (left <= 0) audio.pause();
    else if (left < FADE_SECONDS) audio.volume = VOLUME * (left / FADE_SECONDS);
  });
  void audio.play()?.catch(() => undefined);
}

/** La pestaña no está al frente: otra pestaña, otra ventana o minimizada. */
export function away(document: Document): boolean {
  return document.visibilityState === 'hidden' || !document.hasFocus();
}

/** Los navegadores solo lo aceptan como respuesta a algo que la persona hizo. */
export function askToNotify(): void {
  if (typeof Notification === 'undefined' || Notification.permission !== 'default') return;
  try {
    void Notification.requestPermission();
  } catch {
    // Sin permiso solo se pierde el aviso del sistema.
  }
}

/** El aviso del sistema, con el permiso ya dado; al tocarlo vuelve a la pestaña. */
export function notifyAway(title: string, body: string, tag: string, open?: () => void): void {
  if (typeof Notification === 'undefined' || Notification.permission !== 'granted') return;
  try {
    const popup = new Notification(title, { body, tag, silent: true });
    popup.onclick = () => {
      window.focus();
      popup.close();
      open?.();
    };
  } catch {
    // Algunos móviles no dejan crearlo desde la página: queda el sonido.
  }
}
