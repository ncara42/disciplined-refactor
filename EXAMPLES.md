# Disciplined Refactor — Examples

## Ejemplo 1 — Bueno: extraer auth interceptor

**Objetivo**: el cliente Dio (Flutter) tenía 3 interceptors duplicados — uno por feature. Quiero un solo interceptor compartido.

**Plan por fases**:

| Fase | Descripción | Diff esperado |
|---|---|---|
| 0 | Escribir E2E onboarding (no existía) | +250 LOC tests |
| 1 | Extraer `AuthInterceptor` a `core/network/`, sin tocar callers | +80 / -0 |
| 2 | Migrar feature A a usarlo, eliminar duplicado A | +5 / -45 |
| 3 | Migrar feature B, eliminar duplicado B | +5 / -50 |
| 4 | Migrar feature C, eliminar duplicado C | +5 / -48 |
| 5 | Borrar imports muertos, reorganizar barrel | +0 / -12 |

**Por qué funciona**: cada fase pasa el gate sola. Si la migración de B rompe el onboarding, lo veo en la fase 3, no al final con 188 LOC mezclados.

## Ejemplo 2 — Malo: lo que NO hacer

**Objetivo**: "modernizar el onboarding".

**Lo que la IA hizo (mal)**:
1. Reescribió el splash screen, el deep-link handler, el OTP form y el Dio config en un solo cambio de 600 LOC.
2. Probó solo `flutter analyze` (verde).
3. Comiteó.
4. Al día siguiente: la app no llega al backend porque cert pinning rechaza HTTP plano. Diagnóstico ciego de 4 horas porque el blast radius del cambio es enorme.

**Lo que esta skill hubiera bloqueado**:
- El gate falla en fase 1 (cert pinning) porque el E2E del onboarding no completa.
- Stop-the-line: arreglas pinning antes de tocar nada más.
- Coste total: 30 min en vez de 4 h.

## Ejemplo 3 — Modernización con context7

**Objetivo**: actualizar uso de React Query (TanStack Query) en el portal.

**Sin context7**: la IA escribe `useQuery({ queryKey, queryFn, onSuccess })`. Lint dice `onSuccess deprecated`. Bucle.

**Con context7 (lo correcto)**:
1. `resolve-library-id "tanstack query"`.
2. `query-docs "how to handle success side effects in v5"`.
3. Aprende que `onSuccess` se quitó en v5 → usar `useEffect` o `mutateAsync().then`.
4. Refactor con la API actual a la primera.

## Ejemplo 4 — Cuándo dividir más

Plan inicial:
- Fase 1: "consolidar formularios" (estimado 350 LOC).

Diff real al implementar: 412 LOC. Gate falla por límite de 200 LOC/fase.

**Acción correcta**: dividir en
- 1a: extraer `FormField` base (60 LOC).
- 1b: migrar formulario login (90 LOC).
- 1c: migrar formulario register (110 LOC).
- 1d: migrar formulario reset-password (90 LOC).

Cada uno con su gate. Si 1c rompe algo, sabes exactamente qué.
