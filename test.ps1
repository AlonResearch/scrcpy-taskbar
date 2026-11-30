# Checks discovery and device selection with a fake adb. No phone needed.
$env:SCRCPY_TASKBAR_HOME = Join-Path ([IO.Path]::GetTempPath()) "scrcpy-taskbar-test-$PID"
$env:SCRCPY_TASKBAR_ANSWER = '2'
. "$PSScriptRoot\scrcpy-taskbar.ps1" screen

$script:failed = 0
function Check($Name, $Ok) { if ($Ok) { "PASS  $Name" } else { "FAIL  $Name"; $script:failed++ } }
function Get-Failure($Block) { try { $null = & $Block; '' } catch { $_.Exception.Message } }

$fake = @{ mdns = ''; devices = ''; serial = @{}; calls = @(); connect = '' }
function Start-Sleep { }
function Invoke-Adb([string[]]$A, [int]$TimeoutMs = 0) {
    $fake.calls += ($A -join ' ')
    $out = switch ($A[0]) {
        'mdns' { $fake.mdns }
        'devices' { $fake.devices }
        'connect' { $fake.connect }
        '-s' { if ($A -contains 'ro.serialno') { $fake.serial[$A[1]] } }
    }
    [pscustomobject]@{ Code = 0; Out = "$out"; Text = "$out" }
}
function New-Phone($Serial = '', $Ip = '192.168.1.20') {
    [pscustomobject]@{ name = 'Phone'; serial = $Serial; service = ''; ip = $Ip; port = 0; scrcpy = '' }
}

try {
    Check 'accepts an IP' ((Read-Endpoint '192.168.1.20').Ip -eq '192.168.1.20')
    Check 'accepts an IP and port' ((Read-Endpoint '192.168.1.20:37001').Port -eq 37001)
    Check 'refuses port 5555' ((Get-Failure { Read-Endpoint '192.168.1.20:5555' }) -match 'unencrypted')
    Check 'refuses invalid addresses' ((Get-Failure { Read-Endpoint '999.1.1.1' }) -and (Get-Failure { Read-Endpoint '1.2.3.4 & calc' }))

    $fake.mdns = "List of discovered mdns services`nadb-OTHER-aaa`t_adb-tls-connect._tcp`t192.168.1.50:4000`n" +
        "adb-MINE-bbb (2)`t_adb-tls-connect._tcp`t192.168.1.20:4001"
    $Phone = New-Phone
    Check 'setup picks the phone at the given IP' ((Find-Service 'connect').Name -eq 'adb-MINE-bbb (2)')
    $Phone = New-Phone 'MINE' '192.168.1.50'
    Check 'afterwards follows the phone, not its old IP' ((Find-Service 'connect').Ip -eq '192.168.1.20')

    $fake.devices = "List of devices attached`n192.168.1.20:4001`tdevice"
    $fake.connect = 'connected to 192.168.1.20:4001'
    $fake.serial = @{ '192.168.1.20:4001' = 'MINE' }
    Check 'connects when not connected' ((Connect-Phone) -eq '192.168.1.20:4001' -and $fake.calls -contains 'connect 192.168.1.20:4001')
    Check 'saves the new address' ($Phone.ip -eq '192.168.1.20' -and $Phone.port -eq 4001)
    $fake.serial = @{ '192.168.1.20:4001' = 'IMPOSTER' }
    Check 'refuses a different serial' ((Get-Failure { Connect-Endpoint '192.168.1.20:4001' }) -match 'different device')

    $fake.mdns = "List`nadb-OTHER-aaa`t_adb-tls-pairing._tcp`t192.168.1.20:4002"
    Check "ignores another phone's pairing screen, even at the same IP" (-not (Find-Service 'pairing'))

    $fake.calls = @()
    $fake.devices = "List`nOTHER`tdevice`nadb-MINE-bbb (2)._adb-tls-connect._tcp`tdevice"
    $fake.serial = @{ 'adb-MINE-bbb (2)._adb-tls-connect._tcp' = 'MINE' }
    Check 'reuses an existing connection' ((Connect-Phone) -eq 'adb-MINE-bbb (2)._adb-tls-connect._tcp' -and -not ($fake.calls -match '^connect'))
    $fake.devices = "List`nMINE`tdevice`nadb-MINE-bbb._adb-tls-connect._tcp`tdevice"
    Check 'prefers USB' ((Connect-Phone) -eq 'MINE')
    $fake.devices = "List`nMINE`tunauthorized"
    Check 'explains an unapproved USB connection' ((Get-Failure { Connect-Phone }) -match 'tap Allow')

    $fake.calls = @()
    $fake.devices = "List`n192.168.1.50:5555`tdevice"
    $fake.serial = @{ '192.168.1.50:5555' = 'OTHER' }
    Close-LegacyPort
    Check "leaves other devices' port 5555 alone" (-not ($fake.calls -match 'usb$|^disconnect'))
    $fake.serial = @{ '192.168.1.50:5555' = 'MINE' }
    Close-LegacyPort
    Check "closes the chosen phone's port 5555" ([bool]($fake.calls -match 'usb$'))

    $me = Get-Process -Id $PID
    @{ id = $PID; start = "$($me.StartTime.Ticks)" } | ConvertTo-Json | Set-Content (Join-Path $StateDir 'session-audio.json')
    Check 'never treats another program as its scrcpy session' (-not (Get-Session 'audio'))

    $ShortcutDir = Join-Path $StateDir 'shortcuts'
    New-Shortcuts
    $icons = Get-ChildItem $ShortcutDir -Filter *.lnk | ForEach-Object { $Shell.CreateShortcut($_.FullName).IconLocation -replace ',0$', '' }
    Check 'both buttons use an included icon' (@($icons | Where-Object { $_ -like '*.ico' -and (Test-Path $_) }).Count -eq 2)
} finally {
    Remove-Item $env:SCRCPY_TASKBAR_HOME -Recurse -Force -ErrorAction SilentlyContinue
}
if ($script:failed) { exit 1 }
