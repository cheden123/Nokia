param([ValidateRange(0,600)][int]$Seconds=0,[string]$Serial=$env:ANDROID_SERIAL,[string]$Adb="adb")
$ErrorActionPreference='Stop'

if (!$Serial) {throw "Specify -Serial or ANDROID_SERIAL"}
$file=Join-Path $PSScriptRoot ('voice-v3-'+(Get-Date -Format yyyyMMdd-HHmmss-fff)+'.txt')
$timer=[Diagnostics.Stopwatch]::StartNew()
$previous=''
do {
    $rows=@(& $adb -s $serial shell cat /sys/kernel/ddv_voice)
    if ($LASTEXITCODE -or !$rows.Count -or $rows[0] -notmatch '^DDVVOICE-v3 ') {
        throw 'Expected DDVVOICE-v3. Check the phone, slot and USB connection.'
    }
    $snapshot=$rows -join [Environment]::NewLine
    if ($snapshot -ne $previous) {
        @((Get-Date -Format o),$snapshot) | Add-Content -LiteralPath $file -Encoding UTF8
        $previous=$snapshot
        Write-Output $snapshot
    }
    if ($timer.Elapsed.TotalSeconds -ge $Seconds) {break}
    Start-Sleep -Milliseconds 1000
} while ($true)
Write-Output $file


