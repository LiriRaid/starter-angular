<section class="my-profile" aria-labelledby="my-profile-title">
  <h2 id="my-profile-title" class="store-heading">{{ pick() ? '¿A dónde lo enviamos?' : 'Datos de entrega' }}</h2>

  @if (list() === undefined) {
    @if (failed()) {
      <p class="my-profile-error" role="alert">No pudimos leer tus direcciones.</p>
      <sa-button type="button" variant="outlined" label="Reintentar" styleClass="store-outlined" (onClick)="read()" />
    } @else {
      <p class="address-hidden" role="status">Cargando tus direcciones…</p>
      <!-- Tantas tarjetas como anunció el API, con la forma de las de verdad; si anunció cero, el texto de cuando no hay. -->
      @if (placeholders().length) {
        <ul class="address-list" [saSkeletonRegion]="true" aria-hidden="true">
          @for (index of placeholders(); track index) {
            <li class="address-card" data-sk-row>
              <div class="address-body">
                <div class="address-head"><strong class="text-body-2-bold" data-sk-dynamic>Nombre y apellido</strong></div>
                <div class="address-lines text-caption-1-regular">
                  <span data-sk-dynamic>+1 555 000 0000</span>
                  <span data-sk-dynamic>Dirección de la casa, ciudad y provincia</span>
                </div>
              </div>
            </li>
          }
        </ul>
      } @else {
        <p class="my-profile-muted text-caption-1-regular">Agrega una dirección y tus pedidos salen con ella.</p>
      }
      <span class="address-add text-body-2-semibold" aria-hidden="true"><sa-icon name="Plus" size="18" />Agregar dirección</span>
    }
  } @else {
    @if (list()!.length) {
      <ul class="address-list" aria-label="Tus direcciones">
        @for (address of list(); track address.id) {
          <li class="address-card" [class.is-picked]="pick() && chosen()?.id === address.id">
            @if (pick()) {
              <input type="radio" class="address-radio" name="delivery-address" [id]="'address-' + address.id" [checked]="chosen()?.id === address.id" (change)="choose(address)" />
            }
            <div class="address-body">
              <!-- El nombre con sus botones arriba; el teléfono y la dirección, a todo lo ancho debajo. -->
              <div class="address-head">
                <label class="address-name" [attr.for]="pick() ? 'address-' + address.id : null">
                  <strong class="text-body-2-bold">{{ address.name }}</strong>
                  @if (address.isDefault) {
                    <span class="address-chip text-caption-3-bold">Predeterminada</span>
                  }
                </label>
                <div class="address-tools">
                  <sa-button type="button" variant="text" size="small" rounded="full" icon="Star" [styleClass]="'address-star' + (address.isDefault ? ' is-default' : '')" [ariaLabel]="address.isDefault ? 'Es la predeterminada' : 'Usar como predeterminada'" [ariaPressed]="address.isDefault" [disabled]="busy()" (onClick)="star(address)" />
                  <sa-button type="button" variant="text" size="small" rounded="full" icon="Edit" styleClass="address-tool" ariaLabel="Editar dirección" saTooltip="Editar" (onClick)="edit(address)" />
                  <sa-button type="button" variant="text" size="small" rounded="full" icon="Trash2" styleClass="address-tool" ariaLabel="Borrar dirección" saTooltip="Eliminar" (onClick)="removing.set(address.id)" />
                </div>
              </div>
              <label class="address-lines text-caption-1-regular" [attr.for]="pick() ? 'address-' + address.id : null">
                <span class="address-phone">
                  <svg aria-hidden="true"><use [attr.href]="'assets/flags-sprite.svg#fi-' + dialed(address.phone).iso2" /></svg>
                  {{ dialed(address.phone).text }}
                </span>
                <span class="address-street">{{ address.address }}, {{ address.city }}, {{ address.region }}</span>
              </label>
            </div>
            @if (removing() === address.id) {
              <div class="address-confirm text-caption-1-regular" role="group" aria-label="Confirmar borrado">
                <span>¿Borrar esta dirección?</span>
                <sa-button type="button" variant="outlined" size="small" label="No" styleClass="store-outlined" (onClick)="removing.set('')" />
                <sa-button type="button" variant="text" size="small" label="Sí, borrar" styleClass="store-danger" [loading]="busy()" (onClick)="remove(address)" />
              </div>
            }
          </li>
        }
      </ul>
    } @else if (!editing()) {
      <p class="my-profile-muted text-caption-1-regular">Agrega una dirección y tus pedidos salen con ella.</p>
    }

    @if (editing()) {
      <form class="my-profile-form" [attr.aria-label]="'Datos de entrega'" novalidate (submit)="save($event)">
        <__PREFIX__-delivery-fields idPrefix="profile" [value]="details()" [lockName]="locked()" (changed)="write($event.field, $event.value)" />
        @if (error()) {
          <p class="my-profile-error" role="alert">{{ error() }}</p>
        }
        <div class="my-profile-actions">
          @if (list()!.length) {
            <sa-button type="button" variant="outlined" label="Cancelar" styleClass="store-outlined" (onClick)="cancel()" />
          }
          <sa-button type="submit" label="Guardar dirección" styleClass="store-button" [loading]="busy()" />
        </div>
      </form>
    } @else if (room()) {
      <button sa-button type="button" class="address-add" (click)="add()"><sa-icon name="Plus" size="18" />Agregar dirección</button>
    }
  }
</section>
