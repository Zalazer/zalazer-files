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
[ "$SIGN_MODE" = "ci" ] && IF_SIGN_CI=true || IF_SIGN_CI=false
[ "$SIGN_MODE" = "hosting" ] && IF_SIGN_HOSTING=true || IF_SIGN_HOSTING=false
[ "${SIGN_FETCH:-no}" = "yes" ] && IF_SIGN_FETCH=true || IF_SIGN_FETCH=false
[ "${LANG_SWITCH:-yes}" = "yes" ] && IF_LANG_SWITCH=true || IF_LANG_SWITCH=false
ASSETS_REF=${ASSETS_REF:-android/assets}
ASSET_SIZE_SKIP=${ASSET_SIZE_SKIP:-"js|html"}
ASSET_SIZE_PINS=${ASSET_SIZE_PINS:-}
PAGE_FILE_GLOB=${PAGE_FILE_GLOB:-*.html}
DEX_FORBID=${DEX_FORBID-com/zalazer/zaglobe/test}
[ "$EMULATOR" != "no" ] && IF_EMULATOR=true || IF_EMULATOR=false
[ "$SHELF" = "yes" ] && IF_SHELF=true || IF_SHELF=false
[ "$PUBLISH" = "yes" ] && IF_PUBLISH=true || IF_PUBLISH=false
[ "$PAGE_PARTS" = "yes" ] && IF_PAGE_PARTS=true || IF_PAGE_PARTS=false
[ "$PAGE_PARTS" = "yes" ] && IF_PAGE_SINGLE=false || IF_PAGE_SINGLE=true
[ "$BUILD_KIND" = "apktool" ] && IF_APKTOOL=true || IF_APKTOOL=false
[ "$BUILD_KIND" = "apktool" ] && IF_GRADLE=false || IF_GRADLE=true
[ "$TOOLCHAIN" = "tc" ] && IF_TOOLCHAIN_TC=true || IF_TOOLCHAIN_TC=false
[ "$SHELF_ZIPS" = "yes" ] && IF_SHELF_ZIPS=true || IF_SHELF_ZIPS=false
OUT=$(sed -e "s|{{GAME}}|$GAME|g" -e "s|{{PAGE}}|$PAGE|g" -e "s|{{PACKAGE}}|$PACKAGE|g" \
 -e "s|{{IF_SIGN_CI}}|$IF_SIGN_CI|g" -e "s|{{IF_SIGN_HOSTING}}|$IF_SIGN_HOSTING|g" -e "s|{{IF_SIGN_FETCH}}|$IF_SIGN_FETCH|g" -e "s|{{IF_LANG_SWITCH}}|$IF_LANG_SWITCH|g" -e "s|{{ASSETS_REF}}|$ASSETS_REF|g" -e "s#{{ASSET_SIZE_SKIP}}#$ASSET_SIZE_SKIP#g" -e "s#{{ASSET_SIZE_PINS}}#$ASSET_SIZE_PINS#g" -e "s#{{PAGE_FILE_GLOB}}#$PAGE_FILE_GLOB#g" -e "s#{{DEX_FORBID}}#$DEX_FORBID#g" \
 -e "s|{{IF_EMULATOR}}|$IF_EMULATOR|g" -e "s|{{IF_SHELF}}|$IF_SHELF|g" -e "s|{{IF_PUBLISH}}|$IF_PUBLISH|g" \
 -e "s|{{IF_PAGE_PARTS}}|$IF_PAGE_PARTS|g" -e "s|{{IF_PAGE_SINGLE}}|$IF_PAGE_SINGLE|g" \
 -e "s|{{IF_APKTOOL}}|$IF_APKTOOL|g" -e "s|{{IF_GRADLE}}|$IF_GRADLE|g" \
 -e "s|{{MIN_VERSION_CODE}}|${MIN_VERSION_CODE:-}|g" -e "s|{{IF_TOOLCHAIN_TC}}|$IF_TOOLCHAIN_TC|g" -e "s|{{IF_SHELF_ZIPS}}|$IF_SHELF_ZIPS|g" "$TPL")
if [ "$WRITE" = "--write" ]; then
  [ "${MIGRATED:-no}" = "yes" ] || { echo "игра $GAME ещё не сведена с шаблоном (MIGRATED=no): рендер в репозиторий запрещён, см. ci/MIGRATION.md" >&2; exit 2; }
  printf '%s\n' "$OUT" > "$ROOT/.github/workflows/release.yml"
  echo "записано: $ROOT/.github/workflows/release.yml"
else
  printf '%s\n' "$OUT"
fi
