# Getting started

Use Node.js `^22.22.3 || ^24.15.0 || >=26.0.0`. The CLI uses Angular CLI 22.3.0, its tested version.

```sh
npm install --global @liriraid/starter-angular
sa version
sa doctor
sa new my-app --defaults
cd my-app
npm start
```

A backoffice opens on `http://localhost:4200` and a storefront on `http://localhost:4201`.

Run `sa new my-app` without `--defaults` for the wizard. Add `--dry-run` to inspect the plan without creating files. Use `--package-manager` to choose npm, pnpm or Yarn for the generated project. The binaries `sa` and `starter-angular` are equivalent. The generated README documents the selected features and commands. Authentication, business functionality and deployment remain your responsibility.
