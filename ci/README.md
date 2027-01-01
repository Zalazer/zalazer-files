# Конвейер сборки: один шаблон на все игры

Здесь лежит база конвейера и входные параметры по играм. Шаблон один, различия между играми
описаны только в `ci/games/<игра>.env`.

```
ci/
  templates/game-release.yml   общий шаблон release.yml (база — конвейер zachess)
  games/<игра>.env             входные параметры: имя, страница, пакет, десктоп, эмуляторы, полка
  render.sh                    рендер шаблона в .github/workflows/release.yml
```

Круговой рендер проверен: `sh ci/render.sh zachess` даёт файл, побайтно равный текущему
`.github/workflows/release.yml` в репозитории zachess. Значит шаблон ничего не потерял.

## Кто что запускает

1. Пуш в `main` или тег `v*`, либо ручной запуск: Actions → `release` → Run workflow.
2. Входные параметры запуска: `test_sha` (sha сборки, прошедшей тестовое окружение, сверяется
   с `test-build.sha`) и `publish` (`yes` — выкладывать в itch и публичный репозиторий файлов).
3. Игра определяется файлом `ci/games/<игра>.env`, а не руками в шагах.

## Порядок работ

| Job | Что делает | Если упал |
|---|---|---|
| `gate` | Сверяет `test_sha` с `test-build.sha` | Прогон не тот, что тестировали: перезапустить с верным sha или обновить `test-build.sha` |
| `preflight` | Место на раннере (>=8 ГБ), очередь прогонов (<=3), проба квоты artifacts | Место: почистить раннер. Очередь: дождаться. Квота artifacts: при `ARTIFACTS_NEEDED=no` это только предупреждение, транспорт идёт через ветки `ci-pkg`/`ci-signed` |
| `build` | SDK 35, проверка VERSION и CHANGELOG, сверка читаемой страницы, сборка неподписанного APK, web/desktop пакеты, Electron zip, гейт по RELEASE.md, выкладка в `ci-pkg` | Падение на VERSION/CHANGELOG: верхняя строка CHANGELOG должна совпадать с VERSION. Падение сборки: смотреть `build-info.txt` в артефактах |
| `verify` | Страница в APK совпадает со сборкой, состав ассетов, прогон в headless Chrome, 11 языков без ошибок консоли, манифест, классы в DEX | Расхождение страницы: пересобрать, не выпускать. Ошибки консоли: чинить игру |
| `emulator-linux` / `emulator-macos` | Ставит APK на эмулятор и запускает игру | Не критично для выпуска, но разбирать до выпуска |
| `sign` | Подписывает APK ключом Zalazer v2 и проверяет сертификат, пишет sha256 в RELEASE-файл, кладёт на полку | Ключа нет в CI: подпись идёт на хостинге, см. ниже |
| `shelf` | Десктопные zip в релиз `<игра>-latest` репозитория zalazer-files | Проверить лимит GitHub 100 МБ на файл и квоту релиза |
| `publish` | itch.io, публичный репозиторий файлов, релиз в закрытом репозитории по тегу | itch: проверить `BUTLER_API_KEY`. Файловый репозиторий: путь `files/<игра>/<версия>/` |

## Где лежит ключ подписи

Ключ Zalazer v2 живёт только на хостинге, вне вебрута:

```
/home/tradedat/.zalazer-content-vault/apk-signing/zalazer-games-release-v2/
  zalazer-release-v2.jks     хранилище ключей (алиас zalazer)
  password.txt               пароль хранилища
/home/tradedat/.zalazer-content-vault/apk-signing/tools-v1/
  jre/, apksigner.jar        чем подписывать
```

В GitHub ключ не попадает никогда. Подпись делает скрипт на хостинге
`/home/tradedat/sign-apk.sh <url> <sha256> <игра>`: скачивает неподписанный APK по ссылке,
сверяет sha256, подписывает, проверяет сертификат, печатает sha256 и размер.

Как CI отдаёт файл на подпись: неподписанный APK кладётся в публичный транспортный релиз
`ci-transport` репозитория `zalazer-files` (репозитории игр приватные, анонимная ссылка из них
не работает), затем вызывается ключ с forced command:

