import { NgTemplateOutlet } from '@angular/common';
import {
  ChangeDetectionStrategy,
  Component,
  ElementRef,
  TemplateRef,
  ViewEncapsulation,
  inject,
  input,
  output,
} from '@angular/core';
import {
  CdkDrag,
  CdkDragDrop,
  CdkDragHandle,
  CdkDropList,
  moveItemInArray,
} from '@angular/cdk/drag-drop';
import { SaIcon } from '../sa-icon/sa-icon';
import { SaTooltip } from '../sa-tooltip/sa-tooltip.directive';

@Component({
  selector: 'sa-reorder-list',
  standalone: true,
  imports: [CdkDropList, CdkDrag, CdkDragHandle, NgTemplateOutlet, SaIcon, SaTooltip],
  templateUrl: './sa-reorder-list.html',
  styleUrl: './sa-reorder-list.css',
  encapsulation: ViewEncapsulation.None,
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SaReorderList<T = unknown> {
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);

  readonly items = input.required<T[]>();
  readonly itemTemplate = input.required<TemplateRef<unknown>>();
  readonly styleClass = input<string>('');
  /** Clave estable que permite a Angular mover el nodo correcto al soltar CDK. */
  readonly trackBy = input.required<(item: T) => unknown>();

  /** Con el asa de seis puntos, cada fila se arrastra solo desde ella y también se mueve con las flechas; sin ella, desde cualquier parte. */
  readonly handle = input(false);

  readonly reordered = output<T[]>();

  trackItem = (item: T): unknown => this.trackBy()(item);

  onDrop(event: CdkDragDrop<T[]>): void {
    this.move(event.previousIndex, event.currentIndex);
  }

  /** Flecha arriba o abajo en el asa: mueve la fila un lugar y deja el foco en su asa, en el lugar nuevo. */
  onHandleKey(index: number, event: KeyboardEvent): void {
    const delta = event.key === 'ArrowUp' ? -1 : event.key === 'ArrowDown' ? 1 : 0;
    if (!delta) return;
    event.preventDefault();
    const to = index + delta;
    if (to < 0 || to >= this.items().length) return;
    this.move(index, to);
    setTimeout(() =>
      this.host.nativeElement.querySelectorAll<HTMLElement>('.sa-reorder-handle')[to]?.focus(),
    );
  }

  private move(from: number, to: number): void {
    if (from === to) return;
    const next = [...this.items()];
    moveItemInArray(next, from, to);
    this.reordered.emit(next);
  }
}
