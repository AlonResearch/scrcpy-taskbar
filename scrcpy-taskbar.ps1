# Two taskbar buttons for scrcpy: screen and audio. Each connects to your phone first if needed.
# Uses Android Wireless debugging (or USB). Never runs `adb tcpip`.
# Usage: scrcpy-taskbar.ps1 screen|audio|setup [-Address IP[:PORT]] [extra scrcpy options for screen]
# Keep this file ASCII-only: Windows PowerShell 5.1 reads BOM-less files as ANSI.
param(
    [Parameter(Position = 0)][ValidateSet('screen', 'audio', 'setup')][string]$Mode = 'screen',
    [string]$Address,
    [string]$ShortcutDir = (Join-Path ([Environment]::GetFolderPath('Programs')) 'scrcpy taskbar'),
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$Extra = @()
)

$ErrorActionPreference = 'Stop'
$Title = 'scrcpy taskbar'
$Here = $PSScriptRoot
$StateDir = if ($env:SCRCPY_TASKBAR_HOME) { $env:SCRCPY_TASKBAR_HOME } else { Join-Path $env:LOCALAPPDATA 'scrcpy-taskbar' }
$ConfigFile = Join-Path $StateDir 'phone.json'
$Phone = $null      # { name, serial, service, ip, port, scrcpy }
New-Item -ItemType Directory -Force $StateDir | Out-Null

# ---------- UI ----------
$Shell = New-Object -ComObject WScript.Shell
# Buttons: 0 OK, 1 OK/Cancel, 5 Retry/Cancel. Icons: 16 error, 48 warning, 64 info.
# Returns: 1 OK, 2 Cancel, 4 Retry, -1 timed out.
function Ask([string]$Text, [int]$Buttons = 5, [int]$Icon = 48, [int]$Seconds = 0) {
    if ($env:SCRCPY_TASKBAR_ANSWER) { Write-Host "POPUP: $Text"; return [int]$env:SCRCPY_TASKBAR_ANSWER }   # tests
    $Shell.Popup($Text, $Seconds, $Title, $Buttons + $Icon + 0x10000)
}
function Read-Text([string]$Text, [string]$Default = '') {
    if ($env:SCRCPY_TASKBAR_ANSWER) { Write-Host "INPUT: $Text"; return '' }
    Add-Type -AssemblyName Microsoft.VisualBasic
    [Microsoft.VisualBasic.Interaction]::InputBox($Text, $Title, $Default).Trim()
}
function Fail([string]$Text, [string]$Action = 'retry') {
    $e = New-Object System.Exception $Text; $e.Data['action'] = $Action; throw $e
}
function Log([string]$Text) {
    Add-Content (Join-Path $StateDir 'launcher.log') "$(Get-Date -Format s) [$Mode] $Text"
}

# ---------- settings ----------
function Read-Phone { try { Get-Content $ConfigFile -Raw | ConvertFrom-Json } catch { $null } }
function Save-Phone { $Phone | ConvertTo-Json | Set-Content $ConfigFile -Encoding UTF8 }

# "IP" or "IP:PORT" -> { Ip, Port }. Port 5555 is adb's unencrypted mode.
function Read-Endpoint([string]$Text) {
    if ($Text -notmatch '^(\d{1,3}(?:\.\d{1,3}){3})(?::(\d{1,5}))?$') { Fail "'$Text' is not an IP address like 192.168.1.20." }
    $addr = $Matches[1]; $port = [int]$Matches[2]; $parsed = $null
    if (-not [System.Net.IPAddress]::TryParse($addr, [ref]$parsed) -or $port -gt 65535) { Fail "'$Text' is not a valid address." }
    if ($port -eq 5555) {
        Fail "Port 5555 is adb's unencrypted mode, which this tool doesn't use.`n`nUse the address shown under Developer options > Wireless debugging."
    }
    [pscustomobject]@{ Ip = $addr; Port = $port }
}