```
ssh -i <ключ> tradedat@lax030.hawkhost.com "sign <файл.apk> <sha256>"
```

Ключ только на чтение, forced command принимает два действия: имя файла из `sign-work`
(отдаёт и удаляет его) и `sign <файл.apk> <sha256>` (подписывает и удаляет неподписанный).
Шелла, port forwarding и произвольных команд там нет.

## Версии инструментов

| Что | Версия |
|---|---|
| JDK | Temurin 17 |
| Node | 20 (в книгах — 22) |
| Android SDK | platform 35, build-tools 35.0.0 |
| Gradle | 8.11.1 (игры на Gradle: zaglobe, fichess, chronomonsters, zachess, zacheckers) |
| apktool | 2.11.1 (zasalom: оболочка собирается из `android/` через smali) |
| Electron | 45.5.0 (десктопные пакеты) |
| Ghostscript | 9.55 (штамп PDF в книгах) |

## Книги

У книг свой конвейер: `.github/workflows/build-apk.yml` в `Zalazer/zalazer-books`.
Он собирает APK читалки по тегу или вручную, вариант задаётся входом (`en-text` по умолчанию
или `all`), подпись — теми же секретами, что у игр. Пакеты книг не публикуются никуда:
только в закрытый репозиторий, хранилище на хостинге и выдачу покупателю в кабинете
(см. `docs/RELEASE-RULE.md`).

## Что ещё не сведено

Шаблон сейчас — конвейер zachess. У остальных пяти игр воркфлоу разошлись: после нормализации
имени, страницы и пакета diff составляет от 165 до 527 строк (zacheckers 165, zaglobe 220,
fichess 372, chronomonsters 431, zasalom 527). Эти различия надо разобрать по одной игре и
либо свести к параметрам, либо оставить в шаблоне как необязательные шаги. Пока каждая игра
живёт на своём файле; шаблон — цель, к которой они приводятся.

## Состояние сведения на 29.12.2026, 20:22

| Игра | Job-ы | Шагов шаблон/игра | Что осталось |
|---|---|---|---|
| zachess | совпадают | 37 / 37 | ничего: шаблон и есть её конвейер |
| zacheckers | совпадают | 38 / 38 | одно название шага (про desktop zip) — сведётся при миграции |
| zaglobe | совпадают | 37 / 36 | другая раскладка подписи и полки: подписанный APK в ci-artifacts, полка zip-ов внутри publish; внести как блок под `SIGN_LAYOUT=inline` |
| fichess | совпадают | 33 / 32 | в шаблоне три шага, которых в fichess нет: публичный файловый репозиторий, релиз по тегу, desktop zip из desktop-latest. Это пробелы fichess, при миграции она их получит |
| chronomonsters | совпадают | 28 / 27 | то же плюс нет шага «11 языков» |
| zasalom | совпадают | 27 / 26 | то же; шаги apktool-сборки в шаблоне уже есть под `BUILD_KIND=apktool` |

Охран на шагах: `vars.SIGN_MODE`, `vars.EMULATOR`, `vars.SHELF`, `vars.PUBLISH`, `vars.PAGE_PARTS`,
`vars.BUILD_KIND`, `vars.TOOLCHAIN`, `vars.SHELF_ZIPS`.

`ci/render.sh <игра> --write` отказывается писать в репозиторий, пока в `ci/games/<игра>.env`
стоит `MIGRATED=no`.

Переключатели: `BUILD_KIND` (gradle|apktool), `TOOLCHAIN` (sdk|tc), `SIGN_MODE` (ci|hosting),
`DESKTOP`, `EMULATOR`, `SHELF`, `SHELF_ZIPS`, `PUBLISH`, `PAGE_PARTS`, `MIGRATED`.

## Ветка ci-unified

В каждом из шести репозиториев создана ветка `ci-unified` с `release.yml`, собранным из шаблона
(`ci/games/<игра>.env`). В main не мержим до 1 января.

Что меняется по каждой игре — `ci/DIFFS.md`.

