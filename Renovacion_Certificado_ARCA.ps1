# Copyright (C) 2026 Bruno Del Sarto
# Este programa es software libre: puede redistribuirlo y/o modificarlo bajo los terminos 
# de la Licencia Publica General Affero de GNU (AGPLv3).

# Cargamos las librerias graficas de Windows y dibujo
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName Microsoft.VisualBasic

# Activamos los estilos visuales modernos de Windows
[System.Windows.Forms.Application]::EnableVisualStyles()

# Validacion de compatibilidad del Sistema Operativo
$osMajorVersion = [System.Environment]::OSVersion.Version.Major

if ($osMajorVersion -lt 10) {
    $msgErrorOS = "ERROR DE COMPATIBILIDAD:`n`n" +
                  "Este programa utiliza herramientas modernas de Microsoft (como Winget) que no estan disponibles en su sistema actual.`n`n" +
                  "Por favor, ejecute este asistente en una computadora que tenga Windows 10 o Windows 11."
                  
    [System.Windows.Forms.MessageBox]::Show($msgErrorOS, "Sistema Operativo No Soportado", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
    exit # Aborta la ejecucion inmediatamente
}

# Inyectamos llamadas al sistema (user32.dll) para control absoluto de ventanas
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win32API {
    [DllImport("user32.dll")]
    public static extern IntPtr FindWindow(string lpClassName, string lpWindowName);

    [DllImport("user32.dll")]
    public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);

    [DllImport("user32.dll")]
    public static extern bool SetForegroundWindow(IntPtr hWnd);
}
"@

$directorio = "C:\Certificados"
$archivoConfig = "$directorio\config.json"


# Paso 1: Preparar entorno
if (-not (Test-Path $directorio)) { New-Item -ItemType Directory -Path $directorio | Out-Null }
Set-Location $directorio

# Limpieza segura de temporales (Destruccion de materia prima)
if (Test-Path "Clave_Privada.key") { Remove-Item "Clave_Privada.key" -Force }
if (Test-Path "Solicitud_Para_Subir.csr") { Remove-Item "Solicitud_Para_Subir.csr" -Force }
if (Test-Path "Certificado_Publico.crt") { Remove-Item "Certificado_Publico.crt" -Force }

# Estrategia de Rollback y Limpieza Inteligente
if (Test-Path "Certificado_final.pfx") {
    $fechaArchivo = (Get-Item "Certificado_final.pfx").LastWriteTime
    $limiteHoras = (Get-Date).AddHours(-24)
    $limiteAnios = (Get-Date).AddYears(-2)

    if ($fechaArchivo -gt $limiteHoras) {
        # ZONA 1 (< 24 horas): Doble ejecucion accidental
        $msgAlerta = "ATENCION: Se detecto un 'Certificado_final.pfx' que fue generado recientemente (hoy).`n`n" +
                     "Si todavia NO lo cargo en su sistema de facturacion, por favor cierre este asistente, abra su sistema de gestion y cargue el certificado que ya tiene listo en C:\Certificados.`n`n" +
                     "¿Esta absolutamente seguro de que desea borrar el certificado de hoy y generar uno NUEVO desde cero?"
                     
        $respAlerta = [System.Windows.Forms.MessageBox]::Show($msgAlerta, "Certificado Reciente Detectado", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Warning)
        
        if ($respAlerta -eq 'No') { exit }
        
        # Si fuerza el 'Yes', lo borramos para hacer lugar al nuevo
        Remove-Item "Certificado_final.pfx" -Force
        
    } elseif ($fechaArchivo -lt $limiteAnios) {
        # ZONA 3 (> 2 años): Certificado totalmente vencido e inutil
        Remove-Item "Certificado_final.pfx" -Force
        if (Test-Path "Certificado_final_OLD.pfx") { Remove-Item "Certificado_final_OLD.pfx" -Force }
        
    } else {
        # ZONA 2 (Entre 24h y 2 años): Renovacion anticipada, hacemos backup por seguridad
        if (Test-Path "Certificado_final_OLD.pfx") { Remove-Item "Certificado_final_OLD.pfx" -Force }
        Rename-Item -Path "Certificado_final.pfx" -NewName "Certificado_final_OLD.pfx" -Force
    }
}


