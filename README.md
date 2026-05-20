# Intranet---IOS

Intranet de grupo ONEST para App Store.

## Modernización aplicada

- Se actualizó la inicialización de la app a `@main` en `AppDelegate`.
- Se modernizó el manejo de notificaciones en primer plano para iOS actual (`.banner`, `.list`, `.sound`) y se eliminó la llamada duplicada al completion handler.
- Se retiró configuración obsoleta de `Info.plist`:
  - `CFBundleIconFile` (iconos ahora se resuelven por Asset Catalog).
  - `UIRequiredDeviceCapabilities` cambió de `armv7` a `arm64`.
  - `NSAllowsArbitraryLoads` se redujo a `NSAllowsArbitraryLoadsInWebContent`.
- Se reemplazó `protocol ... : class` por `AnyObject`.

## Pasos manuales pendientes para App Store

Antes de publicar en App Store Connect, revisar y completar en Xcode/Apple Developer:

1. Firma y distribución:
   - Team correcto.
   - Certificados/perfiles de distribución.
2. Identidad de la app:
   - `PRODUCT_BUNDLE_IDENTIFIER` final de producción.
3. Metadatos de App Store Connect:
   - Nombre comercial, descripción, palabras clave, categorías.
   - Capturas de pantalla por dispositivo.
   - Clasificación por edades.
4. Política de privacidad y permisos:
   - Verificar que todos los permisos de `Info.plist` correspondan a funcionalidades reales.
5. Build de release:
   - Generar Archive en Xcode moderno y validar con Organizer/TestFlight.