function Find-Scrcpy {
    if ($Phone -and $Phone.scrcpy -and (Test-Path $Phone.scrcpy)) { return $Phone.scrcpy }
    foreach ($dir in $Here, (Split-Path $Here)) {
        $exe = Join-Path $dir 'scrcpy.exe'
        if (Test-Path $exe) { return $exe }
    }
    $cmd = Get-Command scrcpy.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) {
        $target = (Get-Item $cmd.Source).Target | Select-Object -First 1   # WinGet puts a link on PATH
        if ($target -and (Test-Path $target)) { return $target }
        return $cmd.Source
    }
    if (-not $env:SCRCPY_TASKBAR_ANSWER) {
        Add-Type -AssemblyName System.Windows.Forms
        $dlg = New-Object System.Windows.Forms.OpenFileDialog
        $dlg.Title = 'Where is scrcpy.exe?'; $dlg.Filter = 'scrcpy.exe|scrcpy.exe'
        if ($dlg.ShowDialog() -eq 'OK') { return $dlg.FileName }
    }
    Fail "scrcpy.exe wasn't found.`n`nDownload scrcpy from https://github.com/Genymobile/scrcpy/releases, extract it, then try again." 'stop'
}

function Find-Adb([string]$ScrcpyExe) {
    if ($env:ADB -and (Test-Path $env:ADB)) { return $env:ADB }
    $bundled = Join-Path (Split-Path $ScrcpyExe) 'adb.exe'
    if (Test-Path $bundled) { return $bundled }
    $cmd = Get-Command adb.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    Fail "adb.exe wasn't found next to scrcpy.exe or on PATH." 'stop'
}

# ---------- adb ----------
# Reads stderr separately: normal messages such as "daemon not running" must not count as errors.
function Invoke-Adb([string[]]$A, [int]$TimeoutMs = 15000) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo $Adb
    $psi.Arguments = ($A | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '
    $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $p = [System.Diagnostics.Process]::Start($psi)
    $o = $p.StandardOutput.ReadToEndAsync(); $e = $p.StandardError.ReadToEndAsync()
    $done = $p.WaitForExit($TimeoutMs)
    if (-not $done) { try { $p.Kill() } catch {} }
    $out = if ($o.Wait(2000)) { $o.Result } else { '' }
    $err = if ($e.Wait(2000)) { $e.Result } else { '' }
    [pscustomobject]@{ Code = $(if ($done) { $p.ExitCode } else { -999 }); Out = "$out".Trim(); Text = "$out`n$err".Trim() }
}

function Start-AdbServer {
    $r = Invoke-Adb @('start-server') 30000
    if ($r.Code -eq 0) { return }
    $owner = Get-NetTCPConnection -LocalPort 5037 -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($owner) {
        $path = (Get-Process -Id $owner.OwningProcess -ErrorAction SilentlyContinue).Path
        Fail "adb couldn't start. Its port (5037) is used by:`n$path`n`nClose that program, then Retry."
    }
    Fail "adb couldn't start.`n`n$($r.Text)"
}

function Get-Transports {
    foreach ($line in (Invoke-Adb @('devices')).Out -split "`r?`n") {
        if ($line -match "^(.+?)`t(\S+)") { [pscustomobject]@{ Id = $Matches[1]; State = $Matches[2] } }
    }
}

function Get-Prop([string]$Id, [string]$Name) { (Invoke-Adb @('-s', $Id, 'shell', 'getprop', $Name) 8000).Out }

function Get-Services([string]$Kind) {
    foreach ($line in (Invoke-Adb @('mdns', 'services') 10000).Out -split "`r?`n") {
        if ($line -match "^(.+?)\s+_adb-tls-$Kind\._tcp\.?\s+(\d+(?:\.\d+){3}):(\d+)\s*$") {
            [pscustomobject]@{ Name = $Matches[1]; Ip = $Matches[2]; Port = [int]$Matches[3] }
        }
    }
}

# Does this discovery name belong to the chosen phone? A name can end in " (2)".
function Test-OwnName([string]$Name) {
    $n = $Name -replace '\s\(\d+\)$', ''
    ($Phone.service -and $n -eq $Phone.service) -or ($Phone.serial -and $n.StartsWith("adb-$($Phone.serial)-"))
}

