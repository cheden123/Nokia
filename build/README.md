# Основа порта

Основой дальнейших изменений служит [Video-V4L2 v2.1](../WORKING.md). Для [сборки](../DDV-4.4.302/Video-V4L2-v2/README.md) нужны обе архитектуры libOmxVdec, libOmxVenc и libgrallocutils. Сохранить ядро Voice-CVP v4 и изменения Camera-ION. При полной сборке OTA проверить заголовки 4.4 и перенос всех шести библиотек с исходными метками SELinux. Для libgrallocutils обязателен тип same_process_hal_file.

Для [Video-V4L2 v1](../DDV-4.4.302/Video-V4L2/README.md) сохранить boot Voice-CVP v4 и взять vendor Camera-ION v1 за основу. Обе версии libOmxVenc требуют заголовков ядра 4.4. При полной сборке OTA повторно включить эти библиотеки и проверить номера команд.

Для [Voice-CVP v4](../DDV-4.4.302/Voice-CVP/README.md) выбрать kernel.patch поверх 192f8b2a или cvp.patch поверх v3. Конфигурация ядра и vendor прежние. Для сборки boot используется основа v3. Для восстановления образов из разностного выпуска используется SingleMic v2.

Для [Voice-Width v3](../DDV-4.4.302/Voice-Width/README.md) сохраните vendor от SingleMic. В каталоге Voice-Width/source доступны два альтернативных патча ядра. Полный kernel.patch применяется к 192f8b2a, а width.patch к исходникам версии v2. Установка v3 поверх SingleMic меняет только boot и vbmeta.

Ветка Evolution X — vic. Точные ревизии деревьев DDV, sdm660-common и Qualcomm Audio приведены в [revisions.txt](revisions.txt). Исходное ядро — [nokia-msm8998/android_kernel_nokia_sdm660](https://github.com/nokia-msm8998/android_kernel_nokia_sdm660/tree/192f8b2a0a1bbb4042df16bdacd802a4321c5f53). У исходных компонентов сохраняются их лицензии.

1. Для декабрьского варианта применяются DDV.patch и sdm660-common.patch из корня соответствующих деревьев device/nokia. BoardConfig использует готовые Image.gz-dtb и dtbo.img. Их исходные суммы есть в prebuilt.sha256. Каталог november содержит историю экспериментов, включая другие ядра. Не применять все патчи подряд.
2. Для аудио в vendor учитываются изменения свойств и XML из каталога audio. Патч voip.patch описывает изменение build.prop. Для HAL сначала применяется DDV-4.4.302/AudioTest-VoIP-Primary/primary.patch из каталога hal, затем для SingleMic добавляется Voice-SingleMic/source/cellular.patch. Проверьте сборку обеих архитектур.
3. Для ядра выберите один полный патч относительно исходной ревизии. Для v1 это Voice-Diagnostic/source/voice.patch, для v2 это Voice-SingleMic/source/kernel.patch. Используйте соответствующий kernel.config. Обе версии требуют правила Voice-Diagnostic/source/diagnostic.cil и пересборки политики vendor для чтения журнала через ADB.
4. Сценарии build и pack отражают рабочую локальную среду WSL и требуют адаптации путей, инструментов, исходных образов и промежуточных файлов Android. Для точного воспроизведения проверенных образов из декабрьской базы используйте [разностные обновления](../release/README.md).
