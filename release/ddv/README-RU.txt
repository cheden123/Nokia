Nokia 7.2 DDV, Evolution X 10.23, Android 15, ядро Voice-CVP v4

Архив для Windows Fastboot. Распакуйте его полностью. Через recovery, OTA
или fastboot update этот ZIP не устанавливается. Версия указана в VERSION.txt.

Комплект рассчитан на уже установленный декабрьский порт DDV в слоте A
с разблокированным загрузчиком. Для перехода со стока и других прошивок
совместимость данных и разделов не проверена. Сохраните резервную копию.
Если эта версия уже работает, повторная установка не нужна.

Нужны adb.exe и fastboot.exe в C:\ADB. Откройте PowerShell в папке архива.
Для перехода с проверенной v2.3 на v2.4 достаточно vendor_a и vbmeta_a.
Сначала восстановите USB на ПК и сохраните комплект v2.3 для возврата.
Убедитесь, что boot, dtbo и system совпадают с установленной v2.3.
При подключении по Wi-Fi Fastboot недоступен. Используйте USB.
Для обновления только двух разделов после проверки сумм выполните

powershell -NoProfile -ExecutionPolicy Bypass -File .\Install-DDV.ps1 -Install -VendorOnly

Подтверждения MATCH и DDV-A. Не запускайте затем полную установку.
Для возврата из Fastboot проверьте слот A и суммы файлов комплекта v2.3.
Из папки v2.3 выполните по очереди, останавливаясь при любой ошибке

C:\ADB\fastboot.exe -S 256M flash vendor_a vendor.img
C:\ADB\fastboot.exe flash vbmeta_a vbmeta.img
C:\ADB\fastboot.exe reboot

Проверка всех пяти образов без записи

powershell -NoProfile -ExecutionPolicy Bypass -File .\Install-DDV.ps1

Полная запись пяти разделов из запущенного Android с отладкой по USB

powershell -NoProfile -ExecutionPolicy Bypass -File .\Install-DDV.ps1 -Install

После сверки модели и слота введите DDV-A. Скрипт перезагрузит телефон
в загрузчик, проверит разблокировку и размеры, запишет пять разделов A.
Он не форматирует данные, не меняет слот B и не блокирует загрузчик.
Данные общие для обоих слотов. Риск потери данных при сбое сохраняется.
Не отключайте USB. При ошибке записи оставайтесь в Fastboot для восстановления.
При запросе Press power key to continue коротко нажмите питание.

Для возврата из Fastboot на проверенную v2.1 нужны образы из архива v2.1.
Проверьте fastboot devices, fastboot getvar current-slot (a) и SHA-256.
Если менялись только system, vendor и vbmeta, восстановите их вместе
из папки v2.1, проверяя OKAY после каждой команды. При ошибке остановитесь.

C:\ADB\fastboot.exe -S 256M flash system_a system.img
C:\ADB\fastboot.exe -S 256M flash vendor_a vendor.img
C:\ADB\fastboot.exe flash vbmeta_a vbmeta.img
C:\ADB\fastboot.exe reboot

После загрузки проверьте отпечаток, Google Play, обе камеры, звонки и MAX.
Образы содержат тестовую подпись AVB и флаги 3. Не блокируйте загрузчик.
Храните комплект локально. Права на распространение закрытых компонентов
и приложений Google не подтверждены.