# The IP picks the phone during setup only. Afterwards, the saved phone is found wherever it is.
function Find-Service([string]$Kind) {
    Get-Services $Kind | Where-Object {
        if ($Phone.serial) { Test-OwnName $_.Name } else { $_.Ip -eq $Phone.ip }
    } | Select-Object -First 1
}

function Test-OwnTransport([string]$Id) {
    if ($Id -match '^(.+)\._adb-tls-connect\._tcp\.?$') { return (Test-OwnName $Matches[1]) }
    return ($Phone.port -and $Id -eq "$($Phone.ip):$($Phone.port)")
}

function Test-Port([string]$Ip, [int]$Port) {
    $c = New-Object System.Net.Sockets.TcpClient
    try { return ($c.ConnectAsync($Ip, $Port).Wait(3000) -and $c.Connected) } catch { return $false } finally { $c.Close() }
}

# adb prints only "failed to connect" when the phone rejects this PC's key. Its server log has the reason.
$AdbLog = Join-Path $env:TEMP 'adb.log'
function Get-LogLength { if (Test-Path $AdbLog) { (Get-Item $AdbLog).Length } else { 0 } }
function Test-KeyRejected([long]$From, [string]$Endpoint) {
    try {
        $fs = New-Object System.IO.FileStream($AdbLog, 'Open', 'Read', 'ReadWrite, Delete')
        try {
            if ($From -gt $fs.Length) { $From = 0 }
            $null = $fs.Seek($From, 'Begin')
            $new = (New-Object System.IO.StreamReader($fs)).ReadToEnd()
        } finally { $fs.Close() }
        return ($new -match 'CERTIFICATE_UNKNOWN' -and $new.Contains($Endpoint))
    } catch { return $false }
}

# Returns $null on success, otherwise adb's explanation.
function Connect-Endpoint([string]$Endpoint) {
    $from = Get-LogLength
    $r = Invoke-Adb @('connect', $Endpoint) 12000
    if ($r.Text -notmatch 'connected to') {
        Start-Sleep -Milliseconds 300
        if ($r.Text -match 'authenticat|unauthorized' -or (Test-KeyRejected $from $Endpoint)) { Fail 'This PC is not paired.' 'pair' }
        return $r.Text
    }
    for ($i = 0; $i -lt 6; $i++) {
        $state = (Get-Transports | Where-Object { $_.Id -eq $Endpoint }).State
        if ($state -eq 'unauthorized') { $null = Invoke-Adb @('disconnect', $Endpoint); Fail 'This PC is not paired.' 'pair' }
        if ($state -eq 'device') {
            $serial = Get-Prop $Endpoint 'ro.serialno'
            if ($serial -and (-not $Phone.serial -or $serial -eq $Phone.serial)) { return $null }
            if ($serial) {
                $null = Invoke-Adb @('disconnect', $Endpoint)
                Fail "A different device answered at $Endpoint (serial $serial), so it was disconnected.`n`nTo change phones, run Setup."
            }
        }
        Start-Sleep -Milliseconds 700
    }
    $null = Invoke-Adb @('disconnect', $Endpoint)
    return 'The phone accepted the connection but never became ready.'
}

# Turn off the chosen phone's unencrypted port if something enabled it. Other devices are left alone.
function Close-LegacyPort {
    foreach ($t in Get-Transports | Where-Object { $_.Id -match ':5555$' -and $_.State -eq 'device' }) {
        if ($Phone.serial -and (Get-Prop $t.Id 'ro.serialno') -eq $Phone.serial) {
            $null = Invoke-Adb @('-s', $t.Id, 'usb'); Start-Sleep 3
            $null = Invoke-Adb @('disconnect', $t.Id)
        }
    }
}

