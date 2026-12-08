# Run in Windows PowerShell. All commands go to temporary fake tools.
$ErrorActionPreference='Stop'
$t=New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid()))
Copy-Item "$PSScriptRoot\Install-DDV.ps1" $t.FullName
$exe=Join-Path $t.FullName adb.exe
Add-Type -OutputAssembly $exe -OutputType ConsoleApplication -TypeDefinition @'
using System;
using System.IO;
public class Fake {
 public static int Main(string[] a) {
  string cmd=String.Join(" ",a);
  File.AppendAllText(Environment.GetEnvironmentVariable("DDV_LOG"),cmd+"\n");
  if(cmd=="devices") Console.WriteLine("TEST\t"+(Environment.GetCommandLineArgs()[0].EndsWith("adb.exe")?"device":"fastboot"));
  if(cmd.Contains("getprop")) Console.WriteLine(cmd.EndsWith("sdk")?"35":cmd.EndsWith("device")?"DDV":"_a");
  if(cmd.Contains("getvar")) {
   string k=a[a.Length-1];
   string v=k=="current-slot"?"a":k=="unlocked"?"yes":"0x10000";
   if(k==Environment.GetEnvironmentVariable("DDV_FAIL")) v="0x0";
   Console.Error.WriteLine(k+": "+v);
  }
  if(cmd.Contains("flash vendor_a") && Environment.GetEnvironmentVariable("DDV_FAIL")=="write") return 1;
  return 0;
 }
}
'@
Copy-Item $exe (Join-Path $t.FullName fastboot.exe)
$env:DDV_LOG=Join-Path $t.FullName calls.txt
$manifest=Join-Path $t.FullName SHA256SUMS
foreach($p in 'boot','dtbo','system','vendor','vbmeta'){
 $path=Join-Path $t.FullName "$p.img"
 Set-Content $path $p -Encoding ascii
 Add-Content $manifest ((Get-FileHash $path).Hash+"  $p.img") -Encoding ascii
}
function Read-Host { if($args[0] -like 'Confirm*'){if($env:DDV_FAIL -eq 'cancel'){'NO'}else{'MATCH'}}else{'DDV-A'} }
$script=Join-Path $t.FullName Install-DDV.ps1
& $script -PlatformTools $t.FullName
if(Test-Path $env:DDV_LOG){throw 'Verification contacted a device'}
foreach($case in 'success','pair','cancel','wireless','current-slot','unlocked','partition-size:vbmeta_a','write','hash'){
 $env:DDV_FAIL=$case
 Set-Content $env:DDV_LOG ''
 if($case -eq 'hash'){Add-Content (Join-Path $t.FullName vendor.img) 'bad'}
 $failed=$false
 $opts=@{}
 if($case -in 'pair','cancel','wireless'){$opts.VendorOnly=$true}
 if($case -eq 'wireless'){$opts.Serial='192.0.2.1:12345'}
 try { & $script -Install -PlatformTools $t.FullName @opts } catch {$failed=$true;Write-Host $_}
 $calls=Get-Content $env:DDV_LOG
 $writes=@($calls | Where-Object {$_ -match ' flash '})
 $expected=if($case -eq 'success'){5}elseif($case -eq 'pair'){2}elseif($case -eq 'write'){4}else{0}
 $ok=$case -in 'success','pair'
 if($failed -eq $ok -or $writes.Count -ne $expected){throw "Failed $case"}
 if($case -eq 'pair' -and ($writes[0] -notmatch ' flash vendor_a ' -or $writes[1] -notmatch ' flash vbmeta_a ')){throw 'Wrong partitions'}
 if($ok -and $calls[-1] -ne '-s TEST reboot'){throw 'Missing reboot'}
 if(!$ok -and ($calls -contains '-s TEST reboot')){throw 'Unexpected reboot'}
 Write-Host "PASS $case"
}
