# Registro de seguridad y distribución

**Última actualización:** 2026-11-27

## Targets

### MDTranslator

Variante de distribución directa:

- Bundle ID: `com.edefrutos.md-translator`.
- App Sandbox: desactivado.
- Sparkle: incluido.
- Condición `APP_STORE`: no definida.

### MDTranslator App Store

Variante destinada a Mac App Store:

- Bundle ID definitivo: `com.edefrutos.md-translator.appstore`.
- Versión inicial confirmada para App Store: `3.0` (`CURRENT_PROJECT_VERSION = 1`).
- App Sandbox: activado.
- Hardened Runtime: activado.
- Enhanced Security: activado.
- Red saliente: permitida.
- Red entrante: permitida para el servidor local.
- Archivos seleccionados por el usuario: lectura y escritura.
- Condición de compilación: `APP_STORE`.
- Sparkle: no enlazado ni empaquetado.
- Development Team: `V29BTBRY6G`.

## Entitlements

Xcode genera los entitlements del target App Store desde sus build settings. No existe ni se
necesita por ahora un archivo `.entitlements` independiente.

La compilación Debug verificada el 2026-11-27 contenía:

```text
com.apple.security.app-sandbox = true
com.apple.security.files.user-selected.read-write = true
com.apple.security.network.client = true
com.apple.security.network.server = true
```

`com.apple.security.get-task-allow` también aparece en Debug por ser una compilación de desarrollo;
no debe estar presente en el Archive de distribución.

## Sparkle

La variante App Store excluye el código de actualización con `#if !APP_STORE`, no declara Sparkle
como dependencia del target y no incluye sus claves `SU…` en el `Info.plist`.

La variante directa sigue utilizando Sparkle. Su resolución debe hacerse reproducible para clones
limpios y CI antes de cerrar la preparación de distribución.

## Validaciones realizadas

El 2026-11-27 se verificó:

- Compilación Debug correcta de ambos esquemas.
- Ausencia de `Sparkle.framework` en el bundle App Store.
- Ausencia de `SUFeedURL`, `SUPublicEDKey` y `SUEnableAutomaticChecks` en su `Info.plist` compilado.
- Presencia de los entitlements esperados en la firma Debug.
- Ausencia de errores de whitespace mediante `git diff --check`.

Estas comprobaciones no sustituyen un Archive Release firmado ni las pruebas funcionales dentro
del sandbox.

El Archive Release creado el 2026-11-27 a las 19:38 se verificó localmente con estos resultados:

- Firma válida y cumplimiento de su Designated Requirement.
- Autoridad `Apple Development` y `TeamIdentifier = V29BTBRY6G`.
- Bundle ID `com.edefrutos.md-translator.appstore`.
- Sparkle ausente.
- Entitlements de sandbox, red y archivos presentes.
- Validación de Apple mediante Organizer todavía pendiente.

## Decisiones y pendientes manuales

- No se inventará un Team ID, un contenedor de iCloud ni motivos de Required Reason APIs.
- El equipo real de desarrollo ya está seleccionado en el target App Store.
- El Bundle ID definitivo ya está confirmado; debe existir con el mismo valor en Apple Developer
  y App Store Connect.
- Debe generarse y auditarse un Archive Release antes de considerar preparada la entrega.
- La inclusión de Python embebido requiere revisión técnica y de las App Review Guidelines.

El Archive debe iniciarse desde Xcode mediante `Product → Archive`. El sandbox del asistente
impide el archivado por línea de comandos cuando SwiftPM intenta ejecutar su sandbox interno;
esta limitación no indica un fallo del proyecto.

## Incidencia de Xcode

No volver a añadir las capacidades existentes desde el panel Signing & Capabilities: Xcode 27.0
abortó tres veces en `IDESandboxItemModel.enableRelatedOption`. La configuración actual debe
validarse mediante build settings y la firma del producto.
