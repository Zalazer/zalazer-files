# zalazer-files — публичная полка файлов Zalazer

Здесь лежит по одной **последней** версии каждой игры. Скачивание — из релизов. Ссылка на
игру не меняется никогда: меняются только версия, хеш и дата в таблице.

## Правила полки

- один релиз на игру, постоянный тег вида `carchase-latest`, заголовок «… — последняя версия»;
- имена файлов постоянные, без номера версии: `<игра>.apk`, `<игра>-win-x64.zip`, `<игра>-linux-x64.zip`;
- при обновлении старые ассеты удаляются, новые заливаются, таблица обновляется;
- на полке только последняя версия: все прошлые версии живут в закрытом репозитории игры;
- sha256 в таблице всегда равен хешу ассета в релизе.

## Игры

| Игра | Версия | Файл | Размер | sha256 | Дата |
| --- | --- | --- | --- | --- | --- |
| CarChase (City Chase 3D) | 1023 | carchase.apk | 34 468 306 Б (32,9 МиБ) | de86eca05da6ab1c223881d41cdc847a9d0f5d97638bd4d4e9a5ab1eb6bbdf18 | 2026-12-18 |
| CarChase (City Chase 3D) | 1023 | carchase-win-x64.zip | 210 078 850 Б (200,3 МиБ) | 2bf74d1a39fa89d1d421fa6007d88b20c2b5b12eb8cca94167f8d8a40e1b451e | 2026-12-18 |
| CarChase (City Chase 3D) | 1023 | carchase-linux-x64.zip | 170 228 006 Б (162,3 МиБ) | c67e6dc6bc2bd8b886aa0d9abb7b20eddb2958ba87d351f21a5d04eeafda7c41 | 2026-12-18 |

Все три пакета CarChase лежат в одном релизе `carchase-latest`.

## Постоянные ссылки

- CarChase, Android: https://github.com/Zalazer/zalazer-files/releases/download/carchase-latest/carchase.apk
- CarChase, Windows x64: https://github.com/Zalazer/zalazer-files/releases/download/carchase-latest/carchase-win-x64.zip
- CarChase, Linux x64: https://github.com/Zalazer/zalazer-files/releases/download/carchase-latest/carchase-linux-x64.zip

## Как проверить файл

```
sha256sum carchase.apk
```

Хеш должен совпасть с указанным в таблице и в описании релиза.
