# Verificación de SafePlant 0.2.4+6

## Alcance

Revisión y mejoras de la app móvil: Seguridad, alertas, actuadores, riesgo reciente, perfil, idioma y formularios. Las pruebas usan repositorios simulados; no crean áreas en Azure ni envían órdenes a dispositivos reales.

## Comprobaciones

| Comportamiento | Evidencia automatizada |
| --- | --- |
| Actualización cada 15 segundos, pausa al salir de Seguridad o pasar a segundo plano y limpieza al desmontar | `test/features/safety/ux_localization_regression_test.dart` |
| Alertas con nombre, lecturas, umbrales, sensores y estados de actuadores del área en español e inglés | `test/features/safety/ux_localization_regression_test.dart` |
| Control manual de 48 px, confirmación con equipo y área, aviso de aceptación separado del movimiento físico | `test/features/safety/actuator_override_page_test.dart`, `ux_localization_regression_test.dart` |
| Evitar solicitudes simultáneas de las mismas lecturas | `test/features/safety/latest_readings_controller_test.dart` |
| Correo conservado al restaurar sesión, eliminado al salir y sin heredar otra cuenta | `test/features/session/session_local_data_source_test.dart` |
| Formularios, límites y conservación de valores ante errores | Pruebas de `test/features/plant_setup`, `test/core/validation` y regresiones de idioma |
| Revisión visual local a 390 × 844 | `test/visual/form_review_capture_test.dart`, activada con `SAFEPLANT_SHOTS=1` en Windows |

Comandos de verificación:

```text
flutter pub get
flutter analyze
flutter test
flutter build apk --release --dart-define=API_BASE_URL=https://wa-safeplant-cloudbackend-prod.azurewebsites.net
```

## Límites

- La actualización usa consultas cada 15 segundos, no transmisión instantánea por WebSocket.
- El API informa actuadores por tipo y área, sin identificador del dispositivo. La interfaz muestra esa limitación y no inventa asociaciones.
- La aceptación de una orden no confirma movimiento físico. El detalle vuelve a consultar el estado al regresar del control manual.
- Los nombres de áreas e identificadores ingresados por usuarios se conservan sin traducir.
- La selección de idioma se mantiene durante la ejecución; al iniciar una nueva ejecución se usa español.
- No se verifica aquí la disponibilidad futura de Azure, la telemetría de campo ni una actualización instalada sobre un APK anterior con otra firma. Se requiere una prueba con hardware para confirmar el recorrido físico completo.
- La firma de depuración del APK académico no sirve para publicar en Play Store.