# Returns the adb id to give to scrcpy, connecting first if needed.
function Connect-Phone {
    Start-AdbServer
    Close-LegacyPort

    $all = @(Get-Transports)
    $usb = $all | Where-Object { $Phone.serial -and $_.Id -eq $Phone.serial }
    switch ($usb.State) {
        'device' { return $usb.Id }
        'unauthorized' { Fail "$($Phone.name) is plugged in but hasn't allowed this PC.`n`nUnlock it, tap Allow, then Retry." }
        'offline' { Fail "The USB connection is stuck.`n`nUnplug the cable, plug it back in, then Retry." }
    }
    foreach ($t in $all | Where-Object { Test-OwnTransport $_.Id }) {
        if ($t.State -eq 'device') {
            $serial = Get-Prop $t.Id 'ro.serialno'
            if ($serial -and (-not $Phone.serial -or $serial -eq $Phone.serial)) { return $t.Id }
        }
        $null = Invoke-Adb @('disconnect', $t.Id)   # dead or stale
    }

    $seen = $null; $why = ''
    for ($try = 0; $try -lt 3; $try++) {            # look again each time: the port changes
        if ($try) { Start-Sleep 2 }
        $s = Find-Service 'connect'
        if (-not $s) { continue }
        $seen = $s
        $why = Connect-Endpoint "$($s.Ip):$($s.Port)"
        if (-not $why) {
            $Phone.service = $s.Name -replace '\s\(\d+\)$', ''; $Phone.ip = $s.Ip; $Phone.port = $s.Port
            return "$($s.Ip):$($s.Port)"
        }
    }
    if (-not $seen -and $Phone.port) {              # discovery may be blocked: try the last known address
        $why = Connect-Endpoint "$($Phone.ip):$($Phone.port)"
        if (-not $why) { return "$($Phone.ip):$($Phone.port)" }
    }
    Log "connect failed: seen=$($seen.Ip):$($seen.Port) saved=$($Phone.ip):$($Phone.port) adb=$why"

    if ($seen -and (Test-Port $seen.Ip $seen.Port)) {
        Fail ("$($Phone.name) was found and its port is open, but the connection failed.`n`nadb said: $why`n`nUnlock the phone, then Retry. " +
            "If it repeats, remove this PC under Wireless debugging > Paired devices, then Retry to pair again.")
    }
    if ($seen) {
        Fail ("$($Phone.name) is announcing Wireless debugging, but its port can't be reached.`n`n" +
            "Turn Wireless debugging off and on, then Retry. A VPN, firewall or router may also be blocking it.")
    }
    Fail ("Can't find $($Phone.name).`n`nOn the phone, check that:`n- Wi-Fi is on, on the same network as this PC`n" +
        "- Developer options > Wireless debugging is on`n- the phone is unlocked`n`n" +
        "Guest and public Wi-Fi often block this. If it still isn't found, run Setup and enter the IP address & port from the Wireless debugging screen.")
}

function Invoke-Pairing {
    if ((Ask ("This PC isn't paired with $($Phone.name).`n`nOn the phone: Developer options > Wireless debugging > " +
        "Pair device with pairing code.`nKeep that screen open, then click OK.") 1 48) -ne 1) { return $false }
    while ($true) {
        $s = $null
        for ($i = 0; $i -lt 5 -and -not $s; $i++) { $s = Find-Service 'pairing'; if (-not $s) { Start-Sleep 2 } }
        if ($s) { $endpoint = "$($s.Ip):$($s.Port)" }
        else {
            $endpoint = Read-Text "The pairing screen wasn't detected.`n`nType the IP address & port shown with the pairing code:" "$($Phone.ip):"
            if (-not $endpoint) { return $false }
            if (-not (Read-Endpoint $endpoint).Port) { Fail 'The pairing address needs a port, like 192.168.1.20:37000.' }
        }
        $code = Read-Text "Type the 6-digit code shown on the phone ($endpoint):"
        if (-not $code) { return $false }
        $why = 'The code must be 6 digits.'
        if ($code -match '^\d{6}$') {
            $r = Invoke-Adb @('pair', $endpoint, $code) 20000
            if ($r.Text -match 'Successfully paired') { Start-Sleep 2; return $true }
            $why = $r.Text
        }
        if ((Ask "Pairing failed:`n$why`n`nOpen a new pairing code on the phone, then Retry." 5 16) -ne 4) { return $false }
    }
}