# Paso 2: Persistencia de Datos y Validacion
$usarGuardados = $false

if (Test-Path $archivoConfig) {
    $datos = Get-Content $archivoConfig -Raw | ConvertFrom-Json
    
    # Formateamos el CUIT guardado solo para visualizacion (XX-XXXXXXXX-X)
    $cuitMostrado = $datos.CUIT
    if ($cuitMostrado.Length -eq 11) {
        $cuitMostrado = "{0}-{1}-{2}" -f $cuitMostrado.Substring(0,2), $cuitMostrado.Substring(2,8), $cuitMostrado.Substring(10,1)
    }

    $mensaje = "Hemos encontrado datos de una configuracion anterior:`n`n" +
               "Razon Social: $($datos.RazonSocial)`n" +
               "Denominacion: $($datos.NombreEstablecimiento)`n" +
               "CUIT: $cuitMostrado`n`n" +
               "Desea utilizar estos mismos datos?"
    
    $respuesta = [System.Windows.Forms.MessageBox]::Show($mensaje, "Datos de la Farmacia", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question)
    
    if ($respuesta -eq 'Yes') { $usarGuardados = $true }
}

if (-not $usarGuardados) {
    $datosConfirmados = $false
    $datos = @{}
    
    do {
        # Si el usuario se equivoca, recargamos el InputBox con lo que ya habia escrito para que no empiece de cero
        $datos.RazonSocial = [Microsoft.VisualBasic.Interaction]::InputBox("Ingrese la Razon Social (nombre y apellido):", "Paso 1 de 3", $datos.RazonSocial)
        $datos.NombreEstablecimiento = [Microsoft.VisualBasic.Interaction]::InputBox("Ingrese la Denominacion del Establecimiento (ej. Farmacia_El_Condor):", "Paso 2 de 3", $datos.NombreEstablecimiento)
        
        if ($datos.NombreEstablecimiento) {
            $datos.NombreEstablecimiento = $datos.NombreEstablecimiento.Replace(" ", "_")
        }

        $inputCuit = [Microsoft.VisualBasic.Interaction]::InputBox("Ingrese el CUIT (solo numeros):", "Paso 3 de 3", $datos.CUIT)
        
        # VALIDACION: Si el usuario escribio guiones por error, los filtramos dejando solo los digitos
        if ($inputCuit) {
            $inputCuit = $inputCuit -replace '\D', '' 
        }

        # Verificamos que no haya dejado campos vacios
        if ([string]::IsNullOrWhiteSpace($datos.RazonSocial) -or [string]::IsNullOrWhiteSpace($datos.NombreEstablecimiento) -or [string]::IsNullOrWhiteSpace($inputCuit)) {
            [System.Windows.Forms.MessageBox]::Show("Todos los campos son obligatorios. Por favor, complete la informacion.", "Error de Validacion", 0, 16) | Out-Null
            continue # Reinicia el bucle
        }

        # Verificamos la longitud obligatoria del CUIT Argentino
        if ($inputCuit.Length -ne 11) {
            [System.Windows.Forms.MessageBox]::Show("El CUIT ingresado tiene $($inputCuit.Length) digitos. Debe tener exactamente 11 digitos numericos.", "CUIT Invalido", 0, 16) | Out-Null
            continue # Reinicia el bucle
        }

        # Si paso las validaciones, lo guardamos crudo para AFIP y formateado para confirmacion visual
        $datos.CUIT = $inputCuit
        $cuitFormateado = "{0}-{1}-{2}" -f $inputCuit.Substring(0,2), $inputCuit.Substring(2,8), $inputCuit.Substring(10,1)

        $msgConfirmacion = "Por favor, verifique que los datos sean correctos antes de generar las claves:`n`n" +
                           "Razon Social: $($datos.RazonSocial)`n" +
                           "Denominacion: $($datos.NombreEstablecimiento)`n" +
                           "CUIT: $cuitFormateado`n`n" +
                           "Son correctos estos datos?"
                           
        $respConfirmacion = [System.Windows.Forms.MessageBox]::Show($msgConfirmacion, "Confirmar Datos", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question)
        
        if ($respConfirmacion -eq 'Yes') {
            $datosConfirmados = $true
        }
    } while (-not $datosConfirmados)
    
    $datos | ConvertTo-Json | Set-Content $archivoConfig
}


