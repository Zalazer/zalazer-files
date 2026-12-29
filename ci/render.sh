#!/bin/sh
# Рендер общего шаблона конвейера в .github/workflows/release.yml конкретной игры.
#   sh ci/render.sh <игра>            показать результат в stdout
#   sh ci/render.sh <игра> --write    записать в репозиторий (из корня репозитория игры)
set -eu
GAME=${1:?имя игры}
WRITE=${2:-}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
ENVF="$ROOT/ci/games/$GAME.env"
TPL="$ROOT/ci/templates/game-release.yml"
[ -f "$ENVF" ] || { echo "нет $ENVF" >&2; exit 1; }
[ -f "$TPL" ] || { echo "нет $TPL" >&2; exit 1; }
. "$ENVF"
OUT=$(sed -e "s|{{GAME}}|$GAME|g" -e "s|{{PAGE}}|$PAGE|g" -e "s|{{PACKAGE}}|$PACKAGE|g" "$TPL")
if [ "$WRITE" = "--write" ]; then
  [ "${MIGRATED:-no}" = "yes" ] || { echo "игра $GAME ещё не сведена с шаблоном (MIGRATED=no): рендер в репозиторий запрещён, см. ci/MIGRATION.md" >&2; exit 2; }
  printf '%s\n' "$OUT" > "$ROOT/.github/workflows/release.yml"
  echo "записано: $ROOT/.github/workflows/release.yml"
else
  printf '%s\n' "$OUT"
fi
