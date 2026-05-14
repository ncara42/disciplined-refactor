#!/usr/bin/env bash
# Gate de fase: corre typecheck + lint + dead-code + tests unit + (opcional) E2E
# sobre los paquetes que tocó la fase actual. Sale con código != 0 si algo falla.
#
# Uso:
#   bash phase-gate.sh                      # detecta cambios staged + unstaged
#   bash phase-gate.sh --since main         # diff vs main
#   bash phase-gate.sh --skip-e2e           # omite E2E (solo si la fase es no-runtime)
#   bash phase-gate.sh --max-loc 200        # límite de LOC por fase (default 200)

set -uo pipefail

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$ROOT"

SINCE=""
SKIP_E2E=0
MAX_LOC=200
while [ $# -gt 0 ]; do
  case "$1" in
    --since) SINCE="$2"; shift 2;;
    --skip-e2e) SKIP_E2E=1; shift;;
    --max-loc) MAX_LOC="$2"; shift 2;;
    *) echo "unknown flag: $1"; exit 2;;
  esac
done

# --- Diff: qué tocó la fase ---
if [ -n "$SINCE" ]; then
  CHANGED=$(git diff --name-only "$SINCE"...HEAD 2>/dev/null; git diff --name-only)
else
  CHANGED=$(git diff --name-only HEAD 2>/dev/null; git diff --name-only --staged)
fi
CHANGED=$(echo "$CHANGED" | sort -u | grep -v '^$' || true)

if [ -z "$CHANGED" ]; then
  echo "ℹ️  Sin cambios detectados. Nada que validar."
  exit 0
fi

LOC=$(echo "$CHANGED" | xargs -I{} git diff --shortstat {} 2>/dev/null | awk '{ ins+=$4; del+=$6 } END { print ins+del }')
LOC=${LOC:-0}
echo "📏 Diff total: $LOC LOC sobre $(echo "$CHANGED" | wc -l | tr -d ' ') archivos"
if [ "$LOC" -gt "$MAX_LOC" ]; then
  echo "❌ Fase demasiado grande ($LOC LOC > $MAX_LOC). Divide en sub-fases."
  exit 1
fi

# --- Detecta paquetes afectados ---
TOUCH_BACKEND=0; TOUCH_APP=0; TOUCH_PORTAL=0
echo "$CHANGED" | grep -q '^hugo-backend/'   && TOUCH_BACKEND=1
echo "$CHANGED" | grep -q '^hugo_app/'       && TOUCH_APP=1
echo "$CHANGED" | grep -q '^hugo-aula/'      && TOUCH_PORTAL=1
# Genérico: si no es repo Hugo, intenta detectar package.json/pubspec en raíz
if [ "$TOUCH_BACKEND$TOUCH_APP$TOUCH_PORTAL" = "000" ]; then
  [ -f package.json ] && TOUCH_PORTAL=1
  [ -f pubspec.yaml ] && TOUCH_APP=1
fi

FAIL=0
run() { echo; echo "▶ $*"; "$@" || { echo "❌ Falló: $*"; FAIL=1; }; }

# --- Backend (Nest) ---
if [ $TOUCH_BACKEND -eq 1 ] && [ -d hugo-backend ]; then
  ( cd hugo-backend
    run npm run -s lint
    run npx tsc --noEmit
    run npm test -- --silent --passWithNoTests
    [ $SKIP_E2E -eq 0 ] && grep -q '"test:e2e"' package.json && run npm run -s test:e2e
  ) || FAIL=1
fi

# --- Flutter app ---
if [ $TOUCH_APP -eq 1 ] && [ -d hugo_app ]; then
  ( cd hugo_app
    run flutter analyze --no-pub
    run flutter test --no-pub
    if [ $SKIP_E2E -eq 0 ] && [ -d integration_test ]; then
      DEVICE=$(flutter devices --machine 2>/dev/null | grep -o '"id": *"[^"]*"' | head -1 | sed 's/.*"\([^"]*\)"$/\1/')
      [ -n "$DEVICE" ] && run flutter test integration_test/ -d "$DEVICE" || \
        echo "⚠️  No hay device para integration_test, saltando E2E (arranca un simulador)."
    fi
  ) || FAIL=1
fi

# --- Portal Next ---
if [ $TOUCH_PORTAL -eq 1 ] && [ -d hugo-aula ]; then
  ( cd hugo-aula
    run npm run -s lint
    run npm run -s build
    run npm test -- --silent --passWithNoTests
    [ $SKIP_E2E -eq 0 ] && grep -q '"test:e2e"' package.json && run npm run -s test:e2e
  ) || FAIL=1
fi

# --- Dead code (best-effort, no falla si no está instalado) ---
echo
if [ $TOUCH_BACKEND -eq 1 ] && [ -d hugo-backend ]; then
  ( cd hugo-backend && npx --no-install ts-prune 2>/dev/null | head -20 ) || true
fi
if [ $TOUCH_PORTAL -eq 1 ] && [ -d hugo-aula ]; then
  ( cd hugo-aula && npx --no-install knip 2>/dev/null | head -20 ) || true
fi

echo
if [ $FAIL -ne 0 ]; then
  echo "🛑 Gate ROJO. Stop-the-line: NO avances a la siguiente fase."
  echo "   Diagnostica causa raíz, fix mínimo, re-corre el gate completo."
  exit 1
fi

echo "✅ Gate VERDE. Commit la fase y procede a la siguiente."
