param([switch]$Install,[string]$Serial,[string]$PlatformTools='C:\ADB',[switch]$VendorOnly)
$ErrorActionPreference='Stop'
$parts=@('boot','dtbo','system','vendor','vbmeta')
$lines=@(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'SHA256SUMS'))
if($lines.Count -ne 5){throw 'Invalid manifest'}
$files=@{}
foreach($part in $parts){
    $match=@($lines | Where-Object {$_ -match "^[a-f0-9]{64}  $part\.img$"})
    if($match.Count -ne 1){throw "Missing checksum for $part"}
    $path=Join-Path $PSScriptRoot "$part.img"
    if((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $match[0].Substring(0,64)){throw "Bad hash for $part"}
    $files[$part]=$path
    Write-Host "$part OK"
}
if(!$Install){Write-Host 'Verification complete. No device changes.';return}
$adb=Join-Path $PlatformTools 'adb.exe'
$fb=Join-Path $PlatformTools 'fastboot.exe'
foreach($tool in @($adb,$fb)){if(!(Test-Path -LiteralPath $tool)){throw "Missing $tool"}}
if(!$Serial){
    $ids=@(& $adb devices | ForEach-Object {if($_ -match '^(\S+)\s+device$'){$Matches[1]}})
    if($ids.Count -ne 1){throw 'Connect one authorized Nokia over USB'}
    $Serial=$ids[0]
}
if($Serial -match ':|_adb-tls-'){throw 'Fastboot needs USB. Specify the USB serial, not wireless ADB.'}
function Prop($key){
    $v=& $adb -s $Serial shell getprop $key
    if($LASTEXITCODE){throw "ADB failed for $key"}
    return "$v".Trim()
}
if((Prop 'ro.product.device') -notin @('DDV','DDV_sprout') -or
   (Prop 'ro.boot.slot_suffix') -ne '_a' -or (Prop 'ro.build.version.sdk') -ne '35'){
    throw 'Requires the existing DDV Android 15 port running in slot A'
}
if($VendorOnly){
    $parts=@('vendor','vbmeta')
    Write-Host 'Only for matching boot, dtbo and system (DDV v2.3 to v2.4 or back).'
    if((Read-Host 'Confirm the installed base matches by typing MATCH') -cne 'MATCH'){throw 'Cancelled'}
}
Write-Host "Target $Serial. Back up your data. Replacing slot A partitions: $($parts -join ', ')."
if((Read-Host 'Type DDV-A to proceed') -cne 'DDV-A'){throw 'Cancelled'}
& $adb -s $Serial reboot bootloader
if($LASTEXITCODE){throw 'Cannot enter bootloader'}
$until=(Get-Date).AddSeconds(90)
while(!((& $fb devices) -match ('^'+[regex]::Escape($Serial)+'\s+fastboot'))){
    if((Get-Date) -gt $until){throw 'Fastboot USB timeout. No partitions written.'}
    Start-Sleep 1
}
function ReadVar($key){
    $ErrorActionPreference='Continue' # Windows PowerShell wraps fastboot stderr in ErrorRecord.
    $result=& $fb -s $Serial getvar $key 2>&1 | Out-String
    if($LASTEXITCODE -or $result -notmatch ([regex]::Escape($key)+':\s*(\S+)')){throw "Cannot read $key"}
    return $Matches[1]
}
if((ReadVar 'current-slot') -ne 'a' -or (ReadVar 'unlocked') -ne 'yes'){throw 'Requires active A and unlocked bootloader'}
foreach($part in $parts){
    $size=ReadVar "partition-size:${part}_a"
    if($size -notmatch '^0x[0-9a-f]+$' -or [Convert]::ToInt64($size,16) -lt (Get-Item $files[$part]).Length){
        throw "Unexpected size for $part"
    }
}
foreach($part in $parts){
    & $fb -s $Serial -S 256M flash "${part}_a" $files[$part]
    if($LASTEXITCODE){throw "Flash failed at $part. Stay in Fastboot. Check USB and restore a matching set."}
}
& $fb -s $Serial reboot
if($LASTEXITCODE){throw 'Images written. Reboot command failed.'}
Write-Host 'Images written. Confirm Android starts and verify slot A.'
