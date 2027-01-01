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

Публикация выключена (`SHELF=no`, вход `publish=no`). Подпись: ci у zachess, zacheckers, zaglobe (ключ в секретах есть); hosting у fichess, chronomonsters, zasalom (ключа в секретах нет).

| игра | merge в main | прогон | результат |
|---|---|---|---|
| zachess | 9299912f | [#34](https://github.com/Zalazer/zachess/actions/runs/53121470286) | успех, 24 м 35 с (gate 7 с, preflight 9 с, build 7 м 56 с, verify 1 м 31 с, emulator-linux 16 м 8 с, sign 20 с) |
| zacheckers | d66cf6c4 | [#29](https://github.com/Zalazer/zacheckers/actions/runs/53123351005) | успех, 22 м 48 с (gate 4 с, preflight 9 с, build 5 м 44 с, verify 1 м 7 с, emulator-linux 16 м 38 с, sign 24 с) |
| zaglobe | c5c6d62a | [#2](https://github.com/Zalazer/zaglobe/actions/runs/53128982097) | успех (build 4 м 45 с, verify 57 с, emulator-linux 16 м 31 с, sign 20 с) |
| chronomonsters | be9781cd | [#3](https://github.com/Zalazer/chronomonsters/actions/runs/53130392874) | успех (build 5 м 42 с, verify 55 с, подпись хостингом) |
| fichess | 3660bac3 | [#3](https://github.com/Zalazer/fichess/actions/runs/53130065195) | успех, 23 м 57 с (build 7 м 0 с, verify 1 м 15 с, emulator-linux 16 м 28 с, подпись хостингом) |
| zasalom | 99dfcee8 | [#10](https://github.com/Zalazer/zasalom/actions/runs/53142542700) | успех, 8 м 45 с (gate 9 с, preflight 10 с, build 6 м 53 с, verify 1 м 21 с, подпись хостингом) |

### Что нашлось и починено по ходу

Шаблон (общее для всех шести):
- Дубли ключа `if:` в одном job — GitHub отвергал файл, прогон «failed at startup».
- Переключатели разворачиваются при рендере в `true`/`false`: переменные репозитория этим токеном не создать (403).
- Шаг «Подписанный APK на полку» внутри job `sign` не был под охраном и при `SHELF=no` выложил подписанный APK в публичный релиз `zacheckers-latest`. Ассет возвращён к релизной сборке (sha256 529879d3…), шаг закрыт `IF_SHELF`.
- «Десктопные zip в релиз desktop-latest» писали в публичный релиз без охрана — теперь только при `publish=yes` или включённой полке.
- `build-unsigned-*.sh` → `build-unsigned*.sh` (у zaglobe скрипт без суффикса).
- `dist/<игра>-unsigned-*.apk` → `dist/*-unsigned.apk` (сборка кладёт имя от исходного проекта).
- Проверка языков искала `setLang`/`setLanguage`/`#languageButtons` — после обфускации имён нет. Теперь при их отсутствии переключатель ищется по поведению (клик меняет текст страницы).
- Новые переключатели по играм: `SIGN_FETCH`, `ASSETS_REF`, `ASSET_SIZE_PINS`, `PAGE_FILE_GLOB`, `DEX_FORBID`, `LANG_SWITCH`.

zasalom (её репозиторий):
- `BUILD_KIND=apktool` при сборке из gradle — шаг обфускации шёл до сборки и падал на отсутствующем каталоге ассетов.
- `src/PAGE.sha256` указывал на `src/page/index.readable.html` (642 КБ), а сверялся с `src/index.html` (27 МБ). Сверено с выпуском code46, эталон обновлён на ad4e7e7e.
- Размер `licence-entry-locales.json` пересобирается на сборке (5194 → 6289) — закреплён в `android-source/generated-assets.txt`.
- В APK две html: бралась страница лицензий GeckoView вместо `smooth-game.html`.
- Проверка DEX запрещала строки `com/zalazer/zaglobe/test` — у zasalom оболочка собрана из ZaGlobe-проекта, в выпуске code46 те же 74 вхождения. Список вынесен в `DEX_FORBID`, у неё пуст.

### Проверено отдельно

- applicationId всех шести выпущенных APK разные: com.zalazer.zachess, .zacheckers, .zaglobe.cardtest, .fichess, .chronomonsters, .zasalom. Замены продуктов при установке нет.
- Подпись на хостинге работает: готовая сборка подписана ключом v2, `apksigner verify -v --print-certs` дал v2 true, v3 true, сертификат 27ed5b066bd40d3c445ec3eda09aa4162addc462dde2530f4373b54952e9aa50 (тот же, что в CI у zacheckers). Ключ и apksigner не покидали хостинг.

### Осталось недоделанным

- Транспорт «сборка из CI → подпись на хостинге → обратно» не подключён: шаг получения подписанного APK под `SIGN_FETCH=no`. Сейчас подпись на хостинге делается вручную после прогона.
- У zasalom классы в DEX лежат в пакете `com.zalazer.zaglobe.test` (наследие сборки оболочки из ZaGlobe). На установку не влияет, но до выпуска надо переименовать в `com.zalazer.zasalom` в источнике, с пересборкой и прогоном.
- Ключ подписи есть в секретах только у трёх репозиториев. Секреты GitHub write-only: перенести значения копированием нельзя, только вручную из vault.

## AdMob

Приложения в AdMob не подтверждаем и в магазины не регистрируем: адрес продавца стал бы публичным. Живём с текущими показами, app id в пакетах не меняем. Решение 01.01.2027.
