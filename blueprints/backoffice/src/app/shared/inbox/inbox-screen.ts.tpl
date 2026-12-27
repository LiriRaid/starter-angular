import { DestroyRef, Directive, ElementRef, computed, inject, signal, viewChild } from '@angular/core';
import { FormControl } from '@angular/forms';

/**
 * Lo que hacen igual las pantallas de Conversaciones y Buzón: la lupa de la lista, buscar dentro del hilo abierto, su menú,
 * la foto en grande y el salto al final. La plantilla marca la lista de mensajes con `#messages` y la hoja
 * `inbox-screen.css` les da a las dos el mismo armazón.
 */
@Directive()
export abstract class InboxScreen {
  private readonly messages = viewChild<ElementRef<HTMLElement>>('messages');
  protected readonly messagesList = computed(() => this.messages()?.nativeElement);
  /** La foto que se mira en grande. */
  protected readonly viewing = signal<{ readonly url: string; readonly name: string } | null>(null);
  /** En pantallas angostas los datos del cliente entran deslizando. */
  protected readonly showClient = signal(false);
  protected readonly search = new FormControl('', { nonNullable: true });
  protected readonly searching = signal(false);
  /** La lupa solo se anima cuando se usa: al entrar ya está cerrada. */
  protected readonly searched = signal(false);
  /** Buscando dentro de la conversación abierta, y el mensaje encontrado. */
  protected readonly finding = signal(false);
  protected readonly found = signal<number | null>(null);
  /** El ancho de la pantalla; `null` mientras no se ha medido. */
  protected readonly width = signal<number | null>(null);
  /** Con ancho para su columna, los datos del cliente ya están a la vista. */
  private readonly wide = computed(() => (this.width() ?? 0) > 70 * 16);
  protected readonly menu = computed(() => [...(this.wide() ? [] : [{ id: 'info', label: 'Ver información', icon: 'Info' }]), { id: 'find', label: 'Buscar en la conversación', icon: 'Search' }]);

  constructor() {
    this.watchWidth();
  }

  protected toggleSearch(): void {
    this.searched.set(true);
    this.searching.update((open) => !open);
    if (!this.searching() && this.search.value) this.search.setValue('');
  }

  protected toEnd(): void {
    setTimeout(() => {
      const element = this.messages()?.nativeElement;
      if (element) element.scrollTop = element.scrollHeight;
    });
  }

  protected menuAction(action: string): void {
    if (action === 'info') this.showClient.set(true);
    else this.finding.set(true);
  }

  protected showFound(id: number | null): void {
    this.found.set(id);
    if (id !== null) this.messages()?.nativeElement.querySelector(`[data-message="${id}"]`)?.scrollIntoView?.({ block: 'center' });
  }

  protected stopFinding(): void {
    this.finding.set(false);
    this.found.set(null);
  }

  private watchWidth(): void {
    const host = inject<ElementRef<HTMLElement>>(ElementRef).nativeElement;
    if (typeof ResizeObserver === 'undefined') return;
    const observer = new ResizeObserver(() => this.width.set(host.clientWidth));
    observer.observe(host);
    inject(DestroyRef).onDestroy(() => observer.disconnect());
  }
}