# Paso 3: Interfaz de Progreso Asincronica para la Instalacion
$formInstalando = New-Object System.Windows.Forms.Form
$formInstalando.Text = "Preparando Entorno"
$formInstalando.Size = New-Object System.Drawing.Size(400, 140)
$formInstalando.StartPosition = "CenterScreen"
$formInstalando.FormBorderStyle = "FixedDialog"
$formInstalando.MaximizeBox = $false
$formInstalando.MinimizeBox = $false

$labelInstalando = New-Object System.Windows.Forms.Label
$labelInstalando.Text = "Instalando OpenSSL LTS en segundo plano...`nPor favor espere, esto puede demorar unos minutos."
$labelInstalando.Location = New-Object System.Drawing.Point(20, 20)
$labelInstalando.Size = New-Object System.Drawing.Size(350, 40)

$progressBar = New-Object System.Windows.Forms.ProgressBar
$progressBar.Style = "Marquee"
$progressBar.MarqueeAnimationSpeed = 30
$progressBar.Location = New-Object System.Drawing.Point(20, 65)
$progressBar.Size = New-Object System.Drawing.Size(340, 23)

$formInstalando.Controls.Add($labelInstalando)
$formInstalando.Controls.Add($progressBar)

# Mostramos la ventana de progreso
$formInstalando.Show()

# EJECUCION ASINCRONICA: Abrimos un subproceso para winget para no congelar la ventana
$scriptWinget = { winget install ShiningLight.OpenSSL.LTS.Light --accept-source-agreements --accept-package-agreements --silent }
$powershellAsync = [powershell]::Create().AddScript($scriptWinget)
$handleAsync = $powershellAsync.BeginInvoke()

# Bucle de escucha de eventos: mantiene la ventana viva y animada mientras winget trabaja
while (-not $handleAsync.IsCompleted) {
    [System.Windows.Forms.Application]::DoEvents()
    Start-Sleep -Milliseconds 100
}
$powershellAsync.EndInvoke($handleAsync)
$powershellAsync.Dispose()
$formInstalando.Close() # Cerramos la ventana de carga al finalizar


# Paso 4: Generacion de claves locales
$openssl = "openssl"
if (Test-Path "C:\Program Files\OpenSSL-Win64\bin\openssl.exe") { $openssl = "C:\Program Files\OpenSSL-Win64\bin\openssl.exe" }

& $openssl genrsa -out Clave_Privada.key 2048
& $openssl req -new -key Clave_Privada.key -subj "/C=AR/O=$($datos.RazonSocial)/CN=$($datos.NombreEstablecimiento)/serialNumber=CUIT $($datos.CUIT)" -out Solicitud_Para_Subir.csr


# Paso 5: Tramite Manual en AFIP - PARTE 1 (Navegacion)
Start-Process "https://auth.afip.gob.ar/contribuyente_/login.xhtml"

# Limpiamos el temporal si quedo de una ejecucion anterior
if (Test-Path "$directorio\Certificado_Publico.crt") { Remove-Item "$directorio\Certificado_Publico.crt" }

Start-Sleep -Milliseconds 1500

