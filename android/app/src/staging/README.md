# Snapara Android Staging Flavor (`app.snapara.staging`)

Place your dedicated staging Firebase configuration at:

`android/app/src/staging/google-services.json` (gitignored)

The staging Gradle build fails closed if that file is missing or targets `snapara-app-6c224` or `demo-snapara-phase2a`.

Example staging run/build commands (PowerShell):

```powershell
$env:SNAPARA_STAGING_FIREBASE='true'
try {
  flutter build appbundle --release --flavor staging -t lib/main_staging.dart `
    --dart-define=SNAPARA_ENABLE_APP_CHECK=true `
    --dart-define=SNAPARA_USE_PLAY_BILLING=true
} finally {
  Remove-Item Env:SNAPARA_STAGING_FIREBASE
}
```
