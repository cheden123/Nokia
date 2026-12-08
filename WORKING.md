# Nokia 7.2 DDV · основная рабочая сборка v2.4

8 декабря 2026 года. Evolution X 10.23, Android 15, Google Play, ядро Voice-CVP v4 4.4.302-perf. На телефоне уже установлена проверенная версия в слоте A. Повторная запись не нужна.

Локальный комплект Windows Fastboot находится в `E:\Android\EvoDDV\Artifacts\Firmware\EvolutionX-15-DDV-v2.4-FASTBOOT.zip`. Образы находятся в `DDV-4.4.302\USB-v2.4` рядом с этим документом. Пометка RC внутри архива сохранена, поскольку после испытаний файлы не пересобирались.

SHA-256 архива — `b7601ba671a9a3989b87598c83f8641f927a8d7ee42a24a98e7abdb7ca8e6d76`.

На испытанном DDV работают сотовая связь с двусторонним звуком, громкая связь, звонки MAX, обе камеры, запись и просмотр видео со звуком, разблокировка отпечатком и установка из Google Play. Два запуска прошли без появления Qualcomm 9091. Файл передан через MTP в обе стороны с совпадением SHA-256.

Для возврата на v2.3 при неизменных boot, dtbo и system использовать согласованную пару vendor_a и vbmeta_a из v2.3. Не смешивать версии. Загрузчик оставить разблокированным. Используются тестовый ключ AVB и флаги 3. Уровень исправлений vendor — октябрь 2022 года. Чистая установка со стока и Play Integrity не проверялись.

[Выпуск](https://github.com/cheden123/Nokia/releases/tag/ddv-v2.4) · [Инструкция](https://github.com/cheden123/Nokia/blob/main/release/ddv/USB-v2.4.md) · [Суммы](https://github.com/cheden123/Nokia/blob/main/release/ddv/SHA256SUMS-v2.4) · [История](https://github.com/cheden123/Nokia/blob/main/PROJECT_HISTORY.md) · [Архивная карточка v2.1](https://github.com/cheden123/Nokia/blob/9efaf7e/WORKING.md)
