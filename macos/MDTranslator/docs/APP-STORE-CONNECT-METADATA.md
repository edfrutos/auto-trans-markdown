# App Store Connect — MDTranslator

Documento de trabajo para cumplimentar la ficha de **MDTranslator** en App Store Connect.

## Identificación de la versión

| Campo | Valor |
| --- | --- |
| Nombre | MDTranslator |
| Plataforma | macOS |
| Bundle ID | `com.edefrutos.md-translator.appstore` |
| Versión | `3.4` |
| Build | `8` |
| Copyright | © 2026 Eugenio de Frutos Sánchez |
| Categoría principal | Productividad |
| Categoría secundaria | Herramientas para desarrolladores |

> **Versión elegida (28/11/2026):** `3.4 (13)`. El primer Archive salió como `3.0 (1)` porque el target «MDTranslator App Store» heredó la versión por defecto, pero su código es el de `main` (v3.3 publicada en GitHub + fases 28–32: WKWebView persistente, Configuración nativa, historial, estimación de coste y tests E2E; 162 tests en verde). Se numera por encima de la 3.3 (7) de descarga directa para no confundir. En App Store Connect, la versión de la ficha debe ser `3.4` (no `1.0` ni `3.0`).
>
> La 3.3 (7) de GitHub está firmada *ad hoc* (sin Developer ID ni notarización) y lleva Sparkle: no sirve como base para la tienda.

## Texto promocional

```text
Traduce Markdown y texto sin perder formato, enlaces ni bloques de código. Incluye glosario, memoria de traducción, revisión y procesamiento por lotes.
```

## Descripción

```text
MDTranslator es una aplicación nativa para macOS diseñada para traducir documentos Markdown y texto conservando su estructura original.

Traduce contenido mediante OpenAI o DeepL, utilizando la clave API proporcionada por el usuario. La aplicación protege los bloques de código, enlaces, imágenes y demás elementos de Markdown para evitar que la traducción altere el formato del documento.

Funciones principales:

• Traducción contextual de Markdown y texto.
• Conservación de encabezados, listas, enlaces, imágenes y bloques de código.
• Selección de tono neutro, formal o informal.
• Traducción a varios idiomas.
• Procesamiento por lotes con progreso en tiempo real.
• Glosario personalizado para mantener terminología consistente.
• Memoria de traducción para reutilizar segmentos anteriores.
• Revisión por segmentos antes de generar el resultado final.
• Estimación previa de caracteres, segmentos y coste aproximado.
• Apertura de archivos .md, .markdown y .txt.
• Exportación y copia del contenido traducido.

Las claves API se almacenan en el Llavero de macOS. El contenido que se traduce se envía al proveedor seleccionado por el usuario. Es necesario disponer de una cuenta y una clave API válida de OpenAI o DeepL. Los posibles costes de esos servicios no están incluidos con la aplicación.
```

## Palabras clave

```text
traductor,markdown,traducción,documentos,glosario,lotes,localización,texto,idiomas,formato
```

## URLs

| Campo | Valor propuesto | Estado |
| --- | --- | --- |
| URL de soporte | `https://efjdev.com/soporte/` | Página pública existente |
| URL de marketing | `https://efjdev.com/mdtranslator/` | Rehecha el 28/11/2026 con el diseño del sitio (la del 27/11 era una copia de Replacer con textos erróneos) |
| URL de política de privacidad | `https://efjdev.com/privacidad/#mdtranslator` | Sección específica de MDTranslator publicada el 27 de noviembre de 2026 |

### Contenido pendiente en efjdev.com

