# core/theme

Modo claro y oscuro, el color primario y el de superficie de la aplicación. Los valores de diseño
(`--sa-primary-*`, `--sa-surface-*`) son variables CSS que esta carpeta pone en `<html>`, y las
hojas de estilo de `src/styles` las leen, así que cambiar el tema nunca exige recompilar.

```
theme/
  theme.service.ts                ThemeService: modo, color primario y color de superficie
  theme-palettes.ts               PRIMARY_COLORS y SURFACE_COLORS, cada uno una escala 50-950
  theme-palette.ts                la paleta: qué colores están activos, los añadidos y sus escalas
  theme-palette.initial.ts        INITIAL_THEME_PALETTE: la paleta con la que empieza el proyecto
  palette-draft.ts                PaletteDraft: una paleta mientras se edita, para la plataforma y para la tienda
  theme-preferences.storage.ts    lo que eligió el usuario, guardado en localStorage
  theme.initializer.ts            provideThemeInitializer(): aplica al arrancar el tema guardado
  theme.service.spec.ts
```

## ThemeService

| Miembro                      | Qué hace                                                               |
| ---------------------------- | ---------------------------------------------------------------------- |
| `mode()`                     | señal con `'light'` o `'dark'`                                         |
| `toggleMode()`, `setMode(m)` | cambia el modo; la clase `dark` de `<html>` es la que lee el CSS       |
| `primaryColorKey()`          | señal con la clave de la paleta primaria elegida                       |
| `applyColor(key)`            | pone `--sa-primary-50` ... `--sa-primary-950` y los valores semánticos |
| `surfaceColorKey()`          | señal con la clave de la paleta de superficie elegida                  |
| `applySurface(key)`          | sets `--sa-surface-50` ... `--sa-surface-950`                          |
| `primaryColors()`            | señal con los colores primarios disponibles                            |
| `surfaceColors()`            | señal con los colores de superficie disponibles                        |
| `setPalette(palette)`        | cambia los colores disponibles; la elección del usuario se conserva    |

`provideThemeInitializer()` está en `app.config.ts`. Al arrancar restaura lo que guardó el usuario; sin
nada guardado sigue `prefers-color-scheme`. Las elecciones se guardan con las claves
`<project name>:theme-mode`, `<project name>:primary-color` y `<project name>:surface-color`.

## Añadir un color

Desde la aplicación: _Preferencias de Diseño_ → _Tema_ → _Editar colores_ añade un color a partir de un `#rrggbb`, enciende o
apaga un color y borra los añadidos. _Guardar cambios_ guarda la paleta en el documento de diseño de la plataforma, bajo
`palette`.

Desde el código, para un proyecto que nace con los colores de una marca: `theme-palette.initial.ts`. Es la paleta hasta que
alguien guarde otra. Un color con sus 11 tonos escritos a mano va en `PRIMARY_COLORS` o `SURFACE_COLORS` de
`theme-palettes.ts`. Los colores por defecto son
`DEFAULT_PRIMARY_COLOR_KEY` y `DEFAULT_SURFACE_COLOR_KEY`.

## Rules

- `core` no importa nada de `features/` ni de `shared/`; el tema es infraestructura.
- El servicio solo toca el documento que recibe (`DOCUMENT`) y nunca lee `dataset`, así que sigue
  funcionando cuando una página se renderiza en el servidor.
