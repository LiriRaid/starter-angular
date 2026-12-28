<!-- La marca y la ilustración que comparten los avisos de sin conexión y de tienda en preparación. -->
<ng-template #stateBrand>
  <div class="state-brand text-subtitle-2-bold">
    <sa-avatar [label]="store.brand().charAt(0)" [size]="64" shape="circle" [imageUrl]="store.logo()" [alt]="store.brand()" />
    {{ store.brand() }}
  </div>
</ng-template>
<ng-template #stateIllustration let-error="error">
  <div class="state-illustration" [class.is-error]="error" aria-hidden="true">
    <div class="orbit orbit-one"></div>
    <div class="orbit orbit-two"></div>
    <div class="state-icon">
      @if (error) {
        <sa-icon name="Refresh" size="34" />
      } @else {
        <sa-icon name="ShoppingCart" size="35" />
      }
    </div>
    @if (!error) {
      <span class="spark spark-one">+</span><span class="spark spark-two">+</span>
    }
  </div>
</ng-template>

<main id="home" class="home" [style]="pageStyle()">
  @if ((store.loadFailed() || !hasSections()) && store.design().theme.visitorSwitch) {
    <div class="fallback-theme-control">
      <sa-button [icon]="store.mode() === 'dark' ? 'Sun' : 'Moon'" variant="outlined" rounded="full" size="medium" [ariaLabel]="store.mode() === 'dark' ? 'Activar modo claro' : 'Activar modo oscuro'" styleClass="[color:var(--store-text)] [border-color:var(--store-border)] hover:!bg-(--store-soft)" (onClick)="store.setMode(store.mode() === 'dark' ? 'light' : 'dark')" />
    </div>
  }
  @if (store.loadFailed()) {
    <section class="store-state" aria-labelledby="connection-title" [attr.aria-busy]="retrying()">
      <div class="state-glow" aria-hidden="true"></div>
      <ng-container [ngTemplateOutlet]="stateBrand" />
      <div class="state-content" role="alert">
        <ng-container [ngTemplateOutlet]="stateIllustration" [ngTemplateOutletContext]="{ error: true }" />
        <span class="state-eyebrow">UN MOMENTO, POR FAVOR</span>
        <h1 id="connection-title">Volvamos a intentarlo.</h1>
        <p>No pudimos conectar con la tienda en este momento. Es una pausa, no una despedida.</p>
        <button sa-button class="retry-button" type="button" (click)="retry()" [disabled]="retrying()">
          <sa-icon name="Refresh" size="17" [class.is-spinning]="retrying()" />
          {{ retrying() ? 'Conectando…' : 'Reintentar' }}
        </button>
        <span class="state-hint" role="status">{{ retrying() ? 'Estamos comprobando la conexión.' : 'Si continúa, vuelve a visitarnos en unos minutos.' }}</span>
      </div>
    </section>
  } @else if (!page()) {
    <section class="store-state" data-store-not-found aria-labelledby="missing-page-title">
      <h1 id="missing-page-title">Esta página no existe.</h1>
      <sa-button label="Volver a Inicio" href="/home" />
    </section>
  } @else if (!hasSections()) {
    <section class="store-state" data-store-empty aria-labelledby="preparation-title">
      <div class="state-glow" aria-hidden="true"></div>
      <ng-container [ngTemplateOutlet]="stateBrand" />
      <div class="state-content">
        <ng-container [ngTemplateOutlet]="stateIllustration" [ngTemplateOutletContext]="{ error: false }" />
        <span class="state-eyebrow">ESTAMOS PREPARANDO CADA DETALLE</span>
        <h1 id="preparation-title">Algo bueno está por llegar.</h1>
        <p>Estamos dando forma a un espacio hecho para ti. Muy pronto descubrirás lo que {{ store.brand() }} tiene preparado.</p>
        <div class="preparation-badge"><span></span> Nuestra tienda está tomando forma</div>
      </div>
    </section>
  } @else {
    @if (heading()) {
      <h1 class="sr-only">{{ heading() }}</h1>
    }
    <__PREFIX__-store-sections [sections]="sections()" [look]="store.look()" (modeChange)="store.setMode($event)" />
  }
</main>
