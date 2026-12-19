import { ChangeDetectionStrategy, Component } from '@angular/core';

/** Punto de entrada para la futura biblioteca de imágenes de la aplicación. */
@Component({
  selector: '__PREFIX__-image-library',
  templateUrl: './image-library.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class ImageLibrary {}
