# core/common/icons

Los iconos que la aplicación puede dibujar. El componente `sa-icon` dibuja un icono por su nombre, de dos
fuentes: los iconos de [Lucide](https://lucide.dev) registrados aquí y los archivos SVG que registres.

```
icons/
  lucide-icons.ts            LucideIcons: los iconos de Lucide que usa la aplicación, por nombre
  lucide-icons.provider.ts   SA_LUCIDE_ICONS: el token que se los da a @lucide/angular
  sa-icons.ts                SaIconsSVG: tus propios archivos SVG, por nombre
```

`app.config.ts` y la preparación de las pruebas (`src/test-setup.ts`) proveen el registro con
`{ provide: LUCIDE_ICONS, useExisting: SA_LUCIDE_ICONS }`, así los mismos iconos están disponibles en la
aplicación y en las pruebas.

## Usar un icono

```html
<sa-icon name="Settings" size="18" />
```

El nombre es una clave de `LucideIcons`, o el `name` de una entrada de `SaIconsSVG`.

## Añadir un icono de Lucide

Solo los iconos registrados en `lucide-icons.ts` acaban en el paquete (la librería se poda). Importa
el icono desde `@lucide/angular` y añádelo al objeto `SaLucideIcons` con el nombre que quieras usar:

```ts
import { LucideRocket } from '@lucide/angular';

const SaLucideIcons = {
  // ...
  Rocket: LucideRocket,
};
```

## Añadir tu propio SVG

Pon el archivo en `public/assets/svg/` y regístralo en `sa-icons.ts`:

```ts
export const SaIconsSVG: SaSvg[] = [
  { name: 'Logo', url: 'assets/svg/logo.svg' },
  { name: 'Brand', url: 'assets/svg/brand.svg', colored: true },
];
```

`colored: true` tiñe el archivo con el color primario; sin ello el icono sigue `currentColor`.
