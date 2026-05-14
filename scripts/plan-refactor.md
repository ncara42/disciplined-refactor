# Plan de refactor — template

Rellena con el usuario antes de tocar código. Presenta el resultado para aprobación.

## Contexto

- **Objetivo del refactor** (1 frase, mismo comportamiento, código mejor):
- **Flujo(s) de cliente que NO deben romperse** (ej: onboarding → home → cerrar sesión):
- **Capas afectadas**: [ ] backend [ ] app [ ] portal
- **Libs/módulos a tocar**:

## Verificación previa
- [ ] `detect-e2e.sh` corrido: ¿hay E2E del flujo crítico?
  - Si NO → fase 0 = escribir E2E.
- [ ] `phase-gate.sh` sobre branch limpio: baseline VERDE.
- [ ] Coverage baseline registrado: `____%`
- [ ] LOC baseline del área: `____`

## Modernización (context7) — por cada lib del refactor
| Lib | Versión actual en repo | Versión última (context7) | API a usar | Notas |
|---|---|---|---|---|
|   |   |   |   |   |

## Fases (cada una ≤ 200 LOC y atómica)

### Fase 1 — `<nombre>`
- **Cambio**:
- **Diff esperado**: +X / -Y LOC
- **Riesgo principal**:
- **Verificación post-fase** (qué del flujo de cliente debería seguir igual):
- **Gate**: `bash phase-gate.sh`

### Fase 2 — `<nombre>`
- ...

### Fase N — Cleanup
- Borrar imports muertos, reorganizar barrels, actualizar docs.

## Métricas finales (rellenar al cerrar)
- LOC eliminados: 
- Duplicación reducida:
- Libs modernizadas:
- Cobertura final: `____%` (vs baseline `____%`)
- Warnings de lint: 0 nuevos
- Tests E2E del flujo: pasan
