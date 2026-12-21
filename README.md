# SHAKEHS (شاخص) Android app

This project wraps the supplied Arabic vehicle-diagnostics page in an Android
WebView. The page is bundled in the APK, so it works without a network
connection.

## Build locally

Open this directory in Android Studio and allow Gradle to sync, then choose
**Build > Build Bundle(s) / APK(s) > Build APK(s)**. The generated debug APK
will be under `app/build/outputs/apk/debug/`.

The project uses Android Gradle Plugin 8.6.1 and Android SDK platform 35.

## GitHub Actions

The **Android APK** workflow builds the debug APK on pushes, pull requests, or
when started manually from the Actions tab. Download `shakhis-debug-apk` from
the completed workflow run's artifacts.
