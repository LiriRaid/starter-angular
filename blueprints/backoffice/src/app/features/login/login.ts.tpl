import { AfterViewInit, ChangeDetectionStrategy, Component, DestroyRef, ElementRef, afterNextRender, inject, signal, viewChild } from '@angular/core';
import { FormControl, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { Location } from '@angular/common';
import { ActivatedRoute, Router } from '@angular/router';
import { gsap } from 'gsap';

import { BUSINESS } from '@core/common/business';
import { clearSiteData } from '@core/session/clear-site-data';
import { InMemorySessionSource } from '@core/session/in-memory-session.source';
import { SessionService } from '@core/session/session.service';
import { SessionSource } from '@core/session/session.source';
import { expectWelcome, takeWelcome } from '@core/session/welcome';
import { ThemeService } from '@core/theme/theme.service';
// Cada componente desde su archivo: desde el índice, esta pantalla descargaría también los que no usa.
import { SaAvatar } from '@shared/components/sa-avatar/sa-avatar';
import { SaButton } from '@shared/components/sa-button/sa-button';
import { SaCheckbox } from '@shared/components/sa-checkbox/sa-checkbox';
import { SaIcon } from '@shared/components/sa-icon/sa-icon';
import { SaInput } from '@shared/components/sa-input/sa-input';
import { SaThemeColorPicker } from '@shared/components/sa-theme-color-picker/sa-theme-color-picker';
import { AlertService } from '@shared/services/alert.service';
import { LoginScene } from './login-scene';
import { SessionTakeover } from './session-takeover/session-takeover';

/** A dónde entra quien inicia sesión. */
const HOME = '/home';

/**
 * La entrada al panel. Con la sesión de ejemplo (`InMemorySessionSource`) cualquier correo y contraseña entran y se ofrece
 * ir directo al inicio del proyecto; con tu `SessionSource` conectado, entra quien tu backend autorice. Google, la sesión
 * única y el borrado de datos usan el mismo puerto (`core/session`).
 */
@Component({
  selector: '__PREFIX__-login',
  imports: [ReactiveFormsModule, SaAvatar, SaButton, SaCheckbox, SaIcon, SaInput, SaThemeColorPicker, SessionTakeover],
  providers: [LoginScene],
  templateUrl: './login.html',
  styleUrls: ['./login.css', './login-backdrop.css'],
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: {
    '(mousemove)': 'scene.pointer($event)',
    '(mouseleave)': 'scene.leave()',
    '(document:visibilitychange)': 'onVisibility()',
  },
})
export class Login implements AfterViewInit {
  protected readonly business = BUSINESS;
  protected readonly year = new Date().getFullYear();
  protected readonly headlines = [
    ['Tu negocio.', 'Todo en un solo lugar.'],
    ['Tu equipo.', 'Conectado y al día.'],
  ] as const;
  protected readonly details = [
    { icon: 'LayoutGrid', title: 'Métricas', text: 'Ventas e inventario al día.' },
    { icon: 'Receipt', title: 'Pedidos', text: 'Revisa, aprueba y envía.' },
    { icon: 'MessagesSquare', title: 'Mensajes', text: 'Chat y correo en un lugar.' },
  ] as const;

  protected readonly theme = inject(ThemeService);
  protected readonly scene = inject(LoginScene);
  private readonly session = inject(SessionService);
  private readonly router = inject(Router);
  private readonly alerts = inject(AlertService);
  private readonly element = inject<ElementRef<HTMLElement>>(ElementRef);
  private readonly destroyRef = inject(DestroyRef);
  private readonly canvas = viewChild<ElementRef<HTMLCanvasElement>>('scene');
  private readonly query = inject(ActivatedRoute).snapshot.queryParamMap;
  private readonly reason = this.query.get('error');

  /** La sesión de ejemplo está puesta: se dice y se ofrece entrar sin escribir nada. */
  protected readonly sample = inject(SessionSource) instanceof InMemorySessionSource;

  protected readonly form = new FormGroup({
    email: new FormControl('', { nonNullable: true, validators: [Validators.required, Validators.email] }),
    password: new FormControl('', { nonNullable: true, validators: [Validators.required] }),
    remember: new FormControl(true, { nonNullable: true }),
  });
  protected readonly showPassword = signal(false);
  protected readonly submitting = signal(false);
  protected readonly entering = signal(false);
  protected readonly clearing = signal(false);
  protected readonly cleared = signal('');
  private static readonly replacedMessage = 'Tu sesión se cerró desde otro dispositivo.';
  protected readonly error = signal(
    this.reason === 'forbidden' ? 'Esta cuenta no tiene permiso para entrar al panel.' : this.reason === 'replaced' ? Login.replacedMessage : this.reason ? 'No se pudo iniciar sesión. Inténtalo nuevamente.' : '',
  );
  /** La cuenta entró con otra sesión abierta: falta decidir cuál se queda. */
  protected readonly takingOver = signal(this.query.get('session') === 'pending');

  constructor() {
    // Una marca de un intento anterior que no llegó a entrar no saluda después.
    takeWelcome();
    if (!this.reason && !this.query.get('session')) void this.resume();
    const message = this.error();
    if (!message) return;
    // El motivo venía en la dirección: se quita para que refrescar no lo repita.
    const location = inject(Location);
    afterNextRender(() => location.replaceState(this.takingOver() ? '/login?session=pending' : '/login'));
    if (this.reason === 'replaced') this.alerts.showWarning('Tu sesión se cerró', message);
    else this.alerts.showError('No pudiste entrar', message);
  }

  /** Quien ya tiene sesión pasa al panel; si el servidor explica algo (otra sesión, reemplazo), se dice aquí. */
  private async resume(): Promise<void> {
    if (await this.session.check()) return void this.router.navigateByUrl(HOME);
    const explained = this.session.loginUrl();
    if (explained.includes('session=pending')) this.takingOver.set(true);
    else if (explained.includes('error=replaced')) {
      this.error.set(Login.replacedMessage);
      this.alerts.showWarning('Tu sesión se cerró', Login.replacedMessage);
    }
  }

  protected async submit(): Promise<void> {
    if (this.form.invalid || this.submitting()) {
      this.form.markAllAsTouched();
      return;
    }
    this.submitting.set(true);
    this.error.set('');
    try {
      await this.enter(() => this.session.signIn(this.form.getRawValue()));
    } finally {
      this.submitting.set(false);
    }
  }

  protected async google(): Promise<void> {
    this.error.set('');
    expectWelcome();
    await this.enter(() => this.session.signInWithGoogle());
  }

  /** Solo con la sesión de ejemplo: entra como el administrador de ejemplo y va al inicio del proyecto. */
  protected async goHome(): Promise<void> {
    this.entering.set(true);
    try {
      await this.enter(() => this.session.signInWithGoogle());
    } finally {
      this.entering.set(false);
    }
  }

  private async enter(signIn: () => Promise<boolean>): Promise<void> {
    try {
      expectWelcome();
      if (await signIn()) {
        await this.router.navigateByUrl(HOME);
        return;
      }
      if (this.session.loginUrl().includes('session=pending')) this.takingOver.set(true);
      else this.error.set('No se pudo iniciar sesión. Revisa tus datos.');
    } catch (error) {
      takeWelcome();
      this.error.set((error as Error).message || 'No se pudo iniciar sesión. Inténtalo nuevamente.');
    }
  }

  protected forgotPassword(): void {
    this.alerts.showInfo('Recuperar la contraseña', 'Conecta la recuperación con tu sistema de acceso (core/session).');
  }

  protected async clearData(): Promise<void> {
    this.clearing.set(true);
    this.cleared.set('');
    try {
      await clearSiteData();
      this.error.set('');
      this.cleared.set(`Listo: se borraron los datos de ${this.business.name} en este navegador.`);
      this.alerts.showSuccess('Datos borrados', `Se borró lo que ${this.business.name} guardaba en este navegador.`);
    } catch (error) {
      this.cleared.set((error as Error).message);
      this.alerts.showError('No se borraron los datos', (error as Error).message);
    } finally {
      this.clearing.set(false);
    }
  }

  protected onVisibility(): void {
    this.scene.visibility(document.hidden);
  }

  protected leaveTakeover(message: string): void {
    this.takingOver.set(false);
    this.error.set(message);
    if (message) this.alerts.showError('No pudiste entrar', message);
  }

  ngAfterViewInit(): void {
    if (typeof window.matchMedia !== 'function') return;
    const root = this.element.nativeElement;
    const canvas = this.canvas()?.nativeElement;
    if (canvas) this.scene.start(root, canvas);
    this.destroyRef.onDestroy(() => this.scene.stop());
    const media = gsap.matchMedia(root);
    media.add('(prefers-reduced-motion: no-preference)', () => {
      // Arranca visible: un texto transparente no cuenta como pintado hasta que aparece.
      gsap.fromTo('[data-login-enter]', { opacity: 0.4, y: 12 }, { opacity: 1, y: 0, duration: 0.6, stagger: 0.08, ease: 'power3.out', clearProps: 'opacity,transform' });
      gsap.fromTo('[data-preview-bar]', { scaleY: 0 }, { scaleY: 1, duration: 0.9, stagger: 0.06, ease: 'power3.out', delay: 0.4, transformOrigin: 'bottom' });
      return this.typeHeadlines(root);
    });
    this.destroyRef.onDestroy(() => media.revert());
  }

  /** El titular se escribe y se borra solo, alternando sus mensajes; se detiene con la pestaña oculta. */
  private typeHeadlines(root: HTMLElement): () => void {
    const lines = Array.from(root.querySelectorAll<HTMLElement>('[data-typing-line]'));
    const originals = lines.map((line) => line.textContent ?? '');
    const states = lines.map(() => ({ length: 0 }));
    // GSAP avisa en cada fotograma: el texto solo se toca cuando cambia de letras.
    const write = (index: number, message: readonly string[]): void => {
      const text = message[index]!.slice(0, Math.round(states[index]!.length));
      if (lines[index]!.textContent !== text) lines[index]!.textContent = text;
    };
    const timeline = gsap.timeline({ repeat: -1, repeatDelay: 0.8, delay: 0.3 });
    lines.forEach((line) => (line.textContent = ''));
    this.headlines.forEach((message) => {
      lines.forEach((line, index) => {
        timeline.to(states[index]!, {
          length: message[index]!.length,
          duration: message[index]!.length * 0.045,
          ease: 'none',
          onStart: () => line.classList.add('is-typing'),
          onUpdate: () => write(index, message),
          onComplete: () => line.classList.remove('is-typing'),
        });
      });
      timeline.to({}, { duration: 5 });
      [...lines].reverse().forEach((line) => {
        const index = lines.indexOf(line);
        timeline.to(states[index]!, { length: 0, duration: message[index]!.length * 0.018, ease: 'none', onUpdate: () => write(index, message) });
      });
    });
    const visibility = (): void => void timeline.paused(document.hidden);
    document.addEventListener('visibilitychange', visibility);
    return () => {
      document.removeEventListener('visibilitychange', visibility);
      lines.forEach((line, index) => {
        line.textContent = originals[index]!;
        line.classList.remove('is-typing');
      });
    };
  }
}