- [x] Ficha `https://efjdev.com/mdtranslator/` (28/11): descripción, funciones, requisitos (macOS 14+, Apple silicon, clave propia de OpenAI o DeepL), privacidad y soporte. Pendiente: capturas cuando existan.
- [x] Portada: tarjeta 10/10, «Diez apps», pestaña Próximamente y preguntas frecuentes. También en el menú «Aplicaciones», el pie y el bloque «Más apps» de las demás fichas.
- [x] Privacidad `#mdtranslator` (28/11): claves en el Llavero, envío del texto al proveedor elegido (OpenAI, DeepL u otro compatible con la API de OpenAI), datos locales, sin Sparkle en la versión de la tienda.
- [x] El formulario de `https://efjdev.com/soporte/` incluye MDTranslator en el desplegable «Aplicación».
- Mantener como contacto público `apps@efjdev.com`, de acuerdo con la política de privacidad existente.

## Capturas de pantalla

Preparar preferentemente cinco capturas:

1. Editor con un documento Markdown y su traducción.
2. Conservación del formato y de los bloques de código.
3. Procesamiento por lotes y progreso.
4. Glosario y memoria de traducción.
5. Configuración del proveedor y del idioma, sin mostrar claves API.

Tamaños de captura admitidos que muestra App Store Connect para Mac: `2880 × 1800`, `2560 × 1600`, `1440 × 900` y `1280 × 800` píxeles.

## Información para App Review

### Notas para revisión

```text
MDTranslator traduce documentos Markdown y texto utilizando la clave API de OpenAI o DeepL proporcionada por el usuario. La clave se almacena en el Llavero de macOS.

Para probar la funcionalidad principal debe abrirse Configuración, seleccionar el proveedor e introducir la credencial temporal suministrada en estas notas. Después puede pegarse texto Markdown en el editor y pulsar Traducir.

La aplicación ejecuta localmente un backend Python incluido dentro de su bundle y utiliza un servidor exclusivamente local en loopback. No descarga ni ejecuta código adicional.

La variante enviada a Mac App Store no contiene Sparkle ni mecanismos externos de actualización.
```

### Datos de acceso para Apple

- No se requiere una cuenta propia de MDTranslator.
- Pendiente: crear una clave API temporal y limitada para que App Review pueda probar la traducción.
- No incluir la clave API en este documento ni en el repositorio; introducirla solamente en el campo seguro de App Store Connect.
- Incluir instrucciones de prueba y un texto Markdown de ejemplo en las notas de revisión.

## Privacidad de la app

Antes de contestar el cuestionario hay que verificar el comportamiento exacto de la compilación `3.0 (1)`. Declaraciones conocidas que deben reflejarse en la política:

- Las claves API se guardan en el Llavero de macOS.
- El texto o documento solicitado por el usuario se envía a OpenAI, DeepL o al proveedor configurado para realizar la traducción.
- El glosario y la memoria de traducción se almacenan localmente, si así funciona la versión enviada.
- Debe explicarse cómo eliminar los datos locales.
- El responsable y contacto publicados actualmente son Eugenio de Frutos Sánchez (EDF Developer) y `apps@efjdev.com`.
- Confirmar si existe telemetría, analítica o envío de informes de fallos antes de marcar «Datos no recopilados».

No completar el cuestionario de privacidad por aproximación: primero debe hacerse una auditoría del código y de los servicios de terceros incluidos en el Archive.

## Clasificación por edades

Orientación inicial, pendiente de comprobar contra las preguntas exactas del formulario:

- Sin apuestas, contenido sexual, violencia ni navegación web sin restricciones incorporadas.
- Sin funciones sociales o comunicación entre usuarios.
- El usuario aporta el contenido que desea traducir.
- Declarar el uso de IA generativa cuando el cuestionario lo solicite.
- No está dirigida específicamente a menores.

## Cifrado y cumplimiento de exportación

La app usa conexiones HTTPS y, por tanto, utiliza cifrado estándar. Responder al cuestionario oficial de cumplimiento de exportación según las funciones reales de la compilación. No declarar que la app carece de cifrado ni añadir claves al `Info.plist` sin haber verificado primero la exención aplicable.

## Disponibilidad y China continental

