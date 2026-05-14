---
name: disciplined-refactor
description: Refactor con disciplina senior — divide el trabajo en fases pequeñas y ejecuta un gate completo (typecheck + lint + dead code + tests unit + tests E2E del flujo de cliente + diff LOC) entre cada fase para impedir que regresiones se acumulen. Use when the user wants to refactor an existing solid codebase, modernize APIs, reduce LOC/duplication, eliminate dead code, or says "refactor", "limpiar", "modernizar", "reducir deuda", "consolidar" — especialmente cuando una iteración previa ya rompió cosas o cuando el flujo de cliente (onboarding, login, checkout) debe seguir funcionando intacto.
---

# Disciplined Refactor

## Por qué existe

Refactorizar sobre una base que funciona suele romperla porque:

1. Se hacen cambios grandes sin probar el flujo de cliente end-to-end entre cada paso.
2. Cuando algo falla, no se sabe qué fase lo rompió → debug ciego, gasto enorme de tokens.
3. Se moderniza con APIs obsoletas porque no se consultó la doc actual.

Esta skill te obliga a **dividir el refactor en fases pequeñas verificables** y a **bloquear la siguiente fase hasta que el gate pase** (incluye E2E del flujo de cliente real). Stop-the-line ante cualquier regresión.

## Quick start

```bash
# 1. Detecta qué tests E2E existen y qué flujos cubren
bash $SKILL_DIR/scripts/detect-e2e.sh

# 2. Genera plan por fases (lee scripts/plan-refactor.md y rellénalo con el usuario)
cat $SKILL_DIR/scripts/plan-refactor.md

# 3. Implementa fase 1 → corre el gate
bash $SKILL_DIR/scripts/phase-gate.sh

# 4. Si gate verde → commit + siguiente fase. Si rojo → stop, diagnostica, fija, re-corre.
```

`$SKILL_DIR` = `/Users/admin/.claude/skills/disciplined-refactor`.

## Workflow obligatorio

Sigue este checklist para CADA refactor. Crea TodoWrite items para no saltarte ninguno.

### 0. Antes de tocar código
- [ ] Confirma con el usuario el **flujo de cliente crítico** que NO debe romperse (ej: onboarding → home → cerrar sesión).
- [ ] Corre `detect-e2e.sh` y reporta qué tests cubren ese flujo. Si NO hay E2E del flujo, **escríbelos primero** (esto es la fase 0 del refactor).
- [ ] Corre `phase-gate.sh` sobre el branch limpio para tener un baseline verde. Si está rojo, NO empieces el refactor.

### 1. Plan por fases
- [ ] Divide el objetivo en **fases ≤ 200 LOC de diff** cada una. Cada fase debe poder pasar el gate por sí sola.
- [ ] Por cada módulo afectado, **consulta context7** sobre la versión actual de la lib antes de tocarlo (evita reescribir hacia patrones obsoletos).
- [ ] Presenta el plan al usuario antes de implementar nada.

### 2. Por cada fase
- [ ] Implementa los cambios.
- [ ] Corre `phase-gate.sh`. Bloquea hasta que pase.
- [ ] Si falla → **stop-the-line**: diagnostica causa raíz (no parchees el síntoma), fija con el cambio mínimo, re-corre.
- [ ] Mide y reporta: LOC removidos, duplicación eliminada, warnings de lint, cobertura.
- [ ] Commit atómico con mensaje describiendo la fase.

### 3. Al terminar
- [ ] Resumen final: total LOC eliminado, deuda reducida, libs modernizadas (con versión via context7), cobertura final vs inicial.
- [ ] Confirma con el usuario que el flujo de cliente sigue funcionando en el simulador / browser real (los E2E lo prueban, pero un sanity check humano cierra el círculo).

## Qué cuenta como "gate verde"

El script `phase-gate.sh` es el árbitro. Falla si:

- Typecheck con error nuevo.
- Lint con warning nuevo (delta ≥ 1 vs baseline).
- Dead-code detector reporta código muerto nuevo (ts-prune / knip / dart analyze).
- Tests unitarios fallan o coverage cae respecto al baseline.
- Tests E2E del flujo de cliente fallan.
- Diff LOC > 200 en una sola fase (señal de fase demasiado grande).

## Anti-patrones — NO HACER

- "Voy a refactorizar todo el módulo de auth de una vez y luego pruebo." → Garantía de bug ciego.
- "El test E2E falla pero seguro es flaky, sigo." → Eso es exactamente cómo entró el bug que llevas un día arrastrando.
- "Modernizo a la API que recuerdo que tenía esta lib." → Consulta context7 SIEMPRE antes; las APIs cambian entre minor versions.
- "Aprovecho el refactor para añadir esta feature pequeña." → No. Refactor = mismo comportamiento, código más limpio. Features en otro PR.

## Comandos por stack (Hugo)

| Capa | Typecheck | Lint | Tests unit | E2E flujo cliente |
|---|---|---|---|---|
| `hugo-backend` | `npm run build` | `npm run lint` | `npm test` | `npm run test:e2e` |
| `hugo_app` | `flutter analyze` | (incluido en analyze) | `flutter test` | `flutter test integration_test/` o Patrol si está |
| `hugo-aula` | `npm run build` | `npm run lint` | `npm test` | `npm run test:e2e` (Playwright) |

`phase-gate.sh` autodetecta cuál de estas capas tocó la fase y corre solo lo relevante.

## Más detalle

- [REFERENCE.md](REFERENCE.md) — política de stop-the-line, cómo escribir E2E para Flutter/Next/Nest, criterios de "fase atómica".
- [EXAMPLES.md](EXAMPLES.md) — ejemplos reales de buen y mal refactor.
- [scripts/plan-refactor.md](scripts/plan-refactor.md) — template de plan por fases.