# ---------- first-time setup ----------
function New-Shortcuts {
    New-Item -ItemType Directory -Force $ShortcutDir | Out-Null
    foreach ($b in @(@('Scrcpy', 'screen', "$Scrcpy,0"), @('Audcpy', 'audio', "$env:SystemRoot\System32\SHELL32.dll,168"))) {
        $l = $Shell.CreateShortcut((Join-Path $ShortcutDir "$($b[0]).lnk"))
        $l.TargetPath = "$env:SystemRoot\System32\wscript.exe"
        $l.Arguments = "`"$(Join-Path $Here 'launch.vbs')`" $($b[1])"
        $l.WorkingDirectory = $Here; $l.IconLocation = $b[2]
        $l.Save()
    }
}

function Invoke-Setup {
    if (-not $script:Address) {
        $script:Address = Read-Text ("Which phone? Type its IP address.`n`nOn the phone, turn on Developer options > Wireless debugging. " +
            "Use the address under 'IP address & Port'. Adding the port helps on networks that block discovery.")
        if (-not $script:Address) { exit 0 }
    }
    $typed = $script:Address; $script:Address = ''      # Retry asks again
    $e = Read-Endpoint $typed
    $script:Phone = [pscustomobject]@{ name = "the phone at $($e.Ip)"; serial = ''; service = ''; ip = $e.Ip; port = $e.Port; scrcpy = $Scrcpy }
    while ($true) {
        try { $id = Connect-Phone; break }
        catch {
            if ($_.Exception.Data['action'] -ne 'pair') { throw }
            if (-not (Invoke-Pairing)) { exit 1 }
        }
    }
    $serial = Get-Prop $id 'ro.serialno'
    if (-not $serial) { Fail 'The phone connected but did not report a serial number.' }
    $model = Get-Prop $id 'ro.product.model'
    if ((Ask "Use this phone?`n`n$model`nSerial: $serial`nAddress: $($Phone.ip)" 1 64) -ne 1) { exit 0 }
    $Phone.serial = $serial
    $Phone.name = if ($model) { $model } else { 'Phone' }
    Save-Phone
    New-Shortcuts
}

# ---------- scrcpy ----------
function Get-Reason([string]$Log, [string]$Id) {
    $text = (Get-Content "$Log.out", "$Log.err" -ErrorAction SilentlyContinue) -join "`n"
    $hint = if ($text -match 'Could not open audio device') { 'This PC has no working audio output. Check your speakers or headphones.' }
        elseif ($text -match 'Device disconnected|Could not find any ADB device|not found|Server connection failed') {
            if ($Id -eq $Phone.serial) { 'The USB connection dropped. Check the cable.' }
            else { 'The Wi-Fi connection dropped. Check that the phone is in range and Wireless debugging is on.' }
        } else { 'scrcpy stopped unexpectedly.' }
    $detail = ($text -split "`n" | Where-Object { $_ -match 'ERROR|WARN' } | Select-Object -Last 3) -join "`n"
    "$hint`n`n$detail".Trim()
}

# The exact scrcpy process this tool started, so other scrcpy windows are never touched.
function Get-Session([string]$Kind) {
    try {
        $s = Get-Content (Join-Path $StateDir "session-$Kind.json") -Raw | ConvertFrom-Json
        $p = Get-Process -Id $s.id -ErrorAction Stop
        if ($p.ProcessName -eq 'scrcpy' -and "$($p.StartTime.Ticks)" -eq $s.start) { return $p }
    } catch {}
    return $null
}

function Start-Scrcpy([string]$Kind, [string]$Id) {
    $log = Join-Path $StateDir "scrcpy-$Kind"
    $argv = if ($Kind -eq 'audio') { @('--serial', $Id, '--no-video', '--no-control') }
            else { @('--serial', $Id, '--window-title', $Phone.name) + $Extra }
    $argv = $argv | Where-Object { $_ } | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
    $p = Start-Process $Scrcpy -ArgumentList $argv -WorkingDirectory (Split-Path $Scrcpy) -NoNewWindow -PassThru `
        -RedirectStandardOutput "$log.out" -RedirectStandardError "$log.err"
    $null = $p.Handle      # keeps ExitCode readable
    @{ id = $p.Id; start = "$($p.StartTime.Ticks)" } | ConvertTo-Json | Set-Content (Join-Path $StateDir "session-$Kind.json")

    $deadline = (Get-Date).AddSeconds(25); $since = $null
    while ((Get-Date) -lt $deadline) {
        if ($p.HasExited) {
            if ($p.ExitCode -eq 0) { return $p }
            Fail "$($Phone.name): $Kind didn't start.`n`n$(Get-Reason $log $Id)"
        }
        if ($Kind -eq 'screen') {
            if ([long](Get-Process -Id $p.Id -ErrorAction SilentlyContinue).MainWindowHandle) { return $p }
        } elseif ((Get-Content "$log.out", "$log.err" -ErrorAction SilentlyContinue) -match 'INFO: Device') {
            if (-not $since) { $since = Get-Date }
            elseif (((Get-Date) - $since).TotalSeconds -ge 3) {
                $null = Ask "Audio from $($Phone.name) is on.`nClick Audcpy again to stop it." 0 64 2
                return $p
            }
        }
        Start-Sleep -Milliseconds 400
    }
    $p.Kill()
    Fail "$($Phone.name): $Kind didn't start in time. Unlock the phone, then Retry.`n`n$(Get-Reason $log $Id)"
}