App Store Connect muestra avisos adicionales para distribuir contenido en China continental, incluida una evaluación de seguridad y una declaración de servicios de contenido sintético o generado por IA. Si no se va a preparar ahora esa documentación, excluir inicialmente China continental de la disponibilidad.

## Precio

Decisión pendiente. Una opción coherente es ofrecerla gratis, ya que cada usuario aporta sus propias claves y asume directamente los posibles costes de OpenAI o DeepL.

## Lista de comprobación previa al envío

- [x] La versión de App Store Connect es `3.4`, no `1.0`.
- [x] La compilación asociada es `3.4 (13)` (o superior) y pertenece a `com.edefrutos.md-translator.appstore`.
- [x] El .pkg se ha generado con `scripts/package-appstore.sh` (no con «Distribute App» de Xcode) y se ha probado desde TestFlight.
- [x] La descripción, el texto promocional y las palabras clave están cumplimentados.
- [x] Se ha creado y publicado `https://efjdev.com/mdtranslator/`.
- [x] La política de `https://efjdev.com/privacidad/` incluye una sección específica de MDTranslator.
- [x] Las URLs públicas de soporte, marketing y privacidad funcionan (comprobado el 28/11/2026).
- [ ] Las capturas no contienen claves API ni información privada.
- [ ] Se ha completado la auditoría de privacidad.
- [ ] Se ha respondido el cuestionario de cifrado.
- [x] Se ha completado la clasificación por edades.
- [x] Se ha decidido el precio y la disponibilidad territorial.
- [ ] App Review dispone de instrucciones y una credencial temporal funcional.
- [ ] Se han completado los datos de contacto para revisión.


## Requisitos de Apple para la variante de la tienda (28/11/2026)

Lo que la versión de descarga directa hace y la de la Mac App Store no puede hacer, y cómo queda resuelto en el código (`#if APP_STORE`, condición del target «MDTranslator App Store»):

| Requisito | Problema en la versión directa | Solución en la variante de la tienda |
| --- | --- | --- |
| 2.4.5(vii) actualizaciones solo por la tienda | Sparkle | El target no enlaza Sparkle; menús y badge ocultos (`UpdateManager`, `Commands`, `MenuBarView`, `MDTranslatorApp`). |
| Sandbox: el bundle es de solo lectura | El backend escribía `output/`, `data/` y `glossary.yaml` dentro de `Resources/backend` | `ServerManager` pasa `OUTPUT_DIR`, `DATA_DIR`, `GLOSSARY_PATH` y `TM_DB_PATH` a `~/Library/Application Support/MDTranslator` (dentro del contenedor). |
| Sandbox: iCloud Drive | Escribía en `~/Library/Mobile Documents`, que el sandbox no permite | Sincronización desactivada y oculta en Configuración (`SyncManager`, `SettingsView`). |
| 2.4.5 / Accesibilidad | Atajo global ⌥⇧M con `addGlobalMonitorForEvents` + permiso de Accesibilidad | Sin monitor global ni petición de Accesibilidad; ⌥⇧M funciona con la app en primer plano (`GlobalHotkeyManager`). |
| Python embebido bajo sandbox | Xcode no firma `Resources/python` con los entitlements de hijo | `scripts/package-appstore.sh` firma de dentro a fuera: intérprete con `app-sandbox` + `inherit`, librerías sin entitlements, app con `scripts/appstore/app.entitlements` (sandbox, red cliente y servidor local, archivos elegidos por el usuario). |
| 2.5.1 / 2.5.2 | `_tkinter` y Tcl/Tk enlazan APIs privadas; `itms-services` en urllib | El script quita `_tkinter`/Tcl/Tk y falla si encuentra `itms-services`. |
| Manifiesto de privacidad | No existía | `macos/MDTranslator/PrivacyInfo.xcprivacy` (UserDefaults CA92.1, FileTimestamp C617.1/3B52.1, SystemBootTime 35F9.1; sin datos recopilados ni rastreo). El script lo copia a `Resources`. |

