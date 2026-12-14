' Hidden runner for the daily scheduled task.
' It finds the entry batch file by itself (the one that calls scripts\win\run.mjs),
' so it keeps working regardless of how the launcher is named.
' First argument: random delay in minutes (0 = no delay).
' Output is appended to logs\scheduler.log.
Option Explicit

Dim fso, sh, root, logDir, logFile, batPath, cmd, delayMin, rc

Set fso = CreateObject("Scripting.FileSystemObject")
root = fso.GetParentFolderName(WScript.ScriptFullName)

logDir = fso.BuildPath(root, "logs")
If Not fso.FolderExists(logDir) Then fso.CreateFolder logDir
logFile = fso.BuildPath(logDir, "scheduler.log")

batPath = FindLauncher(root)
If batPath = "" Then
    Append logFile, "ERROR: launcher batch not found in " & root
    WScript.Quit 2
End If

delayMin = 0
If WScript.Arguments.Count > 0 Then
    If IsNumeric(WScript.Arguments(0)) Then delayMin = CLng(WScript.Arguments(0))
End If

If delayMin > 0 Then
    Randomize
    WScript.Sleep 60000 * Int(Rnd() * (delayMin + 1))
End If

Append logFile, "==== " & Now & " start ===="

Set sh = CreateObject("WScript.Shell")
sh.CurrentDirectory = root
cmd = "cmd /c """"" & batPath & """ --unattended >> """ & logFile & """ 2>&1"""
rc = sh.Run(cmd, 0, True)

Append logFile, "==== " & Now & " end, exit code " & rc & " ===="

WScript.Quit rc

Function FindLauncher(folderPath)
    Dim f, txt
    FindLauncher = ""
    For Each f In fso.GetFolder(folderPath).Files
        If LCase(fso.GetExtensionName(f.Name)) = "bat" Then
            txt = fso.OpenTextFile(f.Path, 1).ReadAll
            If InStr(txt, "run.mjs") > 0 Then
                FindLauncher = f.Path
                Exit Function
            End If
        End If
    Next
End Function

Sub Append(path, text)
    Dim f
    Set f = fso.OpenTextFile(path, 8, True)
    f.WriteLine text
    f.Close
End Sub
