# Plan de compatibilidad con Mac App Store

**Proyecto:** MDTranslator  
**Targets:** `MDTranslator` y `MDTranslator App Store`  
**Plataforma mínima:** macOS 14  
**Última actualización:** 2026-11-27

## Leyenda

- `[x]` Completado y verificado.
- `[~]` Implementado total o parcialmente, pendiente de una validación de distribución o ejecución.
- `[ ]` Pendiente.

## Estado actual

### Separación de distribuciones

- [x] Existe un target y esquema independiente `MDTranslator App Store`.
- [x] La variante directa conserva Sparkle.
- [x] El código específico de Sparkle queda excluido de la variante App Store mediante `APP_STORE`.
- [x] La variante App Store no enlaza ni copia `Sparkle.framework`.
- [x] Su `Info.plist` no contiene `SUFeedURL`, `SUPublicEDKey` ni `SUEnableAutomaticChecks`.
- [~] Revisar que la dependencia de Sparkle de la variante directa sea reproducible en clones limpios y CI; no debe depender de una ruta local ajena al repositorio.

### Sandbox y seguridad

- [x] App Sandbox activo únicamente en `MDTranslator App Store`.
- [x] Hardened Runtime y Enhanced Security activos en el target App Store.
- [x] Entitlements generados por Xcode y presentes en la firma Debug:
  - `com.apple.security.app-sandbox`
  - `com.apple.security.network.client`
  - `com.apple.security.network.server`
  - `com.apple.security.files.user-selected.read-write`
- [x] No se necesita actualmente un archivo `.entitlements`: Xcode genera los valores desde los ajustes del target.
- [x] `DEVELOPMENT_TEAM` seleccionado: `V29BTBRY6G`.
- [x] Archive Release firmado creado y auditado localmente el 2026-11-27 a las 19:38.
- [ ] Ejecutar `Validate App` sobre el Archive de las 19:38 y resolver los resultados de Apple.

### Datos y funcionalidades bajo sandbox

- [~] Confirmar mediante una ejecución de la variante App Store que todos los datos mutables se guardan en `Application Support/MDTranslator` o en otra ubicación permitida.
- [~] Validar el backend y el intérprete Python embebido dentro del sandbox.
- [~] Comprobar la firma de ejecutables y bibliotecas Python anidadas en el Archive.
- [~] Validar selección, lectura y escritura de archivos mediante el selector del sistema.
- [~] Validar el servidor Uvicorn en loopback con los permisos de red actuales.
- [~] Validar el servicio NSServices y el atajo global bajo sandbox.
- [~] Revisar la sincronización con iCloud. No se configurará ningún contenedor inventado; cualquier contenedor debe crearse en la cuenta real.
- [~] Revisar y probar la migración y restricciones de acceso de Keychain.

### Privacidad y App Store Connect

- [ ] Auditar las Required Reason APIs usadas por la aplicación y sus dependencias.
- [ ] Crear `PrivacyInfo.xcprivacy` solamente con motivos válidos y comprobados.
- [ ] Preparar la ficha de privacidad, política pública, capturas y metadatos.
- [ ] Revisar el uso del intérprete Python frente a las App Review Guidelines, especialmente 2.4.5 y 2.5.2.
- [x] Primera versión de App Store confirmada: versión `3.0`, build `1`.
- [x] Bundle ID definitivo confirmado: `com.edefrutos.md-translator.appstore`.

### Validación

- [x] Compilación Debug de `MDTranslator` completada correctamente el 2026-11-27.
- [x] Compilación Debug de `MDTranslator App Store` completada correctamente el 2026-11-27.
- [x] Inspección del bundle Debug App Store: Sparkle y las claves `SU…` están ausentes.
- [x] Inspección de la firma Debug App Store: los entitlements de sandbox, red y archivos están presentes.
- [x] `git diff --check` sin errores el 2026-11-27.
- [ ] Ejecutar la suite completa de pruebas Swift y Python.
- [x] Crear y auditar localmente un Archive Release del esquema App Store.
- [ ] Completar `Validate App` en Organizer.
- [ ] Verificar que el Archive no contiene secretos, rutas locales ni artefactos no permitidos.
- [ ] Probar la aplicación archivada en una cuenta de usuario limpia.

## Incidencia conocida de Xcode 27.0

Xcode 27.0 se cerró repetidamente con una aserción interna en
`IDESandboxItemModel.enableRelatedOption` / `AddEntitlementAction` al intentar añadir de nuevo
capacidades que ya estaban configuradas. Los tres informes presentaban la misma pila.

No se debe repetir esa acción desde Signing & Capabilities ni mediante una acción automática de
adición de entitlements. Los ajustes efectivos deben consultarse y validarse mediante la
compilación y la firma del producto.

## Próximo hito

1. Ejecutar `Validate App` sobre el Archive firmado de las 19:38.
2. Resolver los avisos o errores comunicados por Apple.
3. Completar la inspección del Python embebido y ejecutar pruebas funcionales bajo sandbox.
4. Resolver la reproducibilidad de Sparkle para la distribución directa.

El archivado por línea de comandos no puede ejecutarse desde el sandbox del asistente porque
SwiftPM necesita iniciar su propio `sandbox-exec`. Esto es una limitación del entorno de
automatización, no un fallo de compilación del proyecto. El Archive debe iniciarse desde la
interfaz de Xcode.