### Cómo generar y subir el build

1. `./scripts/build-python-bundle.sh` (si `python-bundle/` no existe o ha cambiado).
2. Xcode → esquema «MDTranslator App Store» → **Product → Archive**. No uses «Distribute App».
3. Desde la raíz del repo:

```bash
APPSTORE_IDENTITY="Apple Distribution: Eugenio de Frutos Sanchez (V29BTBRY6G)" \
INSTALLER_IDENTITY="3rd Party Mac Developer Installer: Eugenio de Frutos Sanchez (V29BTBRY6G)" \
scripts/package-appstore.sh
open -a Transporter .build-cache/appstore/MDTranslator-3.4-13.pkg
```

4. Probar desde TestFlight (instalada en /Applications, con sandbox real): arranque, traducción, glosario, memoria, lote, abrir/guardar archivos y exportar PDF.
5. Cada nueva subida necesita un número de build mayor (`CURRENT_PROJECT_VERSION` del target).

### Recursos externos de la interfaz web

Resuelto en la PR #1 (`chore/web-sin-cdn`): Tailwind, la fuente Plus Jakarta Sans y marked, DOMPurify y diff-match-patch se sirven desde `static/vendor/` (`scripts/build-web-vendor.sh`). La interfaz ya no contacta con cdn.tailwindcss.com, Google Fonts ni jsDelivr. Tras fusionarla hay que volver a archivar con un build nuevo (10).

### Build 11: archivos estáticos en el sandbox

El build 10 servía `/static` con error 500 dentro del sandbox: `mimetypes` intentaba leer `/etc/apache2/mime.types` y el sandbox lo deniega. Se arregla en la PR #3 (`src/static_mime.py`). **No envíes el build 10 a revisión**: usa el 3.4 (12) o superior.

### Build 12: política de privacidad dentro de la app

App Review (5.1.1) pide que la política de privacidad se pueda abrir también desde la app. El menú **Ayuda** tiene ahora «Política de privacidad de MDTranslator» (https://efjdev.com/privacidad/#mdtranslator) y «Soporte de MDTranslator» (https://efjdev.com/soporte/). En App Store Connect, la URL de la política de privacidad es la misma.

Cifrado de exportación: la app usa TLS de la OpenSSL que trae Python, no el de macOS. En App Store Connect: «Algoritmos de encriptación estándar…»; Francia queda fuera de la disponibilidad, así que no hay documentación que subir.

### Cuestionario de privacidad (App Store Connect → Privacidad de la app)

Criterio de Apple: «recopilar» es transmitir datos fuera del dispositivo de forma que el desarrollador o sus «terceros asociados» (SDK o proveedores cuyo código se ha añadido a la app) puedan acceder a ellos más tiempo del necesario para atender la petición. MDTranslator incluye los SDK de OpenAI y DeepL y envía a esos servicios el texto que el usuario quiere traducir; esos proveedores pueden conservarlo según sus propias políticas. Apple no aborda expresamente el caso de una cuenta y una clave que pone el propio usuario.

Respuesta recomendada (prudente):

- ¿Recopilas datos? **Sí**.
- Tipo: **Contenido del usuario → Otro contenido del usuario** (el texto o documento que se traduce).
- Finalidad: **Funcionalidad de la app**.
- ¿Vinculado a la identidad del usuario? **No** (EDF Developer no tiene cuentas ni recibe nada; el envío va con la clave del propio usuario).
- ¿Seguimiento (tracking)? **No**.
- Ningún otro tipo: no hay analítica, ni identificadores, ni diagnósticos automáticos (el informe de fallos solo abre un issue de GitHub si el usuario lo decide).

Alternativa: «No recopilamos datos», si se interpreta que el envío al proveedor que configura el usuario con su propia clave no es recopilación del desarrollador. Es más arriesgada si App Review la cuestiona.
