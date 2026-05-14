#!/usr/bin/env bash
# Detecta qué tests E2E existen en el repo actual y reporta cómo invocarlos.
# Reconoce: Playwright, Cypress, Patrol, integration_test (Flutter), supertest (Nest).

set -euo pipefail

ROOT="${1:-$(pwd)}"
cd "$ROOT"

echo "🔎 Detectando tests E2E en $(pwd)"
echo

found=0

# --- Node / web stacks ---
for pkg in $(find . -name package.json -not -path '*/node_modules/*' -not -path '*/.next/*' 2>/dev/null); do
  dir=$(dirname "$pkg")
  rel="${dir#./}"
  if grep -q '"@playwright/test"' "$pkg" 2>/dev/null; then
    echo "✅ Playwright en $rel"
    grep -E '"test:e2e"|"e2e"|"playwright"' "$pkg" | head -3 | sed 's/^/    script: /'
    found=1
  fi
  if grep -q '"cypress"' "$pkg" 2>/dev/null; then
    echo "✅ Cypress en $rel"
    grep -E '"cypress"|"e2e"' "$pkg" | head -3 | sed 's/^/    script: /'
    found=1
  fi
  if grep -qE '"supertest"|test:e2e' "$pkg" 2>/dev/null; then
    if grep -q 'test:e2e' "$pkg"; then
      echo "✅ supertest/Nest E2E en $rel"
      grep -E '"test:e2e"' "$pkg" | head -1 | sed 's/^/    script: /'
      found=1
    fi
  fi
done

# --- Flutter ---
for pubspec in $(find . -name pubspec.yaml -not -path '*/.dart_tool/*' 2>/dev/null); do
  dir=$(dirname "$pubspec")
  rel="${dir#./}"
  if grep -q 'patrol:' "$pubspec" 2>/dev/null; then
    echo "✅ Patrol (Flutter E2E) en $rel"
    echo "    cmd: cd $rel && patrol test"
    found=1
  fi
  if grep -q 'integration_test:' "$pubspec" 2>/dev/null; then
    echo "✅ integration_test (Flutter) en $rel"
    if [ -d "$dir/integration_test" ]; then
      ls "$dir/integration_test" 2>/dev/null | grep -E '\.dart$' | sed "s|^|    test: $rel/integration_test/|"
    fi
    echo "    cmd: cd $rel && flutter test integration_test/ -d <device-id>"
    found=1
  fi
done

if [ $found -eq 0 ]; then
  echo "⚠️  No se detectaron tests E2E."
  echo "    Antes de refactorizar el flujo de cliente, escribe al menos un E2E del flujo crítico."
  echo "    Recomendación por stack:"
  echo "      - Flutter app  → integration_test o Patrol"
  echo "      - Next.js web  → Playwright"
  echo "      - NestJS api   → supertest + Jest (test/*.e2e-spec.ts)"
  exit 1
fi

echo
echo "Para cada flujo crítico que vas a refactorizar, confirma que existe un E2E que lo cubre."
echo "Si NO lo cubre → escríbelo PRIMERO (fase 0 del refactor)."
