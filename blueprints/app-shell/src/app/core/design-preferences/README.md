# core/design-preferences

El diseño de la plataforma: un solo documento para todos los usuarios, que se cambia en tiempo real desde la página
`features/preference-design` (el botón «Preferencias de Diseño» del menú de usuario) y se carga antes de la primera
que monta `provideDesignPreferences()` en `app.config.ts`.

| Preferencia         | Qué cambia                                                                   | Cómo                                                             |
| ------------------- | ---------------------------------------------------------------------------- | ---------------------------------------------------------------- |
| `layout`            | el aspecto de la estructura: barra lateral, cabecera y contenido             | `data-layout` y `data-layout-traits` en `html`, y los rasgos     |
| `radius`            | todos los `rounded-*`, botones, selects, popovers y tooltips                 | `--sa-ui-radius-scale` × `--radius-*`                            |
| `buttonSize`        | la altura de los tamaños de `sa-button`                                      | `--sa-ui-button-scale`                                           |
| `density`           | todas las utilidades de espaciado (relleno, separación, tamaños)             | `--sa-ui-density-scale` × `--spacing`                            |
| `fontSize`          | todo lo que mide en `rem`                                                    | `--sa-ui-font-scale` en `html`                                   |
| `showBreadcrumb`    | las migas de pan de la cabecera                                              | las lee la cabecera                                              |
| `animations`        | transiciones y animaciones                                                   | atributo `data-animations` en `html`                             |
| `componentDefaults` | el valor por defecto de cada componente `sa-` (tamaño, severidad, variante…) | `ComponentDefaultsService` (`core/component-defaults`)           |
| `palette`           | los colores que se ofrecen: cuáles están activos y los añadidos              | `ThemePaletteService`, que avisa a `ThemeService` (`core/theme`) |

Las variables las consume `src/styles/features/design-preferences-styles.css`.

## La disposición es una variante, no un juego de archivos

`layout-modes.ts` lista los modos de la estructura. Cada uno combina tres rasgos (`compact`, `floating`,
`transparent`): hay un solo juego de componentes y el modo solo cambia lo que dibujan. El cambio es dinámico: el
servicio mantiene `layoutTraits`, una señal `computed` que leen los componentes, y pone los mismos rasgos en `html`
(`html[data-layout-traits~='floating']`) para las hojas de estilo. `ENABLED_LAYOUT_MODES` es la lista que ofrece la página y
`DEFAULT_LAYOUT_MODE` es lo que todos ven hasta que alguien guarde otro. Se genera todo el código de todos los modos;
edita la lista para ofrecer más o menos.

## Dónde vive el diseño

Nunca vive en el navegador (`localStorage` y `sessionStorage` son de cada navegador: nadie más lo vería). Son dos
contratos, ambos provistos por tokens, como `PRESENCE_TRANSPORT`:

- `DESIGN_PREFERENCES_STORE` (`DesignPreferencesStore`): `load()`, `save(preferences)` y `canSave`, la señal que
  dice quién puede pulsar "Guardar cambios". El documento tiene una `version` que cambia en cada guardado. Por defecto vive en
  memoria, así que un guardado dura hasta que se recarga la página: conecta tu backend para conservarlo.
- `DESIGN_CHANGE_NOTIFIER` (`DesignChangeNotifier`): `connect(listener)` y `disconnect()`. Informa la `version`
  del diseño que guardó el administrador; cuando difiere de la que aplicó esta pestaña, la estructura muestra
  `design-update-notice` («El diseño de la plataforma cambió», con un botón _Recargar_). Nada se aplica solo.
  Por defecto no avisa a nadie: los usuarios ven el diseño nuevo la próxima vez que cargan la página.

Implementaciones incluidas, todas sobre `fetch` y `WebSocket` nativos: `HttpDesignPreferencesStore` (`GET` y `PUT` de
un documento), `PollingDesignChangeNotifier` (pide la versión cada minuto y cuando vuelve la pestaña, sin sockets)
y `WebSocketDesignChangeNotifier` (el servidor empuja `design-changed`, con reconexión y comprobación de versión
después). `docs/design-preferences.md` tiene el contrato del endpoint, un servidor Node mínimo y cómo alimentar los avisos
desde pub/sub de Redis.

```ts
provideDesignPreferences({
  store: () =>
    new HttpDesignPreferencesStore({
      url: '/api/design-preferences',
      canSave: inject(Session).isAdmin,
    }),
  notifier: () => new PollingDesignChangeNotifier({ url: '/api/design-preferences/version' }),
});
```

O el tuyo: `store: () => inject(MyDesignStore)` con cualquier clase que implemente las interfaces.

"Restablecer" devuelve los valores de fábrica solo de la pestaña abierta, y guarda solo eso cuando el almacén lo permite: los
cambios sin guardar de las demás pestañas siguen en pantalla. `DESIGN_SCOPES` dice qué preferencias cubre cada pestaña; la del tema
devuelve el tema y los colores. `reset()` sin pestaña devuelve todo.
El tema (claro u oscuro) y los colores los guarda `ThemeService` (`core/theme`) en el navegador en cuanto
cambian; no forman parte del documento de la plataforma.

Para añadir una preferencia: agrégala a `DesignPreferences` y a sus valores por defecto, a la pestaña que la edita en `DESIGN_SCOPES`,
valídala en `sanitize()`, aplícala en `apply()` y dale un control en la página. Un servicio que guarda una parte del
documento (`DesignDocumentPart`) nombra su pestaña en `scope`.
