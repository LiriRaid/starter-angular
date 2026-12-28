<main class="login-page">
  <div class="login-backdrop" aria-hidden="true">
    <div class="login-orbs"><i data-login-orb></i><i data-login-orb></i><i data-login-orb></i></div>
    <canvas #scene class="login-scene"></canvas>
    <div class="login-vignette"></div>
    <div class="login-mouse-glow"></div>
  </div>

  <header class="login-topbar" data-login-enter>
    <sa-theme-color-picker size="medium" triggerTooltip="Paleta de colores" triggerTooltipPosition="bottom" [triggerTooltipDelay]="300" />
    <sa-button type="button" variant="outlined" size="medium" [icon]="theme.mode() === 'dark' ? 'Sun' : 'Moon'" iconSize="20" ariaLabel="Cambiar tema" rounded="full" (onClick)="theme.toggleMode()" />
  </header>

  <div class="login-layout">
    <section class="login-story" aria-labelledby="story-title">
      <div class="story-brand text-subtitle-2-bold" data-login-enter>
        <sa-avatar [label]="business.name.charAt(0).toUpperCase()" [imageUrl]="business.logo" [size]="56" shape="circle" [alt]="'Logo de ' + business.name" />
        <span>{{ business.name }}</span>
      </div>

      <div class="story-copy" data-login-enter>
        <span class="eyebrow text-caption-2-bold"><span class="accent-dot"></span> EL ESPACIO DE TU NEGOCIO</span>
        <h2 id="story-title" class="text-tittle-1-bold" [attr.aria-label]="headlines[0].join(' ') + ' ' + headlines[1].join(' ')">
          <span class="headline-line"
            ><span class="headline-reserve" aria-hidden="true">
              @for (message of headlines; track message[0]) {
                <span>{{ message[0] }}</span>
              }</span
            ><span class="headline-live" data-typing-line aria-hidden="true">{{ headlines[0][0] }}</span></span
          >
          <span class="headline-line headline-accent"
            ><span class="headline-reserve" aria-hidden="true">
              @for (message of headlines; track message[0]) {
                <span>{{ message[1] }}</span>
              }</span
            ><span class="headline-live" data-typing-line aria-hidden="true">{{ headlines[0][1] }}</span></span
          >
        </h2>
        <p class="text-body-2-regular">Pedidos, clientes, conversaciones y métricas de {{ business.name }}, en un panel hecho para crecer contigo.</p>
      </div>

      <!-- Una vista del panel dibujada con los tokens del tema: cambia con el color y el modo que elijas arriba. -->
      <div class="panel-preview" data-login-enter aria-hidden="true">
        <div class="preview-bar text-caption-2-regular">
          <div class="preview-dots"><i></i><i></i><i></i></div>
          <span>{{ business.name }} · Métricas</span>
          <sa-icon name="Lock" size="12" />
        </div>
        <div class="preview-body">
          <div class="preview-kpis">
            @for (kpi of ['Ventas', 'Pedidos', 'Clientes']; track kpi) {
              <div class="preview-kpi">
                <span class="text-caption-2-bold">{{ kpi }}</span>
                <i class="preview-line is-wide"></i>
                <i class="preview-line"></i>
              </div>
            }
          </div>
          <div class="preview-chart">
            @for (height of [38, 62, 48, 80, 56, 92, 70]; track $index) {
              <i data-preview-bar [style.height.%]="height"></i>
            }
          </div>
        </div>
      </div>

      <div class="story-details" data-login-enter>
        @for (detail of details; track detail.title) {
          <div class="story-detail">
            <span class="story-detail-icon"><sa-icon [name]="detail.icon" size="18" /></span>
            <div>
              <strong class="text-caption-1-bold">{{ detail.title }}</strong>
              <p class="text-caption-2-regular">{{ detail.text }}</p>
            </div>
          </div>
        }
      </div>
    </section>

    <section class="access-panel" aria-labelledby="login-title" data-login-enter>
      <div class="access-intro">
        <div class="access-emblem" aria-hidden="true"><sa-icon name="ShieldCheck" size="28" /></div>
        <span class="eyebrow text-caption-2-bold">ADMINISTRACIÓN</span>
        <h1 id="login-title" class="text-tittle-2-bold">Bienvenido de nuevo.</h1>
        <p class="access-description text-body-2-regular">Inicia sesión con tu cuenta autorizada para administrar {{ business.name }}.</p>
      </div>

      @if (error(); as message) {
        <div class="login-error text-caption-1-regular" role="alert">
          <sa-icon name="Info" size="18" />
          <p>{{ message }}</p>
        </div>
      }

      <form class="access-form" [formGroup]="form" (ngSubmit)="submit()" novalidate>
        <sa-input formControlName="email" inputId="login-email" label="Correo electrónico" placeholder="tu@empresa.com" type="email" variant="on" lucideIcon="Mail" iconPosition="left" autocomplete="email" />
        <sa-input
          formControlName="password"
          inputId="login-password"
          label="Contraseña"
          placeholder="Escribe tu contraseña"
          [type]="showPassword() ? 'text' : 'password'"
          variant="on"
          [lucideIcon]="showPassword() ? 'EyeOff' : 'Eye'"
          iconPosition="right"
          [iconClickable]="true"
          (iconClick)="showPassword.set(!showPassword())"
          autocomplete="current-password"
        />
        <div class="access-row">
          <label class="access-remember text-caption-1-medium" for="login-remember">
            <sa-checkbox formControlName="remember" inputId="login-remember" />
            Recordar esta sesión
          </label>
          <sa-button type="button" variant="text" size="small" label="¿Olvidaste tu contraseña?" labelClass="text-caption-1-bold text-(--app-text-primary)" (onClick)="forgotPassword()" />
        </div>
        <sa-button type="submit" size="high" label="Iniciar sesión" icon="ArrowRight" iconPos="right" rounded="lg" styleClass="w-full justify-center" [loading]="submitting()" [disabled]="submitting()" />
      </form>

      <div class="access-or text-caption-2-regular"><span>o continúa con</span></div>

      <sa-button variant="outlined" size="high" label="Continuar con Google" styleClass="w-full justify-center gap-3" labelClass="text-caption-1-bold" ariaLabel="Continuar con Google" (onClick)="google()">
        <img src="assets/svg/google.svg" alt="" width="20" height="20" class="shrink-0" />
      </sa-button>

      @if (sample) {
        <!-- Solo con la sesión de ejemplo (InMemorySessionSource): conecta tu autenticación en core/session y este aviso desaparece. -->
        <div class="sample-notice">
          <div class="sample-notice-copy">
            <sa-icon name="Sparkles" size="18" />
            <p class="text-caption-1-regular">Modo de ejemplo: cualquier correo y contraseña entran. Conecta tu autenticación en <code>core/session</code>.</p>
          </div>
          <sa-button variant="text" size="medium" label="Ir al inicio del proyecto" icon="Rocket" styleClass="w-full justify-center" labelClass="text-caption-1-bold" [loading]="entering()" (onClick)="goHome()" />
        </div>
      }

      <div class="access-support text-caption-2-regular">
        <div class="access-security"><sa-icon name="Lock" size="14" /><span>Acceso seguro. Solo para tu equipo.</span></div>
        <sa-button variant="text" size="small" icon="Trash2" [label]="'Borrar datos de ' + business.name" styleClass="w-full justify-center gap-2" labelClass="text-caption-1-bold text-(--app-text-primary)" iconColor="var(--app-text-primary)" iconSize="15" [loading]="clearing()" (onClick)="clearData()" />
        @if (cleared()) {
          <p class="text-caption-2-regular text-(--app-text-color)" role="status">{{ cleared() }}</p>
        }
      </div>
    </section>
  </div>

  @if (takingOver()) {
    <__PREFIX__-session-takeover (closed)="leaveTakeover($event)" />
  }

  <footer class="login-footer text-caption-2-regular">
    <span>© {{ year }} {{ business.name }}. Todos los derechos reservados.</span>
    <span>Tu negocio, siempre en tus manos.</span>
  </footer>
</main>
