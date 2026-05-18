\# Renovador Automático de Certificados ARCA (AFIP)

Una herramienta de automatización ligera y con interfaz gráfica nativa diseñada para simplificar el proceso de generación y renovación de certificados digitales para facturación electrónica en ARCA (ex AFIP).

Ideal para comercios y profesionales independientes que necesitan actualizar sus credenciales criptográficas sin interactuar con consolas de comandos ni configuraciones complejas.

\## 🚀 Características Principales

\* \*\*Interfaz Gráfica Nativa:\*\* Utiliza formularios de Windows (.NET) para guiar al usuario paso a paso sin mostrar pantallas negras de consola.

\* \*\*Instalación Desatendida:\*\* Detecta e instala automáticamente OpenSSL en segundo plano utilizando `winget` y procesos asincrónicos.

\* \*\*Persistencia de Datos:\*\* Guarda los datos del comercio (Razón Social, Nombre de Fantasía, CUIT) en formato JSON para agilizar futuras renovaciones.

\* \*\*Criptografía Automatizada:\*\* Genera automáticamente la Clave Privada (.key), la Solicitud de Firma (CSR) y empaqueta el certificado final en formato `.pfx` listo para el sistema de gestión.

\* \*\*Prevención de Errores:\*\* Incluye validaciones cíclicas para asegurar que los archivos correctos sean descargados y ubicados en el directorio adecuado antes de avanzar.

\## 📋 Requisitos del Sistema

\* Windows 10 o Windows 11.

\* Conexión a Internet.

\* Clave Fiscal nivel 3 (para el trámite manual en el portal de ARCA).

\* No requiere instalación previa de software de terceros.

\## ⚙️ Instrucciones de Uso

1\. Descargue el proyecto o clone el repositorio en su computadora.

2\. Haga doble clic sobre el archivo \*\*`Iniciar.vbs`\*\*. (Este lanzador elevará los privilegios de administrador y ejecutará el motor en modo oculto).

3\. Siga las instrucciones en las ventanas gráficas emergentes:

&#x20; \* Confirme o ingrese los datos de su comercio.

&#x20; \* Espere la instalación y generación de claves.

&#x20; \* El sistema abrirá automáticamente el portal de ARCA. Inicie sesión y siga los pasos indicados en pantalla para subir el archivo `.csr` y descargar el `.crt`.

&#x20; \* Cree una contraseña segura para la exportación final.

4\. Cargue el archivo Certificado_final.pfx en su sistema de facturación.

\---

\## ⚖️ Licencia y Uso Comercial

Esta herramienta es de uso gratuito y de código abierto bajo la licencia \*\*GNU AGPLv3\*\*, ideal para farmacias y profesionales independientes.

Si usted es una empresa desarrolladora de software y desea integrar este motor de generación de certificados dentro de su plataforma o sistema de facturación privativo sin estar sujeto a las condiciones de apertura de código de la licencia AGPL, por favor contácteme a \*\*delsarto.bruno@gmail.com** para adquirir una Licencia Comercial.
