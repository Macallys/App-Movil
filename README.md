# safeplant_mobile

SafePlant Supervisor mobile application.

## Desarrollo

```text
flutter pub get
flutter run --dart-define=API_BASE_URL=https://host-real
```

## Debug

```text
flutter build apk --debug
```

## Release

La URL se inyecta con `--dart-define=API_BASE_URL`. El workflow de GitHub usa el API de SafePlant en Azure y publica el APK al cambiar de versión. Sin `android/key.properties`, el APK académico usa la firma de depuración; para Play Store se requiere una firma de publicación. El detalle está en `docs/release.md`.

```text
flutter build apk --release --dart-define=API_BASE_URL=https://host-real
flutter build appbundle --release --dart-define=API_BASE_URL=https://host-real
```
