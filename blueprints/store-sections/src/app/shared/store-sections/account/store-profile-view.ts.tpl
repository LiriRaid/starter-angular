import { ChangeDetectionStrategy, Component, computed, effect, inject, input, output, signal, untracked, DestroyRef, ElementRef, Injector, afterNextRender } from '@angular/core';

import { SaButton } from '../../components/sa-button/sa-button';
import { SaSkeletonRegion } from '../../components/sa-skeleton-region/sa-skeleton-region';
import { AlertService } from '../../services/alert.service';
import { deriveInitials as initials } from '../../utils/derive-initials';
import { STORE_ACCOUNT, type AccountHint } from './account-port';
import { AddressBook } from './store-address-book';

/** La cuenta del cliente: su foto, su nombre y correo, sus direcciones y por dónde seguir. */
@Component({
  selector: '__PREFIX__-store-profile-view',
  imports: [AddressBook, SaButton, SaSkeletonRegion],
  template: `
    <div class="profile-view">
      <h1 class="store-heading">Tu cuenta</h1>
      <section class="profile-card" aria-label="Tus datos de la cuenta" [saSkeletonRegion]="account.customer() === undefined">
        <span class="profile-photo" data-sk-dynamic data-sk-round>
          @if (pending(); as chosen) {
            <img [src]="chosen.url" alt="Así se verá tu foto" width="96" height="96" />
          } @else if (shown(); as url) {
            <img [src]="url" alt="Tu foto de perfil" width="96" height="96" referrerpolicy="no-referrer" (error)="broken()" />
          } @else {
            <span aria-hidden="true">{{ face() }}</span>
          }
        </span>
        <div class="profile-who">
          @if (account.customer(); as customer) {
            @if (name()) {
              <strong class="text-body-2-bold">{{ name() }}</strong>
            }
            <p class="text-caption-1-regular">{{ customer.email }}</p>
            <input #picker type="file" hidden accept="image/jpeg,image/png,image/webp" (change)="choose($event)" />
            <div class="profile-upload">
              @if (pending()) {
                <sa-button icon="Check" label="Guardar foto" styleClass="store-filled" [loading]="working()" (onClick)="savePhoto()" />
                <sa-button variant="outlined" label="Cancelar" styleClass="store-outlined" [disabled]="working()" (onClick)="cancelChoice()" />
              } @else if (removing()) {
                <span class="text-caption-1-regular">{{ google() ? '¿Volver a la foto de Google?' : '¿Eliminar tu foto?' }}</span>
                <sa-button variant="outlined" label="No" styleClass="store-outlined" [disabled]="working()" (onClick)="ask(false)" />
                <sa-button variant="text" [label]="google() ? 'Sí, volver' : 'Sí, eliminar'" styleClass="store-danger" [loading]="working()" (onClick)="removePhoto()" />
              } @else {
                <sa-button icon="Camera" [label]="shown() ? 'Cambiar foto' : 'Subir foto'" styleClass="store-filled" (onClick)="picker.click()" />
                @if (photo()) {
                  <sa-button variant="text" icon="Trash2" [label]="google() ? 'Volver a la foto de Google' : 'Eliminar foto'" styleClass="store-danger" (onClick)="ask(true)" />
                }
              }
            </div>
            @if (google() && !photo() && !pending()) {
              <p class="profile-note text-caption-1-regular">Es la foto de tu cuenta de Google. Si subes otra, solo cambia aquí.</p>
            }
          } @else {
            <!-- La forma de su nombre, su correo y el botón de la foto mientras se lee la sesión: con las piezas de verdad. -->
            <span role="status" class="profile-hidden">Cargando tu cuenta…</span>
            <strong class="text-body-2-bold" data-sk-dynamic aria-hidden="true">Nombre y apellido</strong>
            <p class="text-caption-1-regular" data-sk-dynamic aria-hidden="true">nombre&#64;correo.com</p>
            <span class="profile-upload" aria-hidden="true" inert><span class="profile-shape" data-sk-dynamic data-sk-box><sa-button icon="Camera" label="Subir foto" styleClass="store-filled" /></span></span>
          }
        </div>
      </section>

      <!-- Lo mismo mientras se lee la sesión y después: solo cambia que todavía no se puede tocar. -->
      <div class="profile-rest" [attr.inert]="account.customer() ? null : ''">
        <__PREFIX__-address-book [expected]="hint()?.addresses ?? null" [accountName]="account.customer()?.name ?? ''" (named)="rename($event)" />
        <div class="profile-actions">
          <sa-button icon="Receipt" label="Mis pedidos" styleClass="store-filled" (onClick)="account.go('/orders')" />
          <sa-button variant="text" icon="LogOut" label="Cerrar sesión" styleClass="store-danger" [disabled]="leaving()" (onClick)="signOut()" />
        </div>
      </div>
    </div>
  `,
  styleUrls: ['./store-buttons.css', './store-profile-view.css'],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class StoreProfileView {
  protected readonly account = inject(STORE_ACCOUNT);
  private readonly alerts = inject(AlertService);
  private readonly injector = inject(Injector);
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef).nativeElement;
  /** Lo que el API anunció que hay, para dibujar el skeleton solo de eso. */
  readonly hint = input<AccountHint | null>(null);
  /** El nombre con el que se ve la cuenta, para la dirección de la página. */
  readonly named = output<string>();
  /** La que subió en la tienda. */
  protected readonly photo = signal<string | null>(null);
  /** La de su cuenta de Google: la que se ve mientras no suba una propia. */
  protected readonly google = computed(() => this.account.customer()?.googlePhoto ?? null);
  private readonly googleFailed = signal(false);
  protected readonly shown = computed(() => this.photo() ?? (this.googleFailed() ? null : this.google()));
  /** La foto elegida, a la vista y todavía sin guardar. */
  protected readonly pending = signal<{ readonly file: File; readonly url: string } | null>(null);
  protected readonly removing = signal(false);
  protected readonly working = signal(false);
  protected readonly leaving = signal(false);
  private readonly saved = signal('');
  // El de la cuenta manda: una dirección puede ser para otra persona. Sin nombre en la cuenta, el de la predeterminada.
  protected readonly name = computed(() => this.account.customer()?.name || this.saved());
  protected readonly face = computed(() => initials(this.name() || (this.account.customer()?.email ?? '')));

  constructor() {
    inject(DestroyRef).onDestroy(() => this.discard());
    effect(() => {
      if (this.account.customer()) untracked(() => void this.account.photoUrl().then((url) => this.photo.set(url), () => undefined));
    });
    effect(() => {
      const name = this.name();
      if (name) untracked(() => this.named.emit(name));
    });
  }

  /** Un enlace que no carga deja ver lo que sigue: la de Google o las iniciales. */
  protected broken(): void {
    if (this.photo()) this.photo.set(null);
    else this.googleFailed.set(true);
  }

  protected rename(name: string): void {
    this.saved.set(name);
  }

  protected choose(event: Event): void {
    const field = event.target as HTMLInputElement;
    const file = field.files?.[0];
    field.value = '';
    if (!file) return;
    if (!['image/jpeg', 'image/png', 'image/webp'].includes(file.type)) {
      this.alerts.showError('No se puede usar esa foto', 'La foto debe ser JPG, PNG o WebP.');
      return;
    }
    this.discard();
    this.removing.set(false);
    this.pending.set({ file, url: URL.createObjectURL(file) });
    this.refocus();
  }

  /** El botón que tenía el foco desaparece al cambiar de paso: el foco va al primero del paso nuevo. */
  private refocus(): void {
    afterNextRender(() => this.host.querySelector<HTMLButtonElement>('.profile-upload button')?.focus(), { injector: this.injector });
  }

  protected ask(removing: boolean): void {
    this.removing.set(removing);
    this.refocus();
  }

  protected cancelChoice(): void {
    this.discard();
    this.refocus();
  }

  protected discard(): void {
    const chosen = this.pending();
    if (chosen) URL.revokeObjectURL(chosen.url);
    this.pending.set(null);
  }

  protected async savePhoto(): Promise<void> {
    const chosen = this.pending();
    if (!chosen) return;
    await this.change('Foto guardada', 'Así se ve tu perfil.', 'No se guardó la foto', async () => {
      await this.account.uploadPhoto(chosen.file);
      this.photo.set(await this.account.photoUrl());
      this.discard();
    });
  }

  protected async removePhoto(): Promise<void> {
    await this.change('Foto eliminada', this.google() ? 'Vuelve la de tu cuenta de Google.' : 'Se ven tus iniciales.', 'No se eliminó la foto', async () => {
      await this.account.removePhoto();
      this.photo.set(null);
      this.removing.set(false);
    });
  }

  private async change(done: string, detail: string, failed: string, action: () => Promise<void>): Promise<void> {
    if (this.working()) return;
    this.working.set(true);
    try {
      await action();
      this.alerts.showSuccess(done, detail);
      this.refocus();
    } catch (failure) {
      this.alerts.showError(failed, failure instanceof Error ? failure.message : 'Inténtalo de nuevo.');
    } finally {
      this.working.set(false);
    }
  }

  protected async signOut(): Promise<void> {
    if (this.leaving()) return;
    this.leaving.set(true);
    try {
      await this.account.signOut();
      this.alerts.showSuccess('Cerraste sesión', 'Puedes volver a entrar cuando quieras.');
    } catch (failure) {
      this.alerts.showError('No se pudo cerrar la sesión', failure instanceof Error ? failure.message : 'Inténtalo de nuevo.');
    } finally {
      this.leaving.set(false);
    }
  }
}
