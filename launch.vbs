' Runs scrcpy-taskbar.ps1 without a console window. Usage: launch.vbs screen|audio|setup
dir = CreateObject("Scripting.FileSystemObject").GetParentFolderName(WScript.ScriptFullName)
mode = "screen"
If WScript.Arguments.Count > 0 Then mode = WScript.Arguments(0)
cmd = "powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & dir & "\scrcpy-taskbar.ps1"" " & mode
CreateObject("WScript.Shell").Run cmd, 0, False
