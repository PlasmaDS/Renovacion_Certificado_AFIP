' Copyright (C) 2026 Bruno Del Sarto
' Este programa es software libre: puede redistribuirlo y/o modificarlo bajo los terminos 
' de la Licencia Publica General Affero de GNU (AGPLv3).

Set objShell = CreateObject("Shell.Application")
' Obtiene la ruta de la carpeta donde están estos archivos
Set fso = CreateObject("Scripting.FileSystemObject")
scriptPath = fso.GetParentFolderName(WScript.ScriptFullName)

' Ejecuta PowerShell invocando el comando 'runas' para pedir permisos de administrador
' El '0' al final mantiene la ventana de PowerShell totalmente oculta
objShell.ShellExecute "powershell.exe", "-ExecutionPolicy Bypass -WindowStyle Hidden -File """ & scriptPath & "\Renovacion_Certificado_ARCA.ps1""", "", "runas", 0