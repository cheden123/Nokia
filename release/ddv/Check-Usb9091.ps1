param([datetime]$Since)
$ErrorActionPreference='Stop'
# Include disconnected instances. A short-lived composition may already be gone.
$nodes=@(Get-PnpDevice | Where-Object { $_.InstanceId -like 'USB\VID_05C6&PID_9091\*' })
if(!$nodes.Count){Write-Output 'No recorded Qualcomm 9091 parent. Verify USB ADB and MTP separately.';return}
foreach($node in $nodes){
    $arrival=(Get-PnpDeviceProperty -InstanceId $node.InstanceId -KeyName DEVPKEY_Device_LastArrivalDate).Data
    if(!$arrival){throw 'Last arrival unavailable'}
    $arrival=([datetime]$arrival).ToLocalTime()
    $result='Baseline'
    if($PSBoundParameters.ContainsKey('Since')){
        $result=if($arrival -ge $Since.ToLocalTime()){'New 9091 arrival during test'}else{'Older record'}
    }
    [pscustomobject]@{LastArrivalLocal=$arrival.ToString('s');PresentStatus=$node.Status;Result=$result}
}