$msgNavegacion = "TRAMITE EN AFIP (Parte 1 de 2):`n`n" +
                 "1. Se acaba de abrir la pagina web de AFIP, inicie sesion con su CUIT y Clave Fiscal.`n" +
                 "2. En el buscador de AFIP (situado en el centro de la pantalla), escriba 'Administracion de Certificados Digitales' y entre al modulo.`n" +
                 "3. Haga click en 'Ver' en el centro de la nueva pagina justo debajo de 'Ver Detalle'.`n" +
                 "4. Haga clic en 'Agregar certificado'.`n`n" +
                 "Haga clic en ACEPTAR aqui *solamente* cuando este viendo la pagina con el boton 'Seleccionar archivo'."

$respNavegacion = [System.Windows.Forms.MessageBox]::Show($msgNavegacion, "Paso 1: Navegacion", [System.Windows.Forms.MessageBoxButtons]::OKCancel, [System.Windows.Forms.MessageBoxIcon]::Information)
if ($respNavegacion -eq "Cancel") { exit }


# Paso 5: Tramite Manual en AFIP - PARTE 2 (Arrastrar y Descargar)
# 1. Nace minimizada intencionalmente para evitar que parpadee maximizada
Start-Process explorer.exe -ArgumentList $directorio -WindowStyle Minimized

# Le damos 1 segundo a Windows para crearla en la barra de tareas
Start-Sleep -Milliseconds 1000

# SYSTEM CALL: Buscamos la ventana en memoria por su clase y titulo
$hwnd = [Win32API]::FindWindow("CabinetWClass", "Certificados")

if ($hwnd -ne [IntPtr]::Zero) {
    # Comando 9 = SW_RESTORE. Como nacio minimizada, esto la "restaura" a ventana flotante
    [Win32API]::ShowWindow($hwnd, 9) 
    
    # Le damos el foco absoluto para que quede por encima del navegador
    [Win32API]::SetForegroundWindow($hwnd)
}

Start-Sleep -Milliseconds 500

$msgUpload = "TRAMITE EN AFIP (Parte 2 de 2):`n`n" +
             "Se acaba de abrir la carpeta con sus claves locales.`n`n" +
             "1. Haga clic izquierdo en el archivo 'Solicitud_Para_Subir.csr' (en la carpeta) y, manteniendolo apretado, arrastrelo hacia la pagina de AFIP y sueltelo sobre el boton 'Seleccionar archivo'.`n" +
             "2. Haga clic en 'Agregar certificado' en la pagina.`n" +
             "3. Finalmente, haga clic en 'Descargar' sobre el certificado que dice 'VALIDO'.`n`n" +
             "Haga clic en ACEPTAR *unicamente* cuando el archivo se haya terminado de descargar."

$rutaDescargas = "$env:USERPROFILE\Downloads"
if (-not (Test-Path $rutaDescargas)) { $rutaDescargas = "$env:USERPROFILE\Descargas" }

# Ciclo de validacion y captura automatica del certificado
do {
    $uiRespuesta = [System.Windows.Forms.MessageBox]::Show($msgUpload, "Paso 2: Cargar y Descargar", [System.Windows.Forms.MessageBoxButtons]::OKCancel, [System.Windows.Forms.MessageBoxIcon]::Information)
    
    if ($uiRespuesta -eq "Cancel") { exit }
    
    # BUSQUEDA: Captura el .crt mas reciente de Descargas
    $certificadoDescargado = Get-ChildItem -Path "$rutaDescargas\*.crt" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    
    if ($certificadoDescargado) {
        Move-Item -Path $certificadoDescargado.FullName -Destination "$directorio\Certificado_Publico.crt" -Force
        $archivoNuevo = $true
    } else {
        # FALLBACK: Si lo guardo a mano en C:\Certificados
        $archivoNuevoLocal = Get-ChildItem -Path "$directorio\*.crt" -ErrorAction SilentlyContinue
        
        if ($archivoNuevoLocal) {
            Rename-Item -Path $archivoNuevoLocal.FullName -NewName "Certificado_Publico.crt" -Force
            $archivoNuevo = $true
        } else {
            [System.Windows.Forms.MessageBox]::Show("El sistema automatizado no logro detectar el archivo en la carpeta de Descargas.`n`Por favor, descarguelo nuevamente y vuelva a intentar.", "Error - Archivo no encontrado", 0, 16) | Out-Null
        }
    }
} while (-not $archivoNuevo)