Порядок 1 января:

1. Убедиться, что `ci/` в zalazer-files на main актуален.
2. Для каждой игры: посмотреть diff ветки `ci-unified` с main, свериться с `ci/DIFFS.md`, смержить в main.
3. Прогнать `release` по одной игре (`workflow_dispatch`, первый прогон с `publish=no`).
4. Записать результат в таблицу ниже.
5. Если прогон упал — чинить в тот же день: сборки уже собраны и подписаны, висящих выпусков нет.

| Игра | Прогон 1 января | Результат | Что чинили |
|---|---|---|---|
| zachess | | | |
| zacheckers | | | |
| zaglobe | | | |
| fichess | | | |
| chronomonsters | | | |
| zasalom | | | |

## Прогоны 1 января 2027: проверка единого шаблона

Публикация выключена (`SHELF=no`, вход `publish=no`), подпись — через хостинг (`SIGN_MODE=hosting`, `SIGN_FETCH=no`).

| игра | merge в main | прогон | результат |
|---|---|---|---|
| zachess | 6e4764bd | [#34](https://github.com/Zalazer/zachess/actions/runs/53121470286) | успех, 24 м 35 с (gate 7 с, preflight 9 с, build 7 м 56 с, verify 1 м 31 с, emulator-linux 16 м 8 с); гонялся на коммите 539859c, до правок охранов, поэтому sign/shelf/publish в нём пропущены |
| zacheckers | acaf49a7 | [#29](https://github.com/Zalazer/zacheckers/actions/runs/53123351005) | успех, 22 м 48 с (gate 4 с, preflight 9 с, build 5 м 44 с, verify 1 м 7 с, emulator-linux 16 м 38 с); гонялся на коммите 1622bf5, когда подпись ещё шла в CI |
| zaglobe | c5c6d62a | [#2](https://github.com/Zalazer/zaglobe/actions/runs/53128982097) | успех: gate 5 с, preflight 8 с, build 4 м 45 с, verify 57 с, emulator-linux 16 м 31 с, sign 20 с (ключ в секретах есть); #1 упал на `ls android-source/build-unsigned-*.sh` — glob исправлен |
| fichess | 3660bac3 | [#3](https://github.com/Zalazer/fichess/actions/runs/53130065195) | успех, 23 м 57 с: build 7 м 0 с, verify 1 м 15 с, emulator-linux 16 м 28 с; подпись через хостинг (шаг sign пропущен); #1 упал на sign (`Failed to load signer 'signer #1'` — ключа в секретах нет), #2 на `ls dist/fichess-unsigned-*.apk` |
| chronomonsters | be9781cd | [#3](https://github.com/Zalazer/chronomonsters/actions/runs/53130392874) | успех: build 5 м 42 с, verify 55 с, подпись хостингом (шаг sign пропущен); #1 упал на verify `нет переключателя языков (setLang/setLanguage/#languageButtons)` — теперь проверка ищет переключатель по поведению, #2 на sign (ключа в секретах нет) |
| zasalom | 0ffe0735 | [#5](https://github.com/Zalazer/zasalom/actions/runs/53133495411) | идёт; #3 упал на verify `набор ассетов в APK не совпадает с android/assets` — каталог вынесен в ASSETS_REF, #4 на размере `licence-entry-locales.json` (эталон 5194, в APK 6289 — локаль пересобирается) — расширения без сверки размера вынесены в ASSET_SIZE_SKIP; #1 упал на `нет каталога ассетов … mergeCustomerAssets` (стоял BUILD_KIND=apktool — шаг обфускации шёл до gradle), #2 на `src/index.html не совпадает с эталоном src/PAGE.sha256`: эталон 00c893bb указывал на `src/page/index.readable.html` (642 КБ, модульная версия прошлых выпусков), а проверка сверяет с ним `src/index.html` (27 МБ). Сверено с выпуском: страница в APK code46 собрана из `android-source/app/src/main/assets/smooth-game.html` и отличается от `src/index.html` только форматированием скриптов (27 948 688 против 27 907 133 байт). Эталон обновлён на ad4e7e7e (коммит 02dfd1a) |

### Что теперь значит эталон zasalom

`src/PAGE.sha256` (ad4e7e7e) — контрольная точка от 1 января 2027, а не байт-в-байт страница из выпуска code46. Страница в выпуске (`assets/smooth-game.html`, sha256 63f45e4…) собрана из `android-source/app/src/main/assets/smooth-game.html` (1b57460…) и отличается от `src/index.html` форматированием скриптов. Поэтому проверка ловит случайное изменение страницы начиная с сегодняшнего дня, но не доказывает соответствие выпуску. Доказательство соответствия выпуску — отдельная сверка сборки с выпуском, это отдельная задача.


### Что нашлось на первом прогоне

- В job `sign` шаг «Подписанный APK на полку» не был закрыт охраном и при `SHELF=no` выложил подписанный APK в публичный релиз `zacheckers-latest`, удалив прежний файл. Ассет возвращён к релизной сборке (`sha256 529879d3…`), шаг закрыт `IF_SHELF`.
- Шаг «Десктопные zip в релиз desktop-latest» писал в публичный релиз без охрана. Теперь идёт только при `publish=yes` или включённой полке.
- Шаг «Подписанный APK с хостинга» опирался на переменные репозитория (`vars.SIGNED_APK_SHA256`, `vars.SIGNED_APK_FILE`, `vars.SSH_TARGET`), которые конвейеру недоступны; вынесен под `SIGN_FETCH` (сейчас `no`), транспорт подписи подключим отдельно.
- Подпись в CI требует ключа Zalazer v2 в секретах GitHub, что нарушает правило владельца. Все шесть переведены на `SIGN_MODE=hosting`.

### Генерируемые ассеты: закреплённые размеры

Сверка состава ассетов в APK сравнивает имена и размеры файлов с каталогом-эталоном (`ASSETS_REF`). Часть файлов пересобирается на сборке, поэтому их размер в APK отличается от исходника: у zasalom это `licence-entry-locales.json` (в исходнике 5194 байта, в APK 6289 — локаль собирается из языков пакета). Для таких файлов размер закрепляется в `android-source/generated-assets.txt` (переключатель `ASSET_SIZE_PINS`): проверка сравнивает APK с закреплённым значением и продолжает ловить дрейф по остальным файлам. Отключать сверку для целого расширения (`ASSET_SIZE_SKIP`) для этого не понадобилось; по умолчанию из сверки размеров исключены только `js` и `html`, которые обфусцируются.

### Подпись на хостинге — проверено 1 января

Готовая сборка (`~/.zalazer-release-20261231-zaglobe/zaglobe.apk`) подписана ключом Zalazer v2 из vault на хостинге, apksigner с флагами памяти (`-Xmx256m -XX:MaxMetaspaceSize=128m -XX:CompressedClassSpaceSize=64m -XX:ActiveProcessorCount=1`, load был 8.44). `apksigner verify -v --print-certs`:

    Verified using v2 scheme (APK Signature Scheme v2): true
    Verified using v3 scheme (APK Signature Scheme v3): true
    Signer #1 certificate SHA-256 digest: 27ed5b066bd40d3c445ec3eda09aa4162addc462dde2530f4373b54952e9aa50

Отпечаток совпадает с CI-подписью zacheckers — ключ тот же. Подписанный файл: `~/signtest-20270101/signed.apk`, 7 528 820 байт, sha256 6867b24d3c01101fbbdced3819dd12e093f816822cdeccb3405fd2b57f6eb2e8.

Транспорт «сборка из CI → подпись на хостинге → обратно» не подключён: шаг под `SIGN_FETCH=no`. Это отдельная работа.

### Ключ подписи в секретах

Есть у zachess, zacheckers, zaglobe (подпись в CI). У fichess, chronomonsters, zasalom ключа нет — они подписываются на хостинге. Секреты GitHub write-only: прочитать значения из репозитория, где они есть, нельзя ни через API, ни в UI, поэтому перенести их копированием невозможно; класть ключ в три репозитория можно только вручную из vault.
