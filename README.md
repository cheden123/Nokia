# Evolution X 15 для Nokia 7.2 (DDV)

**[v2.4 RC для Nokia 7.2](release/ddv/USB-v2.4.md)** проходит проверку перед установкой. Изменён стартовый режим USB. На телефоне остаётся v2.3 с работающим распознаванием отпечатка. [Комплекты Fastboot](release/ddv/README.md) · [История испытаний](PROJECT_HISTORY.md). Образы хранятся на ПК владельца.

**Основная проверенная сборка — [Video-V4L2 v2.1](WORKING.md) с ядром Voice-CVP v4.** На ней проверены фото и видео с обеих камер, воспроизведение со звуком, сотовый звонок, громкая связь и MAX.

[Выпуск на GitHub](https://github.com/cheden123/Nokia/releases/tag/ddv-video-v4l2-v2.1) · [Контрольные суммы комплекта](DDV-4.4.302/Video-V4L2-v2/v2.1/WORKING-SHA256SUMS) · [История испытаний](PROJECT_HISTORY.md)

Неофициальный порт Evolution X 10.23 с ядром Nokia 4.4.302. В журнале остаются отдельные сбои службы отпечатка и Google Play Services. Старую v2 не устанавливать из-за ошибки загрузки.

## Предыдущие этапы

| Вариант | Результат |
|---|---|
| Primary | В MAX подтверждён двусторонний звук. Сотовый звонок без звука. |
| Diagnostic | Ядро фиксирует отказ DSP при применении голосовой конфигурации. |
| SingleMic | Пробный переход на один микрофон. [Звонок без звука](DDV-4.4.302/Voice-SingleMic/call-result.md). Обнаружена ошибка разрядности в драйвере. |
| [Voice-Width v3](DDV-4.4.302/Voice-Width/README.md) | Исправлена передача разрядности в DSP. Используется прежний vendor SingleMic. По USB ADB подтверждены загрузка Evolution X 15 из A, ядро 4.4.302-perf и доступ к DDVVOICE-v3. SELinux Enforcing, аудиослужбы запущены, раздел данных смонтирован. [Звук отсутствует в обоих режимах](DDV-4.4.302/Voice-Width/call-result.md). DSP отклоняет TOPOLOGY_COMMIT и при 16 битах. |
| [Voice-CVP v4](DDV-4.4.302/Voice-CVP/README.md) | Установлена в A. Загрузка Android и DDVVOICE-v4 подтверждены. [Контрольный звонок прошёл успешно](DDV-4.4.302/Voice-CVP/call-result.md). [Сравнение с ядром LineageOS](DDV-4.4.302/Voice-CVP/comparison.md). |

На [Camera-ION v1](DDV-4.4.302/Camera-ION/README.md) восстановлена фотосъёмка. [Проблемы видео в v1](DDV-4.4.302/Video-V4L2/test-result.md) устранены в [v2.1](DDV-4.4.302/Video-V4L2-v2/README.md). Google «Часы» и будильник проверялись ранее.

- [История проекта и текущее состояние](PROJECT_HISTORY.md)
- [Обновления и возврат к предыдущим вариантам](release/README.md)
- [Сравнение ACDB и план теста](DDV-4.4.302/Voice-SingleMic/README.md)
- [Исходники и порядок применения патчей](build/README.md)

В [Releases](https://github.com/cheden123/Nokia/releases) размещены разностные обновления для конкретной декабрьской сборки. Полные образы с закрытыми компонентами, персональные резервные копии, секреты и необработанные журналы телефона остаются локально.
