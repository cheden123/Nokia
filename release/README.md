# Восстановление образов из обновлений

Основная рабочая версия — [Video-V4L2 v2.1 с Voice-CVP v4](../WORKING.md). Для неё сохранены отдельные [контрольные суммы](../DDV-4.4.302/Video-V4L2-v2/v2.1/WORKING-SHA256SUMS). Ниже описаны более ранние варианты.

## CVP v4 поверх SingleMic

[Эксперимент с профилями Qualcomm](../DDV-4.4.302/Voice-CVP/README.md) загружается из слота A. [Первый сотовый звонок прошёл успешно](../DDV-4.4.302/Voice-CVP/call-result.md). Для восстановления на ПК нужны три исходных образа **SingleMic v2**, Python 3.9+ и zstd с поддержкой `--patch-from`. Если v2 отсутствует, см. ниже. Из корня текущей ветки выполнить

```sh
gh release download ddv-cvp-v4 --repo cheden123/Nokia --pattern '*.zst' --dir patches-v4
python3 release/restore.py CVP images-singlemic patches-v4 images-cvp
```

Без Git скачать все шесть файлов выпуска в одну папку и выполнить там `python3 restore.py CVP images-singlemic . images-cvp`. Указать свой путь к исходной папке. Скрипт проверяет vendor и создаёт новую папку с boot.img, vbmeta.img и SHA256SUMS. На телефон ничего не записывается.

## Width v3 поверх SingleMic

Нужны Python 3.9+, zstd с поддержкой `--patch-from` и три исходных образа **SingleMic v2** в папке images-singlemic. Если их нет, сначала восстановите v2 по инструкции ниже. Используйте скрипт из текущей ветки или выпуска v3.

```sh
gh release download ddv-width-v3 --pattern '*.zst' --dir patches-v3
python3 release/restore.py Width images-singlemic patches-v3 images-width
```

При скачивании без Git положите restore.py и три файла SingleMic.sha256, Width.sha256, Width-patches.sha256 в одну папку. Оба файла .zst положите в patches-v3. Запускайте Python из каталога со скриптом, указав restore.py без префикса release/.

Скрипт проверяет исходный vendor.img. В выходной папке создаются только boot.img, vbmeta.img и SHA256SUMS. Сохраните исходную папку SingleMic для возврата. На телефоне с этим вариантом vendor менять не нужно. [Описание теста и ограничений](../DDV-4.4.302/Voice-Width/README.md).

## SingleMic, Diagnostic и Primary поверх декабрьской базы

Нужны Python 3.9+, 64-битный zstd с поддержкой `--patch-from` и исходные **raw** boot.img, vendor.img, vbmeta.img из EvolutionX-15.0-20261207-DDV-10.23-Unofficial.zip. Их можно взять из распакованного payload.bin. Сверьте также system и dtbo с [контрольными суммами базы](BASE.sha256). Ноябрьский архив и LineageOS несовместимы с этими обновлениями.

Из корня копии репозитория выполните команды, подставив каталог исходных образов вместо BASE. Вместо gh можно скачать файлы вручную из [тестового выпуска](https://github.com/cheden123/Nokia/releases/tag/ddv-singlemic-v2).

```sh
gh release download ddv-singlemic-v2 --pattern '*.zst' --dir patches
python3 release/restore.py SingleMic BASE patches images-singlemic
```

Скрипт сверяет SHA-256 входных файлов, обновлений и результата. Выберите новую выходную папку. Для возврата укажите Diagnostic или Primary и другую папку. Каждый вариант строится заново из одной исходной базы. Для Primary исходный boot копируется без изменения. Сам скрипт работает только с файлами.

На тестовом DDV использовались три согласованных раздела A. Экспериментальный vbmeta подписан тестовым ключом с флагами 3, проверки AVB на устройстве ослаблены. Не блокируйте загрузчик. До любых операций проверьте модель, активный слот, совместимость system и dtbo и отдельную копию данных. Данные общие для обоих слотов. Возврат трёх образов не восстанавливает пользовательские данные.

Для чтения журнала после установки SingleMic в PowerShell выполните

```powershell
.\DDV-4.4.302\Voice-SingleMic\Read-Voice.ps1 -Serial $env:ANDROID_SERIAL -Seconds 180
```

Укажите серийный номер своего устройства в ANDROID_SERIAL или передайте его напрямую. Для Diagnostic используйте одноимённый скрипт из Voice-Diagnostic. Не публикуйте серийный номер и необработанные логи.
