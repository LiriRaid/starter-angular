<div class="home flex min-w-0 flex-col gap-6">
  <section class="home-hero" aria-labelledby="home-title">
    <div class="home-hero-copy">
      <span class="home-eyebrow text-caption-2-bold"><span class="home-dot"></span> INICIO</span>
      <h1 id="home-title" class="text-tittle-2-bold">Bienvenido a {{ appName }}{{ firstName() ? ', ' + firstName() : '' }}.</h1>
      <p class="text-body-2-regular text-(--app-text-muted)">
        Tu panel ya viene construido: módulos, diseño y comportamiento. Lo que falta es conectar tu backend; abajo tienes el camino.
      </p>
      <div class="flex flex-wrap gap-2">
        <sa-button routerLink="/metrics" label="Ver métricas" icon="LayoutGrid" rounded="lg" />
        <sa-button variant="outlined" routerLink="/docs" label="Boletín del proyecto" icon="FileText" rounded="lg" />
        <sa-button variant="text" [href]="repository" target="_blank" rel="noopener" label="Starter Angular" icon="GitHub" rounded="lg" />
      </div>
    </div>
    <div class="home-hero-art" aria-hidden="true">
      <span class="home-orb"></span>
      <span class="home-orb is-small"></span>
      <sa-icon name="Rocket" size="56" />
    </div>
  </section>

  <section class="flex flex-col gap-3" aria-labelledby="home-modules">
    <div class="flex flex-col gap-1">
      <h2 id="home-modules" class="text-body-1-bold">Tu panel</h2>
      <p class="text-caption-1-regular text-(--app-text-muted)">Cada módulo funciona con datos de ejemplo hasta que conectes el tuyo.</p>
    </div>
    <div class="home-modules">
      @for (module of modules(); track module.item.id) {
        <a class="home-module" [style]="module.rows" [routerLink]="module.item.link">
          <span class="home-module-icon"><sa-icon [name]="module.item.icon ?? 'LayoutGrid'" size="20" /></span>
          <span class="flex min-w-0 flex-col gap-0.5">
            <span class="text-caption-2-bold uppercase tracking-wider text-(--app-text-subtle)">{{ module.group }}</span>
            <span class="text-body-2-bold text-(--app-text-color)">{{ module.item.title }}</span>
            @if (module.item.description) {
              <span class="text-caption-1-regular text-(--app-text-muted)">{{ module.item.description }}</span>
            }
          </span>
          <sa-icon class="home-module-go" name="ArrowRight" size="16" />
        </a>
      }
    </div>
  </section>

  <div class="home-columns">
    <section class="home-panel" aria-labelledby="home-build">
      <div class="flex flex-col gap-1">
        <h2 id="home-build" class="text-body-1-bold">Para terminar de construirlo</h2>
        <p class="text-caption-1-regular text-(--app-text-muted)">Cada archivo explica en un comentario corto qué conectar.</p>
      </div>
      <ol class="home-steps">
        @for (step of steps; track step.title; let index = $index) {
          <li class="home-step">
            <span class="home-step-number text-caption-2-bold">{{ index + 1 }}</span>
            <span class="flex min-w-0 flex-col gap-1">
              <span class="flex items-center gap-2 text-caption-1-bold"><sa-icon [name]="step.icon" size="16" /> {{ step.title }}</span>
              <span class="text-caption-1-regular text-(--app-text-muted)">{{ step.text }}</span>
              <code class="home-file text-caption-2-regular">{{ step.file }}</code>
            </span>
          </li>
        }
      </ol>
    </section>

    <section class="home-panel" aria-labelledby="home-starter">
      <div class="flex flex-col gap-1">
        <h2 id="home-starter" class="text-body-1-bold">Starter Angular</h2>
        <p class="text-caption-1-regular text-(--app-text-muted)">La guía de la estructura, los componentes y las decisiones con que se generó este proyecto.</p>
      </div>
      <div class="flex flex-col gap-2">
        @for (link of links; track link.href) {
          <a class="home-link" [href]="link.href" target="_blank" rel="noopener">
            <sa-icon [name]="link.icon" size="18" />
            <span class="flex-1 text-caption-1-bold">{{ link.label }}</span>
            <sa-icon name="ExternalLink" size="14" />
          </a>
        }
      </div>
    </section>
  </div>
</div>