if ($MyInvocation.InvocationName -eq '.') { return }   # loaded by test.ps1

# ---------- main ----------
$mutex = New-Object System.Threading.Mutex($false, 'Local\ScrcpyTaskbar')
$held = try { $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $true }
if (-not $held) { $null = $Shell.AppActivate($Title); exit 0 }   # show the dialog that is already open

while ($true) {
    try {
        if ($Mode -ne 'setup') {
            $running = Get-Session $Mode
            if ($running -and $Mode -eq 'screen') { $null = $Shell.AppActivate($running.Id); exit 0 }
            if ($running) {
                Stop-Process -Id $running.Id -Force
                $null = Ask 'Phone audio stopped.' 0 64 2
                exit 0
            }
        }
        $Phone = Read-Phone
        $Scrcpy = Find-Scrcpy
        $Adb = Find-Adb $Scrcpy
        $env:ADB = $Adb    # scrcpy must use the same adb

        if ($Mode -eq 'setup' -or -not $Phone.serial) {
            Invoke-Setup
            if ($Mode -eq 'setup') {
                $null = Ask "$($Phone.name) is ready.`n`nThe folder with Scrcpy and Audcpy opens next. Pin both to the taskbar." 0 64
                if (-not $env:SCRCPY_TASKBAR_ANSWER) { Invoke-Item $ShortcutDir }
                exit 0
            }
        }
        $id = Connect-Phone
        $Phone.scrcpy = $Scrcpy
        Save-Phone
        $p = Start-Scrcpy $Mode $id
        $mutex.ReleaseMutex(); $held = $false      # let the other button work
        $p.WaitForExit()
        if ($p.ExitCode -in 0, -1) { exit 0 }      # closed, or stopped from the button
        Fail "$($Phone.name): $Mode stopped.`n`n$(Get-Reason (Join-Path $StateDir "scrcpy-$Mode") $id)"
    } catch {
        $ex = $_.Exception
        Log "$($ex.Message) (line $($_.InvocationInfo.ScriptLineNumber))"
        $action = $ex.Data['action']
        if ($action -eq 'pair') {
            $paired = $null
            try { $paired = Invoke-Pairing } catch { $ex = $_.Exception; $action = $ex.Data['action']; Log "pairing: $($ex.Message)" }
            if ($paired) { continue }
            if ($paired -eq $false) { exit 1 }
        }
        if ($action -eq 'stop') { $null = Ask $ex.Message 0 16; exit 1 }
        $msg = if ($action) { $ex.Message } else { "Unexpected problem:`n$($ex.Message)`n`nDetails: $StateDir\launcher.log" }
        if ((Ask $msg 5 48) -ne 4) { exit 1 }
        if (-not $held) { $held = $mutex.WaitOne(0); if (-not $held) { exit 0 } }
    }
}