# Paso 6: Contrasena y Empaquetado
$clavesCoinciden = $false

do {
    $clave = [Microsoft.VisualBasic.Interaction]::InputBox("Cree una contrasena para proteger el certificado final:", "Contrasena de Exportacion", "")
    
    if ([string]::IsNullOrWhiteSpace($clave)) {
        [System.Windows.Forms.MessageBox]::Show("La contrasena no puede estar vacia.", "Error", 0, 16) | Out-Null
        continue
    }

    $claveConfirmacion = [Microsoft.VisualBasic.Interaction]::InputBox("Vuelva a ingresar la contrasena para confirmar:", "Confirmar Contrasena", "")
    
    if ($clave -ceq $claveConfirmacion) { 
        $clavesCoinciden = $true
    } else {
        [System.Windows.Forms.MessageBox]::Show("Las contrasenas no coinciden. Por favor, escribalas nuevamente con cuidado.", "Error de Verificacion", 0, 16) | Out-Null
    }
} while (-not $clavesCoinciden)


# EMPAQUETADO CON AUDITORIA DE ERRORES:
# Agregamos comillas a la clave y redireccionamos la salida de error (2>&1)
$opensslError = ""
try {
    $resultado = & $openssl pkcs12 -export -inkey Clave_Privada.key -in Certificado_Publico.crt -out Certificado_final.pfx -passout "pass:$clave" 2>&1
    if (-not $?) { $opensslError = $resultado -join "`n" }
} catch {
    $opensslError = $_.Exception.Message
}

# Validamos la integridad: Si hubo un error o el archivo no existe, abortamos
if ($opensslError -or -not (Test-Path "Certificado_final.pfx")) {
    $msgFallo = "OpenSSL ha abortado la operacion criptografica.`n`n" +
                "Detalle tecnico:`n$opensslError`n`n" +
                "Causa mas probable: La firma del certificado que descargo no coincide con la clave generada.`n`n" +
                "Por seguridad, el proceso se ha detenido y los archivos NO se han borrado para que pueda revisarlos."
    [System.Windows.Forms.MessageBox]::Show($msgFallo, "Error Criptografico de OpenSSL", 0, 16) | Out-Null
    exit # Rompe el script de inmediato
}


# LIMPIEZA CRITICA DE SEGURIDAD
# (Solo llegara a esta linea si OpenSSL creo el PFX con exito)
if (Test-Path "Clave_Privada.key") { Remove-Item "Clave_Privada.key" -Force }
if (Test-Path "Solicitud_Para_Subir.csr") { Remove-Item "Solicitud_Para_Subir.csr" -Force }
if (Test-Path "Certificado_Publico.crt") { Remove-Item "Certificado_Publico.crt" -Force }


# Paso 7: Instrucciones Finales
$instruccionesFinales = "PROCESO COMPLETADO CON EXITO!`n`n" +
                        "Su nuevo certificado seguro ya esta guardado en la carpeta de Windows.`n`n" +
                        "Para finalizar en su sistema de gestion:`n" +
                        "1. En la barra superior vaya a AFIP > Configuracion.`n" +
                        "2. Clic en Actualizar certificado.`n" +
                        "3. Seleccione el archivo 'Certificado_final.pfx' ubicado en C:\Certificados.`n" +
                        "4. Ingrese la contrasena y haga clic en Guardar.`n`n" +
                        "Ya puede presionar ACEPTAR para cerrar este asistente."

[System.Windows.Forms.MessageBox]::Show($instruccionesFinales, "Finalizado", 0, 64) | Out-Null
