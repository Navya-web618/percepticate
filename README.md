# CLEAVE — Precision Slice Physics

Single-mechanic physics puzzle game built with **Flutter + Flame + Forge2D**.

## Playable Right Now (Zero Installs Required!)
If you haven't installed Flutter or Android tools yet, open:
`playable_demo/index.html`
directly in **Microsoft Edge** or **Google Chrome**. It runs the Phase 1 polygon-slicing physics, Shoelace mass/area math, live percentage bars, neon cut VFX, WebAudio SFX, and 5 playable test levels immediately.

## Running the Flutter App Locally (Low-Spec PC Workflow)
Once you install **Git**, **VS Code**, and the **Flutter SDK**:
```bash
flutter create . --platforms=android,web
flutter pub get
flutter run -d edge
```
No Android Studio or Android Emulator needed.

## Cloud Android APK / Play Store AAB Builds ($0)
Push this repository to GitHub and trigger the included `.github/workflows/build_android.yml` workflow to download a compiled `app-release.apk` (for your Android phone) and `app-release.aab` (for Google Play Console).
