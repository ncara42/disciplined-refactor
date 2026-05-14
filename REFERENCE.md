# Disciplined Refactor — Reference

## Stop-the-line: cómo se aplica en práctica

Stop-the-line viene del Toyota Production System: cualquier operario puede parar la línea entera si detecta un defecto. Aquí, **cualquier fallo del gate detiene el refactor**. Pasos:

1. **No avances**: no escribas más código de la siguiente fase. No marques la fase actual como completada.
2. **Diagnostica causa raíz**, no síntoma. Si un test E2E del onboarding falla porque "el botón no aparece":
   - ¿Por qué no aparece? → Provider no inicializado.
   - ¿Por qué no inicializado? → El refactor movió la inicialización a un widget que se monta tarde.
   - Causa raíz: cambio de orden de mount, no "el botón".
3. **Fix mínimo**: revierte solo lo necesario, no toda la fase.
4. **Re-corre el gate completo**, no solo el test que falló. Un fix puede reintroducir otro bug.
5. Si después de 2 intentos sigue rojo: **revierte la fase entera con `git reset`** y replantea con plan distinto (puede que la fase fuera demasiado grande).

## Cuándo escribir el E2E antes del refactor

Si el flujo de cliente crítico **no tiene E2E**, ese es tu **fase 0** del refactor:

1. Levanta entorno (backend + DB + app).
2. Escribe el test E2E que recorre el flujo desde fuera (no mocks de capas internas — el objetivo es atrapar regresiones reales).
3. Verde sobre la base actual → tienes baseline. Ahora sí empieza el refactor.

Si saltas este paso, el resto de la skill no protege nada.

## Frameworks E2E por stack

### Flutter (`hugo_app`)
- **Patrol** (recomendado) — corre en simulador, soporta deep links, permisos nativos.
- **integration_test** (oficial) — más simple, sin permisos nativos.
- Convención de carpeta: `integration_test/onboarding_flow_test.dart`.
- Comando típico: `flutter test integration_test/ -d <device-id>`.

### Next.js portal (`hugo-aula`)
- **Playwright** — estándar actual, soporta web + mobile emulation.
- Convención: `tests/e2e/<flow>.spec.ts`.
- Comando: `npx playwright test`.

### NestJS backend (`hugo-backend`)
- **supertest + Jest** (`test/*.e2e-spec.ts`) — flujo HTTP real contra app instanciada.
- Comando: `npm run test:e2e`.
- Si el flujo cruza varios servicios, contempla docker-compose para Postgres+Redis.

## Criterios de "fase atómica"

Una fase es atómica si:

- Diff ≤ 200 LOC (incluye tests).
- Toca un único concepto (ej: "extraer hook de form validation", no "extraer hook + renombrar API + mover archivo").
- Pasa el gate por sí sola, sin depender de fases futuras.
- Su mensaje de commit cabe en 72 chars sin "y".

Si no cabe en estos criterios, **divídela**.

## Modernización con context7 — protocolo

Antes de tocar un módulo que usa lib X:

1. `mcp__context7__resolve-library-id` con el nombre de X.
2. `mcp__context7__query-docs` con la pregunta concreta ("cómo se hace Y en versión actual"). 
3. Compara con el patrón existente en el código.
4. Si el patrón existente está obsoleto: incluye la modernización en la fase actual.
5. Si está actual: **no toques** — refactor es mejorar, no rotar APIs por gusto.

## Cobertura — política

- Lee la cobertura del baseline antes de empezar (un solo número global por capa).
- Tras cada fase, recalcula. Si baja **> 1 punto porcentual**, el gate falla.
- Si la fase elimina código que tenía tests, esos tests también se eliminan — la cobertura puede caer ligeramente sin que sea regresión real. Documenta el caso en el commit.

## Errores comunes que esta skill previene

| Síntoma | Causa raíz que esta skill bloquea |
|---|---|
| "Funcionaba antes, ahora la app no arranca" | Saltarse el gate entre fases |
| "Llevo 1h viendo el mismo error" | No diagnosticar causa raíz, parchear síntoma |
| "Reescribí con la API y ahora dice que está deprecated" | No consultar context7 |
| "Pasa todos los tests pero el cliente lo rompe" | No tener E2E del flujo real |
| "El refactor mete 800 LOC, no sé qué rompió" | Fase demasiado grande |
